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
## Story 004（mounting-state-machine）— GDD `load-solver` R4/F5 预挂预告 `preview_ratio`：
## 与 `evaluate_all` 共用 `_evaluate_chain` 同一负载核，只算目标关节与 parent_node 的现有父关节，
## 纯函数、不写缓存/链/used。同时按 GDD `load-solver` R2/F2（TR-load-solver-003/004）修正
## `C_eff` 的归属：取承重方 `parent_node` 的 capacity/sick，枝根关节取 `parent_branch.grip`
## （本切片 ChainModel 不带 grip，按 grip≤0 的语义取 INF；branch-grip 由 load-solver epic 接入）。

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
	var result := _evaluate_chain(chain, wind_active)
	_cache_version = chain_version
	_cache_wind = wind_active
	_cache = result
	return _cache


## 单次求值核（不读写缓存）：`evaluate_all` 与 `preview_ratio` 共用同一负载核（GDD R4）。
func _evaluate_chain(chain: Dictionary, wind_active: bool) -> Dictionary:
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
		# GDD R2/F2（TR-load-solver-003/004）：C_eff 属于承重方 parent_node，不是 child。
		# 枝根关节（parent_owner 以 "br:" 开头）取 parent_branch.grip；本切片 ChainModel 不带
		# grip，按 GDD "grip≤0 → 不限" 取 INF。load-solver epic 接入 grip 时只改这里。
		var parent_owner := String(joint.get("parent_owner", ""))
		var c_eff: float
		var c_tenths: int
		if parent_owner.begins_with("br:"):
			c_eff = INF
			c_tenths = INF_TENTHS
		else:
			var parent_key := parent_owner.substr(3) if parent_owner.begins_with("mn:") else parent_owner
			var parent_node: Variant = nodes.get(parent_key, null)
			var parent_kind: MonkeyKind = null
			if parent_node is Dictionary:
				parent_kind = MonkeyCatalog.get_kind(String(parent_node.get("kind_id", "")))
			if parent_kind == null:
				# 承重方 kind 未知：与 child kind 未知同口径，跳过该关节。
				continue
			if is_inf(parent_kind.capacity):
				c_eff = INF
				c_tenths = INF_TENTHS
			else:
				c_eff = MonkeyConstants.effective_capacity(parent_kind, bool(parent_node.get("sick", false)))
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
	return result


## 幽灵关节/节点的保留 id（不与链上已有 id 冲突；只存在于预览的临时图中）。
const PREVIEW_JOINT_ID := "__preview__"
const PREVIEW_NODE_ID := "__ghost__"


