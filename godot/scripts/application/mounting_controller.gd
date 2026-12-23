class_name MountingController
extends RefCounted
## 挂载状态机 #5：一次尝试的机制态所有者与只读谓词（GDD `mounting-state-machine` R2/R5/R6/R11a；
## ADR-0002 单一写者与只读快照）。
##
## 本类（且仅本类）写 `ChainNode.state`、`Joint.state`、`Joint.window_left` 与 `chain_version`；
## #3 只读求值、#7 只写位置态、#4 不写。拒绝路径零写入。
##
## Story 001 范围：状态模型、单父树查询与派生谓词
## （`locked`/`detachable`/`protected`/`is_supporter`/`frozen`/`can_pick`/`set_input_locked`）。
## Story 002 范围：纯结构预筛 `is_legal(port, kind)`（TR-mounting-fsm-008 / ADR-0003）。
## Story 003 范围：`commit_check(parent, piece, port, replacing_joint = null) -> CommitResult`
## （TR-mounting-fsm-009/012）——判序门控（frozen→TERMINAL、protected(piece)→PROTECTED、
## is_supporter(parent)→PROTECTED）。
## Story 004 范围：`commit_check` 的结构拒绝全量分支（NO_PORT / NOT_MOUNTED / PORT_TAKEN /
## CYCLE / 容量，未知 kind 拒绝）、`replacing_joint` 必须等于 `joint_of(piece)` 且占用/成环/
## 容量检查排除旧关节；`allowed_load`/`load_after` 直接复用 #3 `LoadEvaluator.preview_ratio`
## 的 `target_c_tenths`/`target_tenths`（TR-mounting-fsm-010/011，本类不重算承重公式）。
## Story 005 范围：`commit(parent, piece, port, replacing_joint = null, checked = null) -> CommitResult`
## （TR-mounting-fsm-014/029、ADR-0015 入口 A）——成功结构变更先 `chain_version += 1` 再同调用栈
## 调一次递增后版本的 #3 `evaluate_all`，全部状态写完后猴池 `#7.record_mount_success(node_id)`
## 回调和（未冻结时）`#9.check(now_frame)` 同帧恰一次；`checked` 非空只免第二次 commit_check。
## Story 006 范围：`tick_windows(t) -> void`（TR-mounting-fsm-015、ADR-0001/0006）——固定逻辑 tick 的
## 窗口迁移与递减：`STABLE`/`PRE` + 超载 → `STRAINING`（`window_left = window_ticks_from_seconds(window_s)`），
## `STRAINING` + 未超载 → `STABLE`/0，`STRAINING` 递减到 0 且仍超载 → `BROKEN`（断链事件、入口 B 与
## 同帧多断全序归 Story 007/013）；`frozen` 时不递减不迁移；同一 `t` 重复调用不重复递减。
## `detach_tip`、断链与复位由后续 story 实现，本 story 不提前提供。
##
## 纯 `RefCounted`/`Dictionary`/`Array`/`StringName`：不建 Node、不读时钟/输入/场景。
##
## 已知 seam（Story 001，待后续 story 替换，行为不变）：
## - `timeout_closed` 目前是本 story 的本地 seam；Story 013 接入 #10 时改为只读引用 #10 的 flag。
## - `is_supporter` 目前 O(J) 遍历 `chain.joints`（n≤9 可接受）；Story 008 引入 supporter 索引时改 O(1)。

const NODE_STATE_UNPLACED := ChainModel.NODE_STATE_UNPLACED
const NODE_STATE_PRE_PLACED := ChainModel.NODE_STATE_PRE_PLACED
const NODE_STATE_MOUNTED := ChainModel.NODE_STATE_MOUNTED
const NODE_STATE_BROKEN := ChainModel.NODE_STATE_BROKEN
const JOINT_STATE_PRE := ChainModel.JOINT_STATE_PRE
const JOINT_STATE_STABLE := ChainModel.JOINT_STATE_STABLE
const JOINT_STATE_STRAINING := ChainModel.JOINT_STATE_STRAINING
const JOINT_STATE_BROKEN := ChainModel.JOINT_STATE_BROKEN

## 运行时图容器（#2/#3/#5 共用记录）。本类是其中机制态字段的唯一写者。
var chain: ChainModel

## 尝试级终局标志（GDD R13）：入口 A/B 的 `WinEvent` 置 `terminal_won`，R14/reset 清。
var terminal_won: bool = false
## 断链挂起（GDD R13）：入口 B 返回 null 后、写 BROKEN 前同帧置 true；R14/reset 清。
var break_pending: bool = false
## 每日超时关闭（#10 写入并清理；#5 只读）。R14/reset 不自行清它。
## Story 001 的本地 seam；Story 013 接入 #10 后改为只读引用 #10 的 flag。
var timeout_closed: bool = false
## 输入锁：初值 false，唯一写入口是 `set_input_locked(bool)`，只允许 #10 调用（R8/R8b/R1b）。
## #5 永不调用 `set_input_locked`，也不自设第二套计时。
var input_locked: bool = false

## 最近一次冻结并转发的 `WinEvent`（同一对象）；无则 null。
var last_win: Variant = null
## 已使用猴数 / 已使用诱饵数（#5 记账，本 story 只建字段，不实现计数迁移）。
var used: int = 0
var decoy_used: int = 0

