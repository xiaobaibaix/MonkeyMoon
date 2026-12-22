# Review Log — 挂载状态机

> 追加式记录，不要改写历史条目。哈希行由 `.dsh/scripts/review-receipts.mjs` 解析。

## Review — 2026-12-21（续审）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式；主代理自审 + 只读代理复核，未经专家代理复核）
Blocking items: 8
Summary: 当前 #5 的归位顺序、胜局冻结与报告及 #7 位置态回调已基本自洽；本轮发现 8 项跨接口/实现阻塞：链版本失效、超时复位无调用者、同帧多断键非全序、冻结谓词未收口、不可达 AC、托举结果写者冲突、`break_pending` 当帧自相矛盾、BROKEN 生命周期冲突。先记录当前版本，再逐项修订。
Prior verdict resolved: 此前 lean 自查的 6 项阻塞已落地；本轮为当前版本续审。
Findings:
- [BLOCKING] 缓存：`#3 R7` 的 `chain_version` 只说明变更时 +1，却未写 #5 为写者；普通挂载/换位/托举后 #5 调 `evaluate_all` 可能命中上一版缓存。
- [BLOCKING] 超时复位：`reset_attempt()` 无调用者；#10 R8b 丢弃在途归位时不会发 `RestoreFinished`，#7 的 `snapshots_frozen` 等尝试级残留无法清理。
- [BLOCKING] 同帧多断：`(window_left 升序, depth 升序)` 同窗同深可并列，不是全序；需追加 `String(joint.id)` 升序并同步引用副本。
- [BLOCKING] 冻结谓词：R13 入口只查 `terminal_won/break_pending`，漏 `timeout_closed/input_locked`；`can_pick` 与 `TERMINAL` 也未收齐四条件。
- [BLOCKING] AC18：括号内“归位演出仍在进行的一局胜局”不可达（`#9 R10` 在 `RestoreState != IDLE` 返回 null，普通胜局不启动归位）。
- [BLOCKING] 求值写者：R7/F5 直接给 `T.L_eff/S.L_in/S.A` 赋值，与 `#3` 的纯求值及“#5 不得自己算 L_eff”冲突；#5 只能写 `supporter`/结构/版本，再用 `JointEval` 读数。
- [BLOCKING] 断链当帧：先置 `break_pending=true` 后禁止写 `Joint.state`/发 `BreakEvent`，与同帧 R8 的 BROKEN 写入/DTO 通知矛盾；需豁免本帧已选定的断链写入。
- [BLOCKING] BROKEN 生命周期：R3/R8 写“立即销毁、不可查”，R14 又在 `RestoreFinished` 删除含 BROKEN 的 Joint；且未明确把坠落子树的所有 `ChainNode.state` 标 BROKEN。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 4ce4724fc896d7df4f613a8d06347ea79e626459e4a18a6e830605990f3ea79d
Reviewed-Content-Hash: design/registry/entities.yaml 1e66a9024e5c2b8fe56002cf4b8fb6e3035f910ffbd485aba08b56f16c2b248f

## 2026-12-21 — 修订后待复审（非批准；SHA-1 回执修正）
Scope signal: L
Specialists: none（lean 模式；主代理与只读代理复核，未经专家代理复核）
Summary: 上一节的阻塞项已按对应修订处理；此处仅追加当前内容与规范 SHA-1 回执，状态仍为 In Review、等待用户确认。此前记录中的 64 位 sha256 不是 review-receipts 使用的哈希格式，不作为有效回执。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 8bbe2897e1706b1e958aa06536186b0bc9b5e26a
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — v5.1，最后一项同帧清理 blocker 修订后待复审（非批准）
Scope signal: L
Specialists: none（lean 模式；主代理 + 只读代理复核，未经专家代理复核）
Summary: 只读复核指出 R8 的托举者失效清理被 break_pending 冻结误排除。已把本帧已选断链直接导致的**一次性托举者失效清理**明确纳入 R8/R13 同帧例外：T 仍有效时清 supporter、chain_version+1、重调 #3.evaluate_all，按新 JointEval 写 T STABLE 或 STRAINING+完整窗口；无第二条 BreakEvent/SUPPORTER_LOST，冻结期内不递减/不判胜/不再断。AC24 扩写并加 AC27。其余 8 项已收口，当前仍 In Review，等待只读确认和用户批准。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 7e8730e30efb52e534b4780fb8c7757fd9d7bbab
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

**v5.2 追加说明（2026-12-21）**：只读复核 CONFIRMED，0 BLOCKER。上节后另明确：T 本 tick 也是零窗候选但未被选中时，本次断链的一次性托举者失效清理优先于“其余候选窗口不重置”——按清后重读 #3 的结果写 T state/window，超载给完整 `window_of(T)`（仍受 break_pending 冻结、不算第二条断链）。R8 主段、托举者 bullet、边缘、AC10、AC24、AC27 同步；最终评审内容哈希以上方 `7e8730…` 为准。状态仍 In Review，等待用户确认；哈希回执不等于批准。

