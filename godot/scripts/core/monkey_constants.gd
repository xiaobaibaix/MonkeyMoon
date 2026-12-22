class_name MonkeyConstants
extends RefCounted
## 猴子数据模型的数值常量与病态有效值（GDD `monkey-data-model`，TR-monkey-data-003/004/006）。
## 病态/剪切系数只在这里定义一次；临界窗口常量由 foundation 的 `Units` 定义并在此同名转发。
## 下游一律经本脚本读取，不得散落 `0.67` / `0.6` / `0.25` 等字面量。
## 有效值现算不写回 `MonkeyKind` 资源（ADR-0002）；取整只经 `Units.round1`（ADR-0003，F8）。
##
## 用法（`kind` 来自已加载的六种 kind；未知 id 的 `get_kind` 返回 null，调用方须先判空）：
##     var kind: MonkeyKind = MonkeyCatalog.get_kind("normal")
##     if kind != null:
##         var c_eff: float = MonkeyConstants.effective_capacity(kind, true)  # 2.0
##         var w_eff: float = MonkeyConstants.effective_weight(kind, true)    # 0.6（不取整）

## 病态承重系数（F2：`C_eff = round1(C × 0.67)`）。
const SICK_C := 0.67
## 病态重量系数（F3：`w_eff = w × 0.6`，不取整）。
const SICK_W := 0.6
## 基础剪切系数（F1：`β_eff = 0.25 × 风关倍数 × 下家.shear_factor`）。
const BETA := 0.25
## 风关对剪切项的放大倍数（F1）。
const WIND_MULT := 1.5
## 临界窗口公式常量（GDD F5，TR-monkey-data-013）：`3.5 − 2.0 × (L_eff/C_eff − 1)`。
## 字面量唯一定义在 foundation 的 `Units`（与 `Units.window_of` 同源），这里同名转发：
## core 只经 `MonkeyConstants` 读取，且不造成 foundation → core 的倒置依赖。
const WINDOW_BASE := Units.WINDOW_BASE
const WINDOW_MIN := Units.WINDOW_MIN
const WINDOW_SLOPE := Units.WINDOW_SLOPE
## 托举分担（GDD F6，TR-monkey-data-014）：被托关节 `L_eff = round1(L_in × 0.5)`。
const LIFT_SHARE := 0.5
## 负载档位边界（GDD 负载状态表，TR-monkey-data-017）：正常 `R ≤ 0.7`、吃力 `0.7 < R ≤ 1.0`、
## 咬牙 `1.0 < R ≤ 1.2`、冷汗 `R > 1.2`。字面量唯一定义在 foundation 的 `Units`
## （与 `Units.band_of_ratio` 的十分位整数阈值同源），这里同名转发。
const BAND_NORMAL_MAX := Units.BAND_NORMAL_MAX
const BAND_STRAINED_MAX := Units.BAND_STRAINED_MAX
const BAND_GRIT_MAX := Units.BAND_GRIT_MAX
## 惊恐时长（GDD 负载状态表，TR-monkey-data-017）：临界窗口最后 `0.8 s`，时间驱动、覆盖全部档位。
## 窗口计时归 #5、由 #3 广播；本模块只提供常量，不改计时器。
const FEAR_DURATION_S := 0.8
## 单只猴的位置态合法值域（GDD States and Transitions，TR-monkey-data-016）。
## 唯一写者是 #7 位置记录；与 #5 `ChainNode.state`（UNPLACED/PRE_PLACED/MOUNTED/BROKEN）是两套字段。
## 本模块只定义值域，不实现状态迁移或写者逻辑。
const POSITION_STATES := ["Available", "Staged", "Dragging", "Mounted", "Restoring"]


## 有效承重 `C_eff`（GDD F2）：`round1(C × (sick ? 0.67 : 1.0))`。
## 算完立即经 `Units.round1` 取整到一位小数；派生值不写回资源。
## 前置条件：`kind` 必须非 null（未知 id 由调用方经 `MonkeyCatalog.get_kind` 判空后处理，不设静默默认值）。
## 用法：`MonkeyConstants.effective_capacity(kind, true)` → 普通猴 `2.0`。
static func effective_capacity(kind: MonkeyKind, sick: bool) -> float:
	return Units.round1(kind.capacity * (SICK_C if sick else 1.0))


## 有效重量 `w_eff`（GDD F3）：`w × (sick ? 0.6 : 1.0)`，**不取整**，以精确值参与 F1 求和。
## 派生值不写回资源。
## 前置条件：`kind` 必须非 null（未知 id 由调用方经 `MonkeyCatalog.get_kind` 判空后处理，不设静默默认值）。
## 用法：`MonkeyConstants.effective_weight(kind, true)` → 幼崽 `0.24`。
static func effective_weight(kind: MonkeyKind, sick: bool) -> float:
	if not sick:
		return kind.weight
	return kind.weight * SICK_W


## 临界窗口 `T`（GDD F5，TR-monkey-data-013）：
## `T = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5))` 秒。
## **仅超载时求值**（F4：`l_tenths > c_tenths`，严格大于）；未超载（含 `L_eff == C_eff`）
## 不进窗口，返回 `0.0`。`T` 是窗口不是断裂延迟；表现层提前 0.3–0.5 s 的演出不进公式。
## 参数是已取整的十分位整数（`Units.tenths`），比值由整数计算；取整只经 `Units.round1`。
## 用法：`MonkeyConstants.window_of(36, 30)` → `3.1`；`MonkeyConstants.window_of(30, 30)` → `0.0`。
static func window_of(l_tenths: int, c_tenths: int) -> float:
	if c_tenths <= 0 or l_tenths <= c_tenths:
		return 0.0
	var ratio := float(l_tenths) / float(c_tenths)
	var raw := WINDOW_BASE - WINDOW_SLOPE * (ratio - 1.0)
	return Units.round1(clampf(raw, WINDOW_MIN, WINDOW_BASE))


## 负载档位（GDD 负载状态表，TR-monkey-data-017）：委托 `Units.band_of_ratio` 的十分位整数比较，
## 不另造第二套阈值逻辑。参数是已取整的 `L_eff` / `C_eff` 的十分位整数（`Units.tenths`）。
## 用法：`MonkeyConstants.band_of(7, 10)` → `"正常"`；`MonkeyConstants.band_of(13, 10)` → `"冷汗"`。
static func band_of(l_tenths: int, c_tenths: int) -> String:
	return Units.band_of_ratio(l_tenths, c_tenths)


## 位置态是否在合法值域内（GDD States and Transitions，TR-monkey-data-016）。只读，不写状态。
## 用法：`MonkeyConstants.is_valid_position_state("Mounted")` → `true`。
static func is_valid_position_state(state: String) -> bool:
	return POSITION_STATES.has(state)