## #7 猴池状态（可空、鸭子类型依赖）。提供 `blocked_by(node_id) -> Array` 时 `can_pick` 读它；
## `commit` 成功写完所有状态后调用 `record_mount_success(node_id)` 恰一次（TR-mounting-fsm-029；
## #7 只记位置态 Mounted、不参与判胜、不回写机制态、不改变返回值）。#5 不写猴池/栖架/位置态；
## 未注入时视为没有被压住的节点、也没有记录回调。
var pool_state: Object = null

## #9 追月判定（可空、鸭子类型依赖；Feature 层 moon-reach epic 才接真实类）。
## 成功提交写完状态、递增 `chain_version` 并同栈 `evaluate_all` 后，若 `frozen == false`
## 则同调用栈调用 `check(now_frame)` 恰一次（GDD R13 入口 A、ADR-0015）。本类只调用、不实现
## `WinEvent` 的冻结/转发（Story 012）。
var moon_reach: Object = null

## 入口 A `#9.check(now_frame)` 的逻辑帧：由调用方/测试设置；#5 不读时钟。
var now_frame: int = 0

## #3 承重求值器（可空依赖）。未注入时成功提交会惰性建一个并保留在本类；缓存仍归 #3 自己持有
## （键 `(chain_version, wind_active)`，ADR-0002），#5 不缓存第二份求值结果。
var load_evaluator: LoadEvaluator = null

## 新关节 id 的序列号（`j%03d_<piece>`，沿用薄切片 `_commit_mount` 的风格）。
var _joint_serial: int = 0

## 窗口段最近一次处理过的逻辑 tick：`tick_windows(t)` 去重（同一 tick 重复调用不重复递减）。
## -1 表示本尝试尚未处理过 tick；`reset_attempt`（Story 015）复位时清回 -1。
var _last_window_tick: int = -1


func _init(model: ChainModel = null) -> void:
	chain = model if model != null else ChainModel.new()


## 图版本的只读转发 + #5 写入口（只有本类可写；setter 供本类后续 story 使用）。
var chain_version: int:
	get:
		return chain.chain_version
	set(value):
		chain.chain_version = value

## 风关状态转发（#3 求值 key 的一部分）。
var wind_active: bool:
	get:
		return chain.wind_active
	set(value):
		chain.wind_active = value

## 唯一冻结谓词（GDD R11a/ADR-0006）：`terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked`。
## 判胜门、拾取、提交共用此属性；不得在别处复制第二份。
var frozen: bool:
	get:
		return is_frozen()


func is_frozen() -> bool:
	return terminal_won or break_pending or timeout_closed or input_locked


# ---------------------------------------------------------------------------
# 建图种子（关卡载入 / 测试夹具）。不是玩法迁移入口：挂载/取下/断链/复位由后续 story 的
# `commit`/`detach_tip`/`tick_windows`/`reset_attempt` 等写入口完成。
# ---------------------------------------------------------------------------

## 新建节点记录（默认机制态 UNPLACED）。`state` 仅用于夹具/种子指定初始机制态。
func add_node(
	node_id: String,
	kind_id: String = "",
	decoy: bool = false,
	sick: bool = false,
	state: String = NODE_STATE_UNPLACED
) -> Dictionary:
	if not ChainModel.NODE_STATES.has(state):
		push_error("MountingController.add_node: 非法节点机制态 '%s'（%s），拒绝创建节点 '%s'" % [
			state, str(ChainModel.NODE_STATES), node_id,
		])
		return {}
	var node := {
		"id": node_id,
		"kind_id": kind_id,
		"sick": sick,
		"decoy": decoy,
		"parent_joint": null,
		"child_joints": [],
	}
	_write_node_state(node, state)
	chain.nodes[node_id] = node
	return node


## 新建关节记录（默认 PRE，整数 tick 窗口 0）并接好 `parent_owner.child_joints` 与
## `child_node.parent_joint`（字典引用，同 Story 005 约定）。`supporter` 为空串视为无托举。
## `parent_owner` 允许 plain id（`"P"`）或 owner 形式（`"mn:P"`）：
## LoadEvaluator / attempt_runtime 的关节 owner 用 `"mn:<id>"`，而节点表以 plain id 为键，
## 所以这里先归一再查父节点，否则 `child_count`（容量门）会漏计这些子关节。
func add_joint(
	joint_id: String,
	parent_owner: String,
	child_node: String,
	supporter: String = "",
	state: String = JOINT_STATE_PRE
) -> Dictionary:
	if not ChainModel.JOINT_STATES.has(state):
		push_error("MountingController.add_joint: 非法关节机制态 '%s'（%s），拒绝创建关节 '%s'" % [
			state, str(ChainModel.JOINT_STATES), joint_id,
		])
		return {}
	var child: Dictionary = chain.nodes.get(child_node, {})
	if not child.is_empty():
		var existing_parent: Variant = child.get("parent_joint", null)
		var has_parent := existing_parent != null and not (
			existing_parent is String and String(existing_parent) == ""
		)
		if has_parent:
			push_error("MountingController.add_joint: 子节点 '%s' 已有父关节，拒绝第二父关节 '%s'（单父树）" % [
				child_node, joint_id,
			])
			return {}
	var joint := {
		"id": joint_id,
		"window_total": 0,
		"parent_owner": parent_owner,
		"child_node": child_node,
		"parent_port_id": "",
		"parent_anchor": {},
		"child_anchor": {},
		"supporter": supporter,
	}
	_write_joint_state(joint, state)
	_write_window_left(joint, 0)
	chain.joints[joint_id] = joint
	var parent_key := _node_id_for_check(_owner_for_check(parent_owner))
	var parent: Dictionary = chain.nodes.get(parent_key, {})
	if not parent.is_empty():
		var children: Array = parent.get("child_joints", [])
		children.append(joint)
		parent["child_joints"] = children
	if not child.is_empty():
		child["parent_joint"] = joint
	return joint


