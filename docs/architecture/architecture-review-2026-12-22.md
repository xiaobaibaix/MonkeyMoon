# Architecture Review Report — MonkeyMoon

Date: 2026-12-22  
Engine: Godot 4.7.1 (GDScript 4; Godot Physics 2D; Compatibility)  
GDDs Reviewed: 13 Approved MVP GDDs (307 active technical requirements)  
ADRs Reviewed: 9 Accepted ADRs (ADR-0001–0008 and ADR-0015)

Review scope: full /architecture-review over the 13 Approved MVP GDDs. Review mode: **lean** (main-led self-check plus read-only agent-team checks; no expert signoff). This is not a gate-check and does not mark ADRs, GDDs, or the architecture document Accepted beyond the user-approved ADR status changes.

**Method and limits.** Coverage was assessed requirement by requirement against the nine **Accepted** ADR texts (Decision, Key Interfaces, Implementation Guidelines and Validation Criteria). `covered` means the accepted decision explicitly settles the requirement; `partial` means the ADR sets the direction/boundary but leaves a stated detail unresolved; `gap` means no ADR covers it. Three read-only audits covered 88 core, 97 interaction and 122 outcome TRs respectively; a separate read-only conflict/dependency audit, engine audit and architecture-document audit informed this report. After ADR-0015 was accepted, the lead re-assessed only `TR-drag-snap-001` and `TR-drag-snap-010` as covered; those two upgrades are lead-assessed, not independently re-audited. Product/device evidence remains NOT ASSESSED where stated below.

**Baseline.** The coverage unit is the 307 stable technical requirements in `design/gdd/*.md` for the 13 Approved MVP systems; they are registered for the first time in `docs/architecture/tr-registry.yaml` (v2). `game-concept.md`, `systems-index.md`, the cross-GDD review and the seven non-MVP Draft GDDs are hashed for freshness but do not add TRs to this MVP baseline. In particular, the #19 draft is only a boundary dependency; it is not approved MVP scope. No Approved GDD was edited by this review.

### Reviewed-Content-Hash

Canonical receipt hashes from `node .dsh/scripts/review-receipts.mjs hash docs/architecture/adr-*.md design/gdd/*.md docs/architecture/architecture.md`:

```text
Reviewed-Content-Hash: docs/architecture/adr-0001-fixed-tick-attempt-runtime-and-ordered-dispatch.md c7f19f895d535b54e64b2b1e88990d77dc3c0fed
Reviewed-Content-Hash: docs/architecture/adr-0002-authoritative-state-ownership-and-immutable-snapshots.md 5806d2ab26e2d84883fa5c2d87837411ccde5b34
Reviewed-Content-Hash: docs/architecture/adr-0003-coordinate-port-and-geometry-authority.md db0a7c6fb86d099e4c8fe38889663532933dea55
Reviewed-Content-Hash: docs/architecture/adr-0004-level-content-pipeline-strict-parsing-and-offline-validation.md 59ebe506e6b0907c1c28b20da2900ebd9a74e19d
Reviewed-Content-Hash: docs/architecture/adr-0005-savestore-atomic-persistence-recovery-and-schema-migration.md 816d040eb9cb851ebe5c46e1d6fd0ee9eceadb21
Reviewed-Content-Hash: docs/architecture/adr-0006-attempt-lifecycle-gates-win-settlement-and-failure-data-clear.md cb2429d10b2ce2c14f23d9dbebcdcdf177d70375
Reviewed-Content-Hash: docs/architecture/adr-0007-scene-composition-input-routing-and-presentation-boundary.md 50fee783096f3a540437fefb0876e181c03e3263
Reviewed-Content-Hash: docs/architecture/adr-0008-godot-4-7-1-physics-canvas-capability-verification.md bdd8eaccb0fa5b2b5874d94202e66e8976369893
Reviewed-Content-Hash: docs/architecture/adr-0015-attempt-input-ordering-and-interface-reconciliation.md 5da0d71a30fd2566a3c0adb5dbd7176e8a5b87f8
Reviewed-Content-Hash: design/gdd/acts-and-progress.md f79905e2d52bdb2fe7432809b44ba23ea186afeb
Reviewed-Content-Hash: design/gdd/audio-system.md c99a736f98d07112835a1ae9f3b56ce7c54fa75d
Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md fc13956bf9941ee2ddd2f2cd54da507d11f5277f
Reviewed-Content-Hash: design/gdd/daily-challenge.md d64756858702e0db93eaab71da6461e9d3212df2
Reviewed-Content-Hash: design/gdd/drag-and-snap.md 6ede5315f315219b5781250d72095607c3882d19
Reviewed-Content-Hash: design/gdd/expression-and-posture.md 381f331882069f46dc9cd8480c858d7ebafb1bb6
Reviewed-Content-Hash: design/gdd/fail-and-restore.md c13cfdb6654a2e5006fa1ffb61f2601717be082b
Reviewed-Content-Hash: design/gdd/game-concept.md 3fcc65d9620f869efad142db90522e81d48f73f3
Reviewed-Content-Hash: design/gdd/gdd-cross-review-2026-12-21.md 6fb6832addac19183926e963670432f777fdea8d
Reviewed-Content-Hash: design/gdd/hud-and-results.md a3f14aaf65a62fd66395311a4ac925e148a61779
Reviewed-Content-Hash: design/gdd/level-data-and-validation.md 9e57f1786ea9ae8fef94e214f1f3970db342bf43
Reviewed-Content-Hash: design/gdd/load-solver.md c39e30e33d7108f97af8680f3c988c5759149b8a
Reviewed-Content-Hash: design/gdd/monetization-and-ads.md d7abe4727fa5acc4d5d3a80819a69895e214a234
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 7b96d1fef376e03c05dfada278302b57ed549fb9
Reviewed-Content-Hash: design/gdd/monkey-pool.md 674e2ff0d0fe90abdaa04f0287639b910e4e46fa
Reviewed-Content-Hash: design/gdd/moon-reach.md 02b4b9eaf5f9022de0228a8f199372e76b71ab85
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 4d4c26de5a277ee502a9a3f5ab0e7636da8bfe1f
Reviewed-Content-Hash: design/gdd/onboarding.md 553695c55755f7dcb21fcb76f7aa2ca00d2e160d
Reviewed-Content-Hash: design/gdd/pre-snap-preview.md bc7290bd831c794b7ab32a457a4ddf572004ca58
Reviewed-Content-Hash: design/gdd/save-and-data-safety.md 19eb22db6ace6c615945c8648ab60847d3e99e49
Reviewed-Content-Hash: design/gdd/scene-and-level-structure.md 69f6b82fc21da8bd2e3f1d57085cb515ff707167
Reviewed-Content-Hash: design/gdd/stars-and-results.md 6be775963f588aca337a8e3f43e8dbc5a8254997
Reviewed-Content-Hash: design/gdd/systems-index.md 66873de5a50c8aa3495618f21d7f8fa3a27835a8
Reviewed-Content-Hash: docs/architecture/architecture.md bc8bfea939d490d873d41d8449195ce2e4f09e4f
```