**v5.3 用户批准（2026-12-21）— Verdict: APPROVED**
Scope signal: L
Specialists: none（lean 模式；主代理自审+只读复核 CONFIRMED 0 BLOCKER，未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 8 个续审 blocker、同帧 supporter 失效清理/零窗候选优先级均已修订，read-only gdd4-5 复核 CONFIRMED 0 BLOCKER。用户明确选择“批准 #2、#3、#4、#5，并继续 #6”，批准当前版本；状态 Approved，systems-index 计 Approved。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md cad84161da07fd41689a13b56da7c2efc9dbc991
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — #6 续审同步后：待重新确认（非批准）
Scope signal: L
Specialists: none（lean 模式；主代理自查，未经专家代理复核）
Summary: #6 续审暴露离线搜索不能调用运行时 `commit_check`，并在 #5 R12 补了纯函数 `offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck {ok,reason}`：从零重建森林、不读运行时状态、不判容量/超载；只接受枝条根或已入边子节点为父，占用/环/未挂载/不接受按枚举拒绝，已作为 child 的 piece 不可二次挂载（CYCLE）。同步 #6 依赖与双链（#6 ↔ #5）。内容已不同于上一获批哈希，旧批准失效，Status 回退 In Review。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 17f54e0fe8a07d1228da51f763dd9efebddf6ebc
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（当前版本重新批准）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读代理复核；未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 用户明确选择“批准 #2–#6 当前版本，并继续 #7”，按当前内容批准。此批准覆盖本条目所列当前内容哈希；旧批准条目仅为历史。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 0d14392466a56913daa9fe7b7b19a575815a5fe8
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
## Review — 2026-12-21（#7 续审：已挂链尖取下无写者）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理复核 + 只读子代理交叉检查，未经专家代理复核）
Blocking items: 1
Summary: #7 续审发现 R5 承诺链尖可取下并放回栖架/猴山退款，但 #5 无取下 API/写者；#4 R14 对空栖架直接 shelf_drop 成功即 Staged 且不提交关节，#7 不改机制态。需新增取下事务并明确 #4/#7 顺序、失败取消。内容将改动，原批准失效，状态回退 In Review。
Prior verdict resolved: #6 收口后的批准仅覆盖旧哈希。
Findings:
- [BLOCKING] R5/R6/R11a 与 #7 R4、#4 R8/R14：链尖取下/退款只有承诺和 detachable 谓词，无 detach 入口；旧关节仍在链上时可由 #7 在空槽接受为 Staged，used 未减、端口仍占。须定义 detach_tip 的校验、清理、版本/重算顺序及调用方。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 0d14392466a56913daa9fe7b7b19a575815a5fe8
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4


## Review — 2026-12-21（#7 续审取下链尖事务修订后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + 只读子代理复核请求；未经专家代理复核）
Summary: 已新增 R6b detach_tip 唯一取下事务与 R5 唯一入口；自检修正：被托举的 T（joint.supporter != null）不可取下，因为辅助猴的上关节 S 锚在 T 的 LIFT 锚点，不能清 supporter 留孤立 S。旧批准仅覆盖旧哈希，现已回退 In Review，待用户按当前版本重新确认。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 21637d8295f600b6f447f7abab9b865f5df59236
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（被托举链尖保护守卫补齐后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + gdd4-5 只读复审 blocker；未经专家代理复核）
Summary: gdd4-5 发现 R6b 的 supporter 守卫只在 detach_tip，而 can_pick/commit_check 仍可让被托举 T 换端口重挂。新增 protected(node)（已挂诱饵、有效托举者、正被托举链尖），can_pick 使用它，commit_check 先判 frozen→TERMINAL / protected(piece)→PROTECTED（replacing_joint 非空亦同）；同步 R7、RejectReason 行、#4 R13、AC31、Revision 7/v5.7。仍为 In Review。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md abb84a55429fe37ae47b603d88026aaf251088c8
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — warning 清理后复审待确认（非批准）

- 状态：文档仍为 **In Review**；该记录只是待复审回执，不是 APPROVED，用户尚未确认本版内容。
- 清理：W2/W3：detach_tip 的“当前 Dragging”由 #4 R14 / #7.shelf_drop 调用方保证；失败取消时节点已 BROKEN（含祖先断开）走 #7 Restoring 而非 Mounted。R7/R11a 的 protected 守卫不变。
- 只读复核（未经专家代理复核）：`gdd7-fresh` / `gdd4-5` 对上一轮修正确认 0 BLOCKING；本轮 warning 文字清理后主代理复核 0 BLOCKING。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 43c34987fbcb61ac7c3f6ae5ce7bc072d5075f4d
- Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — 最后一轮复核修订后待确认（非批准）

