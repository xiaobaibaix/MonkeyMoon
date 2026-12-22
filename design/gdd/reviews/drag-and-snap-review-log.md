# Review Log — 拖拽与吸附

> 追加式记录，不要改写历史条目。哈希行由 `.dsh/scripts/review-receipts.mjs` 解析。

## Review — 2026-12-10 — Verdict: NEEDS REVISION（v1 → v2 重写）
Scope signal: L
Specialists: none — 本运行时无 `subagent` 工具，按根 `AGENTS.md` §0 用 `workflow` 起独立上下文子代理代行（Godot 主程 / game-designer / qa-lead）
Blocking items: 9 | High: 7 | Minor: 6
Summary: v1 的手感参数可保留，但接口层不可实现——`intersect_point` 无半径、`DragLayer` 是 Node2D 压不过 HUD、`Port/accepts/all_ports` 无主、`RejectReason` 未定义、预告对象选错（提示的是新关节、真正会断的是上方关节）。已重写为 v2：`intersect_shape + CircleShape2D`、`DragLayer` 改 `CanvasLayer(layer=2)`、按原因分流的拒绝表、预告只在档位变化时播表情。
Prior verdict resolved: First review

## Review — 2026-12-10 — Verdict: NEEDS REVISION（v2 复审，workflow 子代理）
Scope signal: L
Specialists: none（同上，workflow 代行：Godot 主程 / qa-lead）
Blocking items: 12 | High: 10 | Minor: 6
Summary: v2 的规则骨架成立，但四处契约仍不可实现：① `intersect_shape` 未显式 `collide_with_areas = true`，永远查不到 Area2D；② `DragLayer` 改 `CanvasLayer` 后没有坐标空间换算（`anchor_pos` 是世界坐标）；③ 松手不重选目标，快速甩手会提交到 81px 外已脱开的端口；④ 看门狗把“静止 1.5s”当超时，会砍掉玩家停在端口上权衡的合法操作。当天已修订：R2 补全查询参数与 `LAYER_MONKEY`/RID 映射要求、R4 补 `score` 选取顺序（粘滞优先）、R6 改为 4 参 `preview_ratio` 并取 `worst` 做档位比较、R7 补“松手同帧重跑选取”、R9 看门狗改为 5s 且静止不取消、R10 HUD 根常驻 `IGNORE` 且拾取走 `_input`。修订后哈希 `dee6b28cddf64bcee27f35c55b3fcdff6dd3960d`，保持 `In Review` 待复审。
Prior verdict resolved: 上一轮 9 条 BLOCKING 中接口与预告对象已修；本轮新发现 12 条，坐标空间与松手重选两条最危险。
Findings:
- [BLOCKING] R2 拾取: `PhysicsShapeQueryParameters2D.collide_with_areas` 默认 `false`，不显式设 true 就查不到任何 Area2D；`monitorable=true` 不是可查询开关。
- [BLOCKING] R3 坐标空间: `DragLayer` 是 `CanvasLayer`，其子节点坐标属图层空间，`port.anchor_pos` 是世界坐标；相机 `cam_y` 偏移 6 格 = 600px，吸附永不命中。
- [BLOCKING] R7 松手: 退出去滞后在“下一帧”，`released` 直接用帧缓存的 `_active_port` 会提交到视觉上已脱开的端口。
- [BLOCKING] R9 看门狗: `DRAG_IDLE_TIMEOUT=1.5s` 把“手指静止”当超时，玩家停在端口上权衡会被取消。
- [BLOCKING] R6 签名: `preview_ratio(parent, ghost)` 2 参与 `#3` 的 4 参不一致，漏传 `child_kind` 算不出 ratio。
- [BLOCKING] R10 输入: 拾取在 `_unhandled_input`，但按下那一刻 HUD 根 Control 默认 STOP，会先消费事件，猴子永远拾取不到。
- [BLOCKING] 范围错配: AC6/AC8/AC16 验收的是 `#15` 预挂预告与 `#14` 表情（均为 Vertical Slice），MVP 构建里必然失败；预告所有权与 `#15` 重叠未裁。
- [BLOCKING] 托举 AC19: `lift_anchor` 的“朝 parent 一侧”无向量定义、无半径、无模式仲裁，不可机械判定。
- [RECOMMENDED] `is_legal` 与 `can_commit` 不同源（重挂时灰点与提交结论相反）；`score`/`ANGLE_BIAS` 在规则正文无背书；`#5` 仍保留 `SNAP_DIST/DRAG_HOLD/FOLLOW_LAG/SHAKE` 四行旧常量；`03 §7.1–§7.3/§12` 仍教 `intersect_point` 与 Mouse 双通道；Band/Port/RejectReason 三个枚举未进 `entities.yaml`。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md dee6b28cddf64bcee27f35c55b3fcdff6dd3960d