`architecture.md` is a supporting document, not a requirement source. The non-MVP Draft GDD hashes are listed only because the command covers the whole directory; seven drafts were not used for coverage.

---

### Traceability Summary

Total requirements: 307  
✅ Covered: 181 (59.0%)  
⚠️ Partial: 99 (32.2%)  
❌ Gaps: 27 (8.8%)

Status is based on Accepted-ADR text, not on whether a test exists. The 215 headless assertions from the first-playable slice are implementation evidence only and are not counted as architecture coverage.

| # | GDD | System | ✅ Covered | ⚠️ Partial | ❌ Gap | Total |
|---:|---|---|---:|---:|---:|---:|
| 1 | [`scene-and-level-structure.md`](gdd/scene-and-level-structure.md) | 场景与关卡结构 | 10 | 9 | 1 | 20 |
| 2 | [`monkey-data-model.md`](gdd/monkey-data-model.md) | 猴子数据模型与图鉴 | 6 | 10 | 4 | 20 |
| 3 | [`load-solver.md`](gdd/load-solver.md) | 承重求解器 | 6 | 10 | 0 | 16 |
| 4 | [`drag-and-snap.md`](gdd/drag-and-snap.md) | 拖拽与吸附 | 12 | 10 | 2 | 24 |
| 5 | [`mounting-state-machine.md`](gdd/mounting-state-machine.md) | 挂载状态机 | 19 | 7 | 3 | 29 |
| 6 | [`level-data-and-validation.md`](gdd/level-data-and-validation.md) | 关卡数据与校验 | 26 | 6 | 0 | 32 |
| 7 | [`monkey-pool.md`](gdd/monkey-pool.md) | 猴池与翻找 | 10 | 7 | 5 | 22 |
| 8 | [`chain-break-and-fall.md`](gdd/chain-break-and-fall.md) | 断链与坠落 | 13 | 6 | 3 | 22 |
| 9 | [`moon-reach.md`](gdd/moon-reach.md) | 够月判定 | 18 | 4 | 1 | 23 |
| 10 | [`fail-and-restore.md`](gdd/fail-and-restore.md) | 失败与归位 | 23 | 6 | 2 | 31 |
| 11 | [`stars-and-results.md`](gdd/stars-and-results.md) | 星级与结算 | 10 | 6 | 2 | 18 |
| 12 | [`save-and-data-safety.md`](gdd/save-and-data-safety.md) | 存档与数据安全 | 20 | 6 | 0 | 26 |
| 13 | [`hud-and-results.md`](gdd/hud-and-results.md) | HUD 与结算界面 | 8 | 12 | 4 | 24 |
| | **Total** | | **181** | **99** | **27** | **307** |

The full 307-row matrix, with the governing ADR(s) and the reason for every status, is in [`requirements-traceability.md`](requirements-traceability.md). In this report, only `gap` rows are enumerated below.

### Coverage Gaps (no ADR exists)

- ❌ **TR-monkey-data-013** — `design/gdd/monkey-data-model.md` → 猴子数据模型与图鉴 → `T = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5))` 秒；仅超载时求值，未超载不进窗口；比值 1.0→3.5 s、1.2→3.1 s、≥2.15→1.2 s；T 是窗口不是断裂延迟，表现层提前 0.3–0.5 s 的演出由表现层定、不进公式。

  - Gap rationale: 无 ADR 规定超载窗口 T=round1(clamp(3.5−2×(L_eff/C_eff−1),1.2,3.5))、仅超载才求值及 0.8s 表现边界。
  - Suggested ADR: `/architecture-decision Core Load, Window, Supporter and Capacity Policy`
  - Domain: Core
  - Engine Risk: LOW

- ❌ **TR-monkey-data-014** — `design/gdd/monkey-data-model.md` → 猴子数据模型与图鉴 → F6 公式唯一口径：`L_base` 同 F1 未取整；`A(j)=L_eff(T)` 当 j.child_node 是某被托关节 T 的 supporter，否则 0；`L_in(j)=L_base(j)+A(j)`；`L_eff(j)=round1(L_in(j)×0.5)` 当 `j.supporter≠null`，否则 `round1(L_in(j))`；A 只加标量、不重算 Δx/β_eff，质心仍只由原下方子树决定；每关节至多 1 个 supporter，被托关节只折半一次；托举者自己超载→其上方关节 S 进窗口、可再被第三只托举（把含 A 的 L_in(S) 整体折半）。

  - Gap rationale: 无 ADR 规定 F6 的 L_base/L_in/A/L_eff 折半规则、supporter 单折一次与链式救援把整个 L_in 再折半。
  - Suggested ADR: `/architecture-decision Core Load, Window, Supporter and Capacity Policy`
  - Domain: Core
  - Engine Risk: LOW

- ❌ **TR-monkey-data-015** — `design/gdd/monkey-data-model.md` → 猴子数据模型与图鉴 → `max_children(kind)=hand_anchors+tail_anchors`，不得落为重复字段；normal1/longtail2/fat1/baby1/twintail3/spring1；第 max+1 个下家必须被拒（由 #5 执行）。

  - Gap rationale: 无 ADR 定 max_children=hand_anchors+tail_anchors 的派生/不落字段规则及第 max+1 个孩子由 #5 拒绝。
  - Suggested ADR: `/architecture-decision Core Load, Window, Supporter and Capacity Policy`
  - Domain: Core
  - Engine Risk: LOW

