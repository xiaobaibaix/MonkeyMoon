# Story 007: 负载档位阈值与位置态值域

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-016`, `TR-monkey-data-017`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0003
**ADR Decision Summary**: 负载档位阈值属 `#2` 常量、由 `#3` 广播、表现层消费；位置态唯一写者是 `#7`，与 `#5` 的 `ChainNode.state` 是两套字段。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯数值/枚举，无新引擎 API；惊恐的 0.8 s 由时间驱动，窗口计时归 #5（ADR-0006 的时序部分 HIGH、未测）。

**Control Manifest Rules (this layer)**:
- Required: 每个状态字段只有一个写者（`@export` 配置不属于状态）；UI 不得写状态字段
- Forbidden: Never 让非 owner 模块给 owner 字段赋值（#5 不写位置态，#7 不写 #5 的 `ChainNode.state`）
- Guardrail: `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 取整后的 `L_eff` 与 `C_eff`，**WHEN** 判定负载档位，**THEN** `R = L_eff / C_eff` 满足：正常 `R ≤ 0.7`、吃力 `0.7 < R ≤ 1.0`、咬牙 `1.0 < R ≤ 1.2`、冷汗 `R > 1.2`；惊恐 = 临界窗口最后 0.8 s（时间驱动，覆盖以上全部档位）；阈值 0.7/1.0/1.2 与 0.8 s 属本系统，由 #3 广播、表现层消费；#14 用 ratio+迟滞、不查 band。
- [x] **GIVEN** 单只猴的位置态，**WHEN** 读取合法取值，**THEN** 只有 `Available` / `Staged` / `Dragging` / `Mounted` / `Restoring` 五个值（唯一写者 #7 位置记录，与 #5 的 `ChainNode.state` 是两套字段，本模块不写状态）。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- 阈值 `0.7` / `1.0` / `1.2` 与惊恐 `0.8 s` 属 #2 常量表；`Units.band_of_ratio(l_tenths, c_tenths)` 已实现整数比较四档（`10*l<=7*c` 正常；`l<=c` 吃力；`10*l<=12*c` 咬牙；否则 冷汗），阈值比较用 l_tenths/c_tenths，不比较 float ratio。
- 惊恐 = 临界窗口最后 `0.8 s`（时间驱动，覆盖以上全部档位）；窗口由 #5 计时、#3 广播；本 story 只提供 `FEAR_DURATION_S = 0.8` 常量与档位阈值，不改计时器。
- 位置态 5 值：`Available` / `Staged` / `Dragging` / `Mounted` / `Restoring`（唯一写者 #7 位置记录；与 #5 的 `ChainNode.state` `UNPLACED/PRE_PLACED/MOUNTED/BROKEN` 是两套字段，#5 R14 不写）。本 story 只定义合法值域（枚举/常量），不实现状态迁移与写者逻辑。
- 表现层 #14 用 `ratio`+迟滞、不查 `band`；禁止用汗表示病态、不显示数值条。
- 测试 `godot/tests/unit/monkey-data-model/bands-and-position-states_test.gd`：边界 `R=0.7/1.0/1.2`（含恰好等于）四档；常量 `0.8`；位置态 5 值枚举。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 002: sick 有效值
- Story 005: F5 窗口公式
- #5/#7: 位置态与 `ChainNode.state` 的迁移/写者实现

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/bands-and-position-states_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — ``godot/tests/unit/monkey-data-model/bands-and-position-states_test.gd``

---

## Dependencies

- Depends on: Story 002
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 2/2 AC blocks passing (5 test_* functions)
**Deviations**: None — 阈值整数常量提到 Units 并派生 float 常量，band_of 委托 band_of_ratio；仅值域不写状态
**Test Evidence**: `godot/tests/unit/monkey-data-model/bands-and-position-states_test.gd`
**Code Review**: Skipped (review_mode lean)
