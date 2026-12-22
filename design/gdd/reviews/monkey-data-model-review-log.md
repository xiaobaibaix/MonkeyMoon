# Review Log — 猴子数据模型与图鉴

> 追加式记录，不要改写历史条目。哈希行由 `.dsh/scripts/review-receipts.mjs` 解析；
> 下次 `/design-review` 看到哈希与当前文件不符就会重跑全文评审。

## Review — 2026-12-10 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: none (lean mode — no specialists designated)
Blocking items: 7 | Recommended: 11
Summary: 数值与公式本身可信（与 `02 §14.1` 逐格一致，F1–F8 可复算），但作为“全项目数值唯一来源”的**契约**不成立：字段表与 `03 §4.1` 实存字段不符、F1 的 `Δx` 定义与 `02 §5.6.1` 的质心口径冲突、托举与负载档位没有数据载体、取整纪律会导致伪超载、病猴/诱饵节奏缺失且 `02` 自相矛盾。当天已按用户裁决完成文档侧修订（修订后哈希 `240e7c6cd79feea972cf2ddcc9ee895310701145`），systems-index 状态置 `In Review`，等待独立复审。
Prior verdict resolved: First review
Findings:
- [BLOCKING] Detailed Design / 依赖声明: 声称“字段见 `03 §4.1`”与实存不符——`03` 只有 `max_children / has_tail_port / shear_mult`，本文却用 `hand_anchors / tail_anchors / lift_only / shear_factor`；双尾猴上限两处说法（2 与 3）无裁决。
- [BLOCKING] Formula F1: 与 `03 §5.2` 三处不一致——剪切系数取承重方而非 `joint.child`；`Δx` 用挂点差而非 `02 §5.6.1` 的整段质心；`03` 的 DAG 双父结构没有分摊策略。
- [BLOCKING] Detailed Design / 托举: 托举需要数据载体，但六种猴都不含 `lift_only`；且缺“托举者自身也必须承重（否则免费托举 = 打破 Pillar 1）”“托举者自己也会超载”两条。
- [BLOCKING] Formulas F5 + States: 负载五档只给了 3 个边界，`咬牙` 与 `冷汗` 区间未定义，`惊恐` 无进入/离开条件；`03 §6.3` 又用一条 `1.5` 线与 `(0.7, 1.0] → normal` 的映射，与 `02 §7.1` 冲突。
- [BLOCKING] Formulas: 取整纪律不足以支撑 AC——未规定取整顺序（`Σ w_eff` 先取整还是后取整、`L_eff` 先加系数还是先取整），`floor(x × 10 + 0.5)` 在 `1.15` 上得 `1.1`；与 `03 §5.3` 的 `> allowed_load + 1e-4` 两套规则无优先级。
- [BLOCKING] Interactions / Edge Cases: 病猴与诱饵的联动缺失——投放节奏（`02 §6.2.3` 的 `1–9` vs `§8.6 R6` 的“前 10 关”）、无诱饵规则、`02 §6.3` 既写病猴诱饵又写“不与病猴同关”，三者矛盾；R3 未落实。
- [BLOCKING] Edge Cases: 缺字段校验在 Resource 默认值下不可实现（`@export` 自动填默认值），AC 未指出应在关卡 JSON 源上验证。
- [RECOMMENDED] Formula F1: 算例 `0.8 + 0.25 × 3 = 1.55` 取整应为 `1.6`，文档写 `1.7`；按猴池数 9 写的上限是 `18` 而非 `12`。
- [RECOMMENDED] Formula F1: Output Range `0.0–12.0` 与 §8.5 的猴池（9 只、3 肥 = `18`）矛盾。
- [RECOMMENDED] Formula F5: 比值上限写作 `>1.0–?`；实际设计上限约 `25.7`（`18 / 0.7`）。
- [RECOMMENDED] Formula F1: `β_eff` 的 Source 标成 `data file`；应改为 `calculated`。
- [RECOMMENDED] Acceptance Criteria: 不可测或会假阳性——`grep -q "1.0"`、`fat.tres` 断点无夹具关、“测试任意一对输入”、“长尾猴 anchor/capacity 组合”。
- [RECOMMENDED] Dependencies: `systems-index` 的 `#14 表情与体态` 依赖 `#3/#8`，没有 `#2`（本系统却声明它读本系统）。
- [RECOMMENDED] Detailed Rules: `grip` 归属未声明（与 F1 的猴子承重是两套东西，必须写清）。
- [RECOMMENDED] Formulas: `1 格 = 100 px` 在 `02 §8.5` 已有定义，本文重复定义。
- [RECOMMENDED] Formula F2/F3: `sick` 使普通猴的 `C/w = 3.33 > 3.0`——“病猴仍更省”，若指望玩家避开就得在别处惩罚，需确认设计意图。
- [RECOMMENDED] Formula F2/F3: Input Range 未覆盖病态后的值（`0.67` / `0.24`）。
- [RECOMMENDED] GDD 完整性: 缺 `Player Fantasy` 与 `Tuning Knobs`（`standard` 档为 advisory，非阻塞）。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md e763b7e84d3584bf0b0d0118b81441afb47d846e
Reviewed-Content-Hash: design/registry/entities.yaml 4fc691b2d16571cf9846fd411e39642e8b48a676

