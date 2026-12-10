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
