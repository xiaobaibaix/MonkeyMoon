# ADR-0007: Scene Composition, Input Routing and Presentation Boundary

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的局部勘误：** 外部输入只走 `AttemptCoordinator.on_pointer(event)`（指针，交 #4）与 `AttemptCoordinator.handle(intent)`（非指针 intent，包括 `start_level`、重载、退出和继续）；`start_level(level_id)`、`request_reload()`、`request_exit()` 不是独立公开方法。锁上升沿由协调器同步调 `DragController.observe_input_lock()`；退出等 intent 必须在 `handle` 内经过 controller gate。重载/新尝试先观察解锁再 `on_attempt_reset()`；手势时序与 `checked`/重入规则以 ADR-0015 为准。其余场景/输入路由边界不变。

## Date

2026-12-21

## Last Verified

2026-12-21 — 对已批准 GDD #1/#4/#7/#11/#13、`docs/architecture/architecture.md`（Module Ownership、Data Flow 1–6、API Boundaries）、已接受 ADR-0003 与 ADR-0008、以及 `docs/engine-reference/godot/` 的 4.7.1 参考做了 lean 自查；**未经专家代理复核**，未运行 `/architecture-review`，用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adr-0004-0007-2026-12-21`，选择“接受 ADR-0004–0007 为 Accepted，并继续 /architecture-review”）。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode
- Engine specialist validation — skipped — lean mode

## Summary

Godot 场景是组合的骨架，不是状态机。静态层级、HUD 和可调参数放进编辑器 `.tscn`，由唯一组合根 `AttemptCoordinator` 实例化 `LevelView` 与 HUD、绑定并打开输入闸门；`LevelView` 拥有当前关只读的 `RID → ChainNode` 注册表。游戏拖拽只接受 `InputEventScreenTouch`／`InputEventScreenDrag`（项目开启 `emulate_touch_from_mouse=true`，不设鼠标双路径）：同一时刻只有一个主 pointer，modal 阻断新拾取并先取消旧拖拽，失焦/取消事件与跨解锁都要求一次新的按下来重新开始。屏幕坐标只用 ADR-0003 的网格公式与 ADR-0008 已测的 `world_visual = inv(canvas_transform) * DragLayer.get_final_transform() * DragBody.position` 链路，`anchor_grid`、`snap_pose`、`world_target_px` 与 `DragLayer` 目标必须同源。展示层只读 DTO/冻结结果并发 intent，不写权威字段、不读 `#12.pending`，也不裁决 `#13` 退出闸门；准入由 controller gate 在 owner 写入前执行。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1.stable.official.a13da4feb；GDScript 4；Compatibility；120 Hz physics tick；工程根 `godot/`（1080×1920 viewport、override 540×960、`canvas_items`） |
| Domain | 场景组合、`CanvasLayer` 屏幕层、`Control`/`Viewport` 输入与焦点、`InputEventScreenTouch`/`InputEventScreenDrag`、Area2D RID 拾取、展示层只读边界 |
| Layer | Presentation；输入入口与组合根位于 Application 边界（不新增 Core/Foundation API） |
| Knowledge Risk | **HIGH**：4.5–4.7 的 Control 双焦点、真实窗口的触摸/鼠标事件传播与 modal 焦点尚未实录。**LOW（仅限探针范围）**：Canvas 公式、120 Hz 时钟与 Area2D 形状查询有 ADR-0008 的 11/11 headless 探针；这些不构成焦点或真实输入的证据 |
| References Consulted | `docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/modules/ui.md:19-29,47-60,89-91`；`modules/input.md:8-10,16-18,51-62,77-80`；`breaking-changes.md:24,54`；`current-best-practices.md:130-153`；`probes/4.7.1/RESULTS.md`；已接受 ADR-0003、ADR-0008；`docs/architecture/architecture.md:63,117,134-137,153-162,191-196,305-306,369,404` |
| Post-Cutoff APIs Used | `InputEventScreenTouch`/`InputEventScreenDrag`、`InputEvent.index`、`InputEvent.device`、`Viewport.get_canvas_transform()`、`CanvasLayer.get_final_transform()`、`Viewport.is_input_handled()`、`PhysicsDirectSpaceState2D.intersect_shape()`、`Area2D.get_rid()`、`Control.mouse_filter`、`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT` |
| Verification Required | ① 真实窗口下鼠标点击经 `emulate_touch_from_mouse` 只产生一条拖拽、无双拾取；② 4.6+ 双焦点下 touch/pointer 与键盘/手柄焦点互不串扰，modal 前后焦点转移与恢复，**不得把 `grab_focus()` 成功当验收**；③ `_input` 中 `is_input_handled()` 的 UI 消费时序；④ 不同设备宽高比与窗口变化下的 Canvas 公式；⑤ 新加入 Area2D 到下一物理步前不可拾取。未完成前相关项记 NOT ASSESSED，不得写成 PASS |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | **ADR-0003（Accepted）** Coordinate, Port and Geometry Authority：`to_world_px`、`anchor_grid`、`snap_pose`、`PortSpec.id` 的唯一几何来源。**ADR-0008（Accepted）** Godot 4.7.1 Physics/Canvas Capability Verification：已测 Canvas 合成式、Area2D 查询与时钟/暂停事实。0008 的 Enables 已列出 0007 |
| **Enables** | **ADR-0011（Should，待写）** Pause, UI Dual Focus and Pointer Arbitration：以其依赖的输入/边界为前提；以及 `attempt_coordinator.gd`、`drag_controller.gd`、`level_view.gd`、`hud_controller.gd`/`results_panel.gd`/`pause_menu.gd` 的生产实现 |
| **Blocks** | 未接受前，不实现生产场景壳、输入路由和 `UILayer/UI` 路径契约；阻断任何「运行时 `new` 整棵场景树」「鼠标+触摸双路径」「第二个 RID 映射或第二份权威缓存」的实现 |
| **Ordering Note** | Architecture 的 ADR backlog（`architecture.md:369`）只列 0003 为前置；本 ADR 同时消费已接受 0008 的实测证据。0008 只证明了 headless 能力，4.6+ 双焦点与真实输入传播仍交给 ADR-0011 和真实窗口验证。实现顺序：场景 → 只读绑定 → 输入 → UI intent/闸门 → 切 `run/main_scene` |

## Context

### Problem Statement

