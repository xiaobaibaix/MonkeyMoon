# Story 008: 托举提交、can_support 与 SUPPORT_MIN_DY 常量

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-020`, `TR-mounting-fsm-028`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0003, ADR-0002
**ADR Decision Summary**: 托举提交：`can_support(j) := j.state==STRAINING ∧ j.window_left>0 ∧ j.supporter==null`；成功写 `T.supporter ← s`、新建托举者上方关节 `S = joint_of(s)`、`chain_version += 1` → `#3.evaluate_all`；T 父子边不变；`SUPPORT_MIN_DY=0.5` 与 `MAX_SUPPORTERS_PER_JOINT=1` 唯一 owner #5；有效 supporter 与正被托举 T 均 PROTECTED；`#5` 不算 `A/L_in/L_eff`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；不建 Node、不读 `Node`；几何常量以格为单位（`SUPPORT_MIN_DY=0.5`）。

**Control Manifest Rules (this layer)**:
- Required: `SUPPORT_MIN_DY=0.5`、`MAX_SUPPORTERS_PER_JOINT=1`、`TICK_MAX_STEPS=4` 由 #5 唯一持有；`can_support(j)` 三条件；`#5` 不存/不算 `A/L_in/L_eff`
- Forbidden: Never 让 #5 保存或计算 `A/L_in/L_eff`；Never 让 `#4`/`#1` 各存一份 `SUPPORT_MIN_DY`；Never 让同一关节有第二个 supporter
- Guardrail: `can_support` O(1)；`evaluate_all` 由 `#3` 一次；`#5` 无额外求解

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 关节 T 处于 STRAINING（`L_base=3.6`、`C_eff=2.0`）且窗口未耗尽，**WHEN** 拖来空余猴 s 接入托举，**THEN** `T.supporter=s`、`L_eff(T)=round1(T.L_in×0.5)=1.8`；`S=joint_of(s)` 的 `A(S)=1.8`、`L_in(S)=S.L_base+1.8`（不重算 Δx/β_eff），各有 supporter 时只把本关节 L_in 折半一次并按 C_eff 判；**GIVEN** S 无 supporter，**THEN** `L_eff(S)=L_in(S)`；**GIVEN** 第三只猴托 S，**THEN** `L_eff(S)=round1(L_in(S)×0.5)` 而 T 仍 1.8。
- [ ] **GIVEN** 关节 J 已有 supporter，**WHEN** 第二个接入，**THEN** 拒绝。
- [ ] **GIVEN** 托举者 s 是有效 supporter（其 state 可能为 `PRE_PLACED` 链尖），**WHEN** 查 `can_pick(s)`，**THEN** false 且视作 PROTECTED，不可拖走/换位；**WHEN** T 或 S 的断链/复位清除 `T.supporter`，**THEN** 保护解除，链尖可按普通规则取下。
- [ ] **GIVEN** 任一关节 j，**WHEN** 调 `can_support(j)`，**THEN** 当且仅当 `j.state == STRAINING ∧ j.window_left > 0 ∧ j.supporter == null` 返回 true；成功托举写 `T.supporter ← s`、新建 s 的上方关节 `S`（`S.child_node == s`）、`chain_version += 1` 后调 `#3.evaluate_all` 读 `T`/`S` 的求值：`T` 的 `l_eff <= c_eff` → `STABLE`/窗口 0，仍超载保持 `STRAINING`；`S` 超载 → `STRAINING`；`MAX_SUPPORTERS_PER_JOINT=1`、`SUPPORT_MIN_DY=0.5`、`TICK_MAX_STEPS=4` 由 `#5` 唯一持有。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- `can_support(j) -> bool`（`#5`）：`j.state == STRAINING and j.window_left > 0 and j.supporter == null`。`#4` 只在 `#7` 拖起前位于 `Available`/`Staged` 的空余猴进入 `DragMode.SUPPORT`；`#5` 不读手势。
- 托举提交（`#5` 的 `record_supporter_success(target_joint, supporter_node, lift_port)` 或等价入口，接口名按 `#4` 契约）：成功时写 `T.supporter ← s`、新建 s 的上方关节 `S`（`S.child_node == s`，父为 `lift_port.owner`）、`chain_version += 1` → `#3.evaluate_all(chain)`；T 的父子边不变；只读 `JointEval` 写 `T.state`：`l_eff <= c_eff` → `STABLE`/`window_left=0`，仍超载保持 `STRAINING`（窗口不清零）；`S` 按求值结果 `STABLE`/`STRAINING`（`S` 超载进入 `STRAINING`，可被第三只再托）。
- `#5` 不保存、不计算 `A/L_in/L_eff`；它们归 `#3`（`#2 F6`）。`#5` 只写结构事实（`supporter`、新关节）与版本，再读 `#3` 的结果。
- 常量：`SUPPORT_MIN_DY := 0.5`（格，唯一 owner `#5`）、`MAX_SUPPORTERS_PER_JOINT := 1`、`TICK_MAX_STEPS := 4`；`#4 R13` 的 `lift_anchor` 公式 `lift_anchor(T) = T.child_node.position + Vector2(0, SUPPORT_MIN_DY) + dir_to_parent * SUPPORT_MIN_DY` 读取 `#5` 的常量，不另存一份；`PortType.LIFT` 由 `#1` 的 `all_ports` 产出、不占 hand/tail。
- 保护：`is_supporter(node)`（Story 001）为 true 时 `can_pick` false、`protected` 为 true；`T.supporter` 清后解除（`commit_check` 的 `is_supporter(parent)`→PROTECTED 在 Story 003）。`detach_tip` 前置 `joint_of(node).supporter == null`（Story 010）。
- 测试 `godot/tests/unit/mounting-state-machine/support-commit-can-support-and-constants_test.gd`：AC7 的三个数值算例（`L_base=3.6/C_eff=2.0` → `L_eff(T)=1.8`；`S` 的 `A(S)=1.8`、`L_in(S)=S.L_base+1.8`；第三只托 `S` → `L_eff(S)=round1(L_in(S)×0.5)`、T 仍 1.8）；已有 supporter 的关节第二个拒；`can_support` 三条件真值表；常量值断言。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 009: 断链导致的 supporter 一次性清理
- Story 010: `detach_tip` 与 `supporter==null` 前置
- Story 003: `commit_check` 的 `is_supporter(parent)`→PROTECTED

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/support-commit-can-support-and-constants_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 003, Story 005, Story 006
- Unlocks: Story 009, Story 011