# ---------------------------------------------------------------------------
# 只读派生谓词（GDD R5/R6/R11a）。全部从当前 Joint 关系派生，不写回节点、无第二套布尔缓存。
# 入参可传节点 Dictionary 或 node id。
# ---------------------------------------------------------------------------

## 活动子关节数（转发 ChainModel）。`locked = child_count >= 1`。
func child_count(node: Variant) -> int:
	return chain.child_count(node)


## 节点的父关节（`node.parent_joint`）；无则 null（转发 ChainModel）。
func joint_of(node: Variant) -> Variant:
	return chain.joint_of(node)


## `locked(node) = child_count(node) >= 1`：有 ≥1 个下家即锁死，不可拖动/不可 detach。
func locked(node: Variant) -> bool:
	return child_count(node) >= 1


## `detachable(node) = child_count(node) == 0`：链尖（不含 protected/frozen 判断，调用方另查）。
func detachable(node: Variant) -> bool:
	return child_count(node) == 0


## `is_supporter(node) := ∃ 活动 Joint j: j.supporter == node`（只读；供 #9 与 R11b 父角色检查）。
## 活动 = `state != BROKEN`；supporter 为空串/null 不算。
func is_supporter(node: Variant) -> bool:
	var id := ChainModel.node_id_of(node)
	if id == "":
		return false
	for jid in chain.joints:
		var joint: Dictionary = chain.joints[jid]
		if String(joint.get("state", JOINT_STATE_PRE)) == JOINT_STATE_BROKEN:
			continue
		if _supporter_id(joint) == id:
			return true
	return false


## `protected(node) := 已挂载诱饵 ∨ 有效托举者 ∨ 正被托举的链尖`（GDD R11a）。
## - 已挂载诱饵：`decoy == true` 且机制态为 PRE_PLACED/MOUNTED（UNPLACED/BROKEN 不算）；
## - 有效托举者：`is_supporter(node)`；
## - 正被托举的链尖：`joint_of(node) != null ∧ joint_of(node).supporter != null`。
## 保护由当前 Joint 关系派生：关系清除/替换后下一次查询自动解除。
func protected(node: Variant) -> bool:
	var n := _resolve(node)
	if n.is_empty():
		return false
	var state := String(n.get("state", ""))
	if bool(n.get("decoy", false)) and (
		state == NODE_STATE_PRE_PLACED or state == NODE_STATE_MOUNTED
	):
		return true
	if is_supporter(n):
		return true
	var parent_joint: Variant = joint_of(n)
	if parent_joint is Dictionary and _supporter_id(parent_joint) != "":
		return true
	return false


## `can_pick(node)`（GDD R11a）：`state ∈ {UNPLACED, PRE_PLACED} ∧ not locked ∧ not protected
## ∧ blocked_by 为空 ∧ not frozen`。只读当前 Joint 关系，不遍历全图。
func can_pick(node: Variant) -> bool:
	var n := _resolve(node)
	if n.is_empty():
		return false
	if is_frozen():
		return false
	var state := String(n.get("state", ""))
	if state != NODE_STATE_UNPLACED and state != NODE_STATE_PRE_PLACED:
		return false
	if locked(n):
		return false
	if protected(n):
		return false
	if not blocked_by(n).is_empty():
		return false
	return true


## 只读转发 #7 `blocked_by(node_id)`（GDD R11a：can_pick 要求 blocked_by 为空）。
## 未注入 `pool_state` 或它不提供该方法时视为空；#5 不写猴池。
func blocked_by(node: Variant) -> Array:
	if pool_state == null:
		return []
	if not pool_state.has_method("blocked_by"):
		return []
	var id := ChainModel.node_id_of(node)
	if id == "":
		return []
	var result: Variant = pool_state.blocked_by(id)
	if result is Array:
		return result
	return []


## `is_legal(port, kind)`（TR-mounting-fsm-008 / ADR-0003）：纯结构预筛，等价于 `port.accepts(kind)`。
## 接受三种 port 形状：
## - 运行时 `Port` Dictionary：读 `accepts` Callable；缺失/无效时按 `type` 走 `LevelGeometry.accepts`
##   （即 `LevelGeometry.port_accepts(type, kind)`）；
## - 离线 `PortSpec` 形状的对象：带 `accepts(kind)` 方法（如 RefCounted / Node 子类）；
## - 直接传 `accepts` Callable（如 `LevelGeometry.accepts_for(type)`）。
##
## 语义：HAND / TAIL_A / TAIL_B 接任意 kind；`PortType.LIFT` 只接 `LIFT_REQUEST`（托举请求）
## 且永不进链，对链 kind 一律 false。只判端口接不接这个 kind：
## 不读占用、`child_count`、父机制态、成环、距离/迟滞/`SNAP_*`/冻结标志，不写任何状态。
## 占用/容量/成环/父未挂载/托举者保护只由 `commit_check` 判（`is_legal` 不能单独决定合法）。
## 注意：不得委托 `LevelGeometry.is_legal`——它把 LIFT 一律拒掉（只用于链合法预筛），
## 会丢掉 `LIFT port × LIFT_REQUEST → true` 的托举请求语义。
func is_legal(port: Variant, kind: Variant) -> bool:
	if port is Callable:
		var predicate: Callable = port
		if not predicate.is_valid():
			return false
		return bool(predicate.call(kind))
	if port is Object:
		if port.has_method("accepts"):
			return bool(port.call("accepts", kind))
		return false
	if port is Dictionary:
		return LevelGeometry.accepts(port, kind)
	return false