- ❌ **TR-moon-reach-007** — `design/gdd/moon-reach.md` → 够月判定 → 托举者排除：候选遍历对 `#5.is_supporter(port.owner) == true` 的节点跳过其 HAND/TAIL/LIFT，不能靠托举者延长；LIFT 永不判；但托举者计入 `used`。

  - Gap rationale: 8 份 ADR 均未决定 #9 对 supporter 的候选排除（ADR-0004 只说离线不建模托举）。
  - Suggested ADR: `/architecture-decision Core Load, Window, Supporter and Capacity Policy`
  - Domain: Core
  - Engine Risk: LOW

- ❌ **TR-mounting-fsm-003** — `design/gdd/mounting-state-machine.md` → 挂载状态机 → `locked(node)=child_count(node)≥1`；`detachable(n)=child_count(n)==0`；锁定是谓词而非 #2 之外的独立状态；锁节点不可拖动/不可 detach；链尖在非终局、非 PROTECTED、未被托举（`joint_of(node).supporter==null`）时可取下/换端口/放栖架；`used` 记当前已挂节点数（含托举者），不按 id 永久去重。

  - Gap rationale: 无 ADR 定义 locked(node)=child_count≥1、detachable、链尖可取下/换端口/放栖架等锁定与可拆谓词。
  - Suggested ADR: `/architecture-decision Mounting Predicate and Detach Semantics`
  - Domain: State
  - Engine Risk: LOW

- ❌ **TR-mounting-fsm-006** — `design/gdd/mounting-state-machine.md` → 挂载状态机 → `protected(node) := 已挂载诱饵 ∨ (∃活动 Joint j: j.supporter==node，有效托举者 s) ∨ (joint_of(node)!=null ∧ joint_of(node).supporter!=null，正被托举链尖 T)`；`is_supporter(node): bool := ∃活动 Joint j: j.supporter==node`；两者是读当前 Joint 关系的派生谓词（非持久位置态），关系清除后下一帧自动解除；#9 也读。

  - Gap rationale: 无 ADR 定义 protected(node)/is_supporter(node) 两条派生谓词或‘已挂诱饵/有效托举者/被托举 T’的成员条件；ADR-0002 G2 只泛泛提 protected 校验。
  - Suggested ADR: `/architecture-decision Mounting Predicate and Detach Semantics`
  - Domain: State
  - Engine Risk: LOW

- ❌ **TR-mounting-fsm-022** — `design/gdd/mounting-state-machine.md` → 挂载状态机 → R6b 取下后按“取下前旧 Joint.state/window_left 快照”判首次超载：旧 STABLE 新超载→STRAINING+完整 window_of；旧 STRAINING 仍超载→保留旧 window_left（不重置）；新未超载→STABLE+0；不得 STRAINING+0。

  - Gap rationale: 无 ADR 涉及 detach_tip 后按‘取下前旧 Joint.state/window_left 快照’判首次超载/保留旧窗口；仅 GDD 有该规则。
  - Suggested ADR: `/architecture-decision Mounting Predicate and Detach Semantics`
  - Domain: State/Timing
  - Engine Risk: LOW

- ❌ **TR-monkey-pool-002** — `design/gdd/monkey-pool.md` → 猴池与翻找 → 单堆只取堆顶：`blocked_by(m) = { pile_stack[j] : j > index_of(m) }`，不在 pile_stack 的猴返回 `[]`；只有 `pile_stack.back()` 可经 #4 R2 被拾取（#5.can_pick 要求 blocked_by 为空）；堆叠序是唯一判据，坐标相交不是；取走堆顶后余堆保持相对顺序，无空坑位。

  - Gap rationale: 无 ADR 定义 blocked_by(m)={pile_stack[j]:j>index_of(m)}、只有堆顶可经 #4 R2 拾取或‘堆叠序不是坐标相交’的判据。
  - Suggested ADR: `/architecture-decision Pool Stack, Shelf Transaction and Decoy Tell Policy`
  - Domain: Data/State
  - Engine Risk: LOW

- ❌ **TR-monkey-pool-011** — `design/gdd/monkey-pool.md` → 猴池与翻找 → shelf_drop 判定顺序：INVALID_NODE（非当前拖拽节点/无 drag_origin）→ INVALID_SLOT（slot<0 或 >5，含 −1）→ 同节点同槽 no-op（accepted true, NONE）→ 不在栖架且 6 格满→SHELF_FULL → 目标槽被另一只占→SLOT_TAKEN → 纯校验通过后若 `drag_origin==Mounted`，**同一调用内**调 `#5 R6b detach_tip(node)` 一次：false→`{accepted:false,reason:INVALID_NODE}` 零写入；true→写槽/Staged/清 drag_origin、`used` 由 #5 减 1；非 Mounted 来源不调 detach_tip；#4 栖架路径只调本函数，不再调 detach_tip/cancel/record_detach_to_pool。

  - Gap rationale: 无 ADR 给出 shelf_drop 的 INVALID_NODE→INVALID_SLOT→同槽 noop→SHELF_FULL→SLOT_TAKEN→同调用 detach_tip 判定序或失败零写入分支。
  - Suggested ADR: `/architecture-decision Pool Stack, Shelf Transaction and Decoy Tell Policy`
  - Domain: API/Data
  - Engine Risk: LOW

- ❌ **TR-monkey-pool-015** — `design/gdd/monkey-pool.md` → 猴池与翻找 → `decoy_tell(node) -> float`：`decoy ? DECOY_TELL : 1.0`，`DECOY_TELL=0.6`（0.4–0.8 可调）；只影响#14 拖起后辨识表现（抖动×1.0/decoy_tell），不改 `w/C/L/w_eff/C_eff/L_eff`，不改 #4 FOLLOW_TAU/FOLLOW_TAU_SNAP（不得出现诱饵专用延迟）；松手回池/架恢复静止外观、无标记；#7 不存 w/C/L 副本、不把倍率写进有效值。

  - Gap rationale: 所有 ADR 均未提 decoy_tell、DECOY_TELL=0.6 或诱饵辨识倍率只影响 #14、不得进有效值/匹配 FOLLOW_TAU 的约束。
  - Suggested ADR: `/architecture-decision Pool Stack, Shelf Transaction and Decoy Tell Policy`
  - Domain: UI/Data
  - Engine Risk: LOW

