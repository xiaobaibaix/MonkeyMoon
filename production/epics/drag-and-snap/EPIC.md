# Epic: 拖拽与吸附

> **Layer**: Core
> **GDD**: design/gdd/drag-and-snap.md
> **Architecture Module**: application/drag_controller.gd（#4）— pointer / drag session 的唯一路由；presentation/monkey_view.gd、presentation/drag_ghost.gd 的 ghost 外观（#4/#8 共享）
> **Status**: Ready
> **Stories**: Not yet created — run `/create-stories drag-and-snap`

## Overview

本 epic 交付 #4 拖拽与吸附：唯一输入通道（`InputEventScreenTouch` / `InputEventScreenDrag`）、拾取、拖动跟随与吸附（含迟滞）、非法反馈、预挂预告触发、提交 / 取消、中断处理、托举拖拽与栖架暂存落点。它落在 `application/drag_controller.gd`（pointer / drag session、deadzone、pick hold、hover、cooldown、ghost pose 的唯一路由）以及 `presentation/monkey_view.gd`、`presentation/drag_ghost.gd` 的 ghost 外观。本 epic 不裁决合法性（#5）、不计算负载（#3）、不渲染表情（#14）、不负责栖架容量规则（#7）与断链演出（#8/#10）。

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0001: Fixed-Tick Attempt Runtime and Ordered Dispatch | 固定 60Hz 尝试时钟、整数子刻累加与同步单线程固定调度顺序 | MEDIUM |
| ADR-0002: Authoritative State Ownership and Immutable Snapshots | 单一写者、拒绝零写入、不可变快照与只读 DTO | LOW/MEDIUM |
| ADR-0003: Coordinate, Port and Geometry Authority | 坐标 / 端口 / 几何唯一实现；`round1` 与十分位整数比较；F9 锚点几何与 `ports_at` | LOW（纯数学）/ HIGH（Canvas 实机） |
| ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation | 严格 JSON、D2 缺键、D10/D11 未知 kind 与 sick 校验、离线搜索不建模托举 | HIGH |
| ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear | 尝试生命周期门控、WinEvent 幂等与同 tick 顺序（入口 A/B、窗口与断链） | LOW（状态）/ HIGH（时序假设） |
| ADR-0007: Scene Composition, Input Routing and Presentation Boundary | 场景组合、单一 ScreenTouch/ScreenDrag 输入通道、图层 z 序与表现只读边界 | HIGH |
| ADR-0008: Godot 4.7.1 Physics/Canvas Capability Verification | 4.7.1 物理 / Canvas 能力探针（拾取 Area、Canvas 公式、视口 / 相机）；仅 headless 探针证据 | 已实测（仅 headless）/ 真机 HIGH、NOT ASSESSED |
| ADR-0015: Attempt Input Ordering and Cross-ADR Interface Reconciliation | 实时指针路径与固定 tick 窗口边界的输入顺序、跨 ADR 接口调和（保留 `_process` 的 PRESSED / 弹簧语义） | HIGH |