## Review — 2026-12-10 — Verdict: NEEDS REVISION（独立复审，workflow 子代理）
Scope signal: L
Specialists: none — 本运行时无 `subagent` 工具，按根 `AGENTS.md` §0 用 `workflow` 起独立上下文子代理代行
Blocking items: 3 | High: 10 | Minor: 8
Summary: 数值表与 02 §14.1 逐格一致、F1–F8 可复算，但三处契约级缺陷使“全项目数值唯一来源”不成立：① 根关节承重主未定，`grip` 与首猴 `C_eff` 两套容量并存，第 5 关（4 只普通猴）在两种读法下结论相反；② 托举只写“目标关节减半”，托举者关节合并公式与被托者定义缺失，03 参考实现等于免费托举；③ R3 的载体不存在——`optimal` 是 int、`solution` 不在 `LevelDef`，AC 的 GIVEN 构造不出来。完整清单见 `design/gdd/reviews/2026-12-10-data-model-rereview.md`。
Prior verdict resolved: 上一轮 7 条 BLOCKING 中，字段表/托举载体/取整纪律/病猴节奏/缺字段校验已修订；F1 承重方向与根关节仍未裁决，本轮升级为 B1。
Findings:
- [BLOCKING] F1 + 依赖声明: 根关节承重主未定；`grip` 与首猴 `C_eff` 并存；`:150` 的 18.0 上限与 `:141`+`:281` 矛盾（应为 19.8）。
- [BLOCKING] 托举: 被托者未定义；托举者关节 `Σ_below(S) + 0.5×L_eff(target)` 未给；03 `raw *= 0.5` 实现为免费托举。
- [BLOCKING] Acceptance Criteria / R3: `optimal` 为 int、`solution` 不在 `LevelDef`；校验器 `find_min_used()` 不过滤 decoy/sick。
- [HIGH] 拖拽几何契约（`hand_anchors` 计数 vs 锚点几何）、F1 的 `x(joint)` 来源、`L` 无公式与消费者、防硬编码扫描 `src/` 空目录、多条 AC 的 GIVEN 不可构造、`entities.yaml` 数值漂移、结构回退无规格、诱饵/病猴校验弱于 02、诱饵与“省了几只”口径冲突、`w≤0`/`C≤0` 未校验。
- [MINOR] F5 上限 25.7 vs 31.1、F1 下限 0.0、得意档瞬态不可判定、`max_children` 2/3 未同步、窗口提前量冲突、`Δx≤10` 无推导、状态字不一致、`data/monkeys.json` 不存在。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md a9de30e80da0a9295528a7d67b38c66eab489bc4
Reviewed-Content-Hash: design/registry/entities.yaml 7779074118b435dd045b2526e28161dd648d3a55

