class_name ChainModel
extends RefCounted
## 挂载状态机的运行时图记录容器（架构 §6.1 `core/chain_model.gd`；GDD `mounting-state-machine` R2/R5）。
##
## 只保存一次尝试的图记录：`nodes` / `joints` / 拓扑引用（`parent_joint`、`child_joints`），
## 以及 `chain_version`、`wind_active`。**变更策略不在这里**：本类不提供机制态写入口，
## `ChainNode.state`、`Joint.state`、`Joint.window_left` 的唯一写者是 `MountingController`。
## 只读查询（`child_count`、`joint_of`）不修改任何字段。
##
## 字段形状沿用 `application/attempt_runtime.gd` 的薄切片字典：
##   node  = {id, kind_id, sick, decoy, state, parent_joint, child_joints}
##   joint = {id, state, window_left, window_total, parent_owner, child_node,
##            parent_port_id, parent_anchor, child_anchor, supporter}
## 拓扑引用可存关节字典或关节 id 字符串；两种形状都只读解析（Story 005 约定字典引用）。

## 节点机制态（GDD R2）：`ChainNode.state ∈ {UNPLACED, PRE_PLACED, MOUNTED, BROKEN}`。
## 与 `MonkeyConstants.POSITION_STATES`（#7 的位置态）是两套字段，互不混用。
const NODE_STATE_UNPLACED := "UNPLACED"
const NODE_STATE_PRE_PLACED := "PRE_PLACED"
const NODE_STATE_MOUNTED := "MOUNTED"
const NODE_STATE_BROKEN := "BROKEN"
const NODE_STATES := [
	NODE_STATE_UNPLACED,
	NODE_STATE_PRE_PLACED,
	NODE_STATE_MOUNTED,
	NODE_STATE_BROKEN,
]

## 关节机制态（GDD R2）：`Joint.state ∈ {PRE, STABLE, STRAINING, BROKEN}`。
const JOINT_STATE_PRE := "PRE"
const JOINT_STATE_STABLE := "STABLE"
const JOINT_STATE_STRAINING := "STRAINING"
const JOINT_STATE_BROKEN := "BROKEN"
const JOINT_STATES := [
	JOINT_STATE_PRE,
	JOINT_STATE_STABLE,
	JOINT_STATE_STRAINING,
	JOINT_STATE_BROKEN,
]

## node_id -> node Dictionary（插入顺序即建图顺序）。
var nodes: Dictionary = {}
## joint_id -> joint Dictionary（含 BROKEN 只读记录，直到 R14/reset_attempt 删除）。
var joints: Dictionary = {}
## 图版本；每次成功结构变更后由 MountingController 先 +1，再交给 #3 求值。
var chain_version: int = 0
## 当前尝试的风关状态；随关卡种子进入，由 MountingController 持有唯一写权。
var wind_active: bool = false


## 把 node id / node Dictionary 解析为节点记录；找不到返回空字典（不创建）。
func resolve_node(node: Variant) -> Dictionary:
	if node is Dictionary:
		return node
	if node is String or node is StringName:
		var key := String(node)
		if nodes.has(key):
			return nodes[key]
	return {}


## 节点身份：Dictionary 读 `id`，字符串原样返回；null 返回空串。
static func node_id_of(node: Variant) -> String:
	if node is Dictionary:
		var raw: Variant = node.get("id", "")
		return "" if raw == null else String(raw)
	if node == null:
		return ""
	return String(node)


## 解析关节引用（Dictionary 或 joint id 字符串）；找不到或 null 返回 null。
## 返回 null（而不是空字典）以便调用方按 GDD 写 `joint_of(node) != null`。
func resolve_joint(entry: Variant) -> Variant:
	if entry is Dictionary:
		return entry
	if entry is String or entry is StringName:
		var key := String(entry)
		if joints.has(key):
			return joints[key]
	return null


## 活动子关节数：数 `node.child_joints`，跳过状态为 BROKEN 的关节记录。
## `BROKEN` 关节已从承载/求值树摘除（GDD R5/R13），不计入 `child_count`。
## 未登记的字符串 id 按活动关节计数（容错薄切片形状）。
func child_count(node: Variant) -> int:
	var n := resolve_node(node)
	if n.is_empty():
		return 0
	var children: Variant = n.get("child_joints", [])
	if not (children is Array):
		return 0
	var count := 0
	for entry in children:
		if entry is Dictionary:
			if String(entry.get("state", JOINT_STATE_PRE)) != JOINT_STATE_BROKEN:
				count += 1
		elif entry is String or entry is StringName:
			var key := String(entry)
			if joints.has(key):
				if String(joints[key].get("state", JOINT_STATE_PRE)) != JOINT_STATE_BROKEN:
					count += 1
			else:
				count += 1
	return count


## 节点的父关节（`node.parent_joint`）；没有父关节返回 null。
## 即使父关节是 BROKEN 也原样返回（调用方如 detach_tip 自己检查 `state != BROKEN`）。
func joint_of(node: Variant) -> Variant:
	var n := resolve_node(node)
	if n.is_empty():
		return null
	return resolve_joint(n.get("parent_joint", null))