## Review — 2026-12-21 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理复核 + 只读代理交叉检查，未经专家代理复核）
Blocking items: 1
Summary: 当前版本已收口此前的跨文档阻塞；本轮发现吸附几何把端口的“接触点”与“猴体中心”混同。必须把 parent_anchor/child_anchor（接触点的数据格坐标）与 ChainNode.position（猴体中心）分开，再同步预览 ghost_pos、弹簧目标、布局输出与验收断言。
Prior verdict resolved: 2026-12-10 的接口契约与 2026-12-21 修订的 commit_check、BROKEN、位置态通知、坐标换算与布局核已对齐；本轮为新发现的几何阻塞。
Findings:
- [BLOCKING] R16/F7 与 #2 F9: F9 定义 HAND 偏移 (0,+L/2)、child anchor 是 center+offset；但 F7/R16/AC22 断言 nodes[child]（猴体中心）==child_anchor==parent_anchor==snap_pose(port)==grid(port.anchor_pos)，且 R3/R6 把该点当吸附位。照此实现会把孩子中心放到端口接触点（孩子 HAND 落在接触点上方 L/2），与 F9 的锚点几何冲突。将 anchor_grid(port)（接触点）=grid(port.anchor_pos) 与 snap_pose(port, child_kind)（孩子中心）=anchor_grid(port)−Vector2(0,child_kind.length/2) 分开；更新 #4 的 d/弹簧/ghost_pos/layout_chain 与 #3 的坐标说明、#1 AC4 的换算断言。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md b9dc122ee3595151c74e7c53f2d9588a67457eeb8262265d7d8fefd20d18dc9b

