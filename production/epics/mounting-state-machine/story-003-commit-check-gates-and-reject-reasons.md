# Story 003: commit_check 判序、PROTECTED 与 TERMINAL

> **Epic**: 挂载状态机
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-23

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-009`, `TR-mounting-fsm-012`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0002, ADR-0003
**ADR Decision Summary**: 判胜与终局冻结门控：`frozen` 是唯一冻结谓词（`terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked`）；`commit_check` 在成功分支前按 `frozen→TERMINAL`、`protected(piece)→PROTECTED`、`is_supporter(parent)→PROTECTED` 判序，纯检查、O(1)、零写入；`OVERLOAD_WARN.ok==true`、`TERMINAL.ok==false`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用与整数比较；不读时钟/Node；`#3` 的 `evaluate_all` 只做只读预告。

**Control Manifest Rules (this layer)**:
- Required: 唯一冻结谓词 `frozen` 在 #5；`commit_check` 判序先 frozen→TERMINAL，再 protected(piece)→PROTECTED，再 is_supporter(parent)→PROTECTED；成功分支前零写入
- Forbidden: Never 在 #4/#9/#10/#13 复制第二份 frozen 谓词；Never 让 commit_check/is_legal 触发 solve()；Never 在成功分支前写入
- Guardrail: `commit_check` O(1)、零写入；不调用 `solve()`/`evaluate_all`（load 数值只来自 `#3` 的求值结果）

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [x] **GIVEN** 托举者 s 是有效 supporter（`is_supporter(s)==true`），它有合法 HAND/TAIL 端口、`is_legal` 的 accepts 为真且当前不冻结、未占用，**WHEN** 对 `commit_check(parent=s, piece=x, port=s.HAND)`（普通挂接或带 replacing_joint）求值，**THEN** 返回 `{ok:false, reason:PROTECTED}` 且零写入；`is_supporter(s)` 仍为 true，s 的 S 关节、T.supporter 与 used 不变。`is_legal` 单独仍只是 accepts 预筛；非托举者父节点按原有规则可挂。
- [x] **GIVEN** 目标关节 T 正被 s 托举（`T.supporter==s`，T 是 `PRE_PLACED`、child_count 0，非终局非诱饵），**WHEN** 查 `can_pick(T)` 或 `can_pick(s)`，**THEN** 两者均 false，`protected` 为真；**WHEN** 对 T 的旧关节调用 `commit_check(parentB, T, portB, replacing_joint=joint_of(T))`（parentB/portB 合法且不冻结），**THEN** `{ok:false, reason:PROTECTED}` 零写入，`T.supporter`、s 的上方关节 S 与 `used` 不变，不能用换端口绕过 R6b。**WHEN** supporter 被断链/R14/reset_attempt 清掉后重查，**THEN** 保护解除，正常规则生效（已挂节点仍按 position 态/child_count 等规则判断）。
- [x] **GIVEN** `frozen==true`（任一 `terminal_won`/`break_pending`/`timeout_closed`/`input_locked` 成立），**WHEN** 调 `commit_check(...)`，**THEN** 返回 `{ok:false, reason:TERMINAL}` 且零写入（先于其它判定）；`OVERLOAD_WARN` 时 `ok==true`，`TERMINAL` 时 `ok==false`；`CommitResult` 含 `{ok:bool, reason:RejectReason, allowed_load:int, load_after:int}`，`RejectReason ∈ {NONE, NO_PORT, PORT_TAKEN, OVERLOAD_WARN, CYCLE, NOT_MOUNTED, PROTECTED, TERMINAL}`，`ok=false` 时 `reason` 才是失败原因。
- [x] **GIVEN** 普通挂载或带 `replacing_joint` 的换端口，**WHEN** 被拖/被挂的 piece 是已挂载诱饵、有效托举者或正被托举链尖（`protected(piece)==true`），**THEN** 在成功分支前返回 `PROTECTED` 零写入；`replacing_joint` 非空时也不绕过；`commit_check` 只读、调用前后状态指纹（`ChainNode.state`、`Joint.state/window_left`、`used`、`chain_version`、`supporter`）完全一致。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- `MountingController.commit_check(parent, piece, port, replacing_joint = null) -> CommitResult` 的判序（GDD R11b）：① `frozen → TERMINAL`；② `protected(piece) → PROTECTED`（普通挂载与带 `replacing_joint` 的换端口一律成立）；③ `is_supporter(parent) == true → PROTECTED`（不论 `port.type`、是否换端口）。这三条在成功分支前完成，零写入。
- `protected(piece)`/`is_supporter(parent)` 用 Story 001 的派生谓词（读当前 Joint 关系），不要另建缓存；`protected` 三来源：已挂载诱饵、有效托举者 `s`、正被托举的链尖 `T`（`joint_of(node).supporter != null`）。`is_supporter(parent)` 也覆盖 `parent` 或 `port.owner` 为有效托举者。
- `CommitResult`：在 `godot/scripts/foundation/value_types.gd`（若不存在则新建）定义 `class_name CommitResult extends RefCounted`，字段 `ok: bool`、`reason: StringName`、`allowed_load: int`、`load_after: int`；`RejectReason` 用 `StringName` 常量 `NONE/NO_PORT/PORT_TAKEN/OVERLOAD_WARN/CYCLE/NOT_MOUNTED/PROTECTED/TERMINAL`（不要新增枚举值）。`ok=false` 时 `reason` 才是失败原因；`OVERLOAD_WARN` 时 `ok=true`。
- `allowed_load`/`load_after` 必须来自 `#3` 的求值结果（`LoadEvaluator.evaluate_all` 对一个临时预览链求值，取目标关节的 `c_tenths`/`l_tenths`，与薄切片 `attempt_runtime.gd:_preview_load` 相同；`preview_ratio` 尚未实现，若实现则为纯函数）；不得在 #5 里重算 load 公式。`commit_check` 不得改 `chain_version`、不得写缓存。
- `commit_check` 的其余拒绝分支（`NO_PORT`/`PORT_TAKEN`/`CYCLE`/`NOT_MOUNTED` 与容量）在 Story 004 实现；本 story 先把判序与三个门控分支做对（可先以最小其余分支占位，但 Story 004 必须补全且测试覆盖）。
- 测试 `godot/tests/unit/mounting-state-machine/commit-check-gates-and-reject-reasons_test.gd`：frozen 四分量各→TERMINAL；protected 三来源（诱饵/托举者/被托举 T）各→PROTECTED（含 replacing_joint 非空）；`is_supporter(parent)`→PROTECTED 且 `is_legal` 仍为 true；前后状态指纹零变化；`OVERLOAD_WARN.ok==true`、`TERMINAL.ok==false`。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 004: `commit_check` 的容量/占用/成环/未挂载拒绝与 `allowed_load` 复用
- Story 005: `commit` 写入
- Story 008: 托举 `supporter` 的建立

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/commit-check-gates-and-reject-reasons_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/mounting-state-machine/commit-check-gates-and-reject-reasons_test.gd` (12 `test_*` functions; `/dev-story` recorded gdUnit4 unit 40/40 in the mounting suite, full 347/347 passing)

---

## Dependencies

- Depends on: Story 001, Story 002
- Unlocks: Story 004, Story 005, Story 008

---

## Completion Notes
**Completed**: 2026-12-23
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations**: 其余拒绝分支（NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED/容量）本 story 以最小占位实现（含 replacing 的占用/成环/容量排除），边界穷举留 Story 004；`br:` 父视为已挂载（#5 无 level 引用）；`piece kind` 未知时落到 ok=true（待 004 明确）；`replacing_joint` 与 `joint_of(piece)` 不一致未显式拒绝。
**Test Evidence**: Logic: test file at `godot/tests/unit/mounting-state-machine/commit-check-gates-and-reject-reasons_test.gd`
**Code Review**: Skipped (review_mode lean; 批量引擎复核待 004 后)
