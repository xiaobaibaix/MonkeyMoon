# 拖拽与吸附 (Drag & Snap) — System GDD

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Approval history**: 2026-12-21 用户曾批准当时版本；本轮与 #10 同步输入锁通道（R1b 清位与超时收场限定等）后内容变化，旧批准只覆盖旧哈希并失效；按用户当前 goal 指令完成当前版本 lean 复核 PASS，更新为 Approved。
> **Author**: game-designer（主代理执笔）
> **Last Updated**: 2026-12-21
> **Revision 2 (2026-12-21)**: 与 `#10` 同步输入锁通道：`#10 R8/R8b` 置位，`#10 R8 ⑤ / R8b leave / R1b` 清位；`#4` 仍只读 `#5.input_locked`、永不调 `set_input_locked`。
> **Revision**: 2026-12-21c — 对齐 #5 R13/R14/R11b、#10 R8/R8b、#7 位置态写者：`input_locked` 来自归位或每日超时、`WinEvent`/`terminal_won` 取消不灰但自己刚提交的吸附不回滚、断链取 #5 同帧 `BROKEN` 而非视觉脱手帧；#4 只通知 #7 记录位置态，不直接写 `#2` 状态。候选/灰反馈由 `commit_check` 唯一裁；R16/F7 `layout_chain` 纯布局核（#6 硬依赖）。**2026-12-21e**：补链尖取下路径：拖前 `Mounted` 的链尖到 `pile_rect` 调用 `#5.detach_tip` 后由 `#7.record_detach_to_pool` 回池；到暂存由 `#7.shelf_drop` 内部先取下再写 Staged；失败/非取下仍归 R8/R9 取消。**2026-12-21f**：托举保护同步：#5 `protected` 同时涵盖有效托举者 s 与正被托举链尖 T；`can_pick` 为 false 或 `commit_check` 返回 PROTECTED 时不得普通挂载/换端口，不能借拖走 T 绕过取下前置。**2026-12-21d**：分离端口接触点 `anchor_grid(port)` 与孩子中心 `snap_pose(port, child_kind)=anchor_grid(port)−Vector2(0, child_kind.length/2)`；`Joint` 两锚点记接触点、`ChainNode.position`/`ghost_pos`/吸附目标记孩子中心。
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）、Pillar 3（30 秒一局的节奏）
> **Systems Index**: System **#4（拖拽与吸附）**，设计顺序**第 3 位**（Core，MVP，S）
> **Depends on**: `scene-and-level-structure.md`（#1，Ports）、`monkey-data-model.md`（#2，体型/病态）、`mounting-state-machine.md`（#5，可拾取/可提交/拒绝原因）、`load-solver.md`（#3，**仅 R6 需要**）、`fail-and-restore.md`（#10，`on_restore_tap`；输入锁唯一 owner）、`hud-and-results.md`（#13，HUD 根 Control 契约）
> **Feeds**: `#5`（提交与拒绝）、`#6`（R16/F7 离线布局）、`#7`（栖架暂存）、`#10`（`on_restore_tap` 转发）、`#14`（表情表现）

---

## Summary

拖拽与吸附是玩家**唯一的手**：按住、拎起、靠近、看到能不能挂、松手。它不判断对错，只负责让“能不能挂”在一帧内被读懂。

**v2 的关键修正**（v1 被三方评审判 FAIL）：Port 与谓词归 #1/#5 所有、拾取改用 `intersect_shape`、迟滞状态显式归属本系统、补托举拖拽与栖架暂存、预告改为“档位变化才播表情”。

---

## Overview

**玩家幻想**：手指一碰，猴子挂上来，沉甸甸垂下去；我凑近那根枝，它先抖了一下——不用数字，我就知道这里撑不住。

**负责**：命中与拾取、拖动跟随与吸附、非法反馈、预挂预告触发（D9）、提交/取消、中断处理、托举拖拽、栖架暂存落点。

- **不负责**：合法性裁决（#5）、负载计算（#3）、表情渲染（#14）、栖架容量规则（#7）、断链演出（#8/#10）、HUD 布局（#13）。

---

## Player Fantasy

手指一碰，猴子挂上来，沉甸甸垂下去；我凑近那根枝，它先抖了一下——不用数字，我就知道这里撑不住。

## Detailed Design

### Core Rules

**R1 — 单一输入通道与主指锁定**
- 开 `emulate_touch_from_mouse`，**只处理 `InputEventScreenTouch / ScreenDrag`**；`03 §7.1` 示例中的 MouseButton/MouseMotion 分支必须删除（鼠标事件仍会原样派发，双触发会拾取两次）。
- 按下时记录 `_active_index = event.index`；之后所有 `ScreenDrag`/`released`/`canceled` 先判 `event.index == _active_index`，否则直接 return。
- `_process` 中推进 PRESSED 计时（玩家按住不动时没有任何后续事件，事件驱动无法完成判定）。

**R2 — 拾取**
- 可拾取对象 = `#5.can_pick(node)` 为真的猴；#4 不自己判 `child_count`。
- **命中查询用 `intersect_shape` + `CircleShape2D`**，半径 `PICK_RADIUS = 0.45 格`；参数必须显式：`collide_with_areas = true`（默认 false，不设就永远查不到 Area2D）、`collide_with_bodies = false`、`collision_mask = 1 << LAYER_MONKEY`、`exclude = [dragged_area.get_rid()]`；`intersect_point` 无半径参数，做不出容差。
- 猴子必须有碰撞体：`#1` 在“每只可拾取猴子 = Area2D + CircleShape2D，`collision_layer = LAYER_MONKEY`，可被 space state 查询”上落契约（见 G1）；`monitorable` 只影响 Area2D 互检，**不是**可查询的开关。
- `intersect_shape` 只回 RID，#1 提供 `RID → ChainNode` 映射表；`LAYER_MONKEY` 的层号必须写进 #1 的物理层表（`project.yaml` 目前只有 `Godot Physics 2D`，没有层号定义）。
- 查询放在物理步内（或 `await get_tree().physics_frame` 之后），避免首帧读到上一物理步状态。
- 被压住的猴子（`blocked_by`）不可拾取（`03 §6.4`）。
- 拖拽中把该猴的可视体挂到 `DragLayer`（`CanvasLayer(layer=2)` 内的 `DragBody`），见 G4。输入坐标在 viewport 像素：`world = get_canvas_transform().affine_inverse() * event.position`；`DragBody` 回世界须经 `world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position`（`get_final_transform()` 只到 viewport，不含 Camera2D；反向只对同一世界目标：`DragLayer.get_final_transform().affine_inverse() * get_viewport().get_canvas_transform() * world_target_px` 得 layer 坐标；吸附的 `world_target_px = to_world_px(snap_pose(port, child_kind))` 是孩子中心（#4 F7），不是 `port.anchor_pos` 接触点）；禁止直接混用空间。

**R3 — 拖动跟随**
- 临界阻尼弹簧，`FOLLOW_TAU = 0.06s`，可视体滞后目标点。
- **进入吸附后**（R4）设 `t = snap_pose(port, dragged.kind)`（孩子中心，数据格），可视体（猴体中心）改以 `FOLLOW_TAU_SNAP = 0.04s` 贴向 `Vector2(t.x, −t.y)×100`（世界 px），手指可继续移动，两者允许分离——这是“吸住”的手感来源。不是贴向端口接触点 `port.anchor_pos`。
- **提交判定用可视体位置**，不用手指位置；且 `max_lag ≤ 0.2 格`（滞后超限时弹簧快进）。
- 手指抬起即结束，无惯性。

