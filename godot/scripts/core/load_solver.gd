## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21
##
## Story 004 — F1 有效负载 / F11 β_eff / F4 超载判定（GDD `monkey-data-model`，
## TR-monkey-data-010/011/012）。系数只经 `MonkeyConstants` 读取，比较只用十分位整数。
## Story 005 — F5 临界窗口：结果附带 `window_s`（仅超载时 >0，未超载 0.0；TR-monkey-data-013）。
## Story 006 — F6 托举分担（TR-monkey-data-008/014）：`A/L_in/L_eff` 只在 `evaluate_all`
## 里求值一次，结果附带 `l_in`，`supported` 表示该关节有已挂 supporter 而被折半一次。

class_name LoadEvaluator
extends RefCounted
## Pure per-instance load evaluator with the GDD's version+wind cache key.
## Supports active HAND/TAIL tree joints and F6 supporter halving (story 006).
## No branch grip: every slice level uses grip=0.
##
## `evaluate_all(chain, chain_version, wind_active)` is the single evaluation
## implementation (#3). It only reads `chain` and never writes #5's fields.
## Cache: one Dictionary per instance keyed by `(chain_version, wind_active)`.

## `c_tenths` sentinel for an unreachable/infinite capacity (architecture 6.2, ADR-0003 §5).
const INF_TENTHS := 0x7fffffff

var _cache_version: int = -1
var _cache_wind: bool = false
var _cache: Dictionary = {}


func invalidate() -> void:
	_cache_version = -1
	_cache = {}


## F6 / GDD Rule 9 纯规则：同一关节至多一个 supporter，空槽位才可再请求。
## 返回 false 表示该关节已有 supporter，调用方（#5 挂载状态机）必须拒绝第二个请求；
## 真正的拒绝、状态写入与 `chain_version` 递增归 #5，本函数不修改任何数据。
## 用法：`LoadEvaluator.can_attach_supporter({"supporter": ""})` → true；
##       `LoadEvaluator.can_attach_supporter({"supporter": "s"})` → false。
static func can_attach_supporter(joint: Dictionary) -> bool:
	return _supporter_id(joint) == ""


static func _supporter_id(joint: Dictionary) -> String:
	var raw: Variant = joint.get("supporter", "")
	if raw == null:
		return ""
	return String(raw)


func evaluate_all(chain: Dictionary, chain_version: int, wind_active: bool) -> Dictionary:
	if _cache_version == chain_version and _cache_wind == wind_active:
		return _cache
	var nodes: Dictionary = chain.get("nodes", {})
	var joints: Dictionary = chain.get("joints", {})
	var children_by_parent: Dictionary = {}
	var active_joints: Array = []
	# 托举者必须是真实已挂节点：它自己作为某个活动关节的 child_node 出现（有自己的上方关节 S）。
	var mounted_nodes: Dictionary = {}
	for jid in joints:
		var joint: Dictionary = joints[jid]
		if String(joint.get("state", "BROKEN")) == "BROKEN":
			continue
		var child_id := String(joint.get("child_node", ""))
		if not nodes.has(child_id) or String(nodes[child_id].get("state", "")) == "BROKEN":
			continue
		var parent_owner := String(joint.get("parent_owner", ""))
		if not children_by_parent.has(parent_owner):
			children_by_parent[parent_owner] = []
		children_by_parent[parent_owner].append(jid)
		active_joints.append(jid)
		mounted_nodes[child_id] = true

	var memo: Dictionary = {}
	# F11: 风关倍数是关卡属性，只乘一次，不随链长叠加。
	var wind_multiplier := MonkeyConstants.WIND_MULT if wind_active else 1.0
	# 第一遍：F1 的 L_base（未取整）、F4 的 C_eff 与 F11 的 β_eff 都与托举无关。
	var base: Dictionary = {}
	for jid in active_joints:
		var joint: Dictionary = joints[jid]
		var child_id := String(joint.get("child_node", ""))
		var agg: Dictionary = _aggregate(child_id, nodes, joints, children_by_parent, memo)
		var child_kind: MonkeyKind = MonkeyCatalog.get_kind(String(nodes[child_id].get("kind_id", "")))
		if child_kind == null:
			continue
		# F11: β_eff = 0.25 × (wind ? 1.5 : 1.0) × child.shear_factor。shear_factor 只取
		# 该关节的下家（child），不递归继承；系数不取整。
		var beta_eff: float = MonkeyConstants.BETA * wind_multiplier * child_kind.shear_factor
		var parent_anchor: Vector2 = joint.get("parent_anchor", Vector2.ZERO)
		# F1: Δx = |CoM_x(下方整段) − parent_anchor.x|；L 不参与 Δx。
		var dx: float = absf(float(agg.com_x) - parent_anchor.x)
		var l_base: float = float(agg.weight) + beta_eff * dx
		var is_sick := bool(nodes[child_id].get("sick", false))
		var c_eff: float
		var c_tenths: int
		if is_inf(child_kind.capacity):
			c_eff = INF
			c_tenths = INF_TENTHS
		else:
			c_eff = MonkeyConstants.effective_capacity(child_kind, is_sick)
			c_tenths = Units.tenths(c_eff)
		var supporter := _supporter_id(joint)
		base[jid] = {
			"child_id": child_id,
			"w_sub": float(agg.weight),
			"beta_eff": beta_eff,
			"dx": dx,
			"l_base": l_base,
			"c_eff": c_eff,
			"c_tenths": c_tenths,
			"supported": supporter != "" and mounted_nodes.has(supporter),
		}

	# F6: 每只托举者同一时刻只服务一条目标关节（#5 R7）。若数据非法地让同一托举者
	# 指向多个关节，按 joints 遍历序取第一个，不做合并（不把多份 A 相加）。
	var target_by_supporter: Dictionary = {}
	for jid in base:
		var supporter := _supporter_id(joints[jid])
		if supporter == "" or not mounted_nodes.has(supporter):
			continue
		if not target_by_supporter.has(supporter):
			target_by_supporter[supporter] = jid

	# 第二遍：F6 托举链 T → S。`_resolve_l_eff` 解析 A(j) = L_eff(T)（j.child_node 是
	# 被托关节 T 的 supporter 时），再把含 A 的 L_in 按本关节是否有 supporter 折半一次。
	var resolved: Dictionary = {}
	var result: Dictionary = {}
	for jid in base:
		var entry: Dictionary = base[jid]
		var eff: Dictionary = _resolve_l_eff(jid, base, target_by_supporter, resolved, {})
		var l_in: float = float(eff["l_in"])
		var l_eff: float = float(eff["l_eff"])
		var l_tenths: int = Units.tenths(l_eff)
		var c_eff: float = float(entry["c_eff"])
		var c_tenths: int = int(entry["c_tenths"])
		# ratio 只用于调试/表现；超载与判档只用十分位整数（F4，ADR-0003 §5）。
		var ratio := float(l_tenths) / float(c_tenths)
		# F5：仅超载时进入临界窗口；未超载（含 L_eff == C_eff）window_s 为 0.0。
		var window_s: float = MonkeyConstants.window_of(l_tenths, c_tenths)
		result[jid] = {
			"joint_id": jid,
			"w_sub": float(entry["w_sub"]),
			"beta_eff": float(entry["beta_eff"]),
			"dx": float(entry["dx"]),
			"l_in": l_in,
			"l_eff": l_eff,
			"c_eff": c_eff,
			"ratio": ratio,
			"band": Units.band_of_ratio(l_tenths, c_tenths),
			"l_tenths": l_tenths,
			"c_tenths": c_tenths,
			"overloaded": l_tenths > c_tenths,
			"window_s": window_s,
			"supported": bool(entry["supported"]),
		}
	_cache_version = chain_version
	_cache_wind = wind_active
	_cache = result
	return _cache


