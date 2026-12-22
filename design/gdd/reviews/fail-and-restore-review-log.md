# Review Log — 失败与归位

> 追加式记录，不要改写历史条目。哈希行由 .dsh/scripts/review-receipts.mjs 解析。

## Review — 2026-12-21 — Verdict: NEEDS REVISION（lead lean 自查；已修订待复审）
Scope signal: L
Specialists: none — review_mode=lean（未委派子代理；未经专家代理复核）
Blocking items: 5 | Recommended: 1
Summary: 按当前权威契约重读全文：五段 1.8s / 空子树 1.4s、TAP 只压剩余到 0.5s、attempt/FailRecord、RestoreState 用四段而非节点态、⑤ 写记录→IDLE→解锁→发事件、快照交 #7 自持均已自洽。未过：#4 缺输入锁上升沿取消，#14 无 SickRevealed，#5 仍从断点起钟且把 BreakEvent 也交 #10，#13 未读 has_new_info，#12 还有旧的体检转永久行，#7 快照的链上成员仍无归属。
Prior verdict resolved: Partially — 本稿内计时/重放/记录矛盾已修；#4/#14/#5/#7/#13/#12 同步未完成
Findings:
- [BLOCKING] #4 输入锁上升沿未实现: design/gdd/drag-and-snap.md:95 的 R9 中断清单没有 set_input_locked(true)，:142 仍说锁由 #5/#10 下发，:249 仍把“断链演出”列为锁定态（本文 R8:35 与 #8 R9 都是坠落无锁），:346 的 AC15 只说 return 没说取消进行中拖拽回原位。需 #4 增补上升沿取消并改掉断链期锁定字样；否则 #10 R8:35/:164 打开锁的瞬间可能同时拖拽/落子。
- [BLOCKING] #14 没有 SickRevealed: design/gdd/expression-and-posture.md 全文没有该事件；:31 的 R8 仍写“落地（#8 R5）：扬尘+抖土”，:138 仍写落水/落地事件（#8 已删 dust/落地）。本文 R12:39/:92/:203 依赖每个新信息窗内收到 #14 的 SickRevealed 才能算 has_new_info。需 #14 定义发出点/载荷/每猴每窗幂等，并删旧落地句。
- [BLOCKING] #5 归位钟与收件人仍旧: design/gdd/mounting-state-machine.md:95 在 BreakEvent 后“进入归位 1.8s”，:180-184 的 F7 是 t_restore=min(1.8, elapsed+0.5) 无起点；本文 R1:27 与 F1:98 规定从 FallFinishedEvent 起算且含 0.4s ①。:94 还把 BreakEvent 交给 #8/#10，而本文 R1 明说不从 BreakEvent 起算。需 #5 改为只由 #8 的交接起 #10 的计时并删重复入口，否则会跳过 #8 的 0.3s 滑脱和坠落。
- [BLOCKING] 归位快照的成员未闭环: design/gdd/monkey-pool.md:54-63 的 pile_snapshot/shelf_snapshot 只存池/栖架成员，并自记 :216 仍 BLOCKING；design/gdd/mounting-state-machine.md:95,118 又要求链上节点回 UNPLACED。本文 R2:29 说按断链帧复位并交 #5 自己复位，但链上成员回池/回架未定义；#8 的 node_ids 也没有下一跳。需 lead 裁定 #5/#7 在 ⑤ 后的成员状态与顺序。
- [BLOCKING] #13 不消费 has_new_info: design/gdd/hud-and-results.md:38 的 R14 只写“无新信息时”却不读 RestoreFinished.has_new_info（全文没有该字段），:149 只引 #10 R12；本文 :188/:205 指定 #13 读它。需补输入字段/条件，否则软提示无法实现。
- [RECOMMENDED] #12 仍保留旧体检永久写表: design/gdd/save-and-data-safety.md:88 还写“体检转永久 | #10”的触发者，:218 依赖也写 #10；同文 :32 的 R8 已改成 #14 F4→sick_permanent，本文 R7:34 / R10:37 已撤回体检且不写标记。删旧行可避免多出一个不存在的写者。