**R4 — 双查询与迟滞（唯一 owner：本系统）**
- 每帧一趟端口扫描 `all_ports()`（含非法/已满/被锁），先算距离 `d`，再用 `is_legal(port, dragged.kind)` 做**结构早退**；结构通过的端口调 `commit_check(parent_of(port), dragged, port, replacing_joint = joint_of(dragged))`（R5 的同一个调用，禁止自算）。称其 `ok==true` 为**可提交**；`OVERLOAD_WARN` 仍是 `ok==true`。
- `PORT_SCAN_R = 0.8 格`：只对半径内端口比较。
- 迟滞状态：`_active_port`（最近的可提交端口）＋其 `SNAP_EXIT`。进入 `SNAP_ENTER = 0.6 格`，退出 `SNAP_EXIT = 0.8 格`；切换目标时**沿用旧目标的退出半径**判断是否解除。
- 灰反馈逐端口（只在 `d ≤ SNAP_ENTER`）：`gray(port) = commit_check(...).ok==false ∧ reason ∈ {NO_PORT, PORT_TAKEN}`（不是全局 bool）。`CYCLE/NOT_MOUNTED/PROTECTED/TERMINAL` 不灰，`is_legal==false` 也不灰。
- **选取顺序**（R4 是唯一裁定处）：① 旧 `_active_port` 若 `d ≤ 其 SNAP_EXIT` **且本帧仍可提交**，保持（粘滞，不再比 score）；② 否则在 `d ≤ SNAP_ENTER` 且**可提交**（`commit_check.ok==true`）的候选里取 `score` 最小者（`score = d + ANGLE_BIAS·|Δθ|/90°`，见 F2）；③ 无候选 → `NO_PORT`。
- `#5 F3` 只保留纯谓词 `is_legal(port, kind)`（结构早退）；`#4` 不再以 `is_legal` 判候选或灰（G5）。

**R5 — 合法性只问 #5**
- `#5` 唯一接口：`can_pick(node) -> bool`、`is_legal(port, kind) -> bool`、`commit_check(parent_node, dragged, port, replacing_joint = null) -> CommitResult {ok, reason, allowed_load, load_after}`。`#4` 只读结果，不重算；`input_locked`、`terminal_won` 与转发的 `WinEvent` 也只读（R9）。
- `is_legal` 仅结构早退；**可提交性（候选、灰、提交）唯一由 `commit_check.ok` 裁**，占用/成环/超载不在 #4 复写。
- 松手重挂时，把 `joint_of(dragged)` 作为 `replacing_joint` 传入（默认 null；必须等于旧关节）；#5 以此排除旧关节的占用/成环检查，换端口不增不减 `used`。
- `commit_check` 同样 O(1) 纯查询，**禁止**内部触发 `solve()`。`OVERLOAD_WARN` 的 `ok` 为 true，仍可提交；`TERMINAL` 的 `ok` 为 false。

**R6 — 预挂预告（D9）**
- 接口：`preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`，返回 `{target_tenths, target_c_tenths, target_band, parent_tenths, parent_c_tenths, parent_band, worst_band, worst_joint_id}`（由 #3 R4 提供；根节点无父关节时 `parent_*` 缺省）。数值字段是 `tenths()` 的整数，档位是 #3 R5 的枚举，无 float。`ghost_pos` 必须是**吸附解算后的孩子体中心位姿**（#3 R4），在本系统中唯一等于 `snap_pose(port, child_kind)`（F7，数据格），不是端口接触点、手指位或滞后可视位。
- **投影对象 = 新关节（被挂节点 + 幽灵位置）**，不是父节点的父关节；**表情主体 = 承重那只（`parent_node` 的猴）**——不是被拖的猴。
- **只在档位变化时播表情**：基线用**与新关节同分母**的 `base_band = band_of_lc(tenths(round1(W_sub_before)), p.target_c_tenths)`，其中 `W_sub_before` 是 `parent_node` 现有下家子树的重量和（不含幽灵）；分母是新关节 `target_c_tenths`，不是父关节容量。只比较 `target_band` 与 `base_band`；“得意”不参与比较、“惊恐”期抑制新表情；`target_band` 更高 → 播“预期档位”表情（吃力/咬牙/冷汗）；相同或更低 → 只给微反馈。`parent_band` 只作诊断，**不驱动表情**（其 C_eff 属于父关节的另一分母）；祖先其余关节不在预告内。**这解决 v1 的“安全连接假警报”**。
- 触发：悬停合法端口 ≥ `HOVER_DELAY = 0.12s`；每次悬停**只算一次**（展示期不重算）；同端口冷却 `PREVIEW_CD = 0.3s`，冷却期内不重复闪。
- **枝根端口**（`owner` 是枝，不是猴）：无表情主体 → 枝条轻颤 + 叶抖 0.4s（D9 的“每连接点”落地为视觉反应）。
- 不改模型：不建关节、不锁、不计数。
- 表情渲染归 #14；#4 只发 `preview_request(parent, band)` 事件。**MVP 边界**：`#14` 表情/体态与 `#15` 预挂预告属 Vertical Slice；R6 在 MVP 只交付 `#3` 的 `preview_ratio` 数值结果与合法性判断，玩家可见的负载预警不属 MVP。

**R7 — 提交 / 拒绝 / 取消（按原因分流，一个手势一个结果）**

| 松手时状态 | 结果 | 反馈 |
|---|---|---|
| 松手同帧重跑 R4 后，`d ≤ SNAP_ENTER` 且 `commit_check(...).ok==true`（`reason==NONE` 或 `OVERLOAD_WARN`） | 提交 | 吸附落位，无回弹；提交时把松手得到的 `CommitResult` 交给 #5，不二次计算。`OVERLOAD_WARN` 时**照常吸附**：进入 #5 的窗口计时；玩家可见的负载表现归 #14/#16（Vertical Slice、非 MVP），窗口耗尽后由 #8 播“手滑”下坠（不拒绝、不摇头、不回起点） |
| `commit_check.ok==false` 且 `reason ∈ {NO_PORT, PORT_TAKEN}` | 拒绝 | 灰点 + 摇头 `SHAKE=0.3s`，回起点 |
| `commit_check.ok==false` 且 `reason ∈ {CYCLE, NOT_MOUNTED, PROTECTED}` | 取消 | 无摇头（避免误判责怪），回起点 |
| `reason==TERMINAL`（只可能同帧竞态到达） | 取消 | **不灰、不摇头**，回起点；不提交 |
| 松手时 `d > SNAP_ENTER`、无候选、或端口已消失 | 取消 | 回起点，不摇头；不提交 |
| 栖架区域 | 交给 #7 暂存；若拖前为 `Mounted` 的链尖则先取下再暂存 | `shelf_drop`；满/占槽/取下失败则取消，不摇头（R14） |
| 拖前 `Mounted` 的链尖在 `pile_rect` 内松手 | 取下回池 | `#5.detach_tip` 成功 → `#7.record_detach_to_pool`；失败按取消回起点（R14） |

**松手必须用同一帧的可视体位置重跑一次 R4 选取**（不许读帧缓存）：若最近候选或 `_active_port` 的 `d > SNAP_ENTER`，取消——否则快速甩手会提交到视觉上已脱开的端口。`is_legal` 只作结构早退，不是反馈表枚举：灰点=`commit_check.ok==false ∧ reason ∈ {NO_PORT, PORT_TAKEN}`，其余失败不灰；`RejectReason` 没有 `LOCKED/KIND_MISMATCH/PORT_FULL`。`input_locked==true` 或 `terminal_won==true` 时由 R9 已取消拖拽，不会走到本表。

**R8 — 取消**
拖到空白 / 出界（钳制后）松手，或拖回猴山但拖前的 `drag_origin` 不是 `Mounted` → 取消，回起点；不判失败。唯一增加的成功落地路径：拖前为 `Mounted` 的链尖在 `#1 F6 pile_rect` 内松手，走 R14 的取下回池事务，不是取消。