- ❌ **TR-monkey-pool-016** — `design/gdd/monkey-pool.md` → 猴池与翻找 → 容量/几何契约：PILE_MAX=9 是 `#6 D4` 数据上限，本系统不做运行期截断；`pile_rect` 一律读 `#1 F6`、`shelf_rect` 读 `#1 F7`（数据格），不硬编码；9 只是数据上限非几何结论：3×3 充分条件（最大宽≤2.8/3 格、最大高≤3.0/3 格）待最终美术实测；超条件须交 lead 改 rect/D4/PILE_MAX，**不得静默缩小或互相遮盖**；所有猴完整绘制矩形 ⊆ pile_rect 且两两不相交、不缩放。

  - Gap rationale: 无 ADR 规定 PILE_MAX=9 属 #6 D4 数据上限、pile_rect/shelf_rect 只读 #1、9 猴 3×3 充分条件待美术实测与不得静默缩放；ADR-0004 未提。
  - Suggested ADR: `/architecture-decision Pool Stack, Shelf Transaction and Decoy Tell Policy`
  - Domain: Data/Geometry
  - Engine Risk: MEDIUM

- ❌ **TR-monkey-pool-019** — `design/gdd/monkey-pool.md` → 猴池与翻找 → 计数/配比（只读关卡数据）：`pool_size=pool.size()≤9`；`healthy_count=count(sick=false ∧ decoy=false)`、`sick_count=count(sick=true)`、`decoy_count=count(decoy=true)`（三类独立可重叠）；恒等式 `healthy+sick+decoy−count(sick∧decoy)==pool_size`；运行期不抽卡/不随机，`pool[]` 是什么就是什么（F3 权重只服务 #19 选择题，不进单关）。

  - Gap rationale: 无 ADR 涉及 pool_size≤9、healthy/sick/decoy 三类计数与恒等式、pool[] 原样进关不随机（F3 归 #19）。
  - Suggested ADR: `/architecture-decision Pool Stack, Shelf Transaction and Decoy Tell Policy`
  - Domain: Data/API
  - Engine Risk: LOW

- ❌ **TR-hud-results-001** — `design/gdd/hud-and-results.md` → HUD 与结算界面 → 局内零数字：关卡 HUD 不显示负载数字、百分比、进度条、计时器；唯一例外是 #19 每日挑战的计时器与“省猴”计数（数值由 #19，HUD 只渲染）。

  - Gap rationale: 无 ADR 决定局内 HUD 零数字、仅每日允许计时器与省猴数值显示的禁令。
  - Suggested ADR: `/architecture-decision HUD and Accessibility Presentation Policy`
  - Domain: UI
  - Engine Risk: LOW

- ❌ **TR-hud-results-014** — `design/gdd/hud-and-results.md` → HUD 与结算界面 → 主线软提示：仅 `is_daily_run == false`、第 4 关起、`RestoreFinished.source == OVERLOAD`、`has_new_info == false` 时 ⑤ 后出现，≤12 字、每关最多 1 次、不弹窗；has_new_info 只读 #10 的值、不自算；每日 / EMPTY_SUBTREE / has_new_info=true 均不触发。

  - Gap rationale: 8 份 ADR 的 Decision 均未决定主线软提示的 is_daily/第4关起/OVERLOAD/has_new_info==false 条件、12 字与每关一次。
  - Suggested ADR: `/architecture-decision HUD and Accessibility Presentation Policy`
  - Domain: UI/State
  - Engine Risk: LOW

- ❌ **TR-hud-results-017** — `design/gdd/hud-and-results.md` → HUD 与结算界面 → 教学零文字：前 3 关 HUD 无文字标签（按钮除外），文字首次第 4 关；R16 系统级存档状态条/toast 不在关卡 HUD 限制内。

  - Gap rationale: 无 ADR 决定前 3 关 HUD 无文字标签、第 4 关才首次出字（系统存档条/toast 例外）的教学边界。
  - Suggested ADR: `/architecture-decision HUD and Accessibility Presentation Policy`
  - Domain: UI/Localization
  - Engine Risk: LOW

- ❌ **TR-hud-results-018** — `design/gdd/hud-and-results.md` → HUD 与结算界面 → 安全区/触控/可读性：基准 1080×1920；`DisplayServer.get_display_safe_area()` + Control 锚点；可点元素 ≥48dp（≈132px@1080），文字/星加暗底或 2px 描边；对比度 ≥4.5:1；星级/病猴双编码（实/空 + 形状；形状 + 颜色）。

  - Gap rationale: 无 ADR 决定 1080×1920 基准、安全区 API/锚点、≥48dp/132px 点击尺寸、4.5:1 对比度与星/病猴双编码可读性。
  - Suggested ADR: `/architecture-decision HUD and Accessibility Presentation Policy`
  - Domain: Accessibility/UI
  - Engine Risk: MEDIUM

- ❌ **TR-monkey-data-002** — `design/gdd/monkey-data-model.md` → 猴子数据模型与图鉴 → `MonkeyKind` 为 Godot `Resource`/`.tres`，字段：id:StringName、display_name:String、weight:float、capacity:float、length:float、hand_anchors:int、tail_anchors:int、shear_factor:float，可选 color/scene（不参与数值）；`max_children` 不落字段；`w_eff/C_eff` 等派生值现算不写回资源；id 取值仅六种；display_name 不用 `name` 以免与 Node.name 混淆。

  - Gap rationale: 无 ADR 定义 MonkeyKind(Resource/.tres) 的字段集合、id/display_name 命名、可选 color/scene、禁止 max_children 落字段或派生值不写回。
  - Suggested ADR: `/architecture-decision MonkeyKind Resource and Catalog Schema`
  - Domain: Data
  - Engine Risk: LOW

