# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
class_name LoadSolver
extends RefCounted

# 公式来源：design/gdd/02-游戏机制总览.md §5.2 / §5.6
# L_eff(i) = Σ(挂在 i 下方的猴自重) + β × |Δx(i)|
const BETA := 0.25            # 每格水平偏移的额外负荷（以“格”为单位）
const PIXELS_PER_CELL := 76.0 # 1 格 = 76 px（设计稿 720×1280 口径，切片按 1080×1920 等比缩放）

# 负载比档位来源：design/gdd/06-承重与断链.md D5
const RATIO_SAFE := 1.0   # ≤ 安全
const RATIO_WARN := 1.2   # ≤ 断言通过，超过即“警告”
const RATIO_BREAK := 1.5  # 达到即断链
const RATIO_COMMIT_MAX := 1.5  # 原型放宽：允许挂到“危险区”，窗口结算才断（正式版按 #5 R3 为 1.2）

const LIGHT_LOAD := 0.4   # 窗口内轻负载速通线（#6 D5 / #5 R2）


static func offset_cells(dx_pixels: float) -> float:
	return absf(dx_pixels) / PIXELS_PER_CELL


## chain: 从肩线（根，索引 0）到链尖的有序数组，
## 每项 {"kind": String, "x": float, "sick": bool=可选}
## 返回每个节点的 L_eff；索引 0 是第一只（挂肩线那口）。
static func effective_loads(chain: Array) -> Array[float]:
	var result: Array[float] = []
	var n := chain.size()
	for i in range(n):
		var below_weight := 0.0
		for j in range(i + 1, n):
			below_weight += MonkeyKindData.weight_of(chain[j]["kind"], chain[j].get("sick", false))
		var offset := 0.0
		if i > 0:
			offset = BETA * offset_cells(float(chain[i]["x"]) - float(chain[i - 1]["x"]))
		result.append(below_weight + offset)
	return result


## 返回 (ratio, band) 有序数组；band: "safe" / "warn" / "break"
static func ratios(chain: Array) -> Array:
	var loads := effective_loads(chain)
	var out: Array = []
	for i in range(chain.size()):
		var c := MonkeyKindData.capacity_of(chain[i]["kind"], chain[i].get("sick", false))
		var r: float = loads[i] / c if c > 0.0 else 999.0
		out.append({"ratio": r, "band": band_of(r)})
	return out


static func band_of(ratio: float) -> String:
	if ratio >= RATIO_BREAK:
		return "break"
	if ratio > RATIO_SAFE:
		return "warn"
	return "safe"


static func band_color(band: String) -> Color:
	match band:
		"break":
			return Color(0.86, 0.28, 0.24)
		"warn":
			return Color(0.92, 0.72, 0.20)
		_:
			return Color(0.34, 0.68, 0.36)


## 提交瞬间是否允许落位：与落位后比值 > RATIO_WARN 即被系统拒绝（#5 R3 / #6 D5）
static func would_violate(chain: Array) -> bool:
	for r in ratios(chain):
		if float(r["ratio"]) > RATIO_COMMIT_MAX:
			return true
	return false


## 窗口到点时判定断链：返回第一个（最靠近链尖的）越线节点索引，无断链返回 -1
## 判定顺序：链尖 → 肩线（远侧的猴先崩，符合 #6 D5 物理直觉）
static func first_break_index(chain: Array) -> int:
	# 从根往下扫：先遇到谁超限就断谁。断掉的那一刀会把下方整棵子树带走，
	# 所以同帧更深的超限关节不用再单独断（也就不会出现“两只猴子各断一次”）。
	var rs := ratios(chain)
	for i in range(chain.size()):
		if float(rs[i]["ratio"]) > RATIO_WARN:
			return i
	return -1