**R9 — 中断、归位输入锁与终局**
- **输入锁来源**：`input_locked` 只读自 `#5`；唯一置位/清位通道是 `#10 R8/R8b/R1b`：R8 正常归位开始置 true（PHASE1 起、空子树 PHASE2 起）、⑤ 清 false；R8b 每日超时置 true、leave 清 false；R1b 关卡重载清 false，`#5` 不自行置锁。在 `#19` 超时收场前，断链坠落期没有归位输入锁（#8 R9），普通胜局也没有输入锁；两者分别由 `#5.break_pending`、`#5.terminal_won` 冻结玩法，不能把“无锁”误读为期间还能拾取。**本系统永不调用 `set_input_locked`**。
- 每帧在所有输入判断前先采样 `input_locked`；其 0→1 **上升沿**：立即取消当前 PRESSED/DRAGGING（清 `_active_index`、可视体回起点；不灰、不摇头），本帧起不进入 PRESSED/DRAGGING。
- **锁定期起手**：锁定期开始的按压不 `can_pick`、不拾取、不拖动。若它在解锁前松开：位移 ≤ `DEADZONE` 只向 `#10.on_restore_tap()` 转发一次（本系统不播 TAP_VIEW），位移 > `DEADZONE` 则丢弃。若一直按到任一 `input_locked` 1→0 解锁之后（`#10 R8` ⑤、`R8b` leave 或 `R1b` 重载），**整段手势丢弃**：不判点按、不进拖拽、不拾取；直到**全部手指抬起**前不接受新的按下/拾取。`input_locked==true` 时不得残留 PRESSED/DRAGGING。
- 非锁中断：`InputEventScreenTouch.canceled`、`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT` → 取消（系统手势/来电会吞掉 `released`）。收到 `#5 R8` 在同一断链帧直接发来的只读 `BROKEN{joint_id, frame}` → 该帧立即取消当前 PRESSED/DRAGGING 并回起点，位置态以 `#7 R3/R4` 为准（不等待任何“视觉脱手”演出帧），不产生第二次断链；`BROKEN` 不加输入锁，但 `#5` 同帧置 `break_pending=true` 并冻结到归位完成：`can_pick=false`，之后不得再拾取或拖别的猴；`#8` 不负责转发该通知。
- **终局**：`#5 R13` 同帧置 `terminal_won=true` 并把 `WinEvent` 原样转发给 #4，入口为 `on_win_event(e: WinEvent)`。若这个 `WinEvent` 是**本系统当前这次 release 自己的成功提交**触发的：该次拖拽已成功吸附，不得再按取消回起点、不调用 `#7.record_drag_canceled`；`#4` 在调用 `#5` 提交前置本地 `_commit_call_active=true`，同步回送入 `on_win_event` 时只记下终局并放行自己的提交路径收尾（清 `_active_index`/进入 IDLE），之后清该 flag。`#5` 已按 R11a 调 `#7.record_mount_success(node_id)`。若是独立的、尚未提交的 PRESSED/DRAGGING 被入口 B 或同帧其他事件判胜：同帧按 R7 取消路径废弃它、回起点并通知 `#7.record_drag_canceled(node_id)`，**不灰、不摇头**。两种情况都不调用 `#10.start_restore` 或 `set_input_locked`。此后只读 `terminal_won==true`：不拾取、不建候选、不预览；任何同帧竞态 release 若走到提交，`commit_check` 返回 `TERMINAL`，按 R7 取消（不灰、不摇）并通知 `#7.record_drag_canceled`。`terminal_won` 只随 #5 的 `reset_attempt()`（新尝试/载入/重开）或 `RestoreFinished` 清回；#4 不设独立终局 latch。
- **位置态通知（#7 才是写者）**：`#4` 不写 `#2` 五个位置态。进入 DRAGGING 的同帧调 `#7.record_drag_started(node_id)` 一次（#7 记 Dragging 并保留取消时的原位置）；任何取消回起点（R7 拒绝、R8、输入锁上升沿、`BROKEN`、独立 `WinEvent`、系统中断/看门狗）的同帧调 `#7.record_drag_canceled(node_id)` 一次（#7 默认精确回到拖前 `drag_origin`：池顶→Available、栖架→Staged、链尖→Mounted；不改堆/槽成员。**例外**：`drag_origin=Mounted` 但该节点同帧被 `#5 R8` 标 `BROKEN`（直接父关节或任一祖先关节断开、随整棵子树坠落），回调不得写回 Mounted，#7 改记 `Restoring` 等归位快照；#4 仍只发无参回调，判定归 #7 只看节点机制态是否 `BROKEN`（R4））；成功提交不调用 cancel，由 `#5` 的 `record_mount_success` 记 Mounted；`shelf_drop` 接受由 #7 自记 Staged（拖前为 Mounted 时它已先成功取下，不再回原关节）；拖前 `Mounted` 的链尖在 `pile_rect` 取下成功时，`#5.detach_tip` 同帧成功后本系统调 `#7.record_detach_to_pool(node_id)` 一次，不调 `record_drag_canceled`。`commit_check` 仍是纯查询，不写位置态。
- 看门狗只用来怀疑 **release 事件被系统吞掉**，不是“手指静止超时”：`DRAG_IDLE_TIMEOUT = 5s`，且仅在已收到 `focus_out` 却未收到 `canceled/released`、或 `DisplayServer` 报告前台切换后启用。**静止本身不得取消拖拽**——玩家停在端口上权衡是核心行为（R6 的 0.12s 只是下限）。

**R10 — UI 事件**
- #13 的 HUD 根 `Control` **常驻** `MOUSE_FILTER_IGNORE`，只有真正可交互的控件单独设 `STOP`；否则按下那一刻 GUI 会先消费 `ScreenTouch`，猴子永远拾取不到（`_unhandled_input` 收不到被 GUI 处理过的事件）。拖拽期间的“恢复原值”只作用于那些可交互子控件。
- 拾取放在 `_input` 里做，并用 `get_viewport().is_input_handled()` 让位给已消费的 UI 事件。
- 任务面板类弹窗在拖拽中**不允许弹出**；若被外部弹出 → 先取消拖拽。
- 不引用 `#1 E7` 的 HUD 矩形（那只排除月亮判定圆），拖拽路径与 HUD 的冲突见 G4。

**R11 — 多点触摸**
主指由 `_active_index` 锁定；第二指的 press/drag/release 全部丢弃；仅主指抬起结束本次拖拽；不支持双指同时拖两只。

**R12 — 每帧预算**
- 按下：1 次 shape 查询
- 拖拽中每帧：1 趟端口扫描（N≈20，纯距离 + O(1) 谓词）
- 每次悬停：1 次 `preview_ratio(parent_node, ghost_pos, child_kind, child_sick)`；只取 `target_band` 与 `target_c_tenths` 判档，不重算
- 松手：1 次 `commit_check(...)` 重查（先用同一帧可视位姿重跑 R4 的 `d ≤ SNAP_ENTER`，再查 `commit_check.ok`；`is_legal` 仅结构早退）
- `commit_check`/`is_legal` 不得触发 `solve()`（禁止逐关节 `subtree()` 分配）