## `commit_check(parent, piece, port, replacing_joint = null) -> CommitResult`
## （TR-mounting-fsm-009/012；GDD R11b）。#4 候选/灰/提交、#6 搜索、HUD 灰点只调这一个接口。
##
## 纯检查：不写节点/关节/`used`/标志位、不改 `chain_version`、不写 #3 缓存、不调 `solve()`。
## 判序（TR-mounting-fsm-012）：
## 1. `frozen`（`is_frozen()`）→ TERMINAL，先于其它一切判定；
## 2. `protected(piece)` → PROTECTED（普通挂载与带 `replacing_joint` 的换端口一律成立）；
## 3. `is_supporter(parent)`（parent 或其 `port.owner_id`）→ PROTECTED，不论 `port.type` / 是否换端口；
## 4. 其余结构拒绝（TR-mounting-fsm-009/011）：NO_PORT（端口缺失/不接受 kind/未知 kind/
##    `replacing_joint` 不等于 `joint_of(piece)`）、NOT_MOUNTED（父未挂载）、PORT_TAKEN（端口已占用
##    或父 `child_count >= max_children`）、CYCLE（双父或沿 `parent_joint` 上溯成环）；
## 5. 对去掉被替换旧关节的临时链调 #3 `LoadEvaluator.preview_ratio`，只取
##    `target_c_tenths`/`target_tenths`：`allowed_load = target_c_tenths`、
##    `load_after = target_tenths`；`load_after > allowed_load`（整数十分位比较）
##    → `OVERLOAD_WARN`（`ok == true`），否则 `NONE`。本类不重算任何承重公式。
##
## 入参：节点 id（`"X"` / `"mn:X"`）或节点 Dictionary；`replacing_joint` 为关节 id 或关节 Dictionary
## （默认 null = 普通挂载）。`is_legal` 仍只是 accepts 预筛，不能单独决定合法。
func commit_check(
	parent: Variant,
	piece: Variant,
	port: Variant,
	replacing_joint: Variant = null
) -> CommitResult:
	# ① frozen → TERMINAL
	if is_frozen():
		return CommitResult.new(false, CommitResult.TERMINAL)

	# ② protected(piece) → PROTECTED（诱饵 / 有效托举者 / 正被托举链尖；换端口不豁免）
	var piece_node := _resolve_for_check(piece)
	if protected(piece_node):
		return CommitResult.new(false, CommitResult.PROTECTED)

	# ③ is_supporter(parent) → PROTECTED（parent 或 port.owner 是有效托举者）
	var port_dict: Dictionary = port if port is Dictionary else {}
	var parent_owner := _owner_for_check(parent)
	var port_owner := _owner_for_check(port_dict.get("owner_id", ""))
	if _is_supporter_owner(parent_owner) or _is_supporter_owner(port_owner):
		return CommitResult.new(false, CommitResult.PROTECTED)

	# ---- 结构拒绝（TR-mounting-fsm-009/011；成功分支前判完，全程零写入）----
	if piece_node.is_empty():
		return CommitResult.new(false, CommitResult.NO_PORT)
	var piece_id := String(piece_node.get("id", ""))
	if piece_id == "" or not chain.nodes.has(piece_id):
		return CommitResult.new(false, CommitResult.NO_PORT)
	var kind_id := String(piece_node.get("kind_id", ""))
	if kind_id == "" or not MonkeyCatalog.has_kind(kind_id):
		# 未知 kind：无法做结构/承重求值，按 NO_PORT 拒绝（RejectReason 枚举无 UNKNOWN_KIND）。
		return CommitResult.new(false, CommitResult.NO_PORT)
	var port_id := String(port_dict.get("id", ""))
	if port_id == "" or port_owner == "" or port_owner != parent_owner:
		return CommitResult.new(false, CommitResult.NO_PORT)
	# replacing_joint：默认 null；非空时必须等于 joint_of(piece)（TR-mounting-fsm-011）。
	# 不是 piece 的旧父关节（调用方契约破坏）→ 以 NO_PORT 拒绝（枚举无更贴切值；
	# CYCLE 会被误读为图成环）。
	var replacing: Variant = null
	if replacing_joint != null:
		var resolved_replacing: Variant = chain.resolve_joint(replacing_joint)
		if resolved_replacing == null or not _same_joint(resolved_replacing, joint_of(piece_node)):
			return CommitResult.new(false, CommitResult.NO_PORT)
		replacing = resolved_replacing
	var parent_id := _node_id_for_check(parent_owner)
	if not _parent_is_attached(parent_owner):
		return CommitResult.new(false, CommitResult.NOT_MOUNTED)
	if not is_legal(port_dict, kind_id):
		return CommitResult.new(false, CommitResult.NO_PORT)
	if _port_is_occupied(port_id, replacing):
		return CommitResult.new(false, CommitResult.PORT_TAKEN)
	if _would_create_cycle(parent_id, piece_node, replacing):
		return CommitResult.new(false, CommitResult.CYCLE)
	if _parent_capacity_full(parent_id, replacing):
		return CommitResult.new(false, CommitResult.PORT_TAKEN)

	# ---- 预览求值：allowed_load / load_after 直接复用 #3 preview_ratio 的 target_* ----
	var preview_chain := _preview_chain_without(replacing)
	var parent_node: Dictionary = {}
	var preview_nodes: Dictionary = preview_chain.get("nodes", {})
	if preview_nodes.has(parent_id) and preview_nodes[parent_id] is Dictionary:
		parent_node = preview_nodes[parent_id]
	elif parent_owner.begins_with("br:"):
		# 枝根 parent（本切片无 branch 记录）：parent 无父关节，parent_* 缺省。
		parent_node = {"id": parent_owner, "parent_joint": null, "child_joints": []}
	var ghost_pos := LevelGeometry.snap_center(port_dict, kind_id)
	var preview := LoadEvaluator.new().preview_ratio(
		parent_node, ghost_pos, kind_id, bool(piece_node.get("sick", false)), preview_chain
	)
	var allowed := int(preview.get("target_c_tenths", 0))
	var load_after := int(preview.get("target_tenths", 0))
	if load_after > allowed:
		return CommitResult.new(true, CommitResult.OVERLOAD_WARN, allowed, load_after)
	return CommitResult.new(true, CommitResult.NONE, allowed, load_after)


