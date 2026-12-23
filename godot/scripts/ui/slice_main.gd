extends Control
## Thin first-playable UI coordinator. Scene-authored HUD, touch drag input and
## result panel are wired to one AttemptRuntime at a time.
##
## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

const LEVEL_PATHS := [
	"res://data/levels/slice/01-first-grip.json",
	"res://data/levels/slice/02-whole-team.json",
	"res://data/levels/slice/03-featherweight.json",
]
const RESULT_DELAY := 0.55

const COLOR_CREAM := Color(0.965, 0.93, 0.85, 1.0)
const COLOR_GOLD := Color(1.0, 0.84, 0.48, 1.0)
const COLOR_TEAL := Color(0.52, 0.84, 0.86, 1.0)
const COLOR_MUTED := Color(0.63, 0.74, 0.81, 1.0)
const COLOR_WARN := Color(1.0, 0.67, 0.32, 1.0)
const COLOR_BAD := Color(1.0, 0.47, 0.42, 1.0)

## Optional test hook; empty uses SaveStore's normal user:// save path.
@export var save_path_override: String = ""

@onready var board: SliceBoardView = $BoardView
@onready var title_label: Label = %TitleLabel
@onready var level_label: Label = %LevelLabel
@onready var hint_label: Label = %HintLabel
@onready var stars_preview_label: Label = %StarsPreviewLabel
@onready var best_label: Label = %BestLabel
@onready var status_header_label: Label = %StatusHeaderLabel
@onready var status_label: Label = %StatusLabel
@onready var reset_button: Button = %ResetButton
@onready var result_modal: Control = %ResultModal
@onready var result_title_label: Label = %ResultTitleLabel
@onready var result_subtitle_label: Label = %ResultSubtitleLabel
@onready var result_stars_label: Label = %ResultStarsLabel
@onready var reached_value_label: Label = %ReachedValueLabel
@onready var used_value_label: Label = %UsedValueLabel
@onready var saved_value_label: Label = %SavedValueLabel
@onready var result_best_label: Label = %ResultBestLabel
@onready var next_button: Button = %NextButton
@onready var retry_button: Button = %RetryButton
@onready var result_foot_label: Label = %ResultFootLabel

var _levels: Array = []
var _save: SaveStore = null
var _runtime: AttemptRuntime = null
var _level_index: int = 0
var _now: float = 0.0
var _seen_win_serial: int = 0
var _seen_restore_done: int = 0
var _win_reveal_at: float = -1.0
var _transient_text: String = ""
var _transient_until: float = 0.0
var _last_status_text: String = ""


func _ready() -> void:
	board.drop_resolved.connect(_on_drop_resolved)
	reset_button.pressed.connect(_on_reset_pressed)
	next_button.pressed.connect(_on_next_pressed)
	retry_button.pressed.connect(_on_retry_pressed)
	result_modal.visible = false
	for path in LEVEL_PATHS:
		var parsed: Dictionary = LevelJson.load_file(path)
		if bool(parsed.get("ok", false)):
			_levels.append(parsed.level)
		else:
			push_error("slice level failed to load: %s (%s)" % [path, String(parsed.get("error", ""))])
	if _levels.is_empty():
		title_label.text = "关卡没有载入"
		level_label.text = "试玩数据缺失"
		hint_label.text = "请检查 godot/data/levels/slice 下的三个关卡文件。"
		status_label.text = "无法开始"
		reset_button.disabled = true
		return
	_save = SaveStore.new(save_path_override)
	_load_level(0)


func _load_level(index: int) -> void:
	_level_index = clampi(index, 0, _levels.size() - 1)
	_runtime = AttemptRuntime.new(_levels[_level_index], _save)
	_runtime.advance(0.0)
	board.cancel_pointer()
	board.set_runtime(_runtime)
	_seen_win_serial = _runtime.win_serial
	_seen_restore_done = _runtime.restore_done_serial
	_win_reveal_at = -1.0
	_transient_text = ""
	_transient_until = 0.0
	result_modal.visible = false
	result_modal.modulate.a = 1.0
	title_label.text = String(_runtime.level.title)
	level_label.text = "第一段试玩 · 第 %d 关 / 共 %d 关" % [_level_index + 1, _levels.size()]
	_update_hud()