Reviewed-Content-Hash: design/gdd/fail-and-restore.md 6cb37645f0d4eec8b05d7a0cbea661d7264f0333
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（三轮 lean 自查；收尾复审）
Scope signal: L
Specialists: none — review_mode=lean（未委派子代理；未经专家代理复核）
Blocking items: 3 | Recommended: 2
Summary: 最新修订后本稿内部自洽：`#5 R13/R14`、`#7` 快照顺序、`#9` 归位门、`#13 has_new_info`、`#14 SickRevealed` 与 `#4` 输入锁已对齐；`#4/#14` 的过期同步句已据实删除。仍不能 APPROVED：`#12` 永久病猴写者/术语仍自相矛盾，`#2` Restoring 写者未归口，`#13 R5` 没写空子树从 PHASE2 起步的 HUD 处理。
Prior verdict resolved: Partially — 上轮 `#4`、`#14`、`#5`、`#7`、`#13.has_new_info` 项已闭合；`#12` 旧词与 `#2` 写者仍在，且新增 `#13 R5` 缺口。
Findings:
- [BLOCKING] `#12` 永久病猴写者冲突: `design/gdd/save-and-data-safety.md:32` 的 R8 仍写通关或退出后转永久并落盘（`#10 R7`），`:88` 的表和 `:218` 依赖又把“体检转永久”归 `#10`。本稿 R7 说 `#10` 不是写者、由 `#12 R8` 自写；R10 已撤回体检。需 `#12` owner 改为 `#14 F4 → #12 R8` 自写并删旧表/旧依赖。
- [BLOCKING] 跨文件 `#2` 写者未归口: `design/gdd/monkey-data-model.md:97/:295` 仍把 `Restoring` 写者归 `#5`；本稿 R13 与 `#5 R14` 都说 `#10/#5` 不写 `#2` 位置态，归位后 `#7` 写 `Available`。`#2` owner 需归口。
- [BLOCKING] `#13 R5` 未覆盖空子树: `design/gdd/hud-and-results.md:30` 仍只写从 `#10` 的五段完成；全文无空子树（无 P1，从 P2 起）分支。本稿 F1/AC9 规定 N=0、无 PHASE1、总长 1.4s，`#13` 必须接受 `PHASE2` 首个 `RestorePhase` 才能把 HUD 置信。
- [RECOMMENDED] `design/gdd/systems-index.md:54-56` 仍是 Draft，`#10` 的索引依赖未含本轮所有新增项；请 lead 统一索引。
- [RECOMMENDED] 本稿 Q1（:255）的免费体检仍与 `02 §5.8.1` 相左，本版明确不实现、待主设计师裁定；不把旧“体检转永久”带回来。
Reviewed-Content-Hash: design/gdd/fail-and-restore.md 66280650529bc481fb855d5f997d498ebcc6c66d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

---

## Review — 2026-12-21 — Verdict: PASS（当前版本 lean 复审通过；待用户批准，仍 In Review）
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读检查代理；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: #10 已统一 timeout_closed 优先拒收迟到 start_restore；level_id 与 source 在受理时冻结；同帧固定同步派发 RestoreFinished #7→#5→#13；主线 #11 的 clear_fail_record、#19 is_daily_run 隔离、每 tick #5 R13→#19 判定→#10 推进、R1c 退出闸门与 #13 R9 依赖均已对齐。gdd8-10 终轮 PASS，0 BLOCKER / 0 WARNING。
Prior verdict resolved: Yes — timeout 入口、通关清记录调用者、每日隔离、退出时源/上下文与派发顺序均已闭合。
Findings:
- None.

Reviewed-Content-Hash: design/gdd/fail-and-restore.md d794678a469b2ca88b8f6188d0bc03ed2d957c0c
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4


---

## Review — 2026-12-21 — Verdict: APPROVED（按用户 goal 指令完成当前版本签收）
Scope signal: L
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: 当前版本 design-review（lean）PASS。按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检）将 Status 更新为 Approved。本次仅改状态与 Approved 头，未改变已复核的规则内容。前一条 PASS 的哈希对应状态头改变前；本条目哈希对应最终 Approved 文档。
Prior verdict resolved: Yes.
Findings:
- None.

Reviewed-Content-Hash: design/gdd/fail-and-restore.md c13cfdb6654a2e5006fa1ffb61f2601717be082b
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