## 提交一次结构变更（GDD R11a/R13；TR-mounting-fsm-014/029；ADR-0002/0015）。
## `checked` 非空（#4 同一次松手 commit_check 的结果）时只免第二次 `commit_check`，不改它；
## 成功仍强制 `chain_version += 1` → 同调用栈 `evaluate_all`（递增后的版本）→ `#9.check(now_frame)`。
## 被拒（`checked` 为 null 且 `commit_check` 不 ok，或 `checked` 本身不 ok）零写入、零回调、
## 版本不变。成功路径按序且各恰一次：
##   写关节与状态 → `chain_version += 1` → `evaluate_all` → `#7.record_mount_success(piece_id)`
##   → 未冻结时 `#9.check(now_frame)`；返回 `checked`/`commit_check` 的同一结果对象。
## 换端口（`replacing_joint` 非空）先销毁旧关节再建新关节；`used`/`decoy_used` 记账不在此处（Story 011）。
func commit(
	parent: Variant,
	piece: Variant,
	port: Variant,
	replacing_joint: Variant = null,
	checked: CommitResult = null
) -> CommitResult:
	var result: CommitResult = checked
	if result == null:
		result = commit_check(parent, piece, port, replacing_joint)
	if not result.ok:
		return result

	var piece_node := _resolve_for_check(piece)
	var piece_id := ChainModel.node_id_of(piece_node)
	var parent_owner := _owner_for_check(parent)
	var port_dict: Dictionary = port if port is Dictionary else {}
	var replacing: Variant = null
	if replacing_joint != null:
		replacing = chain.resolve_joint(replacing_joint)
		if replacing == null:
			replacing = replacing_joint

	# 换端口：先销毁旧关节（joints 表 + 旧承重方 child_joints + piece.parent_joint）。
	if replacing is Dictionary:
		_remove_joint(replacing)
		piece_node["parent_joint"] = null

	var joint_id := _next_joint_id(piece_id)
	var joint := add_joint(joint_id, parent_owner, piece_id, "", JOINT_STATE_PRE)
	joint["parent_port_id"] = String(port_dict.get("id", ""))
	joint["parent_anchor"] = port_dict.get("anchor_grid", null)
	joint["child_anchor"] = port_dict.get("anchor_grid", null)
	_write_node_state(piece_node, NODE_STATE_PRE_PLACED)

	# GDD R2 状态图「PRE_PLACED ──挂上第一个下家──► MOUNTED」：父挂上第一个下家即 MOUNTED。
	# 只改机制态 state，不碰 #7 的位置态；换端口/托举的父若不是 PRE_PLACED 则此赋值无效果。
	var parent_id := _node_id_for_check(parent_owner)
	if parent_id != "" and chain.nodes.has(parent_id):
		var parent_node: Dictionary = chain.nodes[parent_id]
		if String(parent_node.get("state", "")) == NODE_STATE_PRE_PLACED:
			_write_node_state(parent_node, NODE_STATE_MOUNTED)

	# TR-mounting-fsm-014：`chain_version` 唯一写者 #5；先 +=1 再用新版本同调用栈求值一次。
	chain_version += 1
	_evaluate_after_commit()

	# TR-mounting-fsm-029：全部状态写入完成后同帧回调 #7 恰一次（#7 只记位置态 Mounted）。
	if pool_state != null and pool_state.has_method("record_mount_success"):
		pool_state.record_mount_success(piece_id)

	# GDD R13 入口 A：未冻结时同调用栈调 #9.check(now_frame) 恰一次（延迟/信号/Tween 都禁止）。
	if not is_frozen() and moon_reach != null and moon_reach.has_method("check"):
		moon_reach.check(now_frame)

	return result