架构规定了 #1 的场景层级、#4 的输入/坐标、#13 的 HUD 与结果，以及「Presentation 只读、owner 唯一写入」；但若没有一份可执行的组合边界，代码很容易各自长出一套：`Control._gui_input` 或 InputEventMouseButton/MouseMotion 再开一条拖拽路，`LevelView` 和 HUD 的节点由脚本随手 `add_child` 建出，HUD 缓存一份 used/星数或读 `#12.pending`，或者在 UI 里另设退出闸门。当前可玩切片是 **VERTICAL SLICE - NOT FOR PRODUCTION**：`godot/scripts/presentation/slice_board_view.gd` 在 `_gui_input` 里自行处理 `InputEventScreenTouch`/`ScreenDrag` 并以 `mouse_filter=STOP` 的根 Control + `_draw()` 画世界，`godot/scripts/application/attempt_runtime.gd` 把状态机与组合放在一个 `RefCounted` 里（`godot/scripts/ui/slice_main.gd` 也是单脚本）。这些证明了闭环可玩，不能作为生产场景/输入/展示边界的模板。

同时，旧原型 `godot/src/game/board.gd` 仍有鼠标事件分支和 80 px 数据；若直接复用会把「鼠标 + 开启 emulate_touch 后的 ScreenTouch」造成双触发，或让 `get_screen_transform()`/Node global position 混入世界坐标。Godot 4.6+ 又把 Control 的 mouse/touch focus 与 keyboard/gamepad focus 分开（`modules/ui.md:19-20`），但本项目没有实录；不能凭文档推断 modal 焦点行为已经成立。

### Constraints

- **GDD 是玩法/公式/接口的唯一权威。** 本 ADR 只钉场景组合、输入路由、坐标适配与展示边界；不重定义 #4 的阈值/迟滞、#5 的合法性、#11 的星级或 #13 的显示时机。发现冲突回到 GDD 变更流程，不在代码里选一个。
- **场景优先（AGENTS §16）。** 能放编辑器的静态形状、颜色、碰撞体、位置、UI、树枝、地面、月亮一律在 `.tscn` 摆放，参数走 `@export`；可调参数优先中文名，数据数组保留英文并加 `##` 说明。运行时创建只能是数据/物理决定的封闭清单（Decision 第 1 条）。
- **单线程、同步、非重入。** 逻辑顺序由 `AttemptCoordinator` 的显式调用和固定 tick 决定；不得靠 signal 连接顺序、Node 添加顺序、`call_deferred`、`await` 或 Tween 完成决定结果（`architecture.md:200-208`）。
- **只有一个输入入口。** 游戏拖拽只收 #4 的两类 `ScreenTouch`/`ScreenDrag`，项目设 `input_devices/pointing/emulate_touch_from_mouse=true`；MouseButton/MouseMotion 分支必须删除。`InputEvent.device==0` 是合法默认值而非“未设置”哨兵（ADR-0008；`modules/input.md:8-10`）。
- **一个字段一个写者。** #5 写 Chain/window/used/decoy_used/terminal_won/input_locked/break_pending 等；#7 写位置态/pile/shelf/snapshot；#10 写 RestoreState/elapsed 并独占 `set_input_locked` 通道；#11 冻结 WinSettlement；#12 拥有存档文件与 pending。Presentation 不能通过 Node 引用、动画或信号旁路这些 owner。
- **状态只通过只读 DTO/冻结对象可见。** 任何 DTO 不得携带 Node、Area2D、RID 作为身份；`Node` 只在场景/坐标适配层存在。`WinSettlement`、`WinEvent`、`TimeoutSnapshot` 等按 GDD 的冻结语义读取，不读 `#12.pending`。
- **视口/图层固定。** 设计视口 10.8×19.2 格，1 格=100 px；世界 `z_index` 固定且不得运行时改序（#1 SL6）；`UILayer.layer == 1` 且 `DragLayer.layer == 2`（#1 SL9，L63）。DeviceMask 画在 UILayer 最上层，不进玩法（#13 R12）。
- **GDScript 4 / Godot 4.7.1。** 4.5–4.7 晚于模型 cutoff；不得把未在 `docs/engine-reference/godot/` 或 4.7.1 探针里出现过的事实写成已验证。

### Requirements

- **REQ-7.1 场景静态化。** 关卡/ HUD 的所有静态节点来自 `.tscn`；运行时新增只允许 `PinJoint2D`（仅 anchor 到 anchor 的动态挂接）、受力框架（纯画）与断链后重建的物理件。严禁 `new`/`add_child` 生成可编辑器摆放的 shape、颜色、碰撞体、位置、UI 根、drag ghost 或遮罩。
- **REQ-7.2 组合根唯一。** `AttemptCoordinator` 是唯一实例化/绑定/销毁 `LevelView` 与 HUD 的地方；必须等 `SaveStore.load_or_recover`、关卡解析与视图/端口绑定完成后才开放输入。它不计算 load/window/star，只编排 owner。
- **REQ-7.3 RID 映射单一。** 当前关的 `RID → ChainNode` 表由 `LevelView` 建立并只读暴露 `chain_node_for_rid(rid)`；#4 的 intersect 命中只查它；重载/销毁/重建必须失效旧 RID，#4 不持有第二张表，RID 不当持久身份。
- **REQ-7.4 单指针单路由。** 只有 `InputEventScreenTouch`/`InputEventScreenDrag` 进入 `DragController`；记录 `_active_index`，第二指全部丢弃；主指释放/取消才结束。UI 已消费的输入不开始拾取，HUD 根 `Control` 常驻 `MOUSE_FILTER_IGNORE`，只让真正可交互控件设 `STOP`。
- **REQ-7.5 modal 与焦点。** modal/pause/结果/遮罩等阻断态下不开始新拖拽；打开 modal 必须先取消现有 pointer session。失焦、`ScreenTouch.canceled`、锁上升沿/断链通道都按 #4 R9 取消；跨解锁不得恢复旧手势；watchdog 只在 focus_out/前台切换后启用；重获焦点后必须等新的按下。
- **REQ-7.6 UI 路径/层号固定。** `Level/UILayer/UI` 是 UI 根；`UI/DeviceMask`、`UI/SystemButtons`、`UI/PauseMenu`、`UI/ResultPanel`、`UI/Overlays/ShopLayer` 均为 `UILayer/UI/…` 的子节点。`Level/DragLayer(CanvasLayer, layer=2)/DragBody(Node2D)` 承载拖拽中的可视体。
- **REQ-7.7 坐标同一公式。** `world_visual = inv(canvas_transform) * DragLayer.get_final_transform() * DragBody.position`；`anchor_grid` 是接触点，`snap_pose` 是实体中心；hover、灰态、距离、提交都用中心。drag ghost 只做表现；拾取用 Area2D 圆形半径 0.45 格（45 px）、mask 1 与 `exclude` 拖拽 RID。禁止 `get_screen_transform()`。
- **REQ-7.8 展示只读。** `LevelView`/各 View/HUD/结果/暂停只读快照、DTO、冻结算或自己局部的纯视觉状态，只能发 intent；不写 loop owner 字段，不调用 `commit`/`set_input_locked`/`start_restore`，不重算星级/剩余，不读 `#12.pending`。
- **REQ-7.9 controller gate。** `#13 R9` 的退出禁用、`timeout_closed` 无暂停菜单、重载/清除进度等准入门由 controller gate 在 intent 到达 owner 前以权威状态复核；UI 的禁用态只是呈现。拒绝必须零写入，不新建第二套状态机。
- **REQ-7.10 预算边界。** #4 R12 的每帧查询/扫描预算、无 `solve()` 与一次性 `commit_check` 不被 UI/视图的重复检查或预览破坏；表现动画、Tween、焦点处理不得进入判定时间或 owner 时钟。