**R13 — 托举拖拽**
- 这是一个独立的拖拽模式（`DragMode.SUPPORT`），不是普通挂载。**只在拖起来源为 `#7` 的 `Available`（池）或 `Staged`（栖架）时允许进入**；`drag_origin == Mounted` 的已挂节点（含挂在别的枝上的空闲叶/链尖）只能做普通挂载/换端口；但 #5 判定为 `protected` 的节点（有效托举者 s、正被托举链尖 T，或已挂诱饵）由 `can_pick=false` 挡住、提交时 `commit_check` 返回 `PROTECTED`，不得拖走/换端口，因此无法绕过 #5 R6b 的取下前置。不提供 `LIFT` 目标或候选。因此不存在“已挂一只当托举者”时的旧父关节、单父树或重复计数问题。
- 目标谓词：`#5.can_support(target_joint)`；目标 = `STRAINING` 的目标关节。
- 吸附：自动锚到 `target_joint` 上方的腰背/侧向托举点（`#5 SUPPORT_MIN_DY = 0.5 格` 为最小高差）；不参与 hand/tail 端口吸附，单独高亮。
- 失败反馈与普通拒绝区分（无灰点，只有“够不着”的枝条轻颤）。
- **托举点坐标与朝向由本系统定死**（`#5 Q2` 要求）：目标关节 `T` 的 `lift_anchor = T.child_node.position + Vector2(0, SUPPORT_MIN_DY) + dir_to_parent × SUPPORT_MIN_DY`；`dir_to_parent=(T.parent_anchor−T.child_node.position).normalized()`（零向量取 ZERO），量纲为世界格、+y 向上，`SUPPORT_MIN_DY=0.5`。它是 #1 生成的 `PortType.LIFT` 端口位置，不进 hand/tail 端口集合；换算到世界 px 必须翻转 y：`anchor_pos=Vector2(lift_anchor.x,−lift_anchor.y)×100`，`normal=dir_to_parent`（数据格朝向）。

**R14 — 栖架暂存（落点归 #7）**
- `drop_zone` 分四类：端口（R4/R7 的 #5 提交）/ 栖架 / `#1 F6 pile_rect` 猴山区（仅拖前 `Mounted` 的链尖取下回池）/ 空白或出界（取消）。端口成功路径按 R7；其余按以下三条。栖架区内用 `#7.shelf_slot_at(drop_pos_grid)` 求 `slot`（数据格，先经 #1 F1 逆变换）；返回 `-1` 不属于栖架区，#4 不得自行取整或猜槽号。
- **栖架事务**：#4 只调 `#7.shelf_drop(node, slot)`；容量、占位、暂存归 #7。若 `drag_origin == Mounted`，#7 先按自身顺序校验容量/槽，再在写 Staged 前同帧调 `#5.detach_tip(node_id)`：成功才写槽/位置态并清 `drag_origin`；任何前置校验或取下失败都返回 `{accepted:false, reason}` 且不写任何状态（取下失败统一记 `INVALID_NODE`）。#4 **不另外调** `detach_tip`。返回值固定 `{accepted: bool, reason: StringName}`（`NONE | SHELF_FULL | SLOT_TAKEN | INVALID_SLOT | INVALID_NODE`；`accepted == (reason==NONE)`）。`accepted==false` → 按 R7/R9 取消回起点，不摇头/提示音；成功则由 #7 完成暂存，不提交关节、不调 `record_drag_canceled`。只从栖架拖到猴山（`drag_origin` 为 `Staged`）仍是取消回原槽，绝不调用 `detach_tip`、不自动入池（`02 §5.3` 旧句已由本条覆盖，2026-12-21）。
- **链尖取下回池（仅在 `pile_rect` 松手）**：只有 `drag_origin == Mounted` 且落点在 `#1 F6 pile_rect` 内时，松手同帧由本系统调 `#5.detach_tip(node_id)` 恰一次。返回 true → 同帧调 `#7.record_detach_to_pool(node_id)` 恰一次并结束手势（不调 `record_drag_canceled`，不提交端口、不改关节/used）；返回 false → 不调用回池回调，按取消调 `#7.record_drag_canceled` 一次回起点。`drag_origin` 为 `Available` / `Staged` 的猴落在 `pile_rect` 仍是 R8 取消回起点，绝不调用 `detach_tip`，`pile_stack` / 槽位不变。拖到空白/出界同样取消；任何失败都不退款。
- 除 R7 的端口提交、栖架事务和上一条 `Mounted` 链尖回池以外，没有别的成功落点；不存在“直接 `Mounted → Available`”写入。

**R15 — 触摸取消与失焦**
见 R9；恢复前台后 `_active_index = -1`，不恢复拖拽。

**R16 — 离线布局核 `layout_chain`（#6 硬依赖，纯函数）**
- 接口：`layout_chain(level: LevelDef, edges: Array[MountEdge]) -> ChainLayout`。`MountEdge = {child, parent, port}` 为 #6 的 `"mn:"+pool_id` / `"br:"+branch_id`（R5）；`port` 是 #1 的 `Port.id`。与运行时吸附同一摆放核（K = child 的 kid，由 `#6` 的 pool 查得）：接触点 `P = anchor_grid(port) = Vector2(port.anchor_pos.x, −port.anchor_pos.y)/100`，孩子中心 `a = snap_pose(port, child_kind) = P − Vector2(0, child_kind.length/2)`（F7，数据格，+y 向上）。`ghost_pos := snap_pose(port, child_kind)`，不另造偏移。
- 返回：`ChainLayout { ok: bool; error: StringName; nodes: Dictionary[String, Vector2]; joints: Dictionary[String, JointLayout] }`；`JointLayout { parent_node: String; port: StringName; parent_anchor: Vector2; child_anchor: Vector2 }`。`nodes` 只含猴（key=node id，value=猴体中心，数据格，+y 向上）；`joints` 的 key 为 **child node id**。`ok==false` 时 `nodes`/`joints` 为空，`error ∈ {BAD_EDGE, UNKNOWN_PARENT, UNKNOWN_PORT, CYCLE}`；成功时 `ok==true, error==OK`，且对每条边 `nodes[child] == snap_pose(port, child_kind)`（孩子中心），`joints[child].parent_anchor == joints[child].child_anchor == anchor_grid(port)`（两锚在接触点；不等于孩子中心）。
- 算法（确定、边序无关）：① 校验每条边 child 唯一（单父）、`(parent, port)` 不重复、parent 是已知猴或枝、port 存在且可挂、无环；否则返回对应 error。② 以 `level` 的枝为初始 placements（枝端口用 #1 F5 的 `anchor_pos` 数据格公式；猴端口只用 #1 的 `ports_at(level, placements) -> Array[PortSpec]`；后者是纯投影，按 #2 静态锚点数据求 HAND/TAIL_A/TAIL_B，不含 LIFT、不建 Node）。每轮按 child id 字典序遍历尚未放置的边，放置所有 parent 已在本轮开始前位于 placements 的 child：取 `P=anchor_grid(port)`、`a=snap_pose(port, child_kind)=P−Vector2(0,child_kind.length/2)`，写 `child.position=a` 并记录 `parent_node=parent, parent_anchor=P, child_anchor=P`（两锚同点、与孩子中心分开）；被放置的猴下一轮才可当 parent。一轮无任何进展而仍有边 → `CYCLE`；若父未知就 `UNKNOWN_PARENT`。`nodes/joints` 按 String 字典序输出。
- 副作用边界：不创建/增删 Node、不读 `get_tree()` 或实时物理位、不写 #5 状态、不调 #3、不使用 RNG；只由 `level` 与 `edges` 决定。它也不判负载（不调 `commit_check`/`evaluate_all`），不补估坐标；#6 先 `#5.is_legal(port_spec,kind)` 预筛，再以 `#5 R12 offline_structural_check(...)` 唯一接受，然后调用本函数作布局（#6 R5）；运行时吸附/提交仍只由 #5 `commit_check` 终裁。`#1 ports_at` 已定义纯投影后，#6 离线 R5 所需的布局接口即就绪；本系统不复制 #2 的锚点几何。

### States and Transitions