## 成功提交后的强制求值（TR-mounting-fsm-014）：只用递增后的 `chain_version` 调一次 #3。
## `tick_windows` 复用同一入口（现版本求值）。结果本身不写回 #5 的 L/C（Joint.state/window_left
## 的迁移归 Story 006 `tick_windows`）；是否命中缓存由 #3 自己按 `(chain_version, wind_active)` 决定
## ——递增后的版本此前未求值过，所以提交后不会命中挂载前缓存；窗口 tick 用现版本，命中 #3 缓存。
func _evaluate_after_commit() -> Dictionary:
	if load_evaluator == null:
		load_evaluator = LoadEvaluator.new()
	return load_evaluator.evaluate_all(
		{"nodes": chain.nodes, "joints": chain.joints}, chain_version, wind_active
	)


## 窗口初值换算（GDD F6 / ADR-0001 §1）：秒 → `window_left` 的整数 tick 数（1 tick = 1/60 s）。
## 口径：`roundi(round1(seconds) × 6)`——先把 `window_of` 的秒数按 `round1` 取到 0.1 秒，再 ×6 后
## 四舍五入；用整数十分位 `(tenths×6 + 5) / 10` 计算避免浮点边界：3.5 s → 21、3.1 s → 19（18.6 进）、
## 1.2 s → 7（7.2 舍）。下限 1 tick：`STRAINING` 永远先有正窗口，绝不产生 0 初值。
static func window_ticks_from_seconds(seconds: float) -> int:
	var tenths := roundi(Units.round1(seconds) * 10.0)
	var ticks := int(floor((tenths * 6 + 5) / 10.0))
	return maxi(ticks, 1)


## 窗口段（GDD R10/F6；TR-mounting-fsm-015；ADR-0001/0006/0015）。
## 由 `AttemptCoordinator.logical_tick(t)` 每个逻辑 tick 调一次；`t` 是整数逻辑 tick 序号，
## 本函数不读墙钟、不读真实 delta、不自己计时；一次调用只推进一个 tick（`TICK_MAX_STEPS=4`
## 补帧上限与丢帧归 #1 的 `AttemptClock`，不在本类）。
## - `frozen`（terminal_won/break_pending/timeout_closed/input_locked）时不递减、不迁移、零写入。
## - 同一 `t` 重复调用（或更小的过期 `t`）不重复递减：`_last_window_tick` 去重（置在求值之前）。
## - 只读 #3 `evaluate_all` 的现版本结果判迁移（同版本/风命中 #3 自己的缓存，不重算 L_eff/C_eff、
##   不写缓存）；`window_left` / `Joint.state` 只在本函数（与 commit 写入口）经写 helper 修改。
## - 迁移（GDD R2 关节表 + Story 006）：
##   `PRE`/`STABLE` + `overloaded` → `STRAINING`，`window_left = window_total = window_ticks_from_seconds(window_s)`；
##   `PRE`/`STABLE` + 未超载 → `STABLE`、`window_left = window_total = 0`；
##   `STRAINING` + 未超载 → `STABLE`、`window_left = window_total = 0`；
##   `STRAINING` + 仍超载 → `window_left -= 1`；本 tick 减到 0 → 同一趟里直接转 `BROKEN`
##   （先写 window_left=0 再写 state，中间任何可观察状态都不存在 `STRAINING+0`）。
## 入口 B 判胜、`BreakEvent`、同帧多断全序归 Story 007/013：本函数只把归零关节写成 `BROKEN`，
## 不发事件、不置 break_pending。
func tick_windows(t: int) -> void:
	if is_frozen():
		return
	if t <= _last_window_tick:
		return
	_last_window_tick = t

	var evals := _evaluate_after_commit()
	for jid in chain.joints:
		var joint: Variant = chain.joints[jid]
		if not (joint is Dictionary):
			continue
		var state := String(joint.get("state", JOINT_STATE_PRE))
		if state == JOINT_STATE_BROKEN:
			continue
		var ev: Variant = evals.get(jid, null)
		if not (ev is Dictionary):
			continue
		var overloaded := bool(ev.get("overloaded", false))
		if state == JOINT_STATE_STRAINING:
			if not overloaded:
				_write_joint_state(joint, JOINT_STATE_STABLE)
				_write_window_left(joint, 0)
				_write_window_total(joint, 0)
				continue
			var left := int(joint.get("window_left", 0)) - 1
			if left <= 0:
				# 递减到 0 且仍超载：同一趟里直接转 BROKEN，绝不留下 STRAINING+0。
				_write_window_left(joint, 0)
				_write_joint_state(joint, JOINT_STATE_BROKEN)
				continue
			_write_window_left(joint, left)
			continue
		# PRE / STABLE：超载进入（或首次进入）STRAINING，给完整窗口初值；未超载转 STABLE 并清窗。
		if overloaded:
			var ticks := window_ticks_from_seconds(float(ev.get("window_s", 0.0)))
			_write_joint_state(joint, JOINT_STATE_STRAINING)
			_write_window_left(joint, ticks)
			_write_window_total(joint, ticks)
		else:
			_write_joint_state(joint, JOINT_STATE_STABLE)
			_write_window_left(joint, 0)
			_write_window_total(joint, 0)