## Decision

### Architecture Diagram

```text
Editor-authored .tscn (static tree, @export)
┌──────────────────────────────────────────────────────────────────────┐
│ LevelView                                                            │
│   Camera2D / Background / Tree / Pond / Moon / ChainLayer /          │
│   MonkeyLayer / Pile / Shelf / FX              (world z 固定; #1 SL6)│
│   UILayer (CanvasLayer.layer = 1)                                    │
│     UI (Control, mouse_filter = MOUSE_FILTER_IGNORE)                 │
│       DeviceMask / SystemButtons / PauseMenu / ResultPanel / ...     │
│   DragLayer (CanvasLayer.layer = 2)                                  │
│     DragBody (Node2D) ─ DragGhost (visual only)                      │
└──────────────────────────────────────────────────────────────────────┘
          ▲ instantiate / bind / teardown               │ read-only DTO
          │ (PackedScene, once per level)              ▼
AttemptCoordinator (composition root, Application) ◄── LevelView + HUD
  • owns active LevelView/HUD lifecycle and input gate
  • start_level → parse → bind → bind view/HUD → OPEN input gate
  • teardown → CLOSE gate/cancel → clear RID map → free view → free HUD
                    │
                    │ input ingress: only ScreenTouch / ScreenDrag
                    ▼
             DragController (#4)  —— reads LevelView.chain_node_for_rid(RID)
                    │                    (read-only, current session only)
                    ├── ghost pose → DragBody (presentation only)
                    └── on release → #5.commit_check → #5.commit; #7 callbacks

button / gesture intent → AttemptCoordinator gate → owner command
owner state → snapshot/DTO → draw only; presentation never mutates authority
```

数据方向固定为两条：**owner → 只读 DTO/快照 → View/UI**；**UI/手势 → intent 或 pointer → `AttemptCoordinator` gate → owner 命令**。View/UI 到 owner 没有直接 setter 通道。

### Key Interfaces

| 名称（规划模块 / 入口；出处） | 约定 |
|---|---|
| `AttemptCoordinator` — `godot/scripts/application/attempt_coordinator.gd`（`architecture.md:117,254`） | 唯一组合根与输入入口。负责 `on_pointer(event)`、`handle(intent)`（`start_level`、重载、退出、继续均为 intent kind）与 `logical_tick(t)` 的显式全序（ADR-0015）；实例化编辑器场景、绑 `LevelView`/HUD、开合输入闸门。它不拥有 Chain/Pool/win/star 状态，不修改 owner 字段，只编排已授权命令。 |
| `LevelView` — `godot/scripts/presentation/level_view.gd`（`architecture.md:134-145`） | `bind_level(level_def, layout)`、`apply_snapshot(...)`、`camera_pose`、`rid_to_view` 属场景/几何适配；从场景中已摆好的 `MonkeyPickArea` 建**当前关** `RID → ChainNode` 表。所有显示值来自 `LevelDef`/只读快照/只读布局，不写链或池。未绑定/已销毁时不得返回旧表项。 |
| `LevelView.chain_node_for_rid(rid)`（#1 L188） | #4 的 intersect 命中后**唯一**查询入口，返回该 RID 对应的只读 `ChainNode`（或其 id，交给 #5 的只读判断）；#4 不得另建 RID 字典、不得把 RID 写入 DTO/存档。绑定时建表，关卡重载/视图重建时整体失效；新 `Area2D` 入树后要等一个物理步才可被查询命中（ADR-0008）。 |
| `DragController` — `godot/scripts/application/drag_controller.gd`（`architecture.md:153-162,255`） | `on_pointer(event)` 只接受 `InputEventScreenTouch`/`InputEventScreenDrag`；自己拥有 `_active_index`、deadzone/pick hold、hover、ghost pose 与 `tick_visual(delta)`；经 gate 的 pointer 是唯一输入。只读 #5.can_pick/is_legal/commit_check 与 `chain_node_for_rid`；去 `#5.commit`/#7 的回调只以 #4 的授权命令形状触发，不写 #5/#7/#10 状态。 |
| `HudController` / `ResultsPanel` / `PauseMenu` — `godot/scripts/ui/*.gd`（`architecture.md:136,178-180`） | `render_snapshot(...)`、`show_result(settlement)`、`request_intent(...)`、`modal_pointer_filter` 等表现接口（architecture 建议名）。`show_result` 只接收 `#11` 冻结的 `WinSettlement`；`request_intent` 只发值对象 intent，不直接调 owner。所有可点控件都必须有明确归属和可见禁用态。 |
| UI 路径 / 层号（#1 SL9 L45、L63；#13 R12） | `UILayer`、`DragLayer` 是 `LevelView` 的直接子节点；`UILayer.layer == 1`、`DragLayer.layer == 2`。`UILayer/UI(Control)` 是唯一 UI 根；`UI/DeviceMask`、`UI/SystemButtons`、`UI/PauseMenu`、`UI/ResultPanel`、`UI/Overlays/ShopLayer` 是短路径，完整路径为 `UILayer/UI/...`。`DragLayer/DragBody` 只在屏幕层。 |
| 输入入口（`AttemptCoordinator` 的 `_input` 适配） | 先经过组合根的 session/modal gate，再把事件交 `DragController.on_pointer(event)`；同一事件不得再被另一个 `_gui_input` 拖拽消费者处理。进 #4 前检查 `get_viewport().is_input_handled()`；HUD 根 Control 常驻 `MOUSE_FILTER_IGNORE`，只有实际可交互 Control 设 `STOP`（#4 R10）。 |

### Implementation Guidelines