```
IDLE ─press(可拾取)──► PRESSED(_active_index 锁定, 计时)
PRESSED, _process 中:
  位移 ≤ DEADZONE → 保持 PRESSED
  位移 > DEADZONE ∧ hold ≥ PICK_HOLD → DRAGGING
  release ∧ 位移 ≤ DEADZONE → TAP_VIEW（不论 hold）
  release ∧ 位移 > DEADZONE ∧ hold < PICK_HOLD → CANCEL（快速划动）
DRAGGING ──► HOVER_LEGAL / HOVER_ILLEGAL / NO_PORT（每帧更新，迟滞 R4）
DRAGGING ─release→ COMMIT / REJECT / CANCEL（按 R7 表）
PRESSED/DRAGGING ─canceled/失焦/看门狗→ CANCEL
- `input_locked==true`（只读 #5；唯一置位/清位由 #10 R8/R8b/R1b 经 #5.set_input_locked）：不进入 PRESSED/DRAGGING；锁定期起手只按 R9 作点按转发/整段丢弃
- 任意 PRESSED/DRAGGING ─ input_locked↑ / BROKEN / WinEvent → CANCEL（R9）
TAP_VIEW ──► IDLE（放大 1.08 + 回望 0.4s）
```

**F1 三分支穷尽**（不再有落在缝隙的输入）：
```
位移 ≤ 8px                          → TAP_VIEW（点按查看）
位移 > 8px ∧ 按下时长 ≥ 0.15s       → DRAGGING
位移 > 8px ∧ 按下时长 < 0.15s 松手  → CANCEL（快速划动，不算点按）
```

### Interactions with Other Systems

| 系统 | 方向 | 接口 |
|---|---|---|
| #1 | 读 | `all_ports(): Array[Port]`（含非法）、`Port{id,type:PortType,owner,anchor_pos,normal,accepts(kind)}`、`chain_node_for_rid(rid)`、Zone 区域 |
| #2 | 读 | `kind`、四档边界 `0.7/1.0/1.2`、病态标记 |
| #3 | 读 | `preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`（R6 唯一依赖，缺失则该功能不交付） |
| #5 | 双向 | `can_pick / is_legal / commit_check(parent_node, dragged, port, replacing_joint) / can_support / detach_tip / CommitResult / RejectReason`；只读 `input_locked / break_pending / terminal_won`，接收原样转发的 `WinEvent`（`#5` 不调 `set_input_locked`） |
| #6 | 供 | `layout_chain(level, edges) -> ChainLayout`（R16/F7） |
| #7 | 发/读 | `shelf_drop(node, slot)`（`Mounted` 来源由 #7 内部调 `#5.detach_tip`）、`decoy_tell(node)`；位置态通知 `record_drag_started`、`record_drag_canceled`、`record_detach_to_pool`（成功提交的 Mounted 由 #5 调 `record_mount_success`，`shelf_drop` 接受由 #7 自记 Staged） |
| #10 | 调/只读 | `on_restore_tap()`；输入锁由 #10 R8/R8b/R1b 经 #5 唯一置/清，本系统只读 `#5.input_locked`、不调 `set_input_locked`；`timeout_closed` 经 #5 的加锁体现 |
| #13 | 读 | HUD 根 Control 的 `mouse_filter` 常驻 IGNORE 契约（R10） |
| #14 | 发 | `preview_request(parent, band)` |

---

## Formulas

### F1 拾取（三分支）
```
tap   = (位移 ≤ 8px)
drag  = (位移 > 8px) ∧ (hold ≥ 0.15s)
abort = (位移 > 8px) ∧ (hold < 0.15s) ∧ release
```
- 示例：按 0.2s 不动再抬手 → tap；按 0.2s 后移 20px → drag；按 0.1s 划 30px → abort（不弹点按）。

### F2 吸附与迟滞
```
d = |snap_pose(port, dragged.kind) − visual_grid|   // 数据格；visual_grid=grid(world_visual)，见 F7
enter: d ≤ 0.6 格；exit: d > 0.8 格（对 _active_port 使用其退出半径）
gray(port) = d ≤ SNAP_ENTER ∧ commit_check(parent_of(port), dragged, port, joint_of(dragged)).ok==false ∧ reason ∈ {NO_PORT, PORT_TAKEN}
score(port) = d + ANGLE_BIAS × |Δθ| / 90°      // d 与 ANGLE_BIAS 同为「格」
```
- `ANGLE_BIAS = 0.10 格`；`Δθ` = 端口朝向 `#1 Port.normal`（数据格）与 `parent_node.position → snap_pose(port, dragged.kind)`（两猴体中心的父子方向）的夹角；父中心到吸附位为零向量时 `Δθ=0°`。**仅 `type == TAIL_A/TAIL_B` 参与**（`HAND` 恒取 0）。
- 示例：tail 端口 A(d=0.55, Δθ=20°)、B(d=0.60, Δθ=0°)——A 0.572 < B 0.600，A 胜出。

### F3 跟随与吸附
```
普通：x += (target − x)(1 − e^{−dt/0.06})
吸附：t = snap_pose(port, dragged.kind)；x += (to_world_px(t) − x)(1 − e^{−dt/0.04})，|x − to_world_px(t)| ≤ 0.2 格
```

### F4 灰反馈
```
gray = (d ≤ SNAP_ENTER) ∧ commit_check(parent_of(port), dragged, port, joint_of(dragged)).ok==false ∧ reason ∈ {NO_PORT, PORT_TAKEN}
```

### F5 预挂预告
```
trigger = hover_legal ≥ 0.12s ∧ 本端口不在冷却
p = preview_ratio(parent_node, ghost_pos, child_kind, child_sick)   # 每次悬停只调 1 次
base_t = tenths(round1(W_sub_before(parent_node)))   # 现有子树重量和，不含幽灵
base_band = band_of_lc(base_t, p.target_c_tenths)   # 与 target 同分母
show_band = p.target_band if p.target_band > base_band else NONE
show = show_band != NONE → parent_node 切该档表情 0.5s；否则枝条微颤 0.3s
```
- `p.target_band` 与 `base_band` 的分子分母都是新关节这一套整数；`p.parent_band` 仅为诊断，取自父关节的另一分母，不能拿它对比 `base_band` 或切表情。`band_of_lc` 是 #3 R5 的整数比较，不用比率阈值。

### F6 提交
```
commit = release ∧ d ≤ SNAP_ENTER ∧ commit_check(parent_node, dragged, port, replacing_joint).ok
# is_legal 只作结构早退；候选与灰反馈见 R4
```

### F7 吸附位姿与离线布局同一核
```
anchor_grid(port) = Vector2(port.anchor_pos.x, −port.anchor_pos.y) / 100  # 端口接触点 P，数据格（#2 F9）
snap_pose(port, child_kind) = anchor_grid(port) − Vector2(0, child_kind.length / 2)  # 孩子体中心，数据格
ghost_pos = snap_pose(port, child_kind)
layout_chain(level, edges).nodes[child] = snap_pose(port, child_kind)
layout_chain(level, edges).joints[child].parent_anchor = anchor_grid(port)
layout_chain(level, edges).joints[child].child_anchor = anchor_grid(port)  # 接触点，不是孩子中心
to_world_px(g) = Vector2(g.x, −g.y) * 100  # 数据格 → 世界 px；视觉体/弹簧目标用这一变换
```
- 孩子挂在端口时由**父端口接触点 P** 对齐：`anchor_grid(port)` 是 P，`snap_pose` 是孩子中心，始终在 P 下方 `L/2`。`HAND` 是父猴朝下的**出端口**（静态偏移 `(0,−L/2)`、法向 `(0,−1)`，见 #2 F9）：它不属于孩子自己的上邻接点，也不决定吸附位移；孩子自己的 `HAND` 再从它中心下移 `L/2`（即比 P 低一个 `L`）。同体长 normal 猴逐只接在 `HAND` 上，中心按 `P, P−L, P−2L…` 向下排列，不会重叠。`visual_grid = Vector2(world_visual.x,−world_visual.y)/100` 是可视体中心；R4 的 `d`、R6 的 `ghost_pos`、`preview_ratio` 的 `ghost_pos`、#6 离线 `layout_chain` 的 `nodes`、F3 的吸附目标都用 **中心**。`Joint.parent_anchor`/`child_anchor` 用 **接触点** `anchor_grid(port)`（两锚同点），不得与 `nodes[child]` 混同；禁止再写第二套局部锚点偏移。

