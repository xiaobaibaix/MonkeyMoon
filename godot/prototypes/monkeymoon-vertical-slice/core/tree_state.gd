# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 带“树的两口机位 + 双尾分叉”的承重树，能否在 3 分钟内验证分叉规则？
# Date: 2026-12-11
class_name TreeState
extends RefCounted

# 来源：design/gdd/02-游戏机制总览.md §5.2/§5.4/§8（双尾分叉）、06-承重与断链.md（子树承重）
# 树模型：每只猴有一个父节点；双尾分叉时同一父节点长出左右两条尾巴（两个子槽位）。
# 负载：L(n) = Σ子节点[ w(child) + β·|Δx| + L(child) ]；树根（枝/双尾）不参与比值。

signal placed(node_index: int, kind_id: String)
signal break_happened(break_index: int, restored: Array)
signal slots_changed()
signal won()
signal lost()

const WINDOW_SECONDS := 0.4
const LIGHT_LOAD := 0.4
const LOCK_AFTER_BREAK_RESTORE := 0.6
const BETA := 0.25
const PIXELS_PER_CELL := 76.0
const RATIO_WARN := 1.2
const RATIO_COMMIT_MAX := 1.5

var target_length := 5
var optimal := 5
var nodes: Array = []     # {kind, sick, parent:-1, x, y, side}
var roots: Array = []     # 枝的初始两口机位 [{x, y}]
var water_y := 1300.0
var committed := 0
var window_left := 0.0
var window_state := "idle"
var restore_timer := 0.0
var finished := false
var _input_locked := false
var _last_placed := -1
var pending_cascade := false


func setup(level: Dictionary) -> void:
	target_length = int(level.get("target_length", 5))
	optimal = int(level.get("expected", {}).get("used", target_length))
	water_y = float(level.get("water_y", 1300.0))
	roots = []
	for r in level.get("roots", []):
		if r is Array:
			roots.append({"x": float(r[0]), "y": float(r[1])})
		elif r is Vector2:
			roots.append({"x": r.x, "y": r.y})
		else:
			roots.append({"x": float(r["x"]), "y": float(r["y"])})
	nodes.clear()
	committed = 0
	window_left = 0.0
	window_state = "idle"
	restore_timer = 0.0
	finished = false
	_input_locked = false
	_last_placed = -1
	slots_changed.emit()


func alive(idx: int) -> bool:
	return idx >= 0 and idx < nodes.size() and not nodes[idx].get("dead", false)


func children_of(idx: int) -> Array:
	var out: Array = []
	for i in range(nodes.size()):
		if alive(i) and int(nodes[i]["parent"]) == idx:
			out.append(i)
	return out


func free_slots() -> Array:
	# 候选槽位：树根两机位 + 每个“没有子节点”的活节点下方 1 个（双尾 2 个）
	var out: Array = []
	var any_alive := false
	for i in range(nodes.size()):
		if alive(i):
			any_alive = true
			break
	if not any_alive:
		for r in roots:
			out.append({"x": float(r["x"]), "y": float(r["y"]), "parent": -1, "side": 0})
		return out
	for i in range(nodes.size()):
		if not alive(i):
			continue
		var n: Dictionary = nodes[i]
		var x := float(n["x"])
		var y := float(n["y"])
		var kids := children_of(i)
		if n["kind"] == "twintail":
			var left_used := false
			var right_used := false
			for c in kids:
				if int(nodes[c]["side"]) < 0:
					left_used = true
				else:
					right_used = true
			if not left_used:
				out.append({"x": x - 56.0, "y": y + 58.0, "parent": i, "side": -1})
			if not right_used:
				out.append({"x": x + 56.0, "y": y + 58.0, "parent": i, "side": 1})
		elif kids.is_empty():
			out.append({"x": x, "y": y + 58.0, "parent": i, "side": 0})
	# 还没挂过猴的树根仍然是可选槽位（多根枝时每根都能起链）
	for r in roots:
		var occupied := false
		for i in range(nodes.size()):
			if not alive(i) or int(nodes[i]["parent"]) != -1:
				continue
			if absf(float(nodes[i]["x"]) - float(r["x"])) < 0.5 and absf(float(nodes[i]["y"]) - float(r["y"])) < 0.5:
				occupied = true
				break
		if not occupied:
			out.append({"x": float(r["x"]), "y": float(r["y"]), "parent": -1, "side": 0})
	return out


func nearest_slot(pos: Vector2) -> int:
	var slots := free_slots()
	var best := -1
	var best_d := 90.0
	for i in range(slots.size()):
		var d := pos.distance_to(Vector2(float(slots[i]["x"]), float(slots[i]["y"])))
		if d < best_d:
			best_d = d
			best = i
	return best


func can_place() -> bool:
	if finished or _input_locked:
		return false
	return window_state != "counting"


func try_place(kind_id: String, sick: bool, slot_index: int, decoy := false) -> String:
	if not can_place():
		return "busy"
	var slots := free_slots()
	if slot_index < 0 or slot_index >= slots.size():
		return "rejected"
	var s: Dictionary = slots[slot_index]
	var node := {
		"kind": kind_id, "sick": sick, "decoy": decoy,
		"parent": int(s["parent"]),
		"x": float(s["x"]), "y": float(s["y"]),
		"side": int(s["side"]), "dead": false,
	}
	nodes.append(node)
	committed += 1
	_last_placed = nodes.size() - 1
	window_left = WINDOW_SECONDS
	window_state = "counting"
	slots_changed.emit()
	placed.emit(_last_placed, kind_id)
	return "ok"