1. **场景优先，运行时创建是封闭例外。** 先把 `LevelView` 的 `Camera2D / Background / Tree / Pond / Moon / ChainLayer / MonkeyLayer / Pile / Shelf / FX`、`UILayer/UI`、`DragLayer/DragBody/DragGhost` 和每只可拾取猴的 `MonkeyPickArea`（Area2D + 正中 CircleShape2D）在 `.tscn` 摆好。`Camera2D` 必须是 Level 的直接子节点（#1 E11）。允许在运行时 `new` 的只有以下三类，并且每处代码注释要写出“为什么数据/物理决定”：① `PinJoint2D`——仅当挂载点取决于玩家拖拽后的实际 anchor 到 anchor（成功提交之后，随断链/重载删除；不得在关卡加载时预摆，也不得用它的物理结果做合法性）；② 受力框架（三角形网格）——只画，不参与物理、不碰撞、不写状态；③ 断链/补枝后重建的物理件——只重建当时确实需要的那一个物理表现件，保持 owner id。除此之外任何 `add_child` 新节点都是违例；参数走 `@export`，面向设计者的调参先试中文名（AGENTS §16.1）。

2. **层号与短路径是硬契约。** `LevelView` 下世界的 `z_index` 按 #1：Background −20、Pond/WaterSurface −10、Moon −9、树枝 Anchor 0、ChainLayer 10、MonkeyLayer 20、Pile/Shelf 30、FX 40；不在运行时改序（SL6）。两个 CanvasLayer 是 Level 的直接子节点且 `layer` 分别为 1/2；`UILayer/UI` 是 Control 根（`mouse_filter=MOUSE_FILTER_IGNORE`），`UI/DeviceMask` 是最上层全屏遮罩（#13 R12）。所有文档简写 `UI/…` 都读作 `UILayer/UI/…`；场景中不得再藏第三套 HUD 根或另一条 `DragLayer`。

3. **组合根只做一次正确顺序。** `start_level` intent（经 `handle(intent)`）只在 `SaveStore.load_or_recover` 已完成且关卡解析成功、得到只读 `LevelDef` 与纯 `layout_chain` 后，才用 `PackedScene` 实例化编辑器场景的 `LevelView` 与 HUD 场景；调 `LevelView.bind_level(...)`；建立 view 的 `RID → ChainNode` 与 `port.id → PortSpec` 只读映射，再绑定 HUD；全部完成后才开输入闸门。`logical_tick(t)`、`on_pointer(event)`、`handle(intent)` 全部走同步串行调用（不能靠树序、`call_deferred`、`await` 或信号连接顺序）。卸载时先用 gate 禁止输入并取消当前 pointer，清空 RID 映射，再释放视图；HUD 不得握着上关的 `WinSettlement` 或旧 view。所有 signal 只能生成 intent/只读视觉更新，不可直接驱动物理或统计。

4. **拖拽输入只有一条路。** `godot/project.godot` 保持 `[input_devices] pointing/emulate_touch_from_mouse=true`（当前 L33）。生产代码不得注册 `InputEventMouseButton`/`InputEventMouseMotion` 的玩法拖拽处理，也不得用 `Control._gui_input` 自建拖拽；`input` 里只把 `InputEventScreenTouch`/`InputEventScreenDrag` 交给 #4。鼠标仍可能原样派发，额外读鼠标就是第二次拾取。不要用 `device==0` 判“未设置”（4.7 的 device id 约定见 `modules/input.md:8-10`）；设备只作诊断。

5. **单活动 pointer 与生命周期。** 按下时记 `_active_index = event.index`；此后所有 ScreenDrag/released/canceled 先判 `event.index == _active_index`，不同就丢弃。第二指的全部 press/drag/release 都不产生第二个拖拽，只有主指抬起才结束（#4 R1/R11）。`ScreenTouch.canceled`、应用/窗口失焦、`BROKEN` 同帧消息、`input_locked` 上升沿按 #4 R9 的同一取消路径清除活动 pointer 并回起点；取消后不自动续接旧手势。`input_locked` 只读 #5，唯一置/清通道是 #10 经 `#5.set_input_locked`；Presentation 不调用该写入。跨解锁仍按住的整段手势丢弃到全部手指抬起；解锁期短按只转发 #10 `on_restore_tap`。watchdog 5 s 只在 focus_out/前台切换后被启用；静止不取消。

6. **modal 阻断在 controller，而不是只靠一个全屏 Control。** modal 指暂停菜单、结果 `PANEL`、`UI/DeviceMask`、设置/确认/清进度弹窗及其他同等阻断态；`WIN_FX` 不占 UI 模态锁（#11）。当组合根标记 modal 生效时，新的 pointer 在进 `DragController` 前被 gate 挡住；如果 modal intent 在拖拽中到达，必须先按 #4 的取消合同结束活动 pointer session，再显示 modal。全屏遮罩/`mouse_filter` 是表现层的保护之一，但不能替代 controller gate。modal 解除后必须等新的 `ScreenTouch` 才能重新开始，旧 pointer 不得复活。HUD 根 Control 只保持常驻 `IGNORE`，确实可点的子控件才 `STOP`；`_input` 拾取前以 `get_viewport().is_input_handled()` 让位给已消费 UI。

7. **失焦与 4.6+ 双焦点。** `NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT`、`ScreenTouch.canceled` 都按 #4 R9 取消 PRESSED/DRAGGING；回到前台后不接受旧 index/旧位置，必须新按下。4.6+ 起鼠标/触摸焦点与键盘/手柄焦点分成两套（`modules/ui.md:19-20`、`modules/input.md:16-18`），因此 `grab_focus()` 只能作为键盘/手柄焦点的视觉操作，**不是** pointer arbiter 或 modal 证明。精确的暂停/结果焦点转移、modal 后台焦点隔离、关闭后焦点恢复由 ADR-0011 决定；本 ADR 只要求它们不得改变 pointer session、不得让背景 Control 在 modal 中触发 intent。未在真实窗口实测前，这项风险保持 HIGH，相关 AC 记 NOT ASSESSED。

