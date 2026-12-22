# Story 009: 诱饵与病猴的关卡规则

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**ADR Decision Summary**: D5–D14 / R1–R11 只在离线独立进程的 `LevelValidator` 执行：候选自建局部 `ChainModel` 只调 `#3.evaluate_all`，不实例化运行时场景、不读写运行时 `used`/窗口；`optimal` 是整数计数。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: HIGH
**Engine Notes**: 离线纯搜索，无场景；`SEARCH_STATE_CAP=250000`、`VALIDATE_TIMEOUT_MS=120000`；确定性无 RNG（ADR-0004 HIGH）。

**Control Manifest Rules (this layer)**:
- Required: D5–D14 与 R1–R11 只在离线独立进程执行；离线搜索隔离（每状态 #4.layout_chain → #1.ports_at → #5.is_legal → #5.offline_structural_check → 自建 ChainModel 只调 #3.evaluate_all → 终态 #9 can_reach_any）
- Forbidden: Never 复用运行时 commit_check / MountingController / chain_version / 缓存做离线校验
- Guardrail: 离线搜索 SEARCH_STATE_CAP=250000、VALIDATE_TIMEOUT_MS=120000；运行时加载每关一次线性扫描 + parse + #1 几何，无搜索

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 某关只有使用 `decoy: true` 或 `sick: true` 的件才能到达月亮，**WHEN** `#6` 执行 R5 可达性搜索，**THEN** 两类件都不进入解集，若因此无解则 R1 FAIL 且消息含 `no reachable solution`（诱饵/病猴不得为过关必需件，R3）。`optimal` 是整数，不是件集合；可声明的件集合只在夹具的 `solution`。
- [x] **GIVEN** 序号 1–10 的关卡，**WHEN** 校验，**THEN** 该关 `sick` 件数为 0，否则 FAIL（R6；02 §6.2.3 表的「1–9」按 10 改）。
- [x] **GIVEN** 单关 `sick` 件数 > 3，**WHEN** 校验，**THEN** FAIL（R7）。
- [x] **GIVEN** 某关同时含 `decoy: true` 与 `sick: true && decoy: false` 的件，**WHEN** 校验，**THEN** FAIL（诱饵不与“非诱饵病猴”同关）。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 诱饵只占猴池一个池位，不得出现在标准解/最优解内（#6 R3/R5 校验强制）；诱饵从第 9 关起、每 3–4 关一次；不与「非诱饵病猴」同关（sick∧decoy 是其所在关唯一允许 sick 件）；`optimal` 是整数计数，件集合只在夹具 `solution` 声明。
- R6 可达性搜索排除 `decoy:true` 与 `sick:true` 两类件；无解 → R1 FAIL 且消息含 `no reachable solution`；R7 序号 1–10 关卡 sick 件数必须 0；R8 单关 sick>3 FAIL；R9 同关同时有 `decoy:true` 与 `sick:true && decoy:false` 件 → FAIL。
- 校验只在离线 `core/level_validator.gd`（#6）执行，运行时绝不跑（ADR-0004）；搜索隔离：每状态由 `#4.layout_chain` 得 nodes/joints、`#1.ports_at` 得候选 `PortSpec`、`#5.is_legal` 预筛，再 `offline_structural_check` 接受；自建 `ChainModel` 只调 `#3.evaluate_all`；终态复用 `#9 can_reach_any`，不产生 WinEvent；不建模 supporter；确定性无 RNG；`SEARCH_STATE_CAP=250000`、`VALIDATE_TIMEOUT_MS=120000`；去重键 `(used_bitset, edges canonical)`。
- 本 story 交付 #2 侧规则常量/夹具 + #6 校验器接线；若 `level_validator` 尚未存在，按 ADR-0004 接口建最小离线路径（只覆盖 R3/R5/R6/R7/R8），不扩展无关的 D5–D14/R1–R11。
- 测试 `godot/tests/integration/monkey-data-model/decoy-and-sick-level-rules_test.gd`：R6–R9 四条 AC 的正负夹具关。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008: D10/D11 解析期 kind/sick 校验
- Story 010: 缺键边界（D2 / CI lint）
- Story 011: 数据驱动重测与数值 lint

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/monkey-data-model/decoy-and-sick-level-rules_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — ``godot/tests/integration/monkey-data-model/decoy-and-sick-level-rules_test.gd``

---

## Dependencies

- Depends on: Story 008
- Unlocks: Story 011

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 4/4 AC blocks passing (24 test_* functions)
**Deviations**: issue code 采用 GDD 现行 D5/D6/D12b/R1/V8（story notes 的 R6–R9 编号与 GDD 不一致）；MoonReach.find_candidate 作终态可达判定；offline_structural_check 为校验器私有镜像；D5 fixture 豁免未接（Out of Scope）
**Test Evidence**: `godot/tests/integration/monkey-data-model/decoy-and-sick-level-rules_test.gd`
**Code Review**: Skipped (review_mode lean)
