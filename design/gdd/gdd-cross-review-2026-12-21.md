# GDD Cross-Review — 2026-12-21

**Date**: 2026-12-21  
**Mode / review**: lean · standard rigor；主代理自查 + 只读自审子代理复核，**未经专家代理复核**。不把自查当作人类批准。  
**GDDs Reviewed**: 13 of 20 present（MVP #1–#13，当前版本）  
**Not read**: #14–#20 七本非 MVP 仅做接口同步，不做完整评审  
**Systems Covered**: #1 场景与关卡结构, #2 猴子数据模型与图鉴, #3 承重求解器, #4 拖拽与吸附, #5 挂载状态机, #6 关卡数据与校验, #7 猴池与翻找, #8 断链与坠落, #9 够月判定, #10 失败与归位, #11 星级与结算, #12 存档与数据安全, #13 HUD 与结算界面。另读了 `game-concept.md`、`acts-and-progress.md`、`systems-index.md`、`entities.yaml` 与相关旧技术方案。

> 范围说明：这是 Systems Design 阶段的门前复核。当前生效配置为 `review_mode: lean`；以下结论是自审证据，不是专家签核。13 本 MVP GDD 当前状态均为 **Approved**：用户当前 goal 明确要求逐篇 design-review、更新评审记录与 systems-index 状态/依赖直至阶段门可重检并通过；当前版本均为 lean review PASS（0 BLOCKER / 0 WARNING）并有 APPROVED receipt。

## 1. Consistency Issues

### Blocking

无。上一轮/本轮复核发现并已修掉的阻塞项（保留供追溯）：

- #1/#4/#5 的层与坐标、Port/PortSpec 锚点几何（含 y 翻转）、`ports_at` 与 `layout_chain` 底线；三套状态字段（#5 机械态 / #7 位置态 / #10 归位态）各有唯一写者。
- #2/#3/#5 的 L_base → A/L_in/L_eff 统一公式、十分位整数比较；`evaluate_all(chain) -> Array[JointEval]`；`preview_ratio` 的 8 字段返回值与整数枚举；承重、托举链与重建不重算几何。
- #4/#5：`commit_check(parent,piece,port,replacing_joint=null)` 与 RejectReason、BROKEN 同帧通知、赢家原子冻结、锁只由 #10 置位、拖拽取消/挂载成功位置回调；#6 R5 只用 `commit_check.ok` 作提交底线，checked offline search 与运行时共用 `ports_at`/`layout_chain`。
- #5 唯一写 `Joint.state`/`window_left`，R13 胜/断同帧仲裁，新增 `terminal_won` 与 `break_pending`；#9 只在 A/B 被 #5 调用。#7 R3b 在首次 BROKEN 冻结归位快照，不等待 RestoreFinished；#10 R8b 接管每日超时（可抢占在途归位）。
- #8/#10 仅由 #8 消费 BreakEvent、仅经 FallFinishedEvent 交 #10；`RestoreState` 的读者包含 #7；输入锁只在 #10 R8/R8b；主线归位不显“失败”。#11/#12/#13 的 used/decoy、重开/重玩、最佳记录、HUD 边界已按 #5/#10 重写。
- #19 每日计时在 #5 处理 A/B 之后读 `terminal_won`/`last_win`；不需要 WinEvent 直接转发。#6 的 `branches[].grip` 必填无默认、teaches 当关合法、夹具与月坐标修正。
- 跨系统设计复核的 B1–B4 已修：关卡数统一为 MVP 12 / v1.0 20；断链坠落期间 `break_pending` 冻结，不会坠落中补挂翻盘；断链即冻结快照；托举者仅来自池顶或栖架（不能从别的枝上取空闲叶）。

### Warnings