### 常量表（本系统唯一 owner）

| 常量 | 值 | 说明 |
|---|---:|---|
| `PICK_RADIUS` | 0.45 格 | shape 拾取半径 |
| `PICK_HOLD` | 0.15 s | 拖拽阈值时间 |
| `DEADZONE` | 8 px | 点按/拖拽分界 |
| `SNAP_ENTER` / `SNAP_EXIT` | 0.6 / 0.8 格 | 吸附迟滞（#5 不得重定义） |
| `FOLLOW_TAU` / `FOLLOW_TAU_SNAP` | 0.06 / 0.04 s | 跟随 / 吸附弹簧 |
| `MAX_LAG` | 0.2 格 | 允许滞后上限 |
| `HOVER_DELAY` | 0.12 s | 预告前置 |
| `PREVIEW_HOLD` / `PREVIEW_CD` | 0.5 / 0.3 s | 预告时长 / 冷却 |
| `SHAKE` | 0.3 s | 拒绝摇头 |
| `ANGLE_BIAS` | 0.10 格 | tail 端口角度偏好 |
| `DRAG_IDLE_TIMEOUT` | 5.0 s | 仅在已失焦/前台切换后未收到 release/canceled 时启用 |

---

## Edge Cases

- **点按猴子**：放大 1.08 + 回望 0.4s，不给文字（Q1 保留）。
- **按 0.2s 不动**：tap，不进入拖拽。
- **按 0.1s 划 30px**：abort，不提交、不弹点按。
- **双指**：第二指全事件丢弃；主指抬起结束。
- **拖到屏幕外**：位置钳制在可视矩形内（留 0.5 格边距），查询位置 = 钳制后的可视体位置。
**拖拽中目标不可提交**（`commit_check.ok==false` 或端口消失）：退出候选、高亮消失，不能提交；灰反馈仍只按 R4（仅 `NO_PORT/PORT_TAKEN` 且 d≤SNAP_ENTER），其余取消不灰。
- **拖拽中 BROKEN**：收到 #5 同断链帧的 `BROKEN{joint_id, frame}` 即当帧取消回起点并通知 #7 `record_drag_canceled`（R9；节点已 BROKEN 时 #7 按 R4 记 Restoring），不等待视觉脱手帧。
- **悬停目标猴 BROKEN**：预告立即停止，端口退出合法集合。
- **快速划过多端口**：只对停留 ≥0.12s 的端口预告；不预告的端口仍可吸附。
- **枝根端口**：枝条轻颤 + 叶抖，不切表情。
- **栖架满**：取消（回起点），不摇头。
- **安卓返回手势 / 来电 / 切后台**：取消，回收 `_active_index`。
- **触摸抖动 <3px**：保持 PRESSED，不预告。
- **按住不动但未失焦**：静止本身永不取消拖拽；`DRAG_IDLE_TIMEOUT=5s` 仅在 R9 的 `focus_out`/前台切换后启用，PRESSED 静止不适用。
**归位输入锁**：仅 `#10 R8`（正常归位）或 `R8b`（每日超时）经 `#5.set_input_locked(true)` 置位；清位归 `#10 R8` ⑤ / `R8b` leave / `R1b` 重载。在 `#19` 超时收场前，断链坠落与普通胜局**没有**输入锁。锁期不拾取、不拖拽（锁期起手只转发点按或整段丢弃，上升沿取消已拖拽），见 R9；解锁本身不重新拾取。

---

## Dependencies

| 系统 | 方向 | 需对方提供 | 硬/软 |
|---|---|---|---|
| #1 | 读 | `all_ports()` + `Port` 契约（G1）+ 可拾取猴子的碰撞体 | 硬 |
| #2 | 读 | 四档边界数值、体型 | 硬 |
| #3 | 读 | `preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary` | **仅 R6**（缺失 = R6 不交付） |
| #5 | 双向 | `can_pick / is_legal / commit_check / can_support / detach_tip / CommitResult / RejectReason`；只读 `input_locked / break_pending / terminal_won`、转发的 `WinEvent`；**不**调 `set_input_locked` | 硬 |
| #6 | 供 | `layout_chain(level, edges) -> ChainLayout`（R16/F7）；`#6 R5` 消费本接口与 `#1 ports_at` 做离线校验 | 硬 |
| #7 | 发 | `shelf_drop(node, slot)`（内部对 Mounted 来源调 `#5.detach_tip`）、`record_drag_started / record_drag_canceled / record_detach_to_pool`、`decoy_tell` | 硬（R9/R14） |
| #10 | 调/只读 | `on_restore_tap()`；输入锁由 #10 R8/R8b/R1b 经 #5 唯一置/清，本系统只读 `#5.input_locked`、**不**调 `set_input_locked` | 硬（R9） |
| #13 | 读 | HUD 根 Control 节点名与 `mouse_filter` 常驻 IGNORE 契约 | 硬 |
| #14 | 发 | 表情事件契约 | 软 |
| #16 | 发 | 抓取/放下/吸附成败事件时点（音效） | 硬 |

---

## 跨文档缺口（需要上游改的 8 条，按优先级）

| # | 缺口 | 归属 | 修法 |
|---|---|---|---|
| G1 | ✅ 已收口 2026-12-21：#1 已增 `PortType/Port`、`all_ports()/can_attach()` 与 `accepts(kind)`；`LIFT` 端口也由 #1 按 #4 R13 生成 | #1 | 本系统只读 `all_ports()` 与 Port，不再定义类型 |
| G2 | ✅ 已收口 2026-12-21 | #5 | R11b 已定义 `commit_check(parent,piece,port,replacing_joint=null)` 与 `RejectReason{NONE,NO_PORT,PORT_TAKEN,OVERLOAD_WARN,CYCLE,NOT_MOUNTED,PROTECTED,TERMINAL}`；`OVERLOAD_WARN.ok==true`、`TERMINAL.ok==false`。本系统候选/灰/提交只读 `commit_check.ok`（R4/R7），不再有 KIND_MISMATCH/PORT_FULL 等重复枚举 |
| G3 | ✅ 已收口 2026-12-21：旧 `preview_load`/float 返回已由 #3 R4 统一替代 | #3 | `preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`，字段见 R6；`worst_band` 仅覆盖 target/parent |
| G4 | ✅ 已收口 2026-12-21：`DragLayer=CanvasLayer(layer=2)`＋`DragBody`，UILayer=layer 1；#1 SL6/SL9 已对齐 | #1 / 03 | 坐标换算统一 `get_canvas_transform().affine_inverse()` / `DragLayer.get_final_transform()`；03 的节点注册改归 #1 |
| G5 | ✅ 已收口 2026-12-21：半径/迟滞唯一 owner 为 #4；#5 R11a 的 `is_legal` 为纯谓词 | #5 | 删重复常量/示例，只保留结构准入 |
| G6 | ✅ 已收口 2026-12-21：取消时点按 #5 R8 同断链帧的只读 `BROKEN` 通知，不用“视觉脱手帧”；`#4 R9` 已改，02 §7.4/03 §6.2 的提前量描述不再作为取消时刻 | #5/#4 | 本条只约束拖拽取消；画面表现可晚于取消但不决定输入状态 |
| G7 | ✅ 已收口 2026-12-21 | #1 / #6 | 槽位归 #1 Ports、断言归 #6；托举锚本 GDD 已定（R13），`SUPPORT_MIN_DY` 唯一 owner #5 |
| G9 | ✅ 已收口 2026-12-21：#7 审出“链尖取下/退款无调用路径”。#5 R6b 新增 `detach_tip(node_id) -> bool`；#7 `shelf_drop` 对 Mounted 来源在容量/槽校验通过后先取下再写 Staged，并新增 `record_detach_to_pool(node_id)`；#4 本 R14 定义两条调用路径与失败取消，不重复调用 | #4/#5/#7 | 仅链尖取下走 R6b；不是取消、不产生关节/胜局；任何拒绝不退款 |
| G8 | 已关闭（2026-12-21）：#1 已定义纯 `ports_at(level, placements) -> Array[PortSpec]`（#2 静态锚点/枝根公式求值，不建/不读 Node，不含 LIFT），#4 R16 的 `layout_chain` 用它求猴父端口 | #1 / #4 | 已闭合 |