## 2026-12-21 — 修订后待复审（非批准；SHA-1 回执修正）
Scope signal: L
Specialists: none（lean 模式；主代理与只读代理复核，未经专家代理复核）
Summary: 上一节的阻塞项已按对应修订处理；此处仅追加当前内容与规范 SHA-1 回执，状态仍为 In Review、等待用户确认。此前记录中的 64 位 sha256 不是 review-receipts 使用的哈希格式，不作为有效回执。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md 02841757a0bc349ffab9ee4491b67bbe86895209
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（续审与几何同步后）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式；主代理自审+只读复核 CONFIRMED 0 BLOCKER，未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 端口接触点 anchor_grid 与孩子中心 snap_pose 的几何已拆清并同步 #3/#1；#4 的锁/WinEvent 自提交例外/位置态通知/离线布局等接口与 #5/#7/#10 收口。用户看完状态明确选择“批准 #2、#3、#4、#5，并继续 #6”，批准当前版本；状态 Approved。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/drag-and-snap.md e32a31b385529102f9d6e8e5ad2caa1912268687
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#6 复审发现 HAND 朝上重叠后）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读子代理复核，未经专家代理复核）
Blocking items: 1
Summary: #6 AC298 的 normal HAND 链要求中心按 P、(P−2)、(P−4) 下降，但获批 #2 F9 的 HAND 在顶部 P＝center+L/2 而 F7 snap_pose 固定在 P−L/2，导致第二只中心又回到 (2,5)。修正 F9 后 HAND 成为朝下的出端口；#4 F7 的 snap_pose=P−(0,L/2) 不变，仅更新 F7 说明：孩子用上端接触点贴在父端口 P，child_anchor=P 不是孩子自己的 HAND，孩子自己的 HAND 再从中心向下 L/2。此变更使原批准失效，回退 In Review 待重新确认。
Prior verdict resolved: Yes（旧批准仅覆盖哈希 e32a31b3…）
Findings:
- [BLOCKING] F7 说明仍称孩子由自己的 HAND（偏移 (0,+L/2)）对齐 P，但 HAND 改为朝下出端口后该句不成立；改为孩子上端接触 P、自己 HAND 在 P−L。snap_pose/layout/AC22 数值不变。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md e32a31b385529102f9d6e8e5ad2caa1912268687
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#6 续审：R16 离线调用及 geometry 同步后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lead 自审，未经专家代理复核）
Summary: #4 R16 已改为先 #5.is_legal、再以 #5 R12 offline_structural_check 唯一接受，然后才 layout_chain；未就绪旧门家族继续收口。Hash 已变，仍 In Review 待用户确认。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md c3de8dcf36196d4893858536dbd30560a1216823
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（当前版本重新批准）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读代理复核；未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 用户明确选择“批准 #2–#6 当前版本，并继续 #7”，按当前内容批准。此批准覆盖本条目所列当前内容哈希；旧批准条目仅为历史。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/drag-and-snap.md 4d1b2bdbede85404ed65d437596e2d5df345713f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
## Review — 2026-12-21（#7 续审：已挂链尖取下无写者）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理复核 + 只读子代理交叉检查，未经专家代理复核）
Blocking items: 1
Summary: #7 续审发现已挂链尖拖到空栖架会由 #7.shelf_drop 直接写 Staged，而 #4 R14 不提交/删除旧关节；#5 R5 的“取下并放回栖架/猴山时 used−=1”没有取下 API。需补唯一的取下事务、池回补与失败回滚；内容将改动，原批准失效，状态回退 In Review。
Prior verdict resolved: #6 几何与离线接口收口后的批准仅覆盖旧哈希。
Findings:
- [BLOCKING] R8/R14/R9 与 #5 R5、#7 R4/shelf_drop：#4 对拖回猴山一律取消、对空栖架只调 shelf_drop；#5 无 detach，旧 Joint/parent_joint/used 留存而 #7 写成 Staged。须定义已挂链尖取下的唯一写者与 #4/#7 调用顺序，以及取下失败时恢复 Mounted 的取消路径。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md 4d1b2bdbede85404ed65d437596e2d5df345713f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#7 续审取下链尖事务修订后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + 只读子代理复核请求；未经专家代理复核）
Summary: 已补唯一取下路由：空栖架只调 #7.shelf_drop（其内部对 Mounted 先调用 #5 R6b detach_tip 成功再写 Staged）；Mounted 链尖落 #1 pile_rect 由 #4 调 #5.detach_tip，成功同帧调 #7.record_detach_to_pool，失败记录拖拽取消回 Mounted，均零重复写入。旧批准仅覆盖旧哈希，现已回退 In Review，待用户按当前版本重新确认。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md 6c20d8e19e34fb6f58c49e7dc1fa78d188bcdd3f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（被托举链尖保护守卫同步后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + gdd4-5 只读复审 blocker；未经专家代理复核）
Summary: 已同步 #5 protected(node)：有效托举者 s 与正被托举链尖 T 受保护。R13 不再泛称所有 Mounted 节点均可换端口：protected 节点由 can_pick=false / commit_check=PROTECTED 拦截，不能绕过 detach_tip 的 supporter==null 前置。仍为 In Review。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md f16d458fcfbb0c80615acf09656113c494bf8510
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: APPROVED（用户明确批准当前版本）
Scope signal: L
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家代理复核；最终为用户明确批准）
Blocking items: 0 | Recommended: 0
Summary: 用户于 2026-12-21 在询问“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9？”后选择“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”。#4 当前哈希获批准。按当前 #7 续审修好链尖取下路径与 protected 守卫同步（shelf_drop 内部 detach_tip／pile_rect 调用 detach_tip→record_detach_to_pool），#5 v5.8 窗口规则与 #8 supporter 例外同步相关引用。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md dcf479e80bb8a2ce50d8715d11d114383e940537
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
---

## Review — 2026-12-21 — Verdict: PASS（当前版本 lean 复审通过；待用户批准，仍 In Review）
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读检查代理；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: 第二轮复审关闭输入锁边界：R9/AC20 统一为任一 input_locked 1→0（#10 R8 ⑤ / R8b leave / R1b 重载）时仍按住，则整段手势丢弃到全指抬起。anchor_grid、snap_pose、to_world_px 与 R16 layout_chain 等契约保持一致。gdd4-5 只读复核确认 PASS，0 BLOCKER；最后一项 warning 已闭合。
Prior verdict resolved: Yes — 上轮输入锁措辞已闭合。
Findings:
- None.

Reviewed-Content-Hash: design/gdd/drag-and-snap.md 6ceea56ef1f22e2c9473e77c57084edd61a067fd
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

Reviewed-Content-Hash: design/gdd/drag-and-snap.md 6ede5315f315219b5781250d72095607c3882d19
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
