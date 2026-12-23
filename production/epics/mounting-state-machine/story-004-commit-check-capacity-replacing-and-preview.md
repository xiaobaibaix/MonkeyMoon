# Story 004: commit_check 的容量、占用、成环与 replacing_joint

> **Epic**: 挂载状态机
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-23

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-010`, `TR-mounting-fsm-011`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0003, ADR-0002
**ADR Decision Summary**: 提交判据只有一个源：`commit_check` 以整数十分位比较 `allowed_load`/`load_after`（直接取 `#3` 预览求值的 `c_tenths`/`l_tenths`），`OVERLOAD_WARN` 仍可提交；`replacing_joint` 默认 null，非空时必须等于 `joint_of(piece)`，占用/成环/容量检查排除旧关节。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用与整数十分位比较；不建 Node、不读时钟。

**Control Manifest Rules (this layer)**:
- Required: `allowed_load`/`load_after` 取 `#3` 求值结果的 `c_tenths`/`l_tenths`；`load_after > allowed_load` 用整数十分位比较；`OVERLOAD_WARN` 不拒绝
- Forbidden: Never 各算一遍 load；Never 用浮点 ratio 比较；Never 让 `commit_check` 触发 `solve()`
- Guardrail: `commit_check` O(1)、零写入；预览求值不写缓存、不建关节

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [x] **GIVEN** `tail` 锚点 + `fat` 猴，**WHEN** 松手，**THEN** 接受（tail 接任意 kind）；**GIVEN** `hand` 锚点 + 已达 `max_children` 的父节点，**THEN** 拒绝。
- [x] **GIVEN** 双尾猴已挂 3 子，**WHEN** 第 4 次吸附，**THEN** 拒绝。
- [x] **GIVEN** 父节点已满（`child_count >= max_children(kind)`）、端口已占用、会成环、父未挂载或端口不接受该 kind，**WHEN** 调 `commit_check`，**THEN** 分别返回 `ok=false` 的拒绝原因（`NO_PORT`/`PORT_TAKEN`/`CYCLE`/`NOT_MOUNTED`），且不写入任何状态、不改 `chain_version`。
- [x] **GIVEN** 一次合法挂载的 `#3` 预览求值，**WHEN** `commit_check` 返回，**THEN** `allowed_load == target.c_tenths`、`load_after == target.l_tenths`（整数十分位，不重新计算），`load_after > allowed_load` 时 `reason == OVERLOAD_WARN` 且 `ok == true`；`replacing_joint` 非空时必须等于 `joint_of(piece)`，占用/成环/容量检查排除旧关节（换端口不增不减 `used`）。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- 其余拒绝分支：`NO_PORT`（端口不存在/不接受 kind/`LIFT` 不接链）、`PORT_TAKEN`（端口已占用；父 `child_count >= max_children` 的容量拒沿用薄切片 `attempt_runtime.gd:378-379` 的 `PORT_TAKEN`，GDD R11b 枚举无独立 CAPACITY 值）、`CYCLE`（沿 `parent_joint` 上溯会成环）、`NOT_MOUNTED`（父节点尚未挂载）。
- `allowed_load`/`load_after`：对一条临时预览链（复制 nodes/joints + 目标新关节，`chain_version + 1`）调 `#3 LoadEvaluator.evaluate_all`，取目标关节的 `c_tenths`/`l_tenths`（薄切片 `attempt_runtime.gd:_preview_load` 即此）；不要用 `ratio` 浮点比较；`load_after > allowed_load` → `reason = OVERLOAD_WARN`、`ok = true`，否则 `NONE`。预览求值是只读的，不写缓存、不建真关节、不改 `used`。
- `replacing_joint`：默认 null；非空时必须等于 `joint_of(piece)`；判占用/成环/容量时排除旧关节（它不算占用、不算子数）；换端口 `used` 不变、不触发第二次提交。
- `commit_check` 必须在成功分支前判完上述，全程零写入；`chain_version` 不变（Story 005 的 `commit` 才写）。
- 测试 `godot/tests/unit/mounting-state-machine/commit-check-capacity-replacing-and-preview_test.gd`：六 kind 的 `max_children` 容量边界（twintail 3 子后第 4 拒、hand 满拒、tail 接 fat 接受）；`PORT_TAKEN`/`CYCLE`/`NOT_MOUNTED`/`NO_PORT` 各一例；`allowed_load/load_after` 与 `#3` 预览求值的 `c_tenths`/`l_tenths` 逐一相等；`OVERLOAD_WARN.ok==true`；`replacing_joint` 排除旧关节、换端口 `used` 不变。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 003: `commit_check` 的 frozen/protected/is_supporter 判序
- Story 005: `commit` 写入与 `chain_version`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/commit-check-capacity-replacing-and-preview_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/mounting-state-machine/commit-check-capacity-replacing-and-preview_test.gd` (16 `test_*` functions; gdUnit4 mounting suite 56/56, full 363/363 passing)

---

## Dependencies

- Depends on: Story 001, Story 002, Story 003
- Unlocks: Story 005

---

## Completion Notes
**Completed**: 2026-12-23
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations / GDD-aligned correction**: 按 GDD `load-solver.md:65,76` 把 `evaluate_all` 的 `C_eff` 从薄切片的 child 口径改为承重方 parent 口径（`parent.kind.capacity × (0.67 if parent.sick)`；`br:` 父 → INF，branch grip 接入留 load-solver epic）；新增 `LoadEvaluator.preview_ratio(parent_node, ghost_pos, child_kind, child_sick, chain := {})`（8 键，纯函数，不写缓存；`commit_check` 的 `allowed_load`/`load_after` 直接取 `target_c_tenths`/`target_tenths`）。同步修正受口径影响的既有测试：`load-formula-beta-overload_test.gd`（F1 sick 用例 j1/j2 的 c_eff 对调）、`lifting-supporter-formula_test.gd`（夹具改 r=sick normal→2.0、r2=fat→4.0，保留 GDD AC7 的 2.0/4.0 与 3.2s 窗口数字）、`fat-capacity-retest.json` + `data-driven-retest-whitelist-lint_test.gd`（按父承重重做夹具）、story-003 的 `_reattach_world` 超载夹具（B=baby + X=fat → allowed 10 / load 20）。`replacing_joint` 非 `joint_of(piece)` → 拒绝（NO_PORT，枚举无更贴切值，注释说明）；未知 piece kind → NO_PORT；另修 `add_joint` 的父节点查找（`mn:T` 归一）使容量门能读到 child_count。
**Test Evidence**: Logic: test file at `godot/tests/unit/mounting-state-machine/commit-check-capacity-replacing-and-preview_test.gd`
**Code Review**: Skipped (review_mode lean)
