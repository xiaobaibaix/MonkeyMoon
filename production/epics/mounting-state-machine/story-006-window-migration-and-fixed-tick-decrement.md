# Story 006: 窗口迁移、固定 tick 递减与补帧上限

> **Epic**: 挂载状态机
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-23

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-015`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Fixed-Tick Attempt Runtime and Ordered Dispatch
**Governing ADRs**: ADR-0001 (primary), ADR-0006, ADR-0002
**ADR Decision Summary**: 固定 60Hz 尝试时钟与整数子刻累加：`window_left` 只由 #5 在 `tick_windows(t)` 按逻辑 tick 递减（`1 tick = 1/60s`，`window_of` 先 `round1` 再乘 6 存 tick 数）；单帧最多 4 tick，超过丢弃不补；焦点丢失期间不递减；`STABLE ⇄ STRAINING → BROKEN`，不得 `STRAINING+0`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: MEDIUM（4.7.1 120Hz `_physics_process` 与暂停行为假设）
**Engine Notes**: `tick_windows(t)` 只接整数逻辑 tick，不读墙钟/真实 delta；固定步进归 `#1` 的 `AttemptClock`（薄切片 `attempt_runtime.gd` 的 `TICK_MAX_STEPS=4` 时钟可作参考）。

**Control Manifest Rules (this layer)**:
- Required: `window_left` 只由 #5 递减；固定 tick 1/60；`TICK_MAX_STEPS=4` 防补帧；焦点丢失冻结窗口
- Forbidden: Never 每节点各自 delta 计时 / 浮点 accumulator 补帧；Never 除 #5 外第二处写 `window_left`；Never 出现 `STRAINING` 且 `window_left==0`
- Guardrail: 每 tick 一趟窗口遍历；`tick_windows` O(关节数)；不做墙钟轮询

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [x] **GIVEN** 一帧 `delta = 300ms`（切后台切回），**WHEN** 补 tick，**THEN** 最多推进 4 tick，`window_left` 不被瞬间清零；焦点丢失期间不递减。
- [x] **GIVEN** `R10` 契约，**WHEN** 扫描代码，**THEN** 除 #5 外无第二处写 `window_left`。
- [x] **GIVEN** 关节当前 `STABLE` 且本次 `evaluate_all` 读回 `overloaded==true`，**WHEN** 迁移，**THEN** `STRAINING` 且 `window_left = window_of(joint)`（`round1(clamp(3.5 − 2.0×(L_eff/C_eff−1), 1.2, 3.5))` 秒 → tick 数 = `round1(seconds)×6`）；`STRAINING` 且读回未超载 → `STABLE`、`window_left=0`；`STRAINING` 且 `window_left` 递减到 0 且仍超载 → `BROKEN`；任何路径不得出现 `STRAINING` 且 `window_left==0`。
- [x] **GIVEN** 关节处于 `STRAINING` 且 `window_left>0`，**WHEN** `tick_windows(t)` 被调（`frozen==false`），**THEN** 每个逻辑 tick 减 1；`tick_windows` 不因同 tick 重复调用而重复递减；`frozen==true` 时不递减、不迁移。

---

## Implementation Notes

*Derived from ADR-0001 Implementation Guidelines:*

- `tick_windows(t: int)` 由 `AttemptCoordinator.logical_tick(t)` 每 tick 调一次；`t` 是整数逻辑 tick（`1 tick = 1/60s`）；不读墙钟、不读真实 delta、不自己计时。
- `window_of(joint) = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5))` 秒（`#3` 的 `JointEval` 已给 `l_tenths`/`c_tenths`/`overloaded`/`window_s`；`MonkeyConstants.window_of(l_tenths, c_tenths)` 已实现）；`window_left` 存 tick 数：`int(round1(seconds) * 6)`（`1/60s`）。`#5` 只读 `#3` 的求值结果判迁移，不重算 `L_eff/C_eff`。
- 迁移：`STABLE` + 超载 → `STRAINING` 且 `window_left = window_of(joint)`（首次进入完整初值）；`STRAINING` + 未超载 → `STABLE`、`window_left = 0`；`STRAINING` + `window_left` 到 0 且仍超载 → `BROKEN`（写 `BROKEN`、发 `BreakEvent` 等归 Story 007）。`window_left` 递减仅在此函数；其余任何文件不得写 `window_left`（可用 grep 测试断言）。
- `TICK_MAX_STEPS = 4` 在 `AttemptClock`（`#1`）里执行；`tick_windows(t)` 每次只处理一个 tick 的递减。补帧丢弃（`acc` 超过 4 tick 不欠账）归 `AttemptClock.advance`，本 story 只测 `tick_windows` 在连续 4 tick 后窗口未被清零、且单 tick 只减 1。
- `frozen==true`（Story 001 谓词）时不递减、不迁移；焦点丢失由 `AttemptCoordinator` 不调用 `advance` 保证（`#1` 的 `set_paused`）。
- 测试 `godot/tests/unit/mounting-state-machine/window-migration-and-fixed-tick-decrement_test.gd`：`window_of` 三个算例（3.5s/3.1s/1.2s）；STABLE→STRAINING 首次进入给完整初值；STRAINING→STABLE 清 0；递减 4 tick 后仍有剩余、不瞬间清零；`STRAINING` 且 0 不出现；`frozen` 时不变；grep/扫描断言 `window_left` 赋值只在 `mounting_controller.gd`。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 007: `window_left` 到 0 后的断链写入、`BreakEvent` 与同帧多断全序
- Story 013: 入口 B 判胜
- Story 014/015: R14/reset_attempt 的 `window_left` 清零

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/window-migration-and-fixed-tick-decrement_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/mounting-state-machine/window-migration-and-fixed-tick-decrement_test.gd` (10 `test_*` functions; mounting suite 66/66, full 386/386 passing)

---

## Dependencies

- Depends on: Story 005
- Unlocks: Story 007, Story 008, Story 010, Story 013

---

## Completion Notes
**Completed**: 2026-12-23
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations / notes**: `window_left` 以 tick 数存（`window_ticks_from_seconds` = roundi(round1(s)×6)，3.5→21 / 3.1→19 / 1.2→7，下限 1 tick）；`_last_window_tick` 做同 tick 去重（Story 015 的 reset_attempt 须清回 -1）；`PRE` 关节在 tick 时按 GDD R2 迁移（未超载→STABLE，首次超载→STRAINING+完整初值）；新增 `window_total`（同单位 tick，STABLE 清 0）。`TICK_MAX_STEPS=4` 与 `AttemptClock` 归 #1 attempts-clock epic（本仓库尚无该类），本 story 只测连续 4 tick 后窗口未清零、单 tick 只减 1、frozen 不递减。到 0 直接写 BROKEN（BreakEvent/入口 B/同 tick 全序归 Story 007）。
**Test Evidence**: Logic: test file at `godot/tests/unit/mounting-state-machine/window-migration-and-fixed-tick-decrement_test.gd`
**Code Review**: Skipped (review_mode lean)