## 新关节 id：`j%03d_<piece>`；序列号只增，调用方预置了同名关节则顺延到不冲突的号。
func _next_joint_id(piece_id: String) -> String:
	var candidate := "j%03d_%s" % [_joint_serial, piece_id]
	_joint_serial += 1
	while chain.joints.has(candidate):
		candidate = "j%03d_%s" % [_joint_serial, piece_id]
		_joint_serial += 1
	return candidate


## 销毁旧关节（换端口重挂）：从 joints 表、旧承重方 child_joints 与子节点 parent_joint 摘除。
## 旧承重方若因此没有下家且处于 MOUNTED，退回 PRE_PLACED（R2 状态图：MOUNTED 的父必有 ≥1 下家）。
## 不碰 used/decoy_used（Story 011 记账）。
func _remove_joint(joint: Dictionary) -> void:
	var jid := String(joint.get("id", ""))
	if jid == "" or not chain.joints.has(jid) or not is_same(chain.joints[jid], joint):
		for key in chain.joints:
			if is_same(chain.joints[key], joint):
				jid = String(key)
				break
	if jid != "" and chain.joints.has(jid):
		chain.joints.erase(jid)
	var old_parent_id := _node_id_for_check(_owner_for_check(joint.get("parent_owner", "")))
	if old_parent_id != "" and chain.nodes.has(old_parent_id):
		var old_parent: Dictionary = chain.nodes[old_parent_id]
		var kept: Array = []
		var children: Variant = old_parent.get("child_joints", [])
		if children is Array:
			for entry in children:
				if entry is String or entry is StringName:
					if String(entry) == jid:
						continue
				elif entry is Dictionary:
					if String((entry as Dictionary).get("id", "")) == jid or is_same(entry, joint):
						continue
				kept.append(entry)
		old_parent["child_joints"] = kept
		if kept.is_empty() and String(old_parent.get("state", "")) == NODE_STATE_MOUNTED:
			_write_node_state(old_parent, NODE_STATE_PRE_PLACED)
	var child_res: Variant = chain.resolve_node(joint.get("child_node", ""))
	if child_res is Dictionary and _same_joint((child_res as Dictionary).get("parent_joint", null), joint):
		(child_res as Dictionary)["parent_joint"] = null


## 预览链上下文（`preview_ratio` 的第 5 参）：浅拷贝 nodes/joints（绝不触碰真实 chain），
## 换端口时摘除被替换的旧关节（joints 表 + 旧承重方的 child_joints 引用，写时复制）。
func _preview_chain_without(replacing: Variant) -> Dictionary:
	var nodes: Dictionary = chain.nodes.duplicate()
	var joints: Dictionary = chain.joints.duplicate()
	if replacing is Dictionary:
		var rj: Dictionary = replacing
		var rj_id := String(rj.get("id", ""))
		if rj_id == "":
			for jid in joints:
				if is_same(joints[jid], rj):
					rj_id = String(jid)
					break
		if rj_id != "" and joints.has(rj_id) and _same_joint(joints[rj_id], rj):
			joints.erase(rj_id)
			var old_owner := _owner_for_check(rj.get("parent_owner", ""))
			var old_parent_id := _node_id_for_check(old_owner)
			if old_parent_id != "" and nodes.has(old_parent_id) and nodes[old_parent_id] is Dictionary:
				var pn: Dictionary = (nodes[old_parent_id] as Dictionary).duplicate()
				var kept: Array = []
				var children: Variant = pn.get("child_joints", [])
				if children is Array:
					for entry in children:
						if entry is String or entry is StringName:
							if String(entry) == rj_id:
								continue
						elif entry is Dictionary:
							if String((entry as Dictionary).get("id", "")) == rj_id:
								continue
						kept.append(entry)
				pn["child_joints"] = kept
				nodes[old_parent_id] = pn
	return {"nodes": nodes, "joints": joints, "wind_active": wind_active}


## 节点入参归一化：id（`"X"`/`"mn:X"`）或节点 Dictionary → 链上节点记录；找不到返回空字典。
func _resolve_for_check(node: Variant) -> Dictionary:
	var direct := chain.resolve_node(node)
	if not direct.is_empty():
		return direct
	if node is String or node is StringName:
		var key := String(node)
		if key.begins_with("mn:") and chain.nodes.has(key.substr(3)):
			return chain.nodes[key.substr(3)]
	return {}


## 父/端口 owner 归一化为 `"mn:<node_id>"` 或 `"br:<branch_id>"`。
static func _owner_for_check(owner: Variant) -> String:
	if owner == null:
		return ""
	if owner is Dictionary:
		var raw_id := ChainModel.node_id_of(owner)
		if raw_id == "":
			return ""
		return _owner_for_check(raw_id)
	var text := String(owner)
	if text == "" or text.begins_with("mn:") or text.begins_with("br:"):
		return text
	return "mn:" + text


## owner → 链上节点 id（非 monkey owner 返回空串）。
static func _node_id_for_check(owner: String) -> String:
	if owner.begins_with("mn:"):
		return owner.substr(3)
	return ""