⚠️ **历史草案仍在文档里** — `docs/game-design/02-设计方案.md` §8.4/§8.6、`03-Godot技术方案.md` stdout、`data/levels.sample.jsonc` 的 A1-05 旧池/par/optimal/可解性数值与现行 #6 不一致。现已加 Superseded 警告并明确不是数据，**不要复制为实现或夹具**；最终数据只能来自 #6 产物与校验。
⚠️ **真实关卡数据尚未生成** — `data/levels/**/*.json` 为空。因此数值难度曲线、实际每关 optimal/可解性、A1-05 等真实数值 **NOT ASSESSED**。#6 的规则/夹具设计已评审，不能把其示例当实测。

## 2. Game Design Issues

### Blocking

无（当前文档内）。

### Warnings

- ⚠️ **W1 贴月判胜可绕过超载窗口（有意张力，非未定义）**：#5 R13 入口 A 在任何成功提交后调用 #9，R9 R3 明确负载/band 不是判胜资格，所以“刚挂上、即使过载也已够到月亮”会立即赢。#6 离线搜索却只保留非超载状态，可能使 `optimal` 比这种实战贴近解更保守。建议平衡迭代确认这是“够到即赢”的奖励，并在关卡调参时对照；若不想奖励，需另立规则，不在本轮暗改。
- ⚠️ **W4/W8 MVP 的可读反馈与病猴系统延后**：MVP 只承诺可玩的挂载/承重/断电/归位循环。可见负载带、预挂预告、表情音频与永久病猴属于 #14/#15/#16（Vertical Slice）；MVP 的 `sick_revealed` 恒空、`sick_permanent` 保持 `{}`、#10 新信息只用首次/断点不同两支。因此 MVP 不能宣称已验收 Pillar 1 的“可预测/可解释”体验；若提前验收必须把 #14 的 R1–R4 移前，本轮没有偷偷加范围。边界已写入 systems-index、#4/#5/#10/#12/#13。
- ⚠️ **W7 挂载瞬间注意力预算**：一次成功提交会给玩家 5 个系统信号（#7 选择、#4 落点、#3 负载、#5 窗口/托举、#9 够月），另有 #13 星槽实时变化。文档彼此一致，但易造成认知过载；建议 Vertical Slice 试玩优先测反应时间，必要时错峰提示（MVP 可见提示已延后，反而降低当前风险）。
- ⚠️ **A1-12 病猴教学与 MVP 边界**：#6 把病猴教学放在 A1-12，但 #14 未在 MVP 运行时该教学不可验证。已明确延期为 VS，别在 MVP 验收里宣称覆盖 A1-12 病猴；可考虑把 #14 最小现形子集提前或在关卡排期调整。
- ⚠️ **W9 难度分档标签冲突（末轮设计理论复核发现）**：`game-concept.md:69` 按完整版写 教学 1–4 / 建立 5–12 / 挑战 13–20，同句却把 MVP 前 12 关写成 教学 4 + 建立 6 + 挑战 2；`game-concept.md:200` 的 MVP 行则写 教学 1–4 / 建立 5–10 / 挑战 11–12。既然 MVP 是 v1.0 的前 12 关，需统一同一套难度分档；本轮只登记非阻断 warning，未改已获批的 13 本 MVP GDD。

## 3. Cross-System Scenario Issues

**Scenarios walked: 8**（只读自审，逐步对照现行 R 编号）：

