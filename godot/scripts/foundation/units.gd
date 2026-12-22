## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name Units
extends RefCounted
## Deterministic rounding and integer threshold helpers shared by the slice.
## Source of truth: design/gdd/monkey-data-model.md F3/F4 and load-solver.md.

const ROUND_EPS := 1e-6
## 临界窗口公式常量（GDD `monkey-data-model` F5，TR-monkey-data-013）：
## 上界 3.5 s、下界 1.2 s、斜率 2.0。字面量唯一定义在这里，`MonkeyConstants`
## 以同名常量转发，core 读取不造成 foundation → core 的倒置依赖。
const WINDOW_BASE := 3.5
const WINDOW_MIN := 1.2
const WINDOW_SLOPE := 2.0
## 负载档位边界（GDD `monkey-data-model` 负载状态表，TR-monkey-data-017）：
## 正常 R ≤ 0.7、吃力 0.7 < R ≤ 1.0、咬牙 1.0 < R ≤ 1.2、冷汗 R > 1.2。
## 整数十分位阈值是 `band_of_ratio` 的唯一比较来源；float 常量由它派生（0.7 / 1.0 / 1.2），
## `MonkeyConstants` 同名转发供 core 读取，不造成 foundation → core 的倒置依赖。
const BAND_NORMAL_MAX_TENTHS := 7
const BAND_STRAINED_MAX_TENTHS := 10
const BAND_GRIT_MAX_TENTHS := 12
const BAND_NORMAL_MAX := BAND_NORMAL_MAX_TENTHS / 10.0
const BAND_STRAINED_MAX := BAND_STRAINED_MAX_TENTHS / 10.0
const BAND_GRIT_MAX := BAND_GRIT_MAX_TENTHS / 10.0


static func round1(value: float) -> float:
	# Half-up to one decimal. GDD formula: floori(x*10 + 0.5 + 1e-6)/10.
	return float(floori(value * 10.0 + 0.5 + ROUND_EPS)) / 10.0


static func tenths(value: float) -> int:
	return floori(value * 10.0 + 0.5 + ROUND_EPS)


static func window_of(l_tenths: int, c_tenths: int) -> float:
	# T = round1(clamp(3.5 - 2.0*(L_eff/C_eff - 1), 1.2, 3.5)).
	# 仅公式本身；「仅超载时求值」的调用约束在 MonkeyConstants.window_of。
	var ratio := float(l_tenths) / float(c_tenths)
	var raw := WINDOW_BASE - WINDOW_SLOPE * (ratio - 1.0)
	return round1(clampf(raw, WINDOW_MIN, WINDOW_BASE))


static func band_of_ratio(l_tenths: int, c_tenths: int) -> String:
	# Integer comparisons only: <=0.7 normal, <=1.0 strained, <=1.2 grit, else cold.
	if 10 * l_tenths <= BAND_NORMAL_MAX_TENTHS * c_tenths:
		return "正常"
	if 10 * l_tenths <= BAND_STRAINED_MAX_TENTHS * c_tenths:
		return "吃力"
	if 10 * l_tenths <= BAND_GRIT_MAX_TENTHS * c_tenths:
		return "咬牙"
	return "冷汗"