8. **坐标与 ghost：只用已测公式。** 坐标代码只允许集中在一个边界 helper / `LevelView` 适配器中，下列等式是实现契约：

   ```text
   world_pointer = get_viewport().get_canvas_transform().affine_inverse() * event.position
   world_visual  = get_viewport().get_canvas_transform().affine_inverse() \
                   * DragLayer.get_final_transform() * DragBody.position
   visual_grid   = Vector2(world_visual.x, -world_visual.y) / 100
   to_world_px(g) = Vector2(g.x, -g.y) * 100
   anchor_grid(port) = Vector2(port.anchor_pos.x, -port.anchor_pos.y) / 100
   snap_pose(port, child_kind) = anchor_grid(port) - Vector2(0, child_kind.length / 2)
   world_target_px = to_world_px(snap_pose(port, child_kind))
   layer_target = DragLayer.get_final_transform().affine_inverse() \
                  * get_viewport().get_canvas_transform() * world_target_px
   ```

   `anchor_grid` 是接触点 P；`snap_pose` 是孩子中心，ghost、hover、候选灰态、距离与提交判定都用它，不拿 anchor 当中心。`DragBody.position` 是 `DragLayer` 的局部坐标（视觉体只作为显示），目标用 `layer_target` 送到同一 `DragLayer` 空间。不得用 `get_screen_transform()`、Node `global_position` 或 `get_canvas_transform()`（相对 Node）替换已测公式；探针给出的 `world_visual` 与数值以 ADR-0008 为准。

9. **拾取只查 `LevelView` 的表。** 在 #4 规定的稳定 physics state 中调用 `intersect_shape`：CircleShape2D 半径 0.45 格（45 px），显式 `collide_with_areas=true`、`collide_with_bodies=false`、`collision_mask=1<<LAYER_MONKEY`（`LAYER_MONKEY=1`）、`exclude=[dragged_area.get_rid()]`；命中后只查 `LevelView.chain_node_for_rid(hit.rid)`。`#5.can_pick` 是能否拾取的唯一门；每帧候选、`is_legal` 预筛与最多一次 `commit_check` 的预算按 #4 R4/R12，禁止在预览/提交里调用求解搜索。`Area2D` 是新加入的物理节点时要等一个物理步才能被 query 命中（ADR-0008）；重建后不要把「刚 add_child」当可拾取。

10. **展示层只读：读什么、禁止什么。** `LevelView`/各 View/HUD/结果/暂停可以写自己的 Node2D 变换、颜色、动画、Tween 等纯视觉状态；其余一律只读：从 `#5/#7/#10/#11/#12` 的不可变快照、只读 DTO 与已冻结 `WinSettlement` 取显示值。禁止写 `used/decoy_used/terminal_won/chain_version/input_locked/timeout_closed/break_pending`、Chain/Pool/Restore 字段或 `#12.pending`；禁止调用 `#5.commit`、`#10.start_restore`、`#10.set_input_locked`、`SaveStore` 的写接口或 `LoadSolver.evaluate_all`。星只能是 #11 F1 的投影（由 #11 提供）；进入 `WIN_FX` 起只读 `WinSettlement.record.stars`，`remaining` 只从 `WinSettlement` 读；不在 UI 重算/缓存成第二份。结果面板的动画只读同一个冻结对象；若需延后读，必须另存不可变快照，不能握住下个结算会改写的活对象。

11. **动画、暂停和 intent 不回流判定。** Tween / UI 动画 / 淡出 / 长按视觉反馈只作表现；暂停时逻辑与表现时钟冻结，UI 局部动画不能修改窗口、坠落/归位窗口或 `t_fall`。所有按钮、滑杆、弹窗按钮都产生 intent 到 `AttemptCoordinator.handle(intent)`，由它调用 owner；Button 的 `pressed` 不能直连 `#5/#7/#10/#11/#12` 的写方法。`#13` F1/F2 的 0.3 s 结果延迟等只是显示时刻，不得用来决定结果。

12. **Gate 与 UI 禁用态。** `#13 R9` 的「退出本关」在 `#5.break_pending==false && #10.RestoreState==IDLE && #10.timeout_closed==false` 之外必须禁用且无响应、零写入；`timeout_closed==true` 时没有暂停菜单。暂停菜单可以按同一只读状态显示禁用样式，但收到退出 intent 时 `AttemptCoordinator.handle(intent)` 仍要以权威状态复核后才允许继续；拒绝不调用 `#10.start_restore`/`#10.clear_fail_record`、不写存档，普通退出保留 FailRecord。`#10` 的 `RestoreState` 不因 UI 的禁用判断而改变，`#13` 也不因此新设一套状态机。`#10 R1b` 重载、`#12` clear-progress 等入口同样先过 controller gate，UI 不直接调 owner。

## Alternatives Considered

### Alternative 1: 运行时用脚本构建整棵 Level/HUD 场景树

- **Description**: 每关 `start_level` 时由 `LevelView`/HUD 脚本 `new()` 或 `add_child()` 生成分支、猴、拾取 Area、Control、遮罩和 ghost；场景 `.tscn` 只做一个空壳。
- **Pros**: 脚本集中，不用在编辑器摆节点；动态变化容易。
- **Cons**: 设计者看不到场景、无法在检查器调参数；节点路径/层号变得隐式，容易破坏 `UILayer/UI`、`DragLayer` 契约；每次装载有分配与生命周期风险，也容易用 Node 树顺序决定结果。
- **Estimated Effort**: 首版看似小，但测试、调参和修复成本大。
- **Rejection Reason**: 违反 AGENTS §16 场景优先与 #1 SL9 的固定层级；封闭的运行时例外只有三类（Decision 第 1 条）。

### Alternative 2: 保留鼠标 + 触摸双路（MouseButton/MouseMotion 与 ScreenTouch/ScreenDrag 都拖）

- **Description**: 桌面读鼠标事件、移动设备读 touch 事件，各写一条拖拽分支，以获得低延迟或复用旧原型代码。
- **Pros**: 旧原型可直接搬；不依赖 emulation 配置。
- **Cons**: 开启 `emulate_touch_from_mouse=true` 后鼠标同时产生触摸事件，一次操作会拾取两次；两个 `_active_index`/状态源会不同步；#4 R1 明令删除鼠标分支。
- **Estimated Effort**: 迁移成本低，但修复双触发/隐藏状态的成本高。
- **Rejection Reason**: 违反 #4 R1，且与单 pointer session、单 gate 相冲突；桌面通过 emulation 走同一路即可。

### Alternative 3: 把拖拽放进 `Control._gui_input`（沿用切片 `SliceBoardView` 方式）