---

## Tuning Knobs

| 参数 | 安全范围 | 影响 |
|---|---|---|
| `PICK_RADIUS` | 0.35–0.55 格 | 抓取容差 vs 误抓 |
| `PICK_HOLD` | 0.10–0.25 s | 误触 vs 响应 |
| `DEADZONE` | 6–12 px | 点按/拖拽/划动区分 |
| `SNAP_ENTER` | 0.45–0.75 格 | 挂上容易度 |
| `SNAP_EXIT` | enter + 0.15–0.3 格 | 边界抖动 |
| `FOLLOW_TAU` | 0.04–0.10 s | 拎起的重量感 |
| `HOVER_DELAY` | 0.08–0.20 s | 预告的“瞬间感” |
| `ANGLE_BIAS` | 0.05–0.20 格 | tail 端口偏斜向程度（现生效） |
| `SUPPORT_MIN_DY`（只读引用，owner #5） | 0.5 格（#5 安全范围 0.3–0.8） | 托举够得着的范围；本系统不自持/不重调 |

---

## Visual/Audio Requirements

- 高亮：端口光圈脉动 + 目标猴手部描边
- 灰点：**该端口**去饱和（逐端口），无文字
- 摇头：0.3s，左右各 1 次，幅度 8px
- 预告：目标猴切档位表情 0.5s；枝根为枝条轻颤 + 叶抖
- 拾取/放下音各一，拒绝音**无**（只摇头）

---

## Game Feel

- 按下即有 0ms 描边；拖拽启动 ≤ 0.15s
- 跟随延迟 60ms 是“拎起来”的关键；吸附后 40ms 贴端口
- 提交判定必须用可视体位置：松手后不出现视觉与提交分叉（AC 有断言）

---

## UI Requirements

- 拖拽路径上不允许弹窗；HUD 根 Control 拖拽期 `MOUSE_FILTER_IGNORE`
- 弹窗-拖拽互斥：弹窗先取消拖拽

---

## Cross-References

- 上游：`02 §5.5/§5.6/§5.6.5/§5.7/§7.3/§7.4`、`03 §7.1–7.3`、`#1`、`#5`
- 归属修正：枝根槽位 → #1；链宽断言 → #6；托举锚 → 本 GDD R13

---

## Acceptance Criteria

1. **GIVEN** 一只可拾取猴，**WHEN** 按住 0.2s 并移动 20px，**THEN** 进入拖拽，可视体挂到 `DragLayer`(CanvasLayer layer=2) 内。
2. **GIVEN** 按住 0.2s 不动再松手，**THEN** 判 TAP_VIEW（放大 1.08），不进入拖拽。
3. **GIVEN** 按 0.1s 划动 30px 松手，**THEN** 判 CANCEL（不提交、不弹点按）。
4. **GIVEN** 拖动中距合法端口 58px，**WHEN** 拖到 61px，**THEN** 保持高亮（迟滞）；**WHEN** 拖到 82px，**THEN** 解除。
5. **GIVEN** 某端口 `commit_check.ok==false` 且 `reason ∈ {NO_PORT, PORT_TAKEN}`、距离 50px，**THEN** 仅该端口变灰，其他合法端口保持高亮；`CYCLE/NOT_MOUNTED/PROTECTED` 不灰。
6. **GIVEN** 悬停合法端口 0.13s，**WHEN** 投影档位高于当前档位，**THEN** 目标猴切该档表情 0.5s 后复原；同端口 0.3s 内不重复。
7. **GIVEN** 悬停 0.05s 即划走，**THEN** 不触发预告。
8. **GIVEN** 正常父猴 + 正常子猴（投影 R≈0.4），**THEN** 不切表情，只给枝条微颤（**不假警报**）。
9. **GIVEN** 在合法端口松手且同一帧 `d ≤ SNAP_ENTER`、`is_legal==true`、`commit_check(...).ok==true`（**松手时强制重查，绕过帧缓存**），**THEN** 提交一次、`#5` 关节数 +1；提交帧可视位移跳变 ≤8px。GIVEN 0.7 格处以迟滞仍激活但 `d>SNAP_ENTER`，THEN 取消、不提交。
10. **GIVEN** 在非法端口松手，`reason ∈ {NO_PORT, PORT_TAKEN}`（#5 `RejectReason`），**THEN** 摇头 0.3s、回起点、不产生关节。
11. **GIVEN** 同样松手但 `reason ∈ {CYCLE, NOT_MOUNTED, PROTECTED}`，**THEN** 取消且不摇头；`RejectReason` 无 `LOCKED`。
12. **GIVEN** 拖到空白处松手，**THEN** 取消。
13. **GIVEN** 拖拽中收到 `#5 R8` 的 `BROKEN{joint_id, frame}`（同断链帧），**THEN** 当帧取消并调 `#7.record_drag_canceled(node_id)` 恰一次、不加输入锁，不等任何演出帧；节点未被 `BROKEN` 时回拖前原位，若该节点随断链被标 `BROKEN`（包括仅祖先关节断开）则 #7 按 R3/R4 写 `Restoring` 而不写 `Mounted`。
14. **GIVEN** 同时双指按下，**THEN** 第二指 drag 事件不改变可视体位置（位置不变断言）。
15. **GIVEN** 拖拽中 `input_locked` 0→1（归位 #10 R8 或每日超时 #10 R8b 经 `#5.set_input_locked`），**THEN** 同帧取消并回起点、通知 #7 `record_drag_canceled` 一次、不灰不摇头、不提交；锁定期新按不 `can_pick`、不拾取、不拖动。
16. **GIVEN** 第一次悬停，**THEN** 该次悬停内四参 `preview_ratio` 调用次数 = 1（展示期不重算）；返回只有整数/枚举字段，`worst_joint_id` 只可能指向 target 或 parent（根无 parent 时只指向 target）。**表情只看 `target_band` 对 `base_band`，`parent_band` 不触发画脸**。
17. **GIVEN** 拖拽期间 HUD 可见，**THEN** HUD 根 Control 的 `mouse_filter == MOUSE_FILTER_IGNORE`。
18. **GIVEN** 拖到满栖架松手，**THEN** 取消，不摇头，不写 #7 槽位。
19. **GIVEN** 拖 `STRAINING` 关节附近的托举点，**THEN** 进入 SUPPORT 模式高亮；松手成功则 `#5` supporter 写入。
20. **GIVEN** 锁定期间按下且位移 ≤8px、在解锁前松手，**THEN** `#10.on_restore_tap()` 恰调用一次、不播 `TAP_VIEW`、不移动猴/不写关节；**GIVEN** 该按压跨过任一 `input_locked` 1→0 解锁（`#10 R8` ⑤、`R8b` leave 或 `R1b` 重载）仍按住、之后才松，**THEN** 整段手势丢弃（不点按/不进拖拽/不拾取），直到全部手指抬起才恢复。
21. **GIVEN** 独立且尚未提交的拖拽中 `#5 R13` 同帧转发 `WinEvent`（入口 B 或别的事件），**THEN** 本帧取消并回起点、通知 #7 `record_drag_canceled` 一次、不灰不摇头、不调 `#10.start_restore` 或 `set_input_locked`；**另一分支**：自己的合法 release 调 `#5` 提交并同步返回 `WinEvent`，**THEN** 该猴保持本次成功吸附、不回到起点、不调用 cancel，`#5` 调 `#7.record_mount_success` 记 Mounted；`terminal_won==true` 时新按不拾取/不预览，同帧 release 走到 `commit_check` 返回 `TERMINAL` 也只取消、不灰。
22. **GIVEN** 同一 `level` 与 `edges`（边序打乱）连续调用 `layout_chain`，**THEN** 两次 `nodes`/`joints` 深度相等且 `ok==true`，每个 `JointLayout` 的 `parent_anchor==child_anchor==anchor_grid(port)`（接触点）且 `nodes[child]==snap_pose(port, child_kind)==parent_anchor−Vector2(0,child_kind.length/2)`（孩子中心，二者不是同一点）；函数不建 Node、不改任何系统状态；带环/重边/未知端口时 `ok==false`、`error` 对应、两字典为空。
23. **GIVEN** 端口 P：`d=0.5` 格、`is_legal(P)==true`、`commit_check.ok==false`（`PORT_TAKEN`），另 Q：`d=0.55` 格、`commit_check.ok==true`，**THEN** P 灰、Q 是可提交候选；若无可提交端口而 P 仍 `is_legal==true`，**THEN** 无候选。
24. **GIVEN** 池顶猴从按下到进入 DRAGGING，**THEN** #4 只在进入 DRAGGING 的同帧调 `#7.record_drag_started(id)` 一次；其后从合法端口松手成功提交，**THEN** 不调 `record_drag_canceled`，由 #5 同帧调 `record_mount_success(id)`（#7 写 Mounted 并移出池）；若松手取消，**THEN** 同帧调 `record_drag_canceled(id)` 一次，位置回到拖前原态（从池顶为 Available、从栖架为 Staged、从链尖为 Mounted，原关节仍存在时旧关节保留），`pile_stack`/槽不变（#7 R3/R4）。若该节点同帧被 `#5` 标 `BROKEN`（直接父关节或任一祖先关节断开、随整棵子树坠落），**THEN** 回调仍只发一次但 #7 改记 `Restoring`、不回原关节（#7 R4 BROKEN 例外）。
25. **GIVEN** 拖前为 `Mounted` 的链尖（机制态 `PRE_PLACED`、非 PROTECTED、非 frozen）拖到栖架空槽，**WHEN** `shelf_drop(node,s)` 接受，**THEN** #7 已先调 `#5.detach_tip(node)` 恰一次并成功：旧关节删除、父 `child_count` 减一（父从 MOUNTED 且无下家时变 PRE_PLACED）、`used` 减一、`chain_version` +1 后 #3 求值；随后写槽、节点位置态 `Staged`、清 `drag_origin`，**不**再调 `record_drag_canceled`、不产生 BreakEvent/胜局。**GIVEN** 同一操作但取下失败（已为 PROTECTED/有效托举者/frozen 等），**THEN** 返回 `INVALID_NODE`，不写槽/位置态、旧关节与 used 不变，#4 按取消只调一次 `record_drag_canceled`（节点未 BROKEN 时回 Mounted）。
26. **GIVEN** 拖前 `Mounted` 的链尖在 `#1 F6 pile_rect` 内松手，**WHEN** `#5.detach_tip(node)` 返回 true，**THEN** #4 同帧只调 `#7.record_detach_to_pool(node)` 一次：节点位置态 Available、压到 pile_stack 尾、drag_origin 清空，旧关节已删除且 used 已退款，不调 `record_drag_canceled`；若 detach 返回 false，**THEN** 不调回池回调，只按取消调 `record_drag_canceled` 一次，旧关节/used 不变（未 BROKEN 时回 Mounted）。**GIVEN** 拖前为 Available 或 Staged 的猴到 pile_rect，**THEN** 仅按 R8 取消回起点，不调用 detach_tip、pile_stack 与槽不变。
27. **GIVEN** 拖前 `Mounted` 的链尖落向已满栖架、被占槽或非法槽，**WHEN** `shelf_drop` 前置校验失败，**THEN** 直接返回原拒绝 reason（SHELF_FULL/SLOT_TAKEN/INVALID_SLOT），不调用 detach_tip、不退款、不写槽/used/关节；#4 按取消回起点不摇头。`accepted==false` 的 Mounted 取消若不是同帧 BROKEN，回原关节。