## `is_supporter` 的 owner 版本：兼容 supporter 记 plain id 或 `"mn:<id>"` 两种写法。
func _is_supporter_owner(owner: String) -> bool:
	if owner == "":
		return false
	var plain := _node_id_for_check(owner)
	if plain != "" and is_supporter(plain):
		return true
	return is_supporter(owner)


## 父是否已挂载：branch root（`br:`）视为在链上；monkey 父须为 PRE_PLACED/MOUNTED。
func _parent_is_attached(owner: String) -> bool:
	if owner.begins_with("br:"):
		return true
	var parent_id := _node_id_for_check(owner)
	if parent_id == "" or not chain.nodes.has(parent_id):
		return false
	var state := String(chain.nodes[parent_id].get("state", ""))
	return state == NODE_STATE_PRE_PLACED or state == NODE_STATE_MOUNTED


## 端口是否已被活动关节占用（`replacing_joint` 排除；Story 004 完整版）。
func _port_is_occupied(port_id: String, replacing: Variant) -> bool:
	for joint_id in chain.joints:
		var joint: Variant = chain.joints[joint_id]
		if not (joint is Dictionary):
			continue
		if String(joint.get("state", "")) == JOINT_STATE_BROKEN:
			continue
		if _same_joint(joint, replacing):
			continue
		if String(joint.get("parent_port_id", "")) == port_id:
			return true
	return false


## 成环/双父检查（单父树，GDD R1）：piece 已有活动父关节且不是被替换者；或 parent 的祖先链含 piece。
func _would_create_cycle(parent_id: String, piece_node: Dictionary, replacing: Variant) -> bool:
	var piece_id := String(piece_node.get("id", ""))
	var old_joint: Variant = joint_of(piece_node)
	if old_joint is Dictionary and String(old_joint.get("state", "")) != JOINT_STATE_BROKEN:
		if not _same_joint(old_joint, replacing):
			return true
	var cursor := parent_id
	var guard := 0
	while cursor != "" and guard <= chain.nodes.size():
		guard += 1
		if cursor == piece_id:
			return true
		if not chain.nodes.has(cursor):
			return false
		var joint: Variant = joint_of(cursor)
		if not (joint is Dictionary):
			return false
		if String(joint.get("state", "")) == JOINT_STATE_BROKEN:
			return false
		var owner := String(joint.get("parent_owner", ""))
		if not owner.begins_with("mn:"):
			return false
		cursor = owner.substr(3)
	return false


## 父容量（`child_count >= max_children`，扣除被替换的旧关节）；未知 kind 不拦（Story 004 处理）。
func _parent_capacity_full(parent_id: String, replacing: Variant) -> bool:
	if parent_id == "" or not chain.nodes.has(parent_id):
		return false
	var kind_id := String(chain.nodes[parent_id].get("kind_id", ""))
	if not MonkeyCatalog.has_kind(kind_id):
		return false
	var max_children := MonkeyCatalog.max_children(kind_id)
	var count := child_count(parent_id)
	if replacing is Dictionary \
			and _owner_for_check(replacing.get("parent_owner", "")) == "mn:" + parent_id \
			and String(replacing.get("state", "")) != JOINT_STATE_BROKEN:
		count -= 1
	return count >= max_children


## 关节同一性：同一对象，或同 id（防调用方传节点 Dictionary 副本时 joint_of 返回副本）。
static func _same_joint(a: Variant, b: Variant) -> bool:
	if not (a is Dictionary) or not (b is Dictionary):
		return false
	if is_same(a, b):
		return true
	var a_id := String(a.get("id", ""))
	var b_id := String(b.get("id", ""))
	return a_id != "" and a_id == b_id


## 输入锁唯一写入口（GDD R11a）：只允许 #10 调用（R8 置/R8 ⑤ 清、R8b 置/leave 清、R1b 清）。
## #5 自己永不调用；锁定时 `can_pick` 返回 false。
func set_input_locked(locked_now: bool) -> void:
	input_locked = locked_now


# ---------------------------------------------------------------------------
# 内部
# ---------------------------------------------------------------------------

## 机制态字段的唯一写入口（本文件是 `state` / `window_left` 的唯一允许写入处；
## 后续 story 的 commit / detach_tip / tick_windows / break 也走这四个 helper，禁止在别处赋值）。
func _write_node_state(node: Dictionary, state: String) -> void:
	node["state"] = state


func _write_joint_state(joint: Dictionary, state: String) -> void:
	joint["state"] = state


func _write_window_left(joint: Dictionary, window_left: int) -> void:
	joint["window_left"] = window_left


## 首次进入 STRAINING 时的窗口总量（tick 数，与 window_left 同单位）；恢复 STABLE 时清 0。
## Joint 形状沿用薄切片（slice 存秒；本类 story-005 起 window_left 存 tick 数，故总量也存 tick 数）。
func _write_window_total(joint: Dictionary, window_total: int) -> void:
	joint["window_total"] = window_total


func _resolve(node: Variant) -> Dictionary:
	return chain.resolve_node(node)


## 关节的 supporter 归一化为 id 字符串；空串/null/无此字段视为无托举。
static func _supporter_id(joint: Variant) -> String:
	if not (joint is Dictionary):
		return ""
	var raw: Variant = joint.get("supporter", null)
	if raw == null:
		return ""
	if raw is Dictionary:
		return ChainModel.node_id_of(raw)
	return String(raw)