## GDD `load-solver` R4/F5（TR-mounting-fsm-010、ADR-0015）：预挂预告。
## `parent_node`：ChainModel 节点记录（Dictionary）或节点 id（`"P"`/`"mn:P"`）；枝根 parent 可传
## `{"id": "br:root", "parent_joint": null}`。`ghost_pos`：幽灵子节点猴体中心（数据格，
## `#4 F7 snap_pose(port, child_kind)`）；`child_kind`：MonkeyKind 或 kind id；`child_sick`：sick。
## 返回 8 键（整数十分位 / 档位字符串）：
##   target_tenths, target_c_tenths, target_band,
##   parent_tenths, parent_c_tenths, parent_band, worst_band, worst_joint_id
## - target = 临时关节（parent_node → 幽灵子节点）的 JointEval；
## - parent_j = parent_node 现有父关节纳入幽灵后的 JointEval（根/无父关节 → parent_* 缺省 0 / "正常"）；
## - worst 只比较 target 与 parent_j；`worst_band = max`，同档取 target；指向 target 时
##   `worst_joint_id == PREVIEW_JOINT_ID`。
## 纯函数：不写本实例缓存、不改链/`chain_version`/`used`、不建真关节、不检查占用/容量/成环。
## 与 `evaluate_all` 共用 `_evaluate_chain` 同一负载核（GDD R4 "禁止各写一份公式"）。
##
## 字典模型的适配：本项目的 ChainNode/Joint 记录只存 id 引用（不是对象引用），无法从
## parent_node 遍历已有子树；第 5 参 `chain`（`{nodes, joints, wind_active?}`，可选）提供整条链
## 上下文——`commit_check` 等调用方必须传。只传 4 参时仅 parent_node 自身及其内嵌
## parent_joint 参与（父节点已有子节点时会被漏算，仅适用于无子节点场景）。
func preview_ratio(
	parent_node: Variant,
	ghost_pos: Vector2,
	child_kind: Variant,
	child_sick: bool,
	chain: Dictionary = {}
) -> Dictionary:
	var empty := _empty_preview()
	var kind: MonkeyKind = null
	if child_kind is MonkeyKind:
		kind = child_kind
	elif child_kind is String or child_kind is StringName:
		kind = MonkeyCatalog.get_kind(String(child_kind))
	if kind == null:
		return empty
	var parent_key := ChainModel.node_id_of(parent_node)
	if parent_key.begins_with("mn:"):
		parent_key = parent_key.substr(3)
	if parent_key == "":
		return empty
	var parent_owner := parent_key if parent_key.begins_with("br:") else "mn:" + parent_key

	var nodes: Dictionary = chain.get("nodes", {}) if chain is Dictionary else {}
	var joints: Dictionary = chain.get("joints", {}) if chain is Dictionary else {}
	var wind_active := bool(chain.get("wind_active", false)) if chain is Dictionary else false
	var temp_nodes: Dictionary = nodes.duplicate()
	var temp_joints: Dictionary = joints.duplicate()
	if not temp_nodes.has(parent_key):
		# 4 参调用（无链上下文）：仅以 parent_node 自身与其内嵌 parent_joint 组链。
		if parent_node is Dictionary:
			var only_parent: Dictionary = (parent_node as Dictionary).duplicate()
			temp_nodes[parent_key] = only_parent
			var embedded: Variant = only_parent.get("parent_joint", null)
			if embedded is Dictionary:
				var embedded_id := String((embedded as Dictionary).get("id", ""))
				if embedded_id != "" and not temp_joints.has(embedded_id):
					temp_joints[embedded_id] = embedded
		else:
			return empty

	var ghost_id := PREVIEW_NODE_ID
	while temp_nodes.has(ghost_id):
		ghost_id += "_"
	var target_jid := PREVIEW_JOINT_ID
	while temp_joints.has(target_jid):
		target_jid += "_"
	# 幽灵上端接触点 P = ghost_pos + (0, kind.length/2)；两锚都写 P（GDD F9 / 4 F7）。
	var anchor := Vector2(ghost_pos.x, ghost_pos.y + kind.length * 0.5)
	var ghost_joint := {
		"id": target_jid,
		"state": "PRE",
		"window_left": 0,
		"window_total": 0,
		"parent_owner": parent_owner,
		"child_node": ghost_id,
		"parent_port_id": "",
		"parent_anchor": anchor,
		"child_anchor": anchor,
		"supporter": "",
	}
	var ghost_node := {
		"id": ghost_id,
		"kind_id": String(kind.id),
		"sick": child_sick,
		"decoy": false,
		"state": "PRE_PLACED",
		"position": ghost_pos,
		"parent_joint": ghost_joint,
		"child_joints": [],
	}
	temp_joints[target_jid] = ghost_joint
	temp_nodes[ghost_id] = ghost_node
	if temp_nodes.has(parent_key) and temp_nodes[parent_key] is Dictionary:
		# 写时复制 parent_node（不触碰调用方/真实链的节点记录）。
		var parent_copy: Dictionary = (temp_nodes[parent_key] as Dictionary).duplicate()
		var children: Variant = parent_copy.get("child_joints", [])
		var new_children: Array = (children as Array).duplicate() if children is Array else []
		new_children.append(ghost_joint)
		parent_copy["child_joints"] = new_children
		temp_nodes[parent_key] = parent_copy

	var evals := _evaluate_chain({"nodes": temp_nodes, "joints": temp_joints}, wind_active)
	var target: Dictionary = evals.get(target_jid, {})
	if target.is_empty():
		return empty

	# parent_j：parent_node 的现有父关节（纳入幽灵后的 JointEval）；根/无父关节 → 缺省。
	var parent_eval: Dictionary = {}
	var parent_joint_id := ""
	if temp_nodes.has(parent_key) and temp_nodes[parent_key] is Dictionary:
		var pj: Variant = (temp_nodes[parent_key] as Dictionary).get("parent_joint", null)
		if pj is Dictionary:
			parent_joint_id = String((pj as Dictionary).get("id", ""))
		elif pj is String or pj is StringName:
			parent_joint_id = String(pj)
	if parent_joint_id != "" and evals.has(parent_joint_id):
		parent_eval = evals[parent_joint_id]

	var target_tenths := int(target.get("l_tenths", 0))
	var target_c_tenths := int(target.get("c_tenths", 0))
	var target_band := String(target.get("band", "正常"))
	var parent_tenths := 0
	var parent_c_tenths := 0
	var parent_band := "正常"
	if not parent_eval.is_empty():
		parent_tenths = int(parent_eval.get("l_tenths", 0))
		parent_c_tenths = int(parent_eval.get("c_tenths", 0))
		parent_band = String(parent_eval.get("band", "正常"))
	# worst 只比较 target 与 parent_j（同档取 target）。
	var worst_band := target_band
	var worst_joint_id := target_jid
	if not parent_eval.is_empty() and _band_rank(parent_band) > _band_rank(target_band):
		worst_band = parent_band
		worst_joint_id = parent_joint_id
	return {
		"target_tenths": target_tenths,
		"target_c_tenths": target_c_tenths,
		"target_band": target_band,
		"parent_tenths": parent_tenths,
		"parent_c_tenths": parent_c_tenths,
		"parent_band": parent_band,
		"worst_band": worst_band,
		"worst_joint_id": worst_joint_id,
	}


## 空预告（kind/parent 未知时）：8 键齐全、全 0 / "正常"、worst_joint_id 为空。
static func _empty_preview() -> Dictionary:
	return {
		"target_tenths": 0,
		"target_c_tenths": 0,
		"target_band": "正常",
		"parent_tenths": 0,
		"parent_c_tenths": 0,
		"parent_band": "正常",
		"worst_band": "正常",
		"worst_joint_id": "",
	}


## 档位字符串 → 可比较的序号（正常 < 吃力 < 咬牙 < 冷汗）；未知档按最低。
static func _band_rank(band: String) -> int:
	match band:
		"正常":
			return 0
		"吃力":
			return 1
		"咬牙":
			return 2
		"冷汗":
			return 3
	return -1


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
