# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
class_name ChainState
extends RefCounted

# 状态机与窗口计时来源：design/gdd/05-吸附与提交.md / 06-承重与断链.md / 10-失败与归位.md
# 切片只实现“单链”版本：多链/分叉留给正式版（#6 边界：分叉是 v2 特性）

signal placed(index: int, kind_id: String)
signal break_happened(break_index: int, restored: Array)
signal won()
signal lost()

const WINDOW_SECONDS := 0.4
const LIGHT_LOAD := 0.4
const LOCK_AFTER_BREAK_RESTORE := 0.6

var target_length := 6
var chain: Array = []          # [{"kind": String, "x": float, "sick": bool}]
var slots: Array = []          # 关卡肩线槽位（px x 坐标）
var committed := 0             # 已提交猴数（#5 的 used 口径）
var window_left := 0.0
var window_state := "idle"     # idle / counting / locked
var restore_timer := 0.0
var pending_cascade := false
var _input_locked := false
var finished := false


func setup(slot_xs: Array, target: int = 6) -> void:
	target_length = target
	slots = slot_xs.duplicate()
	chain.clear()
	committed = 0
	window_left = 0.0
	window_state = "idle"
	restore_timer = 0.0
	_input_locked = false
	finished = false


func chain_length() -> int:
	return chain.size()


func can_place() -> bool:
	if finished or _input_locked:
		return false
	return window_state != "counting"


## 尝试把一只猴接到槽位 slot_index 或链尖 tip_slot 上。
## 返回 "ok" / "rejected" / "busy"
func try_place(kind_id: String, sick: bool, slot_index: int, tip_x: float) -> String:
	if not can_place():
		return "busy"
	var x := tip_x
	if chain.is_empty():
		if slot_index < 0 or slot_index >= slots.size():
			return "rejected"
		x = float(slots[slot_index])
	# 原型新规则：不再在提交期拒绝；超重交给 0.4s 窗口结算后“手滑”断链
	chain.append({"kind": kind_id, "x": x, "sick": sick})
	committed += 1
	window_left = WINDOW_SECONDS
	window_state = "counting"
	emit_signal("placed", chain.size() - 1, kind_id)
	return "ok"


## 拖动悬停时的“如果挂上去”预览（#4 预挂预告的简化版）
func preview_ratios(kind_id: String, sick: bool, tip_x: float) -> Array:
	var probe := chain.duplicate()
	probe.append({"kind": kind_id, "x": tip_x, "sick": sick})
	return LoadSolver.ratios(probe)


func tick(delta: float) -> void:
	if finished:
		return
	if restore_timer > 0.0:
		restore_timer -= delta
		if restore_timer <= 0.0:
			_input_locked = false
			if pending_cascade and not chain.is_empty():
				pending_cascade = false
				window_state = "counting"
				window_left = WINDOW_SECONDS
		return
	if window_state == "counting":
		window_left -= delta
		if window_left <= 0.0:
			window_left = 0.0
			_resolve_window()


func _resolve_window() -> void:
	var idx := LoadSolver.first_break_index(chain)
	if idx >= 0:
		_break_at(idx)
		return
	window_state = "locked"
	# 轻负载速通：链尖那只的 L_eff < 0.4 × 自身 w 视为“轻负载”，直接锁定并可立刻下一只
	var tip: Dictionary = chain[chain.size() - 1]
	var loads := LoadSolver.effective_loads(chain)
	var tip_load: float = loads[loads.size() - 1]
	var tip_w := MonkeyKindData.weight_of(tip["kind"], tip.get("sick", false))
	if tip_load < LIGHT_LOAD * tip_w and chain.size() > 1:
		window_state = "idle"
	window_left = 0.0
	_check_win()


func _break_at(idx: int) -> void:
	# 该节点及其上方的猴断链下坠，并触发归位（#10 R1）。
	var restored: Array = chain.slice(idx)
	chain = chain.slice(0, idx)
	committed = chain.size()
	window_state = "idle"
	window_left = 0.0
	restore_timer = LOCK_AFTER_BREAK_RESTORE
	_input_locked = true
	emit_signal("break_happened", idx, restored)
	pending_cascade = not chain.is_empty() and LoadSolver.first_break_index(chain) >= 0
	if chain.is_empty():
		emit_signal("lost")


func _check_win() -> void:
	if finished:
		return
	if chain.size() >= target_length:
		finished = true
		emit_signal("won")


func is_finished() -> bool:
	return finished


func tip_x() -> float:
	if chain.is_empty():
		return 0.0
	return float(chain[chain.size() - 1]["x"])