---

## Open Questions

| # | 问题 | 暂定 | 谁来定 |
|---|---|---|---|
| Q1 | 点按是否给最小信息（竖屏空间） | 只放大 + 回望 | 用户 |
| Q2 | 第二指：忽略 vs 切换主指 | 忽略 | 用户 |
| Q3 | 托举是否进 MVP（#5 已裁 MVP 保留） | 保留，L6 教 | 已定 |
| Q4 | `preview_ratio` 缺失时 R6 是否降级为“无预告” | ✅ 2026-12-21 已收口：#3 R4 契约已定，R6 不降级；实现缺失则 R6 不交付 | 已定 |

---

## Review Log

| 轮次 | 评审 | 结论 | 反馈 |
|---|---|---|---|
| v1 | 主代理自查 | Draft | 手感参数齐 |
| v1 | workflow 三方评审（godot/game-designer/qa-lead） | **FAIL ×2 / CONCERNS ×1** | 端口无主、拾取不可实现、迟滞双主、预告假警报、无托举、AC 不可判定 |
| v2 | 主代理按评审修正 | Draft | 见 G1–G7；托举/栖架/预告/输入/index 全部落到规则与 AC |
| lean 复审 | lead（主代理自查，未经专家代理复核） | NEEDS REVISION（6 blockers）→ 已修订待复审 | 统一 `is_legal`/`commit_check`/`can_pick`/`replacing_joint`；对齐 CanvasLayer 坐标；预告只用同一 target 分母的 `target_band`；松手必须同时满足 d≤SNAP_ENTER 与 commit_check；看门狗统一 5s；清掉重复 owner 与旧枚举 |
| lean 自查修订 | 主代理自查（未经专家代理复核） | In Review（待复审） | 候选/灰/提交改由 `commit_check.ok` 唯一裁，R7 加 `TERMINAL` 只取消不灰；R9/状态图/AC15、20–21 对齐 #10 R8 输入锁（上升沿取消、锁期点按转发、跨解锁整段丢）与 #5 R13 WinEvent；#9 HUD→#13、#5 接口删 `set_input_locked` 调用、补 #6/#10/#13 依赖；新增 R16/F7 `layout_chain` 与 AC22–23；G8 记 #1 纯端口投影缺口，未关闭前 #6 R5 不运行 |
| lean 续审 2 | 主代理复核（lean，未经专家代理复核） | NEEDS REVISION（1 blocker 几何）→ 已修订待复审 | 分离 `anchor_grid(port)` 接触点与 `snap_pose(port,child_kind)` 孩子中心；R3/R6/F2/F3/F7/R16/AC22 与 #1 SL 交互/AC4、#3 R1/R4/AC14 同步，孩子中心=P−L/2，Joint 锚=接触点 P；详见 reviews/drag-and-snap-review-log.md 2026-12-21 |
| lean 续审 3（#6 阻断） | 主代理续审（lean，未经专家代理复核） | NEEDS REVISION（HAND 朝上重叠）→ 已同步待重批 | #6 AC298 证实 HAND 顶置导致向下链重叠；#2 F9 改 HAND 为朝下出端口，F7 说明改为孩子上端接触 P、child_anchor=P、snap_pose=P−L/2 不变；原批准失效回退 In Review；详见 reviews/drag-and-snap-review-log.md |
| lean 续审 4（#7 阻断） | 主代理（lean，未经专家代理复核） | NEEDS REVISION（链尖取下无调用路径）→ 已修订待复审 | 旧批准失效回 In Review；R7/R8/R9/R14/依赖/AC25–27 接入 #5 R6b `detach_tip` 与 #7 `record_detach_to_pool`／`shelf_drop` 事务；非取下仍取消，失败不退款；详见 reviews/drag-and-snap-review-log.md |