- **Description**: 用 HUD 或棋盘 Control 的 `_gui_input` 处理触摸/鼠标，由 Control 自己拾取并绘制 ghost。
- **Pros**: 可用 Control 的输入分发；切片已存在类似代码，起手快。
- **Cons**: HUD 根 `STOP` 会把触摸先吃掉，根 `IGNORE` 时又无法充当世界拾取；会把 UI 命中与 #4 的 `can_pick`/intersect 逻辑混在一起；world/DragLayer 坐标需二次换算；`SliceBoardView` 的根 `STOP` 与 `_draw` 不是生产模板。
- **Estimated Effort**: 中（要改写 UI/层/坐标）。
- **Rejection Reason**: #4 R10 要求 HUD 根常驻 `IGNORE`、拾取在 `_input` 并让位给已消费事件；`_gui_input` 不能成为第二拖拽路径。

### Alternative 4: 让 Presentation 持有镜像权威状态 / 自己读 `#12.pending` 并裁决结果与退出

- **Description**: HUD 缓存 used/stars/`pending`/restore 状态以少一次调用，结果面板从 `SaveStore.pending` 或本地缓存取数据，菜单直接用本地谓词放行退出。
- **Pros**: UI 更新时少发请求，写完直接画。
- **Cons**: 复制 #11 F1、#10 R1c 与 #5 的合法性，产生第二份真相；`pending` 是存档事务中间态，读它会显示过期/半完成结果；`WinSettlement` 的不可变语义被破坏；owner 状态和 UI 可能分叉且难以测试。
- **Estimated Effort**: 初期小，后续一致性修复大。
- **Rejection Reason**: 违反 #11 R8（只读 WinSettlement、不提供 pending）、#13 R8 与架构唯一写者/controller gate 原则；按钮禁用态只是呈现，不能代替 owner 复核。

## Consequences

### Positive

- 场景、层号、UI 路径和可调参数都在编辑器里可直接查看与调整；显示/玩法代码不再生成静态树。
- 单输入路径 + 单 `_active_index` + 单 modal gate 消除 emulate-touch 双拾取、第二指串话和旧手势复活；桌面/设备行为归一。
- `LevelView` 是 RID 表的唯一所有者，重载时必然失效旧值，避免跨关命中旧 buffered RID；`#4` 不持有第二份数据。
- Presentation 只读 DTO 与 intent，星级/剩余/退出条件不会在 UI 里出现第二套实现；controller 可对每个 intent 做权威拒绝且零写入。
- 已测的 4.7.1 Canvas/拾取/时钟事实被固定为代码公式，减少设备与 UI 层之间的坐标漂移。

### Negative

- 编辑器场景和参数需要人工维护，场景路径/层级变动要同步测试；不像脚本构建那样“一处搞定”。
- 所有用户动作都要包成 intent 再经 controller，弹窗/按钮接线比直连 owner 多一层；需要更多集成测试。
- 4.6+ 双焦点与真实输入尚未实测，交付前必须补真实窗口测试；可能需 ADR-0011 调整焦点策略。
- 需重构当前可玩切片（拆分 `AttemptRuntime`/`SliceBoardView`/`SliceMain`），迁移期会暂时并存两套入口；旧鼠标/80 px 原型不能再作模板。
- `RID → ChainNode` 映射与场景生命周期耦合更紧；新增动态物理件时必须遵守“一个物理步后才可拾取”的时序。

## Risks

| 风险 | 等级 | 缓解/验证 |
|---|---|---|
| 4.6+ Control 双焦点：mouse/touch focus 与 keyboard/gamepad focus 分离，未做实机/探针；`grab_focus()` 成功不能证明 modal 阻隔或焦点恢复 | 高 | 实现不得用 `gui_get_focus_owner()`/grab_focus 作为 pointer gate；ADR-0011 负责实测焦点转移、关闭恢复、背景控件隔离；之前标 NOT ASSESSED |
| 真实窗口触摸/鼠标事件传播未实测；emulate_touch_from_mouse 可能导致鼠标与触摸双拾取 | 高 | 真实窗口/设备验证一次 press 仅一条拖拽；静态检查生产无 MouseButton/MouseMotion 拖拽分支；project 设置固定为 true |
| `_input` 中 `get_viewport().is_input_handled()` 的消费时序未被 4.7.1 探针验证；UI 命中可能误起拖 | 中 | 以真实 Control/按钮事件 fixture 验证；若 #4 R10 的假设不成立，退回 GDD/ADR-0011 修订，不能私加第二条输入路径 |
| 4.5–4.7 类/行为在 cutoff 后；Canvas 公式只在 1080×1920/override 540×960/canvas_items 与 window resize 下实测 | 中 | 只用已测公式；覆盖 9:16–9:20/宽屏 DeviceMask 与窗口变化；若失败改探针并回写 ADR，不读屏幕 global/screen transform |
| RID 表过期/复用：重载或视图重建后仍用旧 buffered RID；新增 Area2D 在下一物理步前不可命中 | 中 | LevelView 建表并在销毁/rebind 前清空；旧 RID 不查得到；不在跨关 DTO/存档保存 RID；重建后等物理步再测 |
| UI 镜像 used/stars/pending 或在按钮里重复 gate，产生第二真相/绕过 controller | 中 | 只允许只读 DTO 与 #11 投影；grep/代码审查禁止 UI 写 owner 或读 pending；controller gate 测试零写入；结果只读冻结 WinSettlement |
| 性能压力：动态 PinJoint/受力框架/PBD、重复 preview/commit、UI 统计进入每帧 | 中 | 只用 #4 R12 规定的查询次数，`commit_check`/`is_legal` 不跑 `solve()`；动态创建只限允许清单并在断链释放；性能预算仍归 ADR-0012 与真实设备测量 |
| 场景优先回退：后续「方便」代码重新用 `add_child` 生成 HUD/遮罩/ghost，或直接改 main scene 为旧切片 | 中 | 代码审查 + 场景节点创建审计；保留切片 `VERTICAL SLICE - NOT FOR PRODUCTION` 注释；按 Migration 逐步切 `run/main_scene` 并保留回退 |

## GDD Requirements Addressed

