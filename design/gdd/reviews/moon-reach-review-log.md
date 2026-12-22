# Review Log — 够月判定

> 追加式记录，不要改写历史条目。哈希行由 .dsh/scripts/review-receipts.mjs 解析。

## Review — 2026-12-21 — Verdict: NEEDS REVISION（lead lean 自查；已修订待复审）
Scope signal: M
Specialists: none — review_mode=lean（未委派子代理；未经专家代理复核）
Blocking items: 2 | Recommended: 3
Summary: 按当前权威契约完整重读：F1 的 px→格转换与 (0,1) 退化、半身判定点、REACH_EPS 等号边界、候选端口/PRE_PLACED、托举者排除、used 快照与每 attempt 一次、#10 gate 都自洽并有可测 AC。仍不能 APPROVED：#5 没有普通提交后的入口 A 与一般胜后冻结；下游仍按重排前的规则号/旧输入锁 owner 引用 #9。
Prior verdict resolved: Partially — R8 托举者端口冲突已按 #5/#2 修正；#5 入口与下游旧引用未修。
Findings:
- [BLOCKING] #5 缺一般入口与一般胜后冻结: design/gdd/mounting-state-machine.md:109-110 只在窗口耗尽帧调用 #9；R11b 的 commit_check（:192 起）和 evaluate_all 流程没有“提交成功且同帧求值完成后调 check(now_frame) 一次”的入口 A，也没有普通判胜后的终局冻结。本文 R2:26 与同步项 :160 已明说依赖它；需 #5 补齐，否则唯一胜利条件只覆盖窗口耗尽帧。
- [BLOCKING] 下游仍以旧 R6/R12/R4 语义引用本系统: design/gdd/stars-and-results.md:26,27,84,193 把 #9 R6 当判胜快照（现 R5；R6 是每次尝试至多一次），:42 又写玩法输入由 #9 R4 冻结（本稿 R4 明说不调 set_input_locked；归位锁 owner 是 #10 R8，胜后冻结应归 #5）；design/gdd/audio-system.md:99,149 与 design/gdd/pre-snap-preview.md:87,132 把 #9 R12 当同帧胜负 owner（应 #5 R13）；design/gdd/daily-challenge.md:35,67,79 同时混用 #9 R6 作快照/优先判胜。需各 owner 按本稿编号和唯一裁决者修正。
- [RECOMMENDED] design/gdd/stars-and-results.md:141 的依赖接口清单写 WinEvent（仅 level_id/used/decoy_used/path_tip_id/point/t，R6），漏了本稿 WinEvent 的 path_tip_node_id，也仍标 R6；补字段与引用。
- [RECOMMENDED] design/gdd/systems-index.md:54-56 仍把 #8/#9/#10 列 Draft，:55 的 #9 Depends On 只有承重求解器；应补 #1/#2/#5/#10（本稿依赖章已列），并把 :59 的 #13 下游声明与 design/gdd/hud-and-results.md 的实际引用核对。
- [RECOMMENDED] 本稿 :164 自记 #1 的 Port 字段用世界 px、其它 GDD 用格坐标的换算风险；请 #1 的字段注释回指本稿 F1，或在 #1 明文固定 anchor_pos 的 px 单位与世界→格换算，避免实现直接拿 anchor_pos 与 moon_pos 比。

Reviewed-Content-Hash: design/gdd/moon-reach.md 71e1dbab493c0eade78954548080e15911794cf2
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: APPROVED（二轮 lean 自查；收尾复审）
Scope signal: M
Specialists: none — review_mode=lean（未委派子代理；未经专家代理复核）
Blocking items: 0 | Recommended: 1
Summary: 全文及最新跨文件状态复核：`#5 R13` 的 A/B 调用与同帧裁决、`#5 R14` 的归位重置、`#10` 的 `RestoreState` 门、`#11/#16` 的上一轮引用均已对齐；`F1` 坐标换算、半身判定点、候选排除与 AC1–AC15 均可测。无 BLOCKING；保留一条索引维护建议。文档 Status 仍 In Review，待 lead/用户最终接受。
Prior verdict resolved: Yes — 上轮 `#5` 缺入口 A/终局冻结与下游旧引用均修；本轮删除已关闭的 `#5` 同步句。
Findings:
- [RECOMMENDED] `design/gdd/systems-index.md:54-56` 仍把 `#9` 标 Draft，`:55` 的 Depends On 仍只列 `#3` 而缺 `#1/#2/#5/#10`；`:59` 列 `#13` 为下游但该文无 `#9` 引用。请 lead 统一索引（本文件不改）。
Reviewed-Content-Hash: design/gdd/moon-reach.md 7dbb5d2190751370d8dc38ed30935920b635209d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4