- ❌ **TR-drag-snap-008** — `design/gdd/drag-and-snap.md` → 拖拽与吸附 → 迟滞/候选唯 #4 裁定：状态 `_active_port` + 其 `SNAP_EXIT`；`SNAP_ENTER=0.6`/`SNAP_EXIT=0.8` 格；旧 active 若 `d≤其 exit` 且本帧仍可提交则保持（不再比 score）；否则在 `d≤enter` 且 `commit_check.ok` 的候选取最小 `score=d+ANGLE_BIAS·|Δθ|/90°`（`ANGLE_BIAS=0.10` 格；Δθ 仅 TAIL_A/TAIL_B，HAND 恒 0；父中心→吸附位零向量→0°）；无候选=NO_PORT；切换目标沿用旧目标退出半径。

  - Gap rationale: 所有 ADR 无 SNAP_ENTER/SNAP_EXIT 迟滞、_active_port 保持或 score/ANGLE_BIAS 候选裁定的决定；仅 Key Interfaces 提 hover 属 #4。
  - Suggested ADR: `/architecture-decision Drag Snap Hysteresis and Bounds Policy`
  - Domain: Input/Core
  - Engine Risk: LOW

- ❌ **TR-drag-snap-024** — `design/gdd/drag-and-snap.md` → 拖拽与吸附 → 拖出屏幕：位置钳制在可视矩形内并留 0.5 格边距；查询位置=钳制后的可视体位置。

  - Gap rationale: 所有 ADR 均无拖出屏幕的钳制、0.5 格边距，或查询位置取钳制后可视体位置的任何决定。
  - Suggested ADR: `/architecture-decision Drag Snap Hysteresis and Bounds Policy`
  - Domain: Input/Geometry
  - Engine Risk: MEDIUM

- ❌ **TR-chain-fall-003** — `design/gdd/chain-break-and-fall.md` → 断链与坠落 → 坠落集合 = 断点关节 `child` 下方整棵子树（含其中节点与关节）；`node_ids` = 断链帧实时 DFS 前序、不重复、不引用历史数组、不含断点以上；断点以上链条保持可见/受力；`#5` 已同帧标 BROKEN 并置 break_pending。

  - Gap rationale: 所有 ADR 未定义 node_ids 为断链帧实时 DFS 前序、不重复、不含断点以上；仅 architecture.md:306 提及，ADR 0 命中。
  - Suggested ADR: `/architecture-decision Break Projection and Fall Presentation Policy`
  - Domain: Data/State
  - Engine Risk: LOW

- ❌ **TR-chain-fall-013** — `design/gdd/chain-break-and-fall.md` → 断链与坠落 → 入水数值：`v=g_eff×t_fall`；`r_splash=clamp(0.4+0.15×v,0.4,2.4)` 格；粒子数 `n=clamp(round(12+6×v),12,48)`（旧 dust 分支已删）。

  - Gap rationale: 所有 ADR 无 splash 半径/粒子数（r_splash=clamp(0.4+0.15v,0.4,2.4)、n=clamp(round(12+6v),12,48)）或 0.15s FX 与归位①并行、不进判定钟的决定。
  - Suggested ADR: `/architecture-decision Break Projection and Fall Presentation Policy`
  - Domain: FX/Geometry
  - Engine Risk: LOW

- ❌ **TR-chain-fall-014** — `design/gdd/chain-break-and-fall.md` → 断链与坠落 → 屏幕震动只在 FX 层：`amp_px=min(SHAKE_AMP_MAX,1.5×sqrt(subtree_node_count))`，上限 8px、时长固定 0.4s、ease_out；只位移 FX 层，**不改 Camera2D 的 position/zoom**（#1 SL4 相机一关零运动）；默认开启、无障碍可关（amp=0 时其余表现不变，构图逐字段不变）。

  - Gap rationale: 无 ADR 提 SHAKE 幅度 1.5√n/上限 8px/0.4s/只移 FX 层不改 Camera2D，或无障碍 amp=0；仅有 ADR-0007 G10 的一般表现只读原则。
  - Suggested ADR: `/architecture-decision Break Projection and Fall Presentation Policy`
  - Domain: FX/UI
  - Engine Risk: LOW

- ❌ **TR-fail-restore-012** — `design/gdd/fail-and-restore.md` → 失败与归位 → 错峰：`N = FallFinishedEvent.node_ids.size()`，`RUN_DURATION = 0.3`，`STAGGER_MAX = 0.06`；N≤1 → STAGGER=0，否则 `min(STAGGER_MAX, max(0, P3 - RUN_DURATION) / (N-1))`；`t_start_i = i * STAGGER`；必须 `(N-1)*STAGGER + RUN_DURATION ≤ P3`；N=0 不发跑者、不除零、P3 仍 0.6s；tap 后 STAGGER/未结束 RUN 同乘 k。

  - Gap rationale: 无 ADR 决定 STAGGER=min(.06,max(0,P3-.3)/(N−1))、N≤1/N=0 的错峰与除零保护；ADR-0001 只固定 P3=360 子刻。
  - Suggested ADR: `/architecture-decision Restore Timing, Star Aggregation and Fixed Scoring Constraints`
  - Domain: Timing
  - Engine Risk: LOW

- ❌ **TR-fail-restore-029** — `design/gdd/fail-and-restore.md` → 失败与归位 → 体检不在当前契约内：#10 不产生体检标记、不请求 #20、不占每日 5 次配额；Q1 未决不实现；旧 `CHECKUP_AFTER` 不属旋钮。

  - Gap rationale: 8 份 ADR 未对体检、#20 请求、每日 5 次配额或旧 CHECKUP_AFTER 的排除作决定。
  - Suggested ADR: `/architecture-decision Restore Timing, Star Aggregation and Fixed Scoring Constraints`
  - Domain: Scope
  - Engine Risk: LOW