| GDD / TR 族 | 本 ADR 覆盖的条款 |
|---|---|
| #1 scene-and-level-structure / TR-scene-level-NNN | SL6/SL9 的场景节点、图层、`UILayer/UI/…` 短路径与 `layer` 断言；SL10 的静态背景来源（不在运行时生成）；SL12 的枝字段作为只读 `LevelDef` 输入，UI 不重算；L188 的 `MonkeyPickArea`/`RID → ChainNode` 由 `LevelView` 建立并由 #4 只读查询 |
| #4 drag-and-snap / TR-drag-snap-NNN | R1 单路线 `ScreenTouch`/`ScreenDrag` 与 `_active_index`；R2 的 `world_visual`/`snap_pose`/`world_target_px` 坐标、`intersect_shape` RID 与 0.45 格拾取；R9 的锁/取消/失焦/跨解锁/watchdog；R10 的 `_input`、`is_input_handled`、HUD 根 `IGNORE` 与 modal-拖拽互斥；R11 第二指丢弃；R12 查询预算；F2/F7 的中心/接触点语义 |
| #7 monkey-pool / TR-monkey-pool-NNN | R3 位置态唯一写者 #7；R4 取消回起点与 BROKEN 例外；R5 `shelf_drop` 只由 owner 命令；`#4` 只发 `record_*` 通知；池/栖架布局只从只读快照读，不在 view 里改 `pile_stack`/slot；view 重建不产生新位置态 |
| #11 stars-and-results / TR-stars-results-NNN | R6/R8 的冻结 `WinSettlement`（`record/optimal/pool/remaining`）只读视图、不提供 pending；`#13` 不重算星级/剩余；演出 hooks（L44-48）无相机运动、屏幕空间 FX、点按只跳过演出、不占 UI 模态锁；F1 只由 #11 投影/提供 |
| #13 hud-and-results / TR-hud-results-NNN | R1/R2 的常驻 HUD 与 UILayer/UI 布局；R4/R5 的 `active_settlement`/归位隐藏/显示；R8 星三口径只读；R9 的暂停入口/退出禁用条件与 `timeout_closed` 无暂停菜单（UI 呈现 + controller gate 复核）；R12 的 `UI/DeviceMask` 与短路径；UI 状态机/PANEL 只读 `active_settlement`/`TimeoutSnapshot`、不读 `#12.pending`；F1/F3 的显示时序与安全区不是权威输入 |

## Performance Implications

- 场景静态化把大部分节点创建移到装载前的 `.tscn`；`LevelView`/HUD 以场景实例化，不为静态层、HUD 或 ghost 做每帧 `new`。运行时例外只随实际断链/挂接量增长（pool 上限 9 的数据约束；实际以 #7 数据为准），并在断链/重载时释放。
- #4 的 R12 预算原样生效：按下最多 1 次 shape 查询，拖拽帧最多 1 趟端口扫描，悬停最多 1 次 `preview_ratio`，松手 1 次 `commit_check`；`commit_check`/`is_legal` 不得触发 `solve()`，UI 不额外重复查询或重算。
- 坐标/ghost 只做 O(1) Canvas 变换乘法；不遍历 Node 树、不调用 `get_global_transform` 链路来反推世界坐标。每帧 ghost 插值只更新 `DragBody` 的视觉位置，不回写权威数据。
- 快照只在明确的状态变化/alled 时点读取；一次结果为动画应重复读同一个冻结 `WinSettlement` 引用，避免每帧深拷贝或重算。UI 动画不使用固定 tick 时钟；逻辑计时仍由 #1/#4/#10 的 owner 维护。
- ADR-0008 的 headless 探针不测真实帧耗时；本 ADR 不声称任何帧率/内存 PASS。真实设备上的布局、绘制与动态表现预算仍需由 ADR-0012/真实窗口测量，不能拿 headless 11/11 代替。

## Migration Plan

1. **冻结切片为证据，不升格。** 保留 `godot/scenes/first_playable.tscn` 及 `segment` 代码的 `VERTICAL SLICE - NOT FOR PRODUCTION` 标记，先修/补生产入口；在切 `run/main_scene` 之前不删切片，以便回退。
2. **在编辑器搭生产场景。** 逐项落 `LevelView` 的 `Camera2D / Background / Tree / Pond / Moon / ChainLayer / MonkeyLayer / Pile / Shelf / FX`、`UILayer/UI/...`、`DragLayer/DragBody/DragGhost`，给每只可拾取猴摆 `MonkeyPickArea`（Area2D + CircleShape2D）；固定 `UILayer.layer==1`、`DragLayer.layer==2`，把可调参数设为 `@export`。
3. **拆代码而不复制切片结构。** 将 `godot/scripts/application/attempt_runtime.gd` 的状态机职责归回对应 owner/`AttemptCoordinator`；新增 `application/drag_controller.gd`（收 ScreenTouch/ScreenDrag、`_active_index`、ghost pose）；`presentation/slice_board_view.gd` 的 `_gui_input` 指针与 `_draw` 世界不进入生产，改为 `presentation/level_view.gd` 绑定场景；`ui/slice_main.gd` 改为 `hud_controller.gd` / `results_panel.gd` / `pause_menu.gd` 的只读 DTO/intent 拆分。旧原型 `godot/src/game/board.gd:123,130` 的鼠标分支只作反例，不搬用。
4. **按依赖顺序接线与验证。** ① 场景装配与只读绑定（无输入）→ ② `LevelView.chain_node_for_rid` 与拾取 → ③ 单一输入入口与 pointer 生命周期 → ④ HUD 只读 DTO 与 intent → ⑤ controller gate（退出/暂停/重载/清除进度）→ ⑥ 切换 `run/main_scene` 为生产入口。每一阶段跑对应 AC 的 headless/真实窗口测试；未通过不进入下一阶段。

### Rollback

保持当前可玩切片的 `run/main_scene` 配置、原场景和保存文档不变。若生产入口在绑定/输入/结果阶段失败，把 `run/main_scene` 切回切片入口并标记 `NOT ASSESSED`；不要为了通过而恢复鼠标双路、把 HUD 改成 `STOP` 或让 UI 直接写 owner。此 ADR 不改 `sim.save` schema，无存档迁移需要回滚；已做场景改动的回退以 git 提交前的场景为准，不覆盖用户数据。

## Validation Criteria