- 状态：仍 **In Review**；这是最新待复审回执，不是 APPROVED，用户尚未确认当前内容。
- 修订：v5.8：R6b detach_tip 后按旧 state 判断首次超载（旧 STABLE→window_of 初值；旧 STRAINING→保留旧 window；未超载→STABLE+0），新增 AC32。
- 复核：只读 gdd6-7 指出 #5 R6b 的首次超载窗口歧义；lead 修订并补 AC32，已请其只读确认。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md c3cf3c2158dc27abaa133b93f997d95a69fe0cc4
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
- 复核结果（随后回信）：gdd6-7 只读确认 **0 BLOCKER**——新三态更新与 Revision 8、AC32 一致，STRAINING+0 阻断已消除。仍为 In Review，待用户按当前版本批准。

## Review — 2026-12-21 — Verdict: APPROVED（用户明确批准当前版本）
Scope signal: L
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家代理复核；最终为用户明确批准）
Blocking items: 0 | Recommended: 0
Summary: 用户于 2026-12-21 在询问“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9？”后选择“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”。#5 当前哈希获批准。#7 chain-tip detach_tip 的唯一继承/保护、R6b 取下后的三态窗口策略（AC32）、v5.7 protected、R12 offline structural check。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 5e026fe7cd393b184a286da02d3caafde95e922d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#9 fresh lean 续审触发）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读子代理交叉复核；未经专家代理复核）
Blocking items: 2 | Recommended: 0
Summary: #9 fresh review 发现 #5 R7 的托举者子端口禁令无执行点，且 #9 won latch 无重置调用。此次改动使此前用户批准的 v5.8 哈希失效，状态回退 In Review，须重新确认。
Findings:
- [BLOCKING] R7 说托举者 s 不接 HAND/TAIL 子端口，但 R11b commit_check 不检查 parent 是否为 is_supporter(s)，is_legal 仅 accepts(kind)。补只读 is_supporter(node) 与成功分支前 parent(s)→{ok:false,reason:PROTECTED}（#4 现有 PROTECTED 映射为取消、不灰不摇），补 AC。
- [BLOCKING] #9 won latch 清零无调用者（重开不发 RestoreFinished）：补 #9.reset_attempt()，由 #5 R14（RestoreFinished 后）与 #5.reset_attempt() 末端调用一次；覆盖 #10 R1b 与 #19 超时离场，补 AC。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 5e026fe7cd393b184a286da02d3caafde95e922d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#9 fresh 阻断修复后）— 待重新批准
- Verdict: In Review — 已修订待用户确认当前版本（不是 APPROVED）。
- 修订：新增 R11a is_supporter(node)、R11b parent 为有效托举者一律 PROTECTED 零写入、R14/reset_attempt 调用 #9.reset_attempt()、AC33–34、Revision 9。原批准哈希失效。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 8696c9bbcceaa36dfc0145dcf68b93df184ec77d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 只读复核 — 2026-12-21 — CONFIRMED 0 BLOCKING
- Specialists: none — lean 只读交叉复核（未经专家代理签核）；gdd6-7、gdd4-5、gdd9-fresh 各自回信。
- 三项阻断均闭合：#5 R11a/R11b is_supporter 与 parent guard（普通/replacing 都 PROTECTED 零写入）、R14/reset_attempt 调 #9.reset_attempt() 的调用链、#9 合法 TAIL_A 几何。未发现新增 blocker；#4 PROTECTED 映射不变；#10/#19 不直接调 #9。文件仍 In Review，待用户批准。
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 8696c9bbcceaa36dfc0145dcf68b93df184ec77d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
---

## Review — 2026-12-21 — Verdict: PASS（当前版本 lean 复审通过；待用户批准，仍 In Review）
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读检查代理；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: 只读复核确认 is_supporter、R11a/R11b 保护、R6b detach_tip、R13 唯一求解调用点、R14 复位、输入锁三清位点与 reset_attempt 调用者均一致。普通胜不调用 #10.start_restore；仅 #5 R13 在非 frozen 时调用 #9 评估。gdd4-5 / gdd9-fresh PASS，0 BLOCKER。
Prior verdict resolved: Yes — 上轮输入锁与接口矛盾已闭合。
Findings:
- None.

Reviewed-Content-Hash: design/gdd/mounting-state-machine.md cae117362e7dc23c5a0ee2ba62b90e7e5d042fa6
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

Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 4d4c26de5a277ee502a9a3f5ab0e7636da8bfe1f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