func _process(delta: float) -> void:
	_now += delta
	if _runtime == null:
		return
	_runtime.advance(delta)
	if _runtime.restore_done_serial != _seen_restore_done:
		_seen_restore_done = _runtime.restore_done_serial
		if _seen_restore_done > 0:
			_set_transient("猴子们回到窝里了。换一条更轻的路，再试一次。", 2.8)
	if _runtime.win_serial != _seen_win_serial:
		_seen_win_serial = _runtime.win_serial
		if _seen_win_serial > 0:
			_win_reveal_at = _now + RESULT_DELAY
			_transient_text = ""
			_transient_until = 0.0
	if _win_reveal_at >= 0.0 and _now >= _win_reveal_at and not result_modal.visible:
		_show_result()
	_update_hud()


func _update_hud() -> void:
	if _runtime == null:
		return
	var showcase_stars := StarRules.stars_for(_runtime.used, int(_runtime.level.optimal), _runtime.decoy_used)
	if _runtime.terminal_won and not _runtime.win_settlement.is_empty():
		showcase_stars = int(_runtime.win_settlement.record.stars)
	stars_preview_label.text = _star_text(showcase_stars)
	var best: Dictionary = _save.best_for(String(_runtime.level.id)) if _save != null else {}
	if best.is_empty():
		best_label.text = "最佳　尚未登顶"
	else:
		best_label.text = "最佳　" + _star_text(int(best.get("stars", 0)))
	var state_view: Dictionary = _state_and_hint()
	status_label.text = String(state_view.status)
	var hint_color: Color = state_view.hint_color
	if _now < _transient_until and _transient_text != "":
		hint_label.text = _transient_text
		hint_color = COLOR_GOLD
	else:
		hint_label.text = String(state_view.hint)
	hint_label.add_theme_color_override("font_color", hint_color)
	status_label.add_theme_color_override("font_color", state_view.status_color)
	if status_label.text != _last_status_text:
		_last_status_text = status_label.text
	reset_button.disabled = not _can_reset_from_hud()
	reset_button.visible = not result_modal.visible


func _state_and_hint() -> Dictionary:
	if _runtime.terminal_won:
		return {
			"status": "够到了！",
			"status_color": COLOR_GOLD,
			"hint": "月亮落在你手里了。",
			"hint_color": COLOR_GOLD,
		}
	if _runtime.break_pending and _runtime.fall_active:
		return {
			"status": "断开了！",
			"status_color": COLOR_BAD,
			"hint": "承重超过了上限，连接断开了！",
			"hint_color": COLOR_BAD,
		}
	if _runtime.restore_state != "IDLE":
		return {
			"status": "归位中",
			"status_color": COLOR_TEAL,
			"hint": "猴子们正甩干水，马上回到窝里。",
			"hint_color": COLOR_TEAL,
		}
	if _runtime.dragging_id != "":
		return _drag_hint()
	if _has_straining_joint():
		return {
			"status": "咬牙坚持",
			"status_color": COLOR_GOLD,
			"hint": "有连接正在咬牙坚持。再挂错一步，它就会断。",
			"hint_color": COLOR_GOLD,
		}
	if _runtime.used == 0:
		return {
			"status": "等第一握",
			"status_color": COLOR_CREAM,
			"hint": "先从窝里拿出最上面的一只。",
			"hint_color": COLOR_CREAM,
		}
	return {
		"status": "稳稳挂住",
		"status_color": COLOR_CREAM,
		"hint": "挂稳了。链尖还能再拿起来换位置；拖回猴山就是取下。",
		"hint_color": COLOR_CREAM,
	}


func _drag_hint() -> Dictionary:
	var hover: Dictionary = _runtime.hover
	if hover.is_empty():
		if _runtime.drag_origin == "MOUNTED":
			return {
				"status": "换个位置",
				"status_color": COLOR_CREAM,
				"hint": "拖到圆环是换位置；拖回猴山是取下；松在别处会回原位。",
				"hint_color": COLOR_CREAM,
			}
		return {
			"status": "正在比划",
			"status_color": COLOR_CREAM,
			"hint": "往树枝上的圆环靠一靠，松手就挂上。",
			"hint_color": COLOR_CREAM,
		}
	if not bool(hover.allowed):
		return {
			"status": "这里不行",
			"status_color": COLOR_BAD,
			"hint": _invalid_hint(String(hover.get("reason", ""))),
			"hint_color": COLOR_BAD,
		}
	if String(hover.get("reason", "")) == "OVERLOAD_WARN":
		return {
			"status": "有点吃力",
			"status_color": COLOR_WARN,
			"hint": "松手会挂上，但有一处连接正在咬牙。",
			"hint_color": COLOR_WARN,
		}
	return {
		"status": "对准了",
		"status_color": COLOR_TEAL,
		"hint": "松手，把它挂在这里。",
		"hint_color": COLOR_TEAL,
	}