- ❌ **TR-stars-results-015** — `design/gdd/stars-and-results.md` → 星级与结算 → F4 幕内星级和：`stars_sum(act) = Σ best_stars`（只统计 #6 已打包关卡，缺 best_stars 按 0）；`level_count == 0 → ratio = 1.0` 除零保护；`stars_ratio = Σ / (3 × level_count)`；#11 仅提供原始和 + guarded ratio，解锁最终判定 #18。

  - Gap rationale: 无 ADR 决定 #11 F4 幕内 best_stars 求和、缺项按 0、level_count==0→ratio=1 的保护及 #18 解锁分工。
  - Suggested ADR: `/architecture-decision Restore Timing, Star Aggregation and Fixed Scoring Constraints`
  - Domain: Stats/Progression
  - Engine Risk: LOW

- ❌ **TR-stars-results-018** — `design/gdd/stars-and-results.md` → 星级与结算 → 固定常量 / 无数值旋钮：`STAR_2_MARGIN = 1`、`DECOY_CAP_STARS = 2` 不可调，改需先回写 02 §5.9.1 与 #6；面板延迟、动画时长归 #13 的旋钮。

  - Gap rationale: 无 ADR 决定 STAR_2_MARGIN=1 与 DECOY_CAP_STARS=2 为固定不可调常量。
  - Suggested ADR: `/architecture-decision Restore Timing, Star Aggregation and Fixed Scoring Constraints`
  - Domain: Config/Core
  - Engine Risk: LOW

- ❌ **TR-scene-level-004** — `design/gdd/scene-and-level-structure.md` → 场景与关卡结构 → 安全区与可玩带：顶部 HUD 带 1.5 格；`usable_bottom=water_y+0.6`、`usable_top=water_y+h_v−5.1`、`band_height=h_v−5.7`（基准 9:16→13.5 格）；水面距底 3.6 格；底部 UI 带 0–3.0 格（只放猴山、栖架、必要按钮）；中央可玩带不得放常驻 UI；高屏时上界随 `h_v` 放宽。

  - Gap rationale: 无 ADR 规定 usable_bottom/usable_top/band_height、顶部 HUD 1.5 格及底部 UI 3.0 格的安全区与可玩带。
  - Suggested ADR: `/architecture-decision Viewport Safe-Area and Playable Band Budget`
  - Domain: Geometry/UI
  - Engine Risk: MEDIUM

`LOW` means pure deterministic policy/data with no unresolved engine dependency in the reviewed slice. `MEDIUM` marks rules that depend on real viewport/safe-area, pointer coordinates, layout or accessibility evidence and must be verified on a real window/device. No GAP in this pass is rated `HIGH`.

---

### Cross-ADR Conflicts

**Unresolved conflicts: none.** The first independent pass reported **2 blocking conflicts and 7 warnings**. ADR-0015 (accepted by the user on 2026-12-22) and the coordinated local errata closed them; all nine ADRs remain Accepted and no unresolved contradiction remains.

| Found | Resolution | State |
|---|---|---|
| Input entry names differed (`enqueue_input`, `handle_intent`, `handle`) and ADR-0001 said all input runs in the tick/FIFO, while Approved #4 requires real-delta PRESSED/spring behavior and a release-time commit. | ADR-0015 makes `AttemptCoordinator.on_pointer(event)` and `handle(intent)` the only public entries. Pointer motion/press timing belongs to #4; a successful release commits and its #9 entry A check runs in that real-time call stack. Only durable clocks/ticks stay fixed. | Resolved by ADR-0015 |
| #5 signatures and duty conflicted: IDs versus objects, `is_legal` taking on occupancy/single-parent checks in one ADR, `checked` apparently allowing #5 to skip mandatory post-commit evaluation. | GDD object/DTO signatures are canonical: `can_pick(node)`, `is_legal(port, kind)` is the pure `accepts` prefilter, and `commit_check(parent, piece, port, replacing_joint=null)` is the completeness check. A non-null passed `checked` avoids only a second decision; success still increments version, runs `evaluate_all`, refreshes windows and then performs real-time entry A. | Resolved by ADR-0015 |
| Tick cargo: ADR-0001 text says no real delta reaches gameplay and ADR-0006 places entry A inside the tick; ADR-0002/0006 use `t`/`tick` while the architecture still used `dt`; callbacks and `FrameRef` fields drifted. | `logical_tick(t)` = #5.tick_windows → #8.on_break/tick_fall → #19 timeout slot → #10.tick_restore → TickReport. Entry A alone is real-time. #4.observe_input_lock() runs in the same stack after any lock-changing step; `on_attempt_reset()` preserves held raw contacts. `tick_restore(t)`, `tick_fall(t)` and `FrameRef{run_id, frame}` are the canonical names. | Resolved by ADR-0015; architecture synced |
| BOM: Approved #6 R8 strips at most one leading UTF-8 BOM before validation, while initial ADR-0004 rejected it as D1 failure. | ADR-0015 records strip-exactly-one-BOM, content offsets from the original input (content begins at byte 3 after a BOM), second/mid BOM invalid, canonical output without BOM. | Resolved by ADR-0015; no GDD edit |
| API/type drift: `JointEval.band` was StringName in architecture but int in #3; `preview_ratio` returned an undefined PreviewRatio; `offline_structural_check` used an obsolete signature; callbacks had extra arguments. | Architecture now matches GDD/ADR: `band: int`, `preview_ratio(...)->Dictionary` with the eight named keys, `offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck`, #7 callbacks take `node_id` only. | Resolved in architecture and local ADR notes |
| Dependency graph showed false cycles 0001↔0002 (and paths through it). | The `Depends On` row of ADR-0001 contained explanatory prose naming ADR-0002; it is now literal `None`, with the explanation in Ordering Note. Actual edges are unchanged. | Resolved; graph is acyclic |
| Canvas API attribution: ADR-0003/0008 and the architecture named `CanvasItem.get_final_transform`/`get_screen_transform` for world inversion. | Correct APIs: `Viewport.get_canvas_transform()`, `CanvasLayer.get_final_transform()`, `CanvasItem.get_global_transform_with_canvas()`. The probe-confirmed formula has no `get_screen_transform` dependency. | Resolved in ADR-0003/0008, architecture; same probe evidence |
| Earlier ADR-0015 draft routes the locked-period restore tap through `handle`, loses `replacing_joint` for reattachments, and did not cancel a held gesture when #19/#8/#10 raises input lock inside a tick. | Before acceptance, the tap is #4-only via pointer handling; `replacing_joint` is `joint_of(dragged)` for reattach or null; #4.observe_input_lock cancels on the rising edge in the same stack and #7 receives one `record_drag_canceled(node_id)`. | Resolved before acceptance; read-only PASS |