1. **AC-7.1 场景/层契约** — 加载生产 `LevelView` 后，`UILayer.layer==1`、`DragLayer.layer==2` 且两者是 `LevelView` 直接子节点；`UILayer/UI` 为唯一 UI 根，`UI/DeviceMask`、`UI/SystemButtons`、`UI/PauseMenu` 可按短路径取到；世界 `z_index` 符合 #1 表且加载后不变。
2. **AC-7.2 场景优先** — 场景树审计确认运行时只出现允许的三类新节点（动态 `PinJoint2D` 仅在 anchor 到 anchor 成功挂接后、纯画受力框架、断链后重建的物理件），并有对应原因注释；hud/mask/ghost/PickArea/shape 等全由 `.tscn` 提供。静态搜索生产代码不得再出现构建静态 UI 的 `add_child`/`new`。
3. **AC-7.3 组合根时序** — `start_level` 在 `SaveStore.load_or_recover`、解析和 `bind_level` 全部完成后才开放输入；绑定完成前注入 ScreenTouch 不产生 pointer session；卸载/重载先禁输入并取消活动 pointer，再清表释放旧 `LevelView`/HUD；不依赖 signal 连接顺序。
4. **AC-7.4 RID 只读映射** — 绑定后，`MonkeyPickArea` 的 RID 经 `chain_node_for_rid` 指向正确 `ChainNode`；重载/重新绑定后旧 RID 查不到而新 RID 可查；`#4` 不持有 RID 字典且不把 RID 带入 DTO/存档。新增 Area2D 在一个物理步后才可被拾取。
5. **AC-7.5 单输入路线** — `project.godot` 的 `emulate_touch_from_mouse` 为 true；生产代码无 gameplay `InputEventMouseButton`/`MouseMotion` 分支和 `_gui_input` 拖拽；一次 press/drag/release 只产生一个 `DragController` session，UI 已消费事件不启动拾取。
6. **AC-7.6 单活动 pointer** — 主指 index 锁定后，第二指的所有 press/drag/release 被丢弃且不改变主指拖拽；仅主指抬起结束；`canceled`/失焦/BROKEN 同帧/`input_locked` 上升沿取消后，同一个旧 index 的后续事件不会复活；跨解锁要等到全部手指抬起并新按下。
7. **AC-7.7 modal 阻断** — 在任一 modal（暂停、结果 PANEL、DeviceMask、设置/确认/清进度）期间，新 ScreenTouch 不产生 pickup/drag；modal 到达时活动 pointer 先按 #4 取消再显示 modal；HUD 根 `MOUSE_FILTER_IGNORE`（可点子控件才 `STOP`），`is_input_handled()` 为真的事件不启动拾取；关闭 modal 后旧手势不复活。
8. **AC-7.8 失焦与 watcher** — 发送 `ScreenTouch.canceled`、`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT` 均取消当前活动手势；重获焦点不能接续旧手势；5 s watchdog 仅在对应 focus_out/前台切换后启用，静止 5 s 不取消；解锁后短按只触发 #10 `on_restore_tap`。
9. **AC-7.9 坐标/ghost 公式** — 按 ADR-0008 的 Canvas 夹具（canvas O(340,1060)、layer translate(50,30)、DragBody.position=(130,100)）算得 `world_visual=(-160,-930)` 与 `visual_grid`；`anchor_grid` 与 `snap_pose` 的差异形成可断言的中心测试；`world_target_px`/`layer_target` 与 `to_world_px(snap_pose)` 一致；全仓无 `get_screen_transform()` 用于反算世界（注释/探针记录除外）。
10. **AC-7.10 拾取/预算** — `intersect_shape` 参数为 `collide_with_areas=true`、`collide_with_bodies=false`、mask 1、半径 45 px、`exclude` 拖拽 Area RID；命中后只查 `chain_node_for_rid`；`#5.can_pick` 是唯一门；每按下/拖拽帧/松手最多分别 1 次查询/扫描/`commit_check`，`is_legal`/`commit_check` 不调用 `solve()`；`preview_ratio` 不因 hover 重算多次。
11. **AC-7.11 只读/不读 pending** — 注入一个 `WinSettlement` 后结果面板只显示其 `record.stars`/字段，重算或改写会被测试拒绝；`#12.pending`/写 owner 的入口在 `ui/`/`presentation/` 的静态检查为零命中；`WIN_FX` 不设 UI 模态锁，结果只读一次冻结对象；动画/淡出不改变逻辑计时或 #10 状态。
12. **AC-7.12 退出闸门矩阵** — 枚举 `break_pending ∈ {false,true}` × `RestoreState ∈ {IDLE, non-IDLE}` × `timeout_closed ∈ {false,true}`；仅 `false/IDLE/false` 时 controller 允许退出且不调用 `#10.start_restore`/`clear_fail_record`、保留 FailRecord；其余全部拒绝、无响应、零写入；`timeout_closed==true` 无暂停菜单；UI 的禁用样式不替代 controller 复核。
13. **AC-7.13 4.6+ 双焦点（待 ADR-0011 真实窗口）** — 在真实窗口分别用鼠标/触摸与键盘/手柄打开、切换、关闭暂停与结果：pointer session 不受 `grab_focus()` 影响，modal 内背景按钮不能触发 intent，结束后焦点回到安全位置；**在未完成真实窗口/设备实录前该 AC 为 NOT ASSESSED，不得记为 PASS**。
14. **AC-7.14 迁移/回退** — 迁移阶段按 `场景 → 只读绑定 → 输入 → intent/gate → main scene` 顺序逐段通过测试并留证据；切换前 `run/main_scene` 仍指向可玩切片，失败可按 Rollback 切回并保留旧的保存格式；切片与旧鼠标原型不在生产依赖图中。

## Related

- 批准 GDD：`design/gdd/scene-and-level-structure.md`（SL4/SL6/SL9/SL10/SL12、L188）、`design/gdd/drag-and-snap.md`（R1/R2/R9/R10/R11/R12、F2/F7）、`design/gdd/monkey-pool.md`（R3–R5、快照/布局）、`design/gdd/stars-and-results.md`（R6/R8、L44-48）、`design/gdd/hud-and-results.md`（R1–R5/R8/R9/R12、UI 状态机、F1/F3）。
- 架构：`docs/architecture/architecture.md` §Module Ownership、Data Flow 1–6、API Boundaries、§Required ADRs 第 7 行（L369）、Open Q7（L404）；`docs/architecture/adr-0003-coordinate-port-and-geometry-authority.md`（Accepted）、`docs/architecture/adr-0008-godot-4-7-1-physics-canvas-capability-verification.md`（Accepted）；ADR-0001/0002（已接受，固定 tick/写主权背景）；ADR-0011（待写，焦点/指针仲裁）、ADR-0012（软体表现与性能预算）。
- 引擎参考：`docs/engine-reference/godot/VERSION.md`、`docs/engine-reference/godot/modules/ui.md`、`docs/engine-reference/godot/modules/input.md`、`docs/engine-reference/godot/breaking-changes.md`、`docs/engine-reference/godot/current-best-practices.md`、`docs/engine-reference/godot/probes/4.7.1/RESULTS.md` 与 `results.txt`。
- 当前证据/迁移参考：`production/reports/first-playable-slice-2026-12-21.md`、`godot/scenes/first_playable.tscn`、`godot/scripts/application/attempt_runtime.gd`、`godot/scripts/presentation/slice_board_view.gd`、`godot/scripts/ui/slice_main.gd`、`godot/project.godot:33`；AGENTS §16。上述切片代码只作迁移输入，不是本 ADR 的符合性证据。