## F6 递归解析一个关节的 `L_in` / `L_eff`（按托举依赖 T → S 从低到高）。
## `resolving` 防非法环；#5 保证正常链无环（S 在 T 上方）。`memo` 缓存同一次求值的结果。
func _resolve_l_eff(jid: String, base: Dictionary, target_by_supporter: Dictionary, memo: Dictionary, resolving: Dictionary) -> Dictionary:
	if memo.has(jid):
		return memo[jid]
	var entry: Dictionary = base[jid]
	resolving[jid] = true
	var added := 0.0
	var child_id := String(entry["child_id"])
	if target_by_supporter.has(child_id):
		var target_jid := String(target_by_supporter[child_id])
		# 自指/环：非法数据（#5 拒绝）；不递归，A 记 0，避免死循环。
		if target_jid != jid and not resolving.has(target_jid):
			added = float(_resolve_l_eff(target_jid, base, target_by_supporter, memo, resolving)["l_eff"])
	resolving.erase(jid)
	var l_in := float(entry["l_base"]) + added
	var factor: float = MonkeyConstants.LIFT_SHARE if bool(entry["supported"]) else 1.0
	var out := {"l_in": l_in, "l_eff": Units.round1(l_in * factor)}
	memo[jid] = out
	return out


func _aggregate(node_id: String, nodes: Dictionary, joints: Dictionary, children_by_parent: Dictionary, memo: Dictionary) -> Dictionary:
	if memo.has(node_id):
		return memo[node_id]
	var node: Dictionary = nodes[node_id]
	var kind: MonkeyKind = MonkeyCatalog.get_kind(String(node.get("kind_id", "")))
	var w_eff := 0.0
	if kind != null:
		# F3: w_eff 不取整，以精确值参与 F1 求和（sick 只乘一次）。
		w_eff = MonkeyConstants.effective_weight(kind, bool(node.get("sick", false)))
	var total_weight := w_eff
	var weighted_x := w_eff * float(node.get("position", Vector2.ZERO).x)
	var owner_id := "mn:" + node_id
	for jid in children_by_parent.get(owner_id, []):
		var cid := String(joints[jid].get("child_node", ""))
		if cid == "":
			continue
		var sub: Dictionary = _aggregate(cid, nodes, joints, children_by_parent, memo)
		total_weight += float(sub.weight)
		weighted_x += float(sub.weighted_x)
	var out := {"weight": total_weight, "weighted_x": weighted_x, "com_x": weighted_x / total_weight if total_weight > 0.0 else 0.0}
	memo[node_id] = out
	return out