## 拖动悬停预览：临时挂上再求值，返回 [{index, ratio}]
func preview_ratios(kind_id: String, sick: bool, slot_index: int, decoy := false) -> Array:
	var slots := free_slots()
	if slot_index < 0 or slot_index >= slots.size():
		return []
	var slot: Dictionary = slots[slot_index]
	nodes.append({
		"kind": kind_id, "sick": sick, "decoy": decoy,
		"parent": int(slot["parent"]), "x": float(slot["x"]),
		"y": float(slot["y"]), "side": int(slot["side"]), "dead": false,
	})
	var out := ratios()
	nodes.pop_back()
	return out


func _node_capacity(n: Dictionary) -> float:
	if bool(n.get("decoy", false)):
		# 诱饵是假猴：给一个极小承重，保证“放上去必断”，而不是被 0 承重跳过判定
		return 0.01
	return MonkeyKindData.capacity_of(n["kind"], bool(n.get("sick", false)))

func _node_weight(n: Dictionary) -> float:
	if bool(n.get("decoy", false)):
		return MonkeyKindData.weight_of("fat", bool(n.get("sick", false)))
	return MonkeyKindData.weight_of(n["kind"], bool(n.get("sick", false)))

func stars() -> int:
	var used := count_placed()
	if used <= optimal:
		return 3
	if used <= optimal + 1:
		return 2
	return 1

func _subtree_has_break() -> bool:
	for r in ratios():
		if float(r["ratio"]) > RATIO_COMMIT_MAX:
			return true
	return false


func children_weight(idx: int) -> float:
	return 0.0


func load_of(idx: int) -> float:
	var total := 0.0
	for c in children_of(idx):
		var cn: Dictionary = nodes[c]
		var w := _node_weight(cn)
		var dx := absf(float(cn["x"]) - float(nodes[idx]["x"]))
		total += w + BETA * (dx / PIXELS_PER_CELL) + load_of(c)
	return total


func _all_loads() -> Dictionary:
	var out := {}
	for i in range(nodes.size()):
		if alive(i):
			out[i] = load_of(i)
	return out


func ratios() -> Array:
	var loads := _all_loads()
	var out: Array = []
	for i in range(nodes.size()):
		if not alive(i):
			continue
		var n: Dictionary = nodes[i]
		var c := _node_capacity(n)
		var r: float = float(loads.get(i, 0.0)) / c if c > 0.0 else 999.0
		out.append({"index": i, "ratio": r})
	return out


func _depth(idx: int) -> int:
	var d := 0
	var cur := idx
	while int(nodes[cur]["parent"]) >= 0:
		cur = int(nodes[cur]["parent"])
		d += 1
	return d


func _subtree(idx: int) -> Array:
	var out := [idx]
	for c in children_of(idx):
		out.append_array(_subtree(c))
	return out


func first_break_index() -> int:
	# 从根往下扫：第一个超限的关节就是断点。它下方整棵子树一起坠落，
	# 更深处的超限关节因此被一并带走，不再单独判一次断。
	for i in range(nodes.size()):
		if not alive(i):
			continue
		var c := _node_capacity(nodes[i])
		if c <= 0.0:
			continue
		var l := load_of(i)
		if l / c > RATIO_WARN:
			return i
	return -1


func tick(delta: float) -> void:
	if finished:
		return
	if restore_timer > 0.0:
		restore_timer -= delta
		if restore_timer <= 0.0:
			_input_locked = false
			if pending_cascade and count_placed() > 0:
				pending_cascade = false
				window_state = "counting"
				window_left = WINDOW_SECONDS
		return
	if window_state == "counting":
		window_left -= delta
		if window_left <= 0.0:
			window_left = 0.0
			_resolve_window()


func force_break(node_index: int) -> void:
	# 诱饵专用：放上去立即断，不等窗口
	if node_index >= 0 and node_index < nodes.size() and alive(node_index):
		_break_at(node_index)

func _resolve_window() -> void:
	var idx := first_break_index()
	if idx >= 0:
		_break_at(idx)
		return
	window_state = "locked"
	if _last_placed >= 0 and alive(_last_placed):
		var n: Dictionary = nodes[_last_placed]
		var w := _node_weight(n)
		var l := load_of(_last_placed)
		if l < LIGHT_LOAD * w and count_placed() > 1:
			window_state = "idle"
	window_left = 0.0
	_check_win()


func _break_at(idx: int) -> void:
	var victims := _subtree(idx)
	var restored: Array = []
	for i in victims:
		if alive(i):
			restored.append(nodes[i]["kind"])
			nodes[i]["dead"] = true
	committed = count_placed()
	window_state = "idle"
	window_left = 0.0
	restore_timer = LOCK_AFTER_BREAK_RESTORE
	_input_locked = true
	slots_changed.emit()
	break_happened.emit(idx, restored)
	pending_cascade = count_placed() > 0 and first_break_index() >= 0
	if count_placed() == 0:
		lost.emit()


func count_placed() -> int:
	var n := 0
	for i in range(nodes.size()):
		if alive(i):
			n += 1
	return n


func _check_win() -> void:
	if finished:
		return
	if count_placed() >= target_length:
		finished = true
		won.emit()


func is_finished() -> bool:
	return finished