## Review — 2026-12-21（#9 fresh lean 续审）— Verdict: NEEDS REVISION
Scope signal: M
Specialists: none — review_mode=lean（主代理自查 + 只读子代理交叉复核；未经专家代理复核）
Blocking items: 3 | Recommended: 3
Summary: 入口 A/B、WinEvent 字段、同帧胜/断裁决、used 快照与 #19 超时顺序一致；仍有 3 个阻断：托举者子端口的禁令没有 commit_check 执行点、#9 也没有 is_supporter 识别入口；won latch 清零点没有调用者（重开本关不发 RestoreFinished）；F1 数值例用了任何合法端口都产生不出的向量。
Findings:
- [BLOCKING] 托举者子端口：design/gdd/mounting-state-machine.md:101 R7 声称不接 HAND/TAIL，但 R11b commit_check :243-265 未拒绝 parent(support)=托举者；#9 R8 仅引 R7 而无识别字段/谓词。需 #5 在成功前守卫 parent 为有效 supporter → PROTECTED，并给 is_supporter(node) 只读谓词，#9 明确用它排除候选。
- [BLOCKING] won latch 清零：moon-reach.md:32,36 声称 RestoreFinished/重载会清；但 #5 R14/reset_attempt :149,153 只清自身 terminal_won/last_win，未调 #9；#10 R1b 重开不发 RestoreFinished。需 #9.reset_attempt()，由 #5 在 R14 与 #5.reset_attempt() 末端唯一调用（覆盖 #10 R1b 与 #19 超时离场），补 AC。
- [BLOCKING] F1 例 :85/AC :183 用 anchor_grid=(1,6), node=(0,5.6) → v=(1,0.4)；#2 F9 合法端口仅 HAND(0,−L/2) 或 TAIL(±L/2,0)，该向量不存在。改 twintail TAIL_A 合法例并同步 F2 距离数字与 AC。
- [RECOMMENDED] :159 仍说 systems-index #13 引用“待收口”，与 :161 及当前索引矛盾；删旧句。
- [RECOMMENDED] systems-index.md:61 的 #15 Depends On 未列 #9，但 pre-snap-preview.md:99-105 硬依赖 #9（且也漏了 #8）。
- [RECOMMENDED] #5 commit_check 新增拒绝后 #4 的 PROTECTED 反馈映射应沿用既有“取消、不灰不摇”，不要另造复写规则（现有 R7 已涵盖）。
Reviewed-Content-Hash: design/gdd/moon-reach.md cba371fd2572f0b55140c63629931efb8d6cd8c5
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#9 fresh 阻断修复后）— 待批准
- Verdict: In Review — 3 BLOCKING 已修订，待只读复核与用户批准（不是 APPROVED）。
- 修订：reset_attempt() 由 #5 R14/reset_attempt 唯一调用；R8 用 #5.is_supporter(port.owner) 排除托举者端口；F1/F2/AC 改合法 twintail TAIL_A 几何；删除旧索引待收口句；依赖表补 #5 复位/谓词。
Reviewed-Content-Hash: design/gdd/moon-reach.md e54f001ffd49e2886b31739e9fd2994b2784a758
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 只读复核 — 2026-12-21 — CONFIRMED 0 BLOCKING
- Specialists: none — lean 只读交叉复核（未经专家代理签核）；gdd6-7、gdd4-5、gdd9-fresh 各自回信。
- 此前的托举者 parent guard/#9 排除、won 复位调用链、F1/F2/AC 合法 tail 几何 3 阻断均闭合；未发现新增 blocker（gdd9-fresh 提示 #10 摘要可更显式回写 #9 复位，留作非阻断）。仍 In Review，待用户批准。
Reviewed-Content-Hash: design/gdd/moon-reach.md e54f001ffd49e2886b31739e9fd2994b2784a758
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
---

## Review — 2026-12-21 — Verdict: PASS（当前版本 lean 复审通过；待用户批准，仍 In Review）
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读检查代理；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: R2/R10 明确 evaluate 只由 #5 R13 在 frozen==false 时调用，不自设轮询或超时；frozen 包含 terminal_won/break_pending/timeout_closed/input_locked。reset_attempt 仅由 #5 调用清 won latch；R8/候选排除 #5.is_supporter(port.owner)。#10 set_input_locked 为唯一通道 R8/R8b/R1b。gdd9-fresh PASS，0 BLOCKER / 0 WARNING。
Prior verdict resolved: Yes — 上轮 won latch、supporter 与示例几何缺陷已闭合。
Findings:
- None.

Reviewed-Content-Hash: design/gdd/moon-reach.md 003f15d2c79facbb4ba265004179d84c35f0c0bf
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

Reviewed-Content-Hash: design/gdd/moon-reach.md 02b4b9eaf5f9022de0228a8f199372e76b71ab85
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
