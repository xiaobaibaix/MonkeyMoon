# Review Log — 断链与坠落

> 追加式记录，不要改写历史条目。哈希行由 .dsh/scripts/review-receipts.mjs 解析。

## Review — 2026-12-21 — Verdict: NEEDS REVISION（lead lean 自查；已修订待复审）
Scope signal: M
Specialists: none — review_mode=lean（未委派子代理；未经专家代理复核）
Blocking items: 4 | Recommended: 2
Summary: 按当前权威契约重读全文：h 方向与 h≤0 边界、同帧单断、坠落期无锁、BreakEvent→FallFinishedEvent 单线交接、F1–F5 及 AC 已自洽。仍不能 APPROVED：#5 的归位计时/事件收件人未按本稿改，#7 快照缺少链上节点回池归属，#2 仍有旧的“只断最深”规则，#4 仍写断链演出锁定。
Prior verdict resolved: Partially — 本稿内旧矛盾已修；#5/#7/#2/#4 跨文件项未收口
Findings:
- [BLOCKING] 跨文件 #5 归位钟: design/gdd/mounting-state-machine.md:95 仍写“进入归位 1.8s”，:180-184 的 F7 t_restore=min(1.8, elapsed+0.5) 没有说明起点；本文 :69 与 design/gdd/fail-and-restore.md:27 规定 FallFinishedEvent 后才起 1.8s、含 0.4s ①。若 #5 从 BreakEvent 计时，会把 0.3s slip + t_fall 又算进 1.8s。需 #5 删除/改写 F7，改为只读 #10 的 RestoreState/RestoreFinished。
- [BLOCKING] 跨文件 BreakEvent 收件人: design/gdd/mounting-state-machine.md:94 仍写“交给 #8/#10”；本文 R10 :36 说只消费一次且不转发，design/gdd/fail-and-restore.md:27 明说 #10 不从 BreakEvent 起算。请 #5 把 BreakEvent 只发 #8，#10 只接 FallFinishedEvent，否则字面实现会双起归位。
- [BLOCKING] 跨文件归位成员未闭环: design/gdd/mounting-state-machine.md:95,118 期望归位后链上节点回 UNPLACED；但 design/gdd/monkey-pool.md:54-63 的 pile_snapshot/shelf_snapshot 只存池/栖架成员，monkey-pool.md:216 仍以 BLOCKING 指出链上已用节点如何回池/回架未定义。本文交给 #10 的 node_ids 目前无下一跳处理者。需 #5/#7（lead 裁定）写清 ⑤ 后节点归属再复审。
- [BLOCKING] #2 仍留旧同窗多断规则: design/gdd/monkey-data-model.md:77 仍写“同窗多越界=级联断链……只断最深……见 #8 R11c”。本文已无 R11c，R8:34 与 #5 R8（:93）要求同一 tick 按 (window_left 升序, depth 升序) 只断第一个。该句会引导出相反的最深优先/级联实现，需改为引用 #5 R8。
- [RECOMMENDED] 跨文件 #4: design/gdd/drag-and-snap.md:249 仍写“锁定态（归位/断链演出）”，:346 只写 return 没写上升沿取消；本文 R9 :35/:75 与 Edge :136 明确坠落期无锁、只有 BROKEN 取消。请 #4 与 design/gdd/fail-and-restore.md R8 一起收口，避免实现成断链即锁。
- [RECOMMENDED] #4 R9 的取消措辞: design/gdd/drag-and-snap.md:95 把取消挂在“BROKEN / 视觉脱手帧”上，而本文 :35 写“收到 BROKEN 时取消”；需统一到同一触发帧（detached 事件），以免同一次断链出现两次回原位。

Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md e40a2f597dcf3fe5afa3d0e7948d4514db715b71
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（三轮 lean 自查；收尾复审）
Scope signal: M
Specialists: none — review_mode=lean（未委派子代理；未经专家代理复核）
Blocking items: 1 | Recommended: 1
Summary: 按最新 `#5 R13/R14` 及已落地的跨文件修订复核：本稿 R1–R13、F1–F5 与 11 条 AC 自洽，`#5/#7/#16` 旧缺口闭合，`#4` 已统一输入锁来源并改写 AC15/AC21。仍不能 APPROVED：`#2` 仍把位置态 `Restoring` 的写者归 `#5`，与本稿 R3 和 `#5 R14` 冲突。
Prior verdict resolved: Mostly — 上轮 `#5` 归位钟、`BreakEvent` 收件人、`#7` 快照成员、`#2:77` 同窗多断与 `#4` 旧 AC 均已修；仅剩 `#2` 的 Restoring 写者。
Findings:
- [BLOCKING] 跨文件 `#2` 写者未归口: `design/gdd/monkey-data-model.md:97` 的位置态表仍把 `Restoring` 的写者写成“挂载状态机”，`:295` 仍列 `#8` 依赖 `Restoring` 状态。`#5 R14` 明确不写 `#2` 位置态，本稿 R3 说归位后的 `Available` 由 `#7` 写；需 `#2` owner 删除该态或把写者归 `#7`，否则 `#5/#7` 出现执行歧义。
- [RECOMMENDED] `design/gdd/systems-index.md:54-56` 仍把 `#8/#9/#10` 标 Draft，且 `#8` 的 Depends On 仅列 `#3/#5`；请 lead 统一为 In Review 并按本稿 Dependencies 更新。
Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md bc95d5cef7ec759e15ac85495fe0cd3fc7433f04
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（#8 fresh review；当前版本）
Scope signal: M
Specialists: none（lean 主代理自查 + 只读子代理；未经专家代理复核）
Blocking items: 1 | Recommended: 0
Summary: 发现 R11/AC 仍写“拖拽取消、猴子回原位”，过宽于当前 #4 R9/#7 R3/R4：若被拖节点属于本帧 #5 R8 标 BROKEN 的坠落子树（含仅祖先关节断开），#7 必须记 Restoring，绝不写回 Mounted。其余当前交接/时序与 #5/#10 一致。
Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md 05cbac2d614dd401349c0facbdf91f72e77aa578
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（#8 fresh review 第二轮；只读复核）
Scope signal: M
Specialists: none（lean；只读子代理交叉复核，未经专家代理复核）
Blocking items: 1 | Recommended: 0
Summary: R11/AC 取消位置已一致；但 R8 仍是“未中选零窗候选窗口不重置”的无例外旧总则，漏掉 #5 R8/AC24/AC27 同帧一次性 supporter 失效清理例外。
Findings:
- [BLOCKING] #8 R8/边缘/AC 与 #5 R8:114/117 冲突：本轮已选断链使仍有效 T 失去 supporter 时，#5 即使 T 也是未中选零窗候选也会写 T.state=STABLE/0 或 STRAINING+完整新 window_of(T)。且边缘“恰有托举者”漏写 T.state/window 写回。
Snapshot reviewed（只读子代理给出前 8 位，非正式 receipt）: 5a469073
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: NEEDS REVISION（已修订待复审，非批准）
Scope signal: M
Specialists: none（lean 主代理自查；未经专家代理复核）
Blocking items: 0 open after edits | Recommended: 0
Summary: R8/两处边缘/AC/edges 已补 #5 R8 一次性 supporter 失效清理唯一例外（T 可被写 STABLE/0 或 STRAINING+完整新 window_of(T)，即使未中选零窗候选）；坠落时托举者条补写 T.state/window 回写；仍只一单位 BreakEvent、#8 不增写权。#2 规则8同批补例外并置回 In Review（非批准）。待只读复核及用户批准。
Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md 4347162380048f23f4e2f7742fef5190a542ecf3
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: APPROVED（用户明确批准当前版本）
Scope signal: M
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家代理复核；最终为用户明确批准）
Blocking items: 0 | Recommended: 0
Summary: 用户于 2026-12-21 在询问“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9？”后选择“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”。#8 当前哈希获批准。当前 fresh review：R11/AC 取消位置区分非 BROKEN 与 BROKEN 子树（含祖先断）；R8/边缘/AC 的一次性 supporter 失效清理唯一例外及 T.state/window 回写，仍由 #5 单写。
Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md 9338afa8cd63fa932c96b2a68577d5319295982c
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
---

## Review — 2026-12-21 — Verdict: PASS（当前版本 lean 复审通过；待用户批准，仍 In Review）
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读检查代理；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: 触水帧先调 #10.start_restore(evt)，再同帧发 FallFinishedEvent；无开始归位的分支、冻结快照与断链期间禁再次断链/胜利保持。普通胜只说明不调 #10.start_restore，不泛化为不调 #10 的任何 API。gdd8-10 PASS，0 BLOCKER / 0 WARNING。
Prior verdict resolved: Yes — 上轮交接时序、输入锁点位与措辞已闭合。
Findings:
- None.

Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md 6fa6003cc09ebfbb4031aa2822c6f26ac6187dfc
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

Reviewed-Content-Hash: design/gdd/chain-break-and-fall.md fc13956bf9941ee2ddd2f2cd54da507d11f5277f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