func _invalid_hint(reason: String) -> String:
	match reason:
		"NO_PORT":
			return "这里没有可挂的圆环。往亮起的圆环靠。"
		"PORT_TAKEN":
			return "这个圆环已经挂着一只了。"
		"CYCLE":
			return "这样会绕回自己，换一个圆环。"
		"PROTECTED":
			return "被托住的猴子现在不能拆。"
		"NOT_MOUNTED":
			return "先把它挂到树枝上。"
		"TERMINAL":
			return "这一握已经成功，看看结果吧。"
		_:
			return "这里挂不上，换一个圆环试试。"


func _has_straining_joint() -> bool:
	for joint in _runtime.joints.values():
		if String(joint.state) == "STRAINING":
			return true
	return false


func _star_text(count: int) -> String:
	var filled := clampi(count, 0, 3)
	return "★".repeat(filled) + "☆".repeat(3 - filled)


func _set_transient(message: String, seconds: float) -> void:
	_transient_text = message
	_transient_until = _now + seconds


func _on_drop_resolved(result: Dictionary) -> void:
	if bool(result.get("ok", false)):
		if String(result.get("reason", "")) == "DETACHED":
			_set_transient("取下放回猴山了，这只不算数。", 2.2)
		return
	_set_transient(_invalid_hint(String(result.get("reason", ""))), 2.2)


func _can_reset_from_hud() -> bool:
	if _runtime == null or result_modal.visible:
		return false
	return not _runtime.terminal_won and not _runtime.break_pending and _runtime.restore_state == "IDLE" and not _runtime.timeout_closed


func _on_reset_pressed() -> void:
	if not _can_reset_from_hud():
		return
	_reset_attempt()


func _reset_attempt() -> void:
	if _runtime == null:
		return
	board.cancel_pointer()
	_runtime.restart_attempt()
	result_modal.visible = false
	result_modal.modulate.a = 1.0
	_win_reveal_at = -1.0
	_seen_win_serial = _runtime.win_serial
	_seen_restore_done = _runtime.restore_done_serial
	_transient_text = ""
	_transient_until = 0.0
	_update_hud()


func _show_result() -> void:
	if _runtime == null or _runtime.win_settlement.is_empty():
		return
	var settlement: Dictionary = _runtime.win_settlement
	var record: Dictionary = settlement.record
	var stars := int(record.stars)
	var used := int(record.used)
	var remaining := int(settlement.remaining)
	result_title_label.text = "够到了！"
	result_subtitle_label.text = _result_subtitle(stars)
	result_stars_label.text = _star_text(stars)
	reached_value_label.text = "够到了"
	used_value_label.text = str(used)
	saved_value_label.text = str(remaining)
	if _save != null:
		var best: Dictionary = _save.best_for(String(_runtime.level.id))
		result_best_label.text = "本关最佳　" + _star_text(int(best.get("stars", stars)))
		if _save.last_error != "":
			result_foot_label.text = "成绩已记在本次进度；存档写入失败，请检查存储权限。"
		else:
			result_foot_label.text = "成绩会自动保存 · 换一种摆法，也许更省。"
	next_button.text = "下一关" if _level_index + 1 < _levels.size() else "从头再玩"
	retry_button.text = "重玩本关"
	result_modal.visible = true
	result_modal.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(result_modal, "modulate:a", 1.0, 0.16)


func _result_subtitle(stars: int) -> String:
	match stars:
		3:
			return "轻松够到，猴子们也稳稳当当。"
		2:
			return "够到了。再省一只，就更快。"
		_:
			return "够到了！换一种更轻的摆法，再试试省下几只。"


func _on_next_pressed() -> void:
	if _levels.is_empty():
		return
	_load_level((_level_index + 1) % _levels.size())


func _on_retry_pressed() -> void:
	_reset_attempt()