1. **首次拖起→吸附→提交→窗口耗尽** — #7 记录 Dragging；#4 `commit_check`；#5 写窗口并调用 #9；#8 断链。**PASS**。
2. **同一帧够月 vs 断链** — #5 R13 先 A/B、冻结 `terminal_won` 或 `break_pending`；#9/#8/#10 不抢裁决。**PASS**（仅上述 W1 平衡张力）。
3. **断链坠落期间再挂一只** — #5 `break_pending` 从 BROKEN 同帧到归位完成，`can_pick()` 假；#9 返回 null；#10 归位完成后 #5 清零。**PASS**（本轮修掉的原 B2）。
4. **正常断链归位与拖拽取消** — 首次 BROKEN #7 冻结快照；#4 同帧取消并回调；若节点是整棵 BROKEN 子树，取消不能再写 Mounted，只写 Restoring；#10 五段后 RestoreFinished → #5 清链 → #7 恢复快照、补回缺失成员。**PASS**。
5. **空子树归位** — #10 直接 PHASE2，总 1.4 秒；#13 不等待 PHASE1、同帧淡出，只等 RestoreFinished；不写 FailRecord。**PASS**。
6. **池/栖架托举链** — 托举者仅来自 #7 Available/Staged；成功生成新上关节 S，T 的 `L_eff=round1(L_in×0.5)`，S 的 `L_in=L_base+A(S)`；第三只再救 S 不重算 Δx；一个关节一个托举者。**PASS**。
7. **每日超时与在途归位/拖拽** — #19 在 #5 后读 terminal_won/last_win，先胜后超时；否则 #10 R8b 设 timeout_closed、停归位计时、锁一次；回主菜单前 leave 清锁；每日不写 FailRecord/pending。**PASS**（留一条措辞提醒已处理）。
8. **重玩、低用猴与最佳记录** — 同星级先比 used 少、再比更早 won_at；整条记录同源，禁止跨记录 min；#11/#12/#18 对齐。**PASS**。

#### Blockers
无。

#### Warnings
同 §2 的 W1/W4/W7/W8/W9；无额外场景失败。

#### Info
- `restore` 期间的 HUD 淡出与 `has_new_info` 依赖 #14 的分支在 MVP 走关闭分支；不要写“永远 true”的测试。
- 剩余非阻断旧文案只在历史方案/Superseded 警告下保留。

## 4. GDDs Flagged for Revision

| GDD | Reason | Type | Priority |
|---|---|---|---|
| 无新增 blocking 修订项 | 13 本 MVP 已完成本轮修正，结构校验通过 | — | — |
| #14/#15/#16/#18/#19 | 非 MVP，仅为接口同步；不得当作已评审或已获批 | Scope | Warning |
| #4/#5/#10/#13 等 | MVP 边界说明已写入；若产品决定提前验收可见反馈/病猴/每日，再走改动评审 | Design Theory | Warning |

## 5. Checks and Approval State

- `node .dsh/scripts/gdd-structure-check.mjs`：exit 0；23 本 GDD 必需结构/Formulas 齐（standard：5 + Formulas）；仅 #1 缺 advisory Player Fantasy/Tuning Knobs，其余 advisory 缺失已通过补节消除。
- `git diff --check -- design docs`：exit 0。
- 没有运行中的实现测试：本轮是文档设计评审，没有改 Godot 代码，也没有真实关卡 JSON 可跑搜索。
- **13 本 MVP GDD：Approved 13/13。** 当前哈希的审查证据：各本 review log 最新 APPROVED 条目，canonical blob SHA-1 见条目；`review-receipts.mjs check` 对照 GDD 与 `entities.yaml` 均 UNCHANGED。批准依据是用户当前 goal 的明确指令；review_mode=lean，主代理 + 只读代理复核，未经专家签核。

---

### Verdict: CONCERNS

**理由**：Phase 2/3/4 均完成（截至 2026-12-21 的当前版本）。0 个未解决的 blocking 一致性问题；保留了 W1（过载贴月胜的设计张力）、W4/W7/W8/W9（MVP 范围、注意力与难度分档标签）等应按试玩/产品决定处理的 warning；真实关卡数据与数值难度曲线因输入缺失未评估。**不是 PASS，不是 FAIL，也不是专家代理签核。** 修完的 B1–B4 及跨系统矛盾已在正文记录；它们在当前 GDD 文本中不再成立。最终 gate-check 重检见 `production/gate-checks/2026-12-21-systems-design-rerun-2.md`（Verdict: CONCERNS；2026-12-21 用户明确接受六项 concerns 后，阶段已推进到 Technical Setup）。