**Engine Risk（最高）**: HIGH — ADR-0007 的 Control 双焦点与真实窗口触摸 / 鼠标事件传播、ADR-0015 的真实窗口 ScreenTouch/ScreenDrag 顺序与 `_process` 相对时刻、ADR-0004 的严格解析；ADR-0008 仅有 headless 探针（真机 / 输入 / 渲染仍 HIGH、NOT ASSESSED）。

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-drag-snap-001 | 唯一输入通道：开 `emulate_touch_from_mouse`，**只**处理 `InputEventScreenTouch/ScreenDrag`（删 MouseButton/MouseMotion 分支，否则双触发拾取两次）；按下锁 `_active_index`，其余指针全部直接 return；PRESSED 计时必须由 `_process` 推进（静止无事件）。 | ADR-0007, ADR-0015 ✅ |
| TR-drag-snap-002 | 三分支无缝隙：位移≤8px→TAP_VIEW（不论 hold）；>8px ∧ hold≥0.15s→DRAGGING；>8px ∧ hold<0.15s release→CANCEL；状态集 IDLE/PRESSED/DRAGGING/TAP_VIEW；`DEADZONE=8px`、`PICK_HOLD=0.15s`。 | ADR-0007 ⚠️ partial |
| TR-drag-snap-003 | 拾取查询 `intersect_shape` + `CircleShape2D`，`PICK_RADIUS=0.45` 格；必须显式传 `collide_with_areas=true`、`collide_with_bodies=false`、`collision_mask=1<<LAYER_MONKEY`、`exclude=[dragged_area.get_rid()]`；在物理步内或 `await physics_frame` 后查询；只查 `#5.can_pick(node)==true`；需 #1 提供 `RID→ChainNode` 映射与 LAYER_MONKEY 层号；`blocked_by` 被压住的不可拾取。 | ADR-0007, ADR-0008 ✅ |
| TR-drag-snap-004 | 坐标：`world = get_canvas_transform().affine_inverse()*event.position`；拖拽可视体挂 `DragLayer=CanvasLayer(layer=2)` 内 `DragBody`；`world_visual = inv(canvas)*DragLayer.get_final_transform()*DragBody.position`，反向 layer 坐标走同一链；数据格↔px `to_world_px(g)=Vector2(g.x,−g.y)*100`；吸附目标 `to_world_px(snap_pose(...))`（孩子中心，不是 `port.anchor_pos`）；不得混用空间。 | ADR-0007, ADR-0003 ✅ |
| TR-drag-snap-005 | 双锚身份（唯一几何来源）：`anchor_grid(port)=Vector2(anchor_pos.x,−anchor_pos.y)/100`（接触点 P，数据格 +y 向上）；`snap_pose(port,child_kind)=anchor_grid(port)−Vector2(0,child_kind.length/2)`（孩子体中心）；`ghost_pos=snap_pose`；`Joint.parent_anchor==child_anchor==anchor_grid(port)`（≠孩子中心）；`visual_grid=Vector2(world_visual.x,−world_visual.y)/100`；距离/预览/布局/弹簧全用中心；禁止第二套局部偏移。 | ADR-0003, ADR-0007 ✅ |
| TR-drag-snap-006 | 跟随：指数阻尼 `x += (target−x)(1−e^{−dt/τ})`，普通 `FOLLOW_TAU=0.06s`、吸附 `FOLLOW_TAU_SNAP=0.04s`（目标为 `snap_pose` 的 px）；`MAX_LAG=0.2` 格超限快进；提交/查询用可视体位置（非手指）；抬手结束无惯性；进吸附后手指可继续动，两者允许分离。 | ADR-0007, ADR-0015 ⚠️ partial |
| TR-drag-snap-007 | 每帧一趟 `all_ports()` 扫描（含非法/已满/被锁），先算 `d`，再 `is_legal(port,kind)` 做结构早退，之后必须调同一个 `commit_check(parent_of(port), dragged, port, replacing_joint=joint_of(dragged))`；可提交 ⇔ `commit_check.ok==true`（`OVERLOAD_WARN` 仍 true）；`PORT_SCAN_R=0.8` 格；不得自算占用/成环/超载；`commit_check/is_legal` 不得触发 `solve()`。 | ADR-0007, ADR-0003, ADR-0004 ✅ |
| TR-drag-snap-008 | 迟滞/候选唯 #4 裁定：状态 `_active_port` + 其 `SNAP_EXIT`；`SNAP_ENTER=0.6`/`SNAP_EXIT=0.8` 格；旧 active 若 `d≤其 exit` 且本帧仍可提交则保持（不再比 score）；否则在 `d≤enter` 且 `commit_check.ok` 的候选取最小 `score=d+ANGLE_BIAS·\|Δθ\|/90°`（`ANGLE_BIAS=0.10` 格；Δθ 仅 TAIL_A/TAIL_B，HAND 恒 0；父中心→吸附位零向量→0°）；无候选=NO_PORT；切换目标沿用旧目标退出半径。 | ❌ No ADR |
| TR-drag-snap-009 | 灰反馈逐端口：`gray(port) = d≤SNAP_ENTER ∧ commit_check.ok==false ∧ reason∈{NO_PORT,PORT_TAKEN}`；`CYCLE/NOT_MOUNTED/PROTECTED/TERMINAL` 不灰；`is_legal==false` 也不灰；不是全局 bool。 | ADR-0007 ⚠️ partial |
| TR-drag-snap-010 | 松手同帧必须以当帧可视体位姿**重跑 R4**（禁读帧缓存）；`commit = release ∧ d≤SNAP_ENTER ∧ commit_check(...).ok`；松手得到的 `CommitResult` 原样交 #5，不二次计算；重挂必传 `replacing_joint=joint_of(dragged)`（恒等于旧关节）。 | ADR-0001, ADR-0007, ADR-0015 ✅ |
| TR-drag-snap-011 | 松手分流：ok（NONE/OVERLOAD_WARN）→提交（同帧把结果交 #5）；`{NO_PORT,PORT_TAKEN}`→拒绝（灰点+`SHAKE=0.3s`+回起点）；`{CYCLE,NOT_MOUNTED,PROTECTED}`→取消（不摇头）；`TERMINAL`→取消（不灰不摇）；无候选/端口消失/`d>SNAP_ENTER`→取消；栖架/堆区见 018/019；`RejectReason` 无 LOCKED。 | ADR-0006 ⚠️ partial |
| TR-drag-snap-012 | 位置态通知（#7 是 #2 五位置态唯一写者）：进入 DRAGGING 同帧 `#7.record_drag_started(node_id)` 恰一次；任何取消同帧 `#7.record_drag_canceled(node_id)` 恰一次；成功提交不调 cancel（#5 调 `#7.record_mount_success`）；detach 成功走 `#7.record_detach_to_pool`；#4 不写 #2 位置态、不写 #5 机制态。 | ADR-0002, ADR-0007 ✅ |
| TR-drag-snap-013 | `input_locked` 只读 #5，永不调 `set_input_locked`；每帧先于所有输入判断采样，0→1 上升沿同帧取消 PRESSED/DRAGGING（清 `_active_index`、可视体回起点、不灰不摇）；锁期起手不 `can_pick`；锁内松手位移≤DEADZONE → 转发 `#10.on_restore_tap()` 恰一次（不播 TAP_VIEW），>DEADZONE 丢弃；跨 1→0 解锁仍按住的**整段手势丢弃**，直到全部手指抬起；`input_locked==true` 不得残留 PRESSED/DRAGGING。 | ADR-0007, ADR-0006 ✅ |
| TR-drag-snap-014 | 同帧竞态：收到 `#5 R8` 只读 `BROKEN{joint_id,frame}` → 当帧取消回起点（位置态交 #7，节点 BROKEN 时 #7 记 Restoring），不等演出帧、不加锁、不产生第二断链；`#5 R13` 同帧 `WinEvent` 走 `on_win_event(e)`：调用 #5 提交前先置本地 `_commit_call_active=true`，同步回送只记终局并放行自己的提交收尾后清 flag；独立拖拽收到则同帧取消 + `record_drag_canceled` 恰一次、不灰不摇；`terminal_won==true` 后不拾取/不建候选/不预览，同帧 release 的 `commit_check` 返回 TERMINAL → 只取消；只读 `terminal_won`，不设独立 latch。 | ADR-0007, ADR-0006 ⚠️ partial |
| TR-drag-snap-015 | 非锁中断：`InputEventScreenTouch.canceled`、`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT` → 取消；看门狗 `DRAG_IDLE_TIMEOUT=5s` **仅**在已失焦/前台切换后未收 canceled/released 时启用；静止本身永不取消拖拽；恢复前台 `_active_index=-1`、不恢复拖拽。 | ADR-0007 ✅ |
| TR-drag-snap-016 | 输入分发：拾取在 `_input` 做，`get_viewport().is_input_handled()` 让位给已消费的 UI；#13 HUD 根 Control 常驻 `MOUSE_FILTER_IGNORE`、只有可交互子控件 `STOP`；拖拽中不允许弹任务面板，被外部弹出 → 先取消拖拽；不引用 #1 E7 的月亮判定圆。 | ADR-0007 ✅ |
| TR-drag-snap-017 | 托举拖拽：独立 `DragMode.SUPPORT`，只允许来源 `drag_origin∈{Available(池),Staged(栖架)}`（Mounted 只能普通挂载/换端口）；目标 `#5.can_support(target_joint)`；`lift_anchor = T.child_node.position + Vector2(0,SUPPORT_MIN_DY) + dir_to_parent*SUPPORT_MIN_DY`，`dir_to_parent=(T.parent_anchor−T.child_node.position).normalized()`（零向量取 ZERO），`SUPPORT_MIN_DY=0.5` 格（owner #5，只读）；`anchor_pos=Vector2(lift_anchor.x,−lift_anchor.y)*100`，`normal=dir_to_parent`；生成 `PortType.LIFT`（不进 hand/tail 集合）；无灰点，失败仅枝条轻颤。 | ADR-0003, ADR-0004 ⚠️ partial |
| TR-drag-snap-018 | 落点 4 类：端口 / 栖架 / pile_rect（仅 Mounted 链尖取下）/ 空白出界。栖架落点 `slot=#7.shelf_slot_at(drop_pos_grid)`（数据格，先经 #1 F1 逆变换），`slot<0`→非栖架区按取消；#4 只调 `#7.shelf_drop(node,slot)`，**不得自行取整/猜槽**；回执固定 `{accepted, reason}`，`accepted==(reason==NONE)`，`reason∈{NONE,SHELF_FULL,SLOT_TAKEN,INVALID_SLOT,INVALID_NODE}`；失败按取消回起点、不摇头。 | ADR-0002, ADR-0003 ⚠️ partial |
| TR-drag-snap-019 | 链尖取下回池：仅 `drag_origin==Mounted` 且落点在 `#1 F6 pile_rect` 内 → 松手同帧 `#5.detach_tip(node_id)` 恰一次；true → 同帧 `#7.record_detach_to_pool(node_id)` 恰一次并结束（不调 cancel、不提交端口）；false → 不调回池、按取消 `record_drag_canceled` 一次；`Available/Staged` 落 pile_rect 仅取消（不调 detach，pile_stack/槽不变）；除端口提交、栖架事务、该取下回池外无其它成功落点。 | ADR-0002, ADR-0006 ⚠️ partial |
| TR-drag-snap-020 | 离线纯布局核：`layout_chain(level: LevelDef, edges: Array[MountEdge]) -> ChainLayout`；`MountEdge={child,parent,port}`；`ChainLayout{ok:bool,error:StringName,nodes:Dictionary[String,Vector2],joints:Dictionary[String,JointLayout]}`，`JointLayout{parent_node,port,parent_anchor,child_anchor}`；`ok==false` 时两字典空，`error∈{BAD_EDGE,UNKNOWN_PARENT,UNKNOWN_PORT,CYCLE}`；边序无关确定性，按 String 字典序输出；不建/改 Node、不读 `get_tree()`/实时物理、不写 #5 状态、不调 #3、无 RNG、不判负载；`nodes[child]==snap_pose`，两 anchor==contact point。 | ADR-0003, ADR-0004 ✅ |
| TR-drag-snap-021 | 预挂预告：`preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`（返回 `target_tenths,target_c_tenths,target_band,parent_tenths,parent_c_tenths,parent_band,worst_band,worst_joint_id`，全为 tenths 整数/枚举、无 float）；`ghost_pos==snap_pose`；触发=悬停合法端口≥`HOVER_DELAY=0.12s` 且非冷却；每次悬停只调 1 次（展示期不重算），`PREVIEW_CD=0.3s`；只比较 `target_band` 与 `base_band=band_of_lc(tenths(round1(W_sub_before)), p.target_c_tenths)`（同分母），仅更高才播 `PREVIEW_HOLD=0.5s` 表情；`parent_band` 仅诊断；不改模型；向 #14 发 `preview_request(parent, band)`；MVP 只交数值/合法性，不交可见预警。 | ADR-0003, ADR-0015 ⚠️ partial |
| TR-drag-snap-022 | 每帧预算：按下 1 次 shape 查询；拖拽中每帧 1 趟端口扫描（N≈20，纯距离+O(1) 谓词）；每次悬停 1 次 `preview_ratio`；松手 1 次 `commit_check` 重查；`commit_check/is_legal` 不得调 `solve()` 或逐关节 `subtree()` 分配。 | ADR-0007, ADR-0003 ✅ |
| TR-drag-snap-023 | 常量唯一 owner（#4）：PICK_RADIUS .45格、PICK_HOLD .15s、DEADZONE 8px、SNAP_ENTER/EXIT .6/.8格、FOLLOW_TAU/τ_snap .06/.04s、MAX_LAG .2格、HOVER_DELAY .12s、PREVIEW_HOLD/CD .5/.3s、SHAKE .3s、ANGLE_BIAS .10格、DRAG_IDLE_TIMEOUT 5.0s；#5 不得重定义。 | ADR-0002 ⚠️ partial |
| TR-drag-snap-024 | 拖出屏幕：位置钳制在可视矩形内并留 0.5 格边距；查询位置=钳制后的可视体位置。 | ❌ No ADR |

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/drag-and-snap.md` are verified
- All Logic and Integration stories have passing test files in `godot/tests/`
- All Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` — each screen touched for UI, plus a lead sign-off for Visual/Feel

## Next Step

Run `/create-stories drag-and-snap` to break this epic into implementable stories.