## Review — 2026-12-21 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: none (lean mode — 本轮为主代理自审，未经专家代理复核)
Blocking items: 4
Summary: `Δx` 坐标来源、F6 托举分摊、R3 合法搜索口径、03/registry 同步四处阻塞契约不成立或相互矛盾。已获用户批准修订：关闭 Q2（`x_i=ChainNode.position.x`、`x(joint)=joint.parent_anchor.x`）；统一 `A/L_in/L_eff` 链式托举；R3 改为 `optimal` 整数口径，件集合只在夹具 `solution`；同步 03 §4.1/§5.1–5.3/§9.2 与 registry 范围。
Prior verdict resolved: 2026-12-10 独立复审三处契约缺陷已完成文档修订，本轮重新核对后另列四项。
Findings:
- [BLOCKING] F1 / Q2: `Δx` 的 `x_i` 与 `n.pos.x` 未定义，`ChainNode` 没有 position 字段，跨帧坐标来源不定。
- [BLOCKING] F6 / 托举: #2/#3/#5 的托举分摊不完整且互相冲突：只定义被托链减半，未定义托举者上方关节怎样承接附加负载，也未定义链式托举是否重算 Δx/β_eff。
- [BLOCKING] R3 / Acceptance Criteria: AC 声称 `solution` 或 `optimal` 含诱饵/病猴，但 `optimal` 是整数、件数组只在夹具 `solution`；#6 R5 应排除两类件，无解则 R1 FAIL 且消息含 `no reachable solution`。
- [BLOCKING] 依赖 / registry: 03 仍用 `max_children/has_tail_port/shear_mult` 旧字段，registry F1 上限 12.0、F3 下限 0.2、F8 缺 `+1e-6`、F6 仍写“不递归”；systems-index 状态与 GDD/评审记录不一致。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md d5889e7410ba6c54c83fdd4fe4fb499de86640f3
Reviewed-Content-Hash: design/registry/entities.yaml 3bd492ced2967193edef342202376c97cab4af89