No Reflexion Log append was made: `docs/consistency-failures.md` does not exist, and the skill forbids creating it.

### ADR Dependency Order

`node .dsh/scripts/adr-dep-graph.mjs` reports **ADRs: 9, edges: 17, cycles: none**. A valid topologically sorted implementation order is:

1. **ADR-0001** — Fixed-Tick Attempt Runtime and Ordered Dispatch (no dependencies)
2. **ADR-0003** — Coordinate, Port and Geometry Authority (no dependencies)
3. **ADR-0008** — Godot 4.7.1 Physics/Canvas Capability Verification (no dependencies)
4. **ADR-0002** — Authoritative State Ownership and Immutable Snapshots (depends on 0001)
5. **ADR-0004** — Level Content Pipeline, Strict Parsing and Offline Validation (depends on 0003, 0008)
6. **ADR-0005** — SaveStore Atomic Persistence, Recovery and Schema Migration (depends on 0001, 0002)
7. **ADR-0006** — Attempt Lifecycle Gates, Win Settlement and Failure Data Clear (depends on 0001, 0002, 0003)
8. **ADR-0007** — Scene Composition, Input Routing and Presentation Boundary (depends on 0003, 0008)
9. **ADR-0015** — Attempt Input Ordering and Interface Reconciliation (depends on 0001, 0002, 0003, 0004, 0006, 0007, 0008)

Equivalent orders are allowed where dependencies permit. **Unresolved dependencies: none. Cycles: none.** ADR-0005 also benefits from 0004 in workflow, but its formal dependency row does not require it; that is not an unresolved edge.

### GDD Revision Flags