## Review — 2026-12-21 — Verdict: APPROVED
Scope signal: L
Specialists: none (lean mode — 主代理按用户“批准 #2 并继续 #3”的明确选择；此前自审与只读复核，未经专家代理复核)
Blocking items: 0 | Recommended: 0
Summary: 第二轮 NEEDS REVISION 的 4 个阻塞项均已按 #2/#3/#5/#6/#7 的现行契约修复并收口：统一 L_base/A/L_in/L_eff 托举公式；R3 使用 #6 合法搜索口径；F9 静态锚点几何与 Port.normal 补齐；03/registry/systems-index 同步。用户 2026-12-21 明确批准当前版本；批准后状态改为 Approved、计入 1 本已批准。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 2ae4d49741c8b4db97c2047d710c349f959cef4a
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（批准后跨 GDD 同步，待重新确认）
Scope signal: L
Specialists: none（lean 模式；主代理自查，未经专家代理复核）
Blocking items: 0 | Recommended: 0
Status: In Review — 旧 APPROVED 仅覆盖 2ae4d497…/cb9c77c8… 那一版；此后交叉评审修订了本文件的 Player Fantasy、Pillar 指向与 MVP 边界，本轮又同步 #5 R8 多断全序（补 String(joint.id) 升序）和 #3 的负载归属措辞。旧批准不再代表当前内容，故不把它计入 Approved；按设计评审流程回退 In Review，等待用户重新确认当前版本。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 05bf4c72301ecbd36b81a077b3a08a303791503d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（重新确认）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式；主代理按用户明确选择“批准 #2、#3、#4、#5，并继续 #6”；此前自审与只读协查，未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 用户已阅读当前状态并明确批准当前版本（含跨 GDD 后的内容）；#2 重新记为 Approved，systems-index 计入 1 本。旧的 `2ae4d497…` 批准条目为历史记录，仅此次当前哈希生效。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 3eefd10e84b8615311b4403937e8f15f31bb1d4d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#6 复审发现批准后锚点几何阻塞）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读子代理复核，未经专家代理复核）
Blocking items: 1
Summary: #6 AC298 的逐只向下链由 (2,6) 枝端口延伸到中心 (2,5),(2,3),(2,1)…；但获批 #2 F9 把 HAND 放在 (0,+L/2)，而 #4 F7 snap 是 P−(0,L/2)，导致第二只仍吸附到 (2,5)，完全重叠，3/4 只示例的 terminal anchor (2,0)/(2,−2) 均不可达。根因修正在 #2 F9：HAND 是朝下的出端口，offset=(0,−L/2)、normal=(0,−1)；#4 F7 的 snap_pose 不动，#3 注释同步。此修改在用户批准后发生，原 APPROVED 失效，状态回退 In Review 待重新确认。
Prior verdict resolved: Yes（旧批准仅覆盖哈希 3eefd10e…；当前版本已不同）
Findings:
- [BLOCKING] F9 HAND 朝上使正常 HAND 链 100% 重叠，#6 R5/AC298 无解；改为朝下出端口并更新表/示例（twintail HAND anchor_pos 改 (100,−80)）及 #4/#3 接触点文案。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 3eefd10e84b8615311b4403937e8f15f31bb1d4d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#6 续审跨 GDD 同步后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 自审，未经专家代理复核）
Summary: 批准后因 F9 几何/接口跨文档同步，内容再次变化；旧审批失效。当前待重新确认，In Review。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 24f68ddd153e54e1730352993269fe1a872077b8
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（当前版本重新批准）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读代理复核；未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 用户明确选择“批准 #2–#6 当前版本，并继续 #7”，按当前内容批准。此批准覆盖本条目所列当前内容哈希；旧批准条目仅为历史。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 21aeed22bb95eb812591eaf88b7448348854b23f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#7 续审跨 GDD 同步后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + 只读子代理复核请求；未经专家代理复核）
Summary: 为闭合 #7 链尖取下缺口，仅同步位置状态表对 Staged/Mounted 离开条件的描述；旧批准仅覆盖旧哈希，内容改变后 Status 回退 In Review，待用户按当前版本重新确认。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 4cd28935820d94ca1672552f54fa30af3389efb7
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — warning 清理后复审待确认（非批准）

- 状态：文档仍为 **In Review**；该记录只是待复审回执，不是 APPROVED，用户尚未确认本版内容。
- 清理：W4：Staged 离开条件只保留“被拖起→Dragging”；R6b 取下只从 PRE_PLACED/Mounted 开始。
- 只读复核（未经专家代理复核）：`gdd7-fresh` / `gdd4-5` 对上一轮修正确认 0 BLOCKING；本轮 warning 文字清理后主代理复核 0 BLOCKING。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md dfedf158f543865718fd94897998e228258c666c
- Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（#8 fresh review supporter 例外同步；非批准）
Scope signal: M
Specialists: none（lean 主代理；未经专家代理复核）
Blocking items: 1 open before edit | Recommended: 0
Summary: 规则8的无例外“其余窗口不重置”与 #5 R8/AC24/AC27 的一次性 supporter 失效清理冲突；已补唯一例外（仍有效 T 可写 STABLE/0 或 STRAINING+完整新窗口，含 T 是未中选零窗候选），仍只有 #5 写状态且仅一单 BreakEvent。内容已改，旧批准无效，Status In Review 待重新批准。
Findings:
- [BLOCKING，已修订] 规则 8 无例外与 #5 R8:114/117 不一致。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 98e0338448cba41bab135149ee2f6af21d44f4f2
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（supporter 例外后的残留半句已清；非批准）
Scope signal: M
Specialists: none（lean 主代理；未经专家代理复核）
Blocking items: 1 open before edit | Recommended: 0
Summary: 只读复核发现补例外后的同一句仍写“后续帧逐段掉”，与 #5 R13 break_pending 冻结（直到 R14 RestoreFinished/reset_attempt）冲突。已改为“断链挂起期间不再断第二个关节，直到 #5 R14.RestoreFinished 或 reset_attempt”，其余例外保留。#8 reviewer 确认 #8 0 blocker。本稿仍 In Review，旧批准不覆盖当前哈希。
Findings:
- [BLOCKING，已修订] #2 规则 8 残留“后续帧逐段掉”。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 6e8489d1808eb8a4d12e83fea741d94cdfd371a0
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: APPROVED（用户明确批准当前版本）
Scope signal: M
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家代理复核；最终为用户明确批准）
Blocking items: 0 | Recommended: 0
Summary: 用户于 2026-12-21 在询问“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9？”后选择“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”。#2 当前哈希获批准。规则8同帧多断补上 #5 R8 一次性 supporter 失效清理例外，并删除旧“后续帧逐段掉”，改为挂起期间直到 #5 R14.RestoreFinished/reset_attempt 不再断第二个关节。
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 7b96d1fef376e03c05dfada278302b57ed549fb9
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