**Flagged: `design/gdd/level-data-and-validation.md` (#6), implementation path example only.** R7’s command example assumes `--path .` from a repository whose Godot project is at the root. In this repository `project.godot` is under `godot/`; the wrapper must be invoked from the repository root and pass `--path godot` (the wrapper and ADR-0004 fix this boundary). The canonical `data/levels/...` requirement is mapped to `godot/data/levels/...` in implementation docs; no schema, validation code, formula, threshold or acceptance criterion changes. GDD remains unedited pending its owner.

No other Approved-GDD assumption conflicts with verified Godot 4.7.1 behavior. The BOM edge was a contract mismatch resolved by accepted ADR-0015, not a GDD revision. Rounding, tick, geometry, win/break priority and persistence invariants retain their approved semantics. Real-device verification gaps are engine validation concerns below, not verified GDD contradictions.

### Engine Compatibility Issues

- **Pinned environment:** Godot 4.7.1.stable.official.a13da4feb, GDScript 4, Godot Physics 2D, Compatibility (`gl_compatibility`). `godot/project.godot` uses a 1080×1920 design viewport with 540×960 override, `canvas_items` stretch, portrait orientation, `emulate_touch_from_mouse=true`, `physics_ticks_per_second=120`.
- **Probe evidence, not a full-device test:** 11/11 probe processes exit 0 on macOS 4.7.1 headless under the project’s `docs/engine-reference/godot/probes/4.7.1/RESULTS.md`; logs and runnable project are alongside it. Confirmed: 120 Hz `_physics_process` delta = 1/120 (wall-clock is faster headless, so tests count physics frames), Tree.paused/ALWAYS behavior, Area2D pick mask/shape/RID exclusion, one-physics-step visibility after add_child, PinJoint2D global anchor/relative paths/softness=0 release, RigidBody2D mass/gravity/sleep basics, World/Canvas inversion, strict-JSON problems in native `JSON`, InputEvent.device defaults, absence of built-in 2D soft body, and GodotPhysicsDirectSpaceState2D.
- **Canvas attribution corrected:** use `Viewport.get_canvas_transform()`, `CanvasLayer.get_final_transform()` and `CanvasItem.get_global_transform_with_canvas()`. Do not use `CanvasItem.get_final_transform()` or `get_screen_transform()` for the world-inversion formula. This is a documentation/API-ownership correction, not a gameplay change; the formula itself matched the probe.
- **Strict JSON required:** native parse accepts trailing commas, leading zeros, duplicate keys and raw control characters, and loses integer-token identity. ADR-0004’s strict pre-gate plus Godot JSON/Float parse (with the accepted D1/D2 split) is required; do not build validator/runtime parsing on `JSON.parse_string` alone. ADR-0015’s one-BOM exception is accepted.
- **Input nuance:** InputEvent.device is not a reliable sentinel (defaults can be 0 for touch/drag); route by event type and use ADR-0007’s single ScreenTouch/ScreenDrag channel. Real window touch, mouse/keyboard dual focus, modal/focus cancellation, #4 timing and gesture feel remain **HIGH / NOT ASSESSED**; ADR-0011 and `/ux-design` are follow-ups.
- **Persistence HIGH risk:** Android/Web FileAccess/DirAccess rename, flush durability, quota and interrupted-write semantics for the #12 W1–W3 protocol were not probed. macOS headless behavior does not prove those platforms. This is an ADR-0013 target-device blocker for any H5/Android release, not a reason to claim the architecture covers it already.
- **Presentation/perf gaps:** 2D has no built-in soft body; a custom GDScript PBD adapter is FX-only (never a judge) under ADR-0008/0012, with stability and performance unmeasured. The 50 µs `evaluate_all` / 5 µs preview budgets, 8 MB H5 first-package budget, 3×3 pile assumptions and Android/Web export remain unmeasured or unverified.
- **No unresolved API deprecation or engine contradiction was found after the corrections above.** The engine audit is a compatibility review of contract wording, not admission that hardware constraints are solved. ADR-0008 verification is limited to its recorded headless probe scope.

### Architecture Document Coverage

- **MVP system coverage: 13/13.** Every Approved MVP system appears in the layer map, module ownership, data-flow/API boundaries and credential boundary; the matrix has all 307 active TRs. The architecture was synchronised to v1.1 after this review (hash above), with corrected DTOs/signatures, data flow 7 for offline validation and --write, end-to-end clock order, and current open questions.
- **Missing systems: none. Orphaned architecture: none.** Non-MVP #14–#20 are named only as deferred boundaries (`ModePort.is_daily_run` is false in MVP); seven Draft GDDs do not contribute coverage rows.
- **Degraded first-pass items resolved:** stale “only 0001/0002/0003/0008 accepted” statements, undefined PreviewRatio/`band` type, obsolete `offline_structural_check`, missing `validate_geometry`/`all_ports`/`can_reach_any`, the missing #8 slot in the tick diagram, and the claim that modules “not yet created” were fixed. The architecture remains **Draft for Review**, not an Accepted decision artifact; only its individual accepted ADRs are normative.
- **Not missing sections:** all ten required architecture sections are present. The 27 GAP + 99 PARTIAL rows are matrix coverage limits, not absent chapter headings or orphan systems. No requirement in the baseline was left without a traceability row.

### Verdict: CONCERNS

**CONCERNS — 0 unresolved blocking conflicts; 181 covered / 99 partial / 27 gaps.** All nine Must/backlog ADRs are Accepted; all 13 MVP systems have a named owner and boundary; no unresolved cross-ADR conflict or unpinned GDD-vs-engine contradiction remains. Coverage is not complete: 99 requirements have only partial accepted-ADR support, 27 have none, and platform/real-input/performance evidence is outstanding. This is **not PASS**.

It is not FAIL: every MVP system has accepted ownership/API boundaries, the GAPs are narrow detail policies within existing systems (not a missing Control/Foundation responsibility), and no blocking conflict remains. The gaps remain mandatory follow-up for a later PASS verdict; they are not waived or silently marked covered.

### Blocking Issues (must resolve before PASS)

**None unresolved.** Historical blocking conflicts are recorded as resolved above. The 27 GAPs and 99 PARTIALs still block PASS, and the high-risk platform/perf/device items need evidence, but the review classifies them as CONCERNS follow-up rather than an open blocking conflict or a missing critical layer boundary.

### Required ADRs

All original Must ADRs **0001–0008** plus reconciliation **ADR-0015** are Accepted; none is still required to be written. The following backlog remains, most foundational first. ADR-0009 is the next cross-cutting decision; the nine **gap-policy candidates** use the `/architecture-decision <title>` suggestions from the gaps above (not numbered, not accepted, and may be merged only if the resulting ADR texts close every listed TR).

| Priority | ADR / candidate | Priority rationale and scope | Current state |
|---:|---|---|---|
| 1 | ADR-0009 Headless Regression, Golden Numerics and Engine-free Test Boundaries | Next cross-cutting deliverable: formal runner/commands/CI, golden numeric and ordering fixtures; turn slice assertions into repeatable regression. | Should; not written. Run `/test-setup` next. |
| 2 | `/architecture-decision Core Load, Window, Supporter and Capacity Policy` | Highest-impact gameplay gap cluster: 4 TRs (013, 014, 015 and moon-reach 007); deterministic formulas must be exact. | Gap candidate |
| 3 | `/architecture-decision Mounting Predicate and Detach Semantics` | Lock/protected/detach edges decide who may be picked and what the old window is. | Gap candidate |
| 4 | `/architecture-decision Pool Stack, Shelf Transaction and Decoy Tell Policy` | Top-only pick, shelf validation/precedence and pool geometry block those same commands; one MEDIUM geometry item. | Gap candidate |
| 5 | ADR-0010 Tuning Constants and Configuration Surface | Resolve fixed acceptance constants vs tunable ranges, @export ownership and versioning; overlaps gap constant policies. | Should; not written |
| 6 | `/architecture-decision HUD and Accessibility Presentation Policy` | User-facing rules, hint eligibility, and real safe-area/touch-target/contrast checks; one MEDIUM risk. | Gap candidate |
| 7 | `/architecture-decision MonkeyKind Resource and Catalog Schema` | Resource/.tres field authority and derived-value prohibition. | Gap candidate |
| 8 | `/architecture-decision Drag Snap Hysteresis and Bounds Policy` | Input scoring hysteresis and half-cell bounds before commit; bounds use real pointer coordinates. | Gap candidate |
| 9 | `/architecture-decision Break Projection and Fall Presentation Policy` | Subtree preview order plus non-gameplay splash/shake FX contracts. | Gap candidate |
| 10 | `/architecture-decision Restore Timing, Star Aggregation and Fixed Scoring Constraints` | Restore stagger/daily boundary and act-sum/scoring constants. | Gap candidate |
| 11 | `/architecture-decision Viewport Safe-Area and Playable Band Budget` | Closes the last scene-level geometry gap and supplies the safe-band input to camera/HUD planning. | Gap candidate |
| 12 | ADR-0011 Pause, UI Dual Focus and Pointer Arbitration | Real window/device evidence for focus/modal/canceled input. | Should; not written |
| 13 | ADR-0012 Soft-Body Presentation Adapter and Performance Budget | PBD FX adapter, budget measurement environment and stability. | Should; not written |
| 14 | ADR-0013 Android/Web Storage Backend Semantics | W1–W3 rename/flush/quota semantics and fallback invariants. | Should; not written |
| 15 | ADR-0014 Explicit Activation of Non-MVP Systems and Mode Boundary | Deferred: only when non-MVP #14/#16/#19 etc. are activated. | Defer; not written |

This report does not treat any Suggested ADR as an existing ADR or approve it. The daily/non-MVP boundary references in GDD #19 are not an MVP scope expansion.

---

**Next steps after this review.** Run `/test-setup` (no `tests/unit`, `tests/integration` or `.github/workflows/tests.yml` exists), then `/ux-design` (no `design/accessibility-requirements.md` or `design/ux/interaction-patterns.md` exists). Those pre-gate gaps are outside this review and must not be waived by offering `/gate-check`. Re-run `/architecture-review` after each new ADR to confirm coverage improves.
