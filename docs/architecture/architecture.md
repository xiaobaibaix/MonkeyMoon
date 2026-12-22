# MonkeyMoon — Master Architecture

> 方案基线：2026-12-21 的 13 本 MVP Approved GDD。这是 Technical Setup 阶段的技术架构草案；它不是 Accepted ADR，也不改变已批准 GDD 的规则。实现前需要的决策见 Required ADRs。

## Document Status

- **Status**: Draft for Review — synchronized after the 2026-12-22 `/architecture-review` (verdict CONCERNS); implementation boundaries are the Accepted ADRs
- **Version**: 1.1
- **Last Updated**: 2026-12-22
- **Stage**: Technical Setup
- **Engine**: Godot 4.7.1.stable.official.a13da4feb；GDScript；Compatibility；Godot Physics 2D；项目配置为 120 physics ticks/s
- **Godot Project Root**: 仓库内的 `godot/`（`project.godot` 所在处）。本文 `res://scripts/...` 对应仓库的 `godot/scripts/...`；GDD 里的逻辑目录 `data/levels` 对应 `godot/data/levels`。现有原型位于 `godot/src/game/`，不是本架构的基线。
- **GDDs Covered**: #1 场景与关卡结构；#2 猴子数据模型与图鉴；#3 承重求解器；#4 拖拽与吸附；#5 挂载状态机；#6 关卡数据与校验；#7 猴池与翻找；#8 断链与坠落；#9 够月判定；#10 失败与归位；#11 星级与结算；#12 存档；#13 HUD 与结算界面。13 本均 Approved；#14–#20 Draft 不在 MVP 覆盖内（只保留 #19 已批准边界端口）。
- **ADRs Referenced**: ADR-0001–ADR-0008 与 ADR-0015 全部 Accepted（2026-12-22）。ADR-0015 局部取代 ADR-0001/0002/0003/0004/0006/0007 的入口名、指针实时性、入口 A 时机及 BOM 条款；以各 ADR 的 Accepted 版本为准。架构评审报告见 `docs/architecture/architecture-review-2026-12-22.md`。
- **Review Mode**: lean。仅主代理自查与只读证据检查；**未经专家代理复核或签核**。
- **TD-ARCHITECTURE**: 2026-12-21 — skipped — lean mode
- **LP-FEASIBILITY**: 2026-12-21 — skipped — lean mode
- **Traceability Registry**: `docs/architecture/tr-registry.yaml`（version 2；307 条 active TR，ID 未重编号）；完整矩阵见 `docs/architecture/requirements-traceability.md`。ARCH-CONCERNS 的 covered/partial/gap 统计是 ADR 文本覆盖审计，不等于实现/测试已通过。
- **Out of MVP Scope**: #14–#20 仍是 Draft/非 MVP。本文只保留已批准 GDD 已经点名的边界：`is_daily_run` 在 MVP 为 false 的只读端口、`SickRevealed` 可为空、可选的 #16/#18/#19 UI 槽位。不要把每日挑战、表情体态、预挂预告、音频、引导、章节解锁或广告当成已实现范围。
- **Inputs Read**: `docs/game-design/03-Godot技术方案.md` 只作旧方案/风险背景（多处已被 GDD 取代）；`docs/ENVIRONMENT.md` 与 `godot/project.godot` 证实真实 Godot 工程在 `godot/`。正式 Thin Vertical Slice 位于 `godot/scripts/`、`godot/scenes/first_playable.tscn` 与 `godot/tests/slice/`；它只实现一部分接口，不等于整套架构已落地。

### Architecture Context Notes

- 当前 `godot/src/game/` 是单层物理试验：`board.gd` 608 行、`piece.gd` 541 行、`lattice.gd` 289 行，已有 PinJoint2D、软体 PBD/lattice strain 与若干 SceneTree `print(PASS)` 测试。它使用旧的 80 px 格、鼠标输入和无正式状态机；不能作为数值、层级或 API 真值。可在验证后提取 PBD/测试想法，不能直接克隆为正式模块。
- 旧 `03-Godot技术方案.md` 中的 60 Hz 逻辑、旧资源格式、进度文件和搜索/配额建议与现行 GDD 不一致；**GDD 是规则权威**。例如本项目配置是 120 Hz 物理，而 #5/#10 的语义计时是 60 Hz 逻辑 tick，需由固定步进适配。
- 现有 `project.godot` 只有 `GodotMCPBridge` autoload。不要把编辑器 MCP 桥当作游戏运行时服务；新运行时不得依赖它。
- ADR 由 `/architecture-decision` 写入；`/architecture-review` 维护 `docs/architecture/tr-registry.yaml` 与 traceability index；`docs/registry/architecture.yaml` 留待后续架构流程填写。

## Engine Knowledge Gap Summary

**Reference basis.** `docs/engine-reference/godot/VERSION.md`：pin 是 Godot 4.7 / 本机 4.7.1；模型知识 cutoff 约 2025-05，只可靠覆盖到 4.3；4.5/4.6/4.7 为 HIGH-knowledge-gap。2026-12-21 的 ADR-0008 已在隔离 HOME 下运行 Godot 4.7.1 headless 探针（`docs/engine-reference/godot/probes/4.7.1/RESULTS.md`、`results.txt`、`run.sh`，11/11 场景 exit 0）。Passing 只表示所测 headless 最小场景，不代表真实窗口、真机、碰撞手感、性能或平台存储已确认。

### 已由项目引擎参考覆盖的约束

| 主题 | 参考证据 | 架构必须遵守的结论 |
|---|---|---|
| 类型化返回值的覆写 | `docs/engine-reference/godot/breaking-changes.md:17`、`current-best-practices.md:48` | GDScript override 必须显式 `return`；不要沿用旧模型里的隐式返回。测试/静态检查覆盖返回路径。 |
| Packed Array 单元素写不再触发整个属性 setter | `docs/engine-reference/godot/breaking-changes.md:18` | 不能依赖 `arr[i] = value` 触发保存/校验/通知。可变快照一律显式复制为新实例；写后显式重新求值/广播。 |
| 输入设备的 sentinel | `docs/engine-reference/godot/modules/input.md:8-10` | 不要用 `InputEvent.device == 0` 区分鼠标/键盘。按 `InputEventScreenTouch` / `InputEventScreenDrag` 类型路由（项目启用 `emulate_touch_from_mouse=true`），设备 ID 只作诊断。 |
| 4.6 双焦点（pointer/touch 与 keyboard/gamepad） | `docs/engine-reference/godot/modules/ui.md:19-29` | 不能假设 `grab_focus()` 同时处理触屏点击与键盘。暂停/结算菜单的触摸按下与键盘焦点要分别验收；指针仍经唯一输入路由。 |
| 4.7 2D 物理 | VERSION.md / breaking changes | 2D 仍是 Godot Physics 2D；不要因为 3D Jolt/软体变更推断 2D 行为。 |

### 4.7.1 headless 探针后的 HIGH/MEDIUM 风险

`docs/engine-reference/godot/` 没有这些类的专门参考条目；ADR-0008 以 `docs/engine-reference/godot/probes/4.7.1/` 的 11/11 headless 场景补充最小事实。以下是实现必须遵守的边界与仍未验证项，不表示风险全部关闭。

| 域 | 用于 | 风险 | 4.7.1 验证/剩余边界 |
|---|---|---|---|
| 2D picking 与空间状态 | #4 以半径 0.45 格筛 Area2D RID、排除拖拽 RID、layer mask=1 | **HIGH** | 探针：layer1 圆半径45、mask1、areas only 返回一个命中，排除 RID 后 0，错误 mask 0，边界相切仍命中；新加 Area2D 要等一个 physics step 才可见；`_physics_process` 内查询可行。真实窗口输入的帧边界、手势手感仍未验证。 |
| 刚体关节与软体表现 | #8 坠落表现；PinJoint2D | **HIGH** | PinJoint2D 用 global_position=anchor、node_a/node_b 的 `get_path_to(body)` 相对路径、`softness=0.0`；120 帧锚点最大漂移约 0.49/0.52 px，free 后一步移除。仅数值 smoke，碰撞手感/非零 softness/motor 未测。2D 没有内建软体；自定义 PBD 只能作自有表现层，性能/观感 NOT ASSESSED（ADR-0012）。逻辑状态永不放进 PinJoint2D。 |
| Canvas/屏幕变换 | #4 的 DragGhost、#1 的 Camera2D/layer | **HIGH** | 探针确认 `world = viewport.get_canvas_transform().affine_inverse() * layer.get_final_transform() * drag_body.position`；`CanvasLayer.get_final_transform()`、`CanvasItem.get_global_transform_with_canvas()`（不是 get_final_transform/get_screen_transform）。窗口/content-scale 变化由该式处理；真实窗口合成仍未验证。 |
| 文件系统、原子改名、flush | #12 的 W1/W2/W3 与启动恢复；Android/Web 为优先目标 | **HIGH** | 尚未探针。需目标平台验证 user:// 的 rename/flush/close 可见性；GDD 不保证断电 fsync，平台原子性仍需单独验证（ADR-0005/0013）。 |
| JSON 严格解析 | #6 D1 的严格 JSON/version 与 numeric lexeme | **RESOLVED by design** | 探针见内置 JSON 接 tail comma/raw control/前导零等、重复 key last-wins、数字全 float；ADR-0004 采用自己的严格预扫描再交 JSON 取值，数字 token 原样保留整数域。 |
| 物理/渲染 tick 关系 | 120 Hz physics + 60 Hz 逻辑 tick、暂停/补帧 | **MEDIUM** | 探针：physics delta=1/120；headless 可跑得比墙钟快，测试等 physics_frame 计数而非墙钟时间；`tree.paused` 只暂停 PAUSABLE，不暂停 ALWAYS。逻辑步进由显式 accumulator 决定、最多 4 步，不读引擎帧号。 |
| UI pointer/keyboard 焦点 | 暂停菜单、DeviceMask、结果面板 | **MEDIUM** | 探针只见构造的 InputEvent.device 默认 0（不是未设置哨兵），故按事件类型路由；真实窗口触摸/鼠标仿真顺序、4.6 双焦点、ESC/back、焦点恢复仍须验收，tap 不得误触发拖拽。 |

**Engine gate rule**: ADR-0008 已记录探针版本、最小复现、观察结果和采用/放弃的 API；ADR-0005/0007/0012/0013 的 HIGH 风险仍按各自验证项跟踪。逻辑层纯 GDScript Core 可独立测试；本表不把未验证的实机/平台行为当作通过。

## System Layer Map

| Layer | 目标目录/模块族 | 职责 | 只能依赖 | 禁止 |
|---|---|---|---|---|
| **Presentation / UI** | `godot/scripts/presentation/`、`godot/scripts/ui/`、编辑器摆放的 `godot/scenes/*.tscn` | 场景节点、视图、相机、HUD/结算/暂停、物理表现与演出；把读到的状态画出来，把用户意图交给 Application。 | Application ports；Core/Foundation 的只读 DTO | 写 Chain/Pool/Restore/Progress 权威字段；跑判定计时；用 Node 树顺序决定结果。 |
| **Application** | `godot/scripts/application/` | 组合根、固定时钟适配、拖拽/挂载/坠落/归位/结算控制器；每个时刻按明确顺序提交事务并广播只读结果。 | Core、Foundation、Persistence 的显式端口 | 复制 Core 公式；把 Godot 信号连接顺序或字符串名字当作协议。 |
| **Core** | `godot/scripts/core/` | 纯 GDScript 领域模型、坐标/几何、负载求解、够月几何、断链计算、得分规则、内容解析与布局。 | Foundation；#2 的只读数据资源 | 读取 Node、SceneTree、RID、动画 Tween 或系统时钟；隐藏全局缓存。 |
| **Foundation** | `godot/scripts/foundation/` | 数值单位、舍入/十分位、稳定排序、值对象与 DTO、固定步进时钟、ID/代码约定。 | 引擎值类型（Vector2 等） | 持有玩法状态或向 Core 定义事实以外的可变全局量。 |
| **Persistence** | `godot/scripts/persistence/` | `SaveStore`（唯一进度写盘者）、设置存储、规范编码/校验和/迁移与原子写事务。 | Foundation / Core 的 DTO；Godot 文件 API | 让 HUD/结算/启动脚本直接写 `sim.save`；混存 `FailRecord` 或失败次数。 |
| **Offline / Tooling** | `godot/scripts/tools/validate_all.gd`、`godot/scripts/core/level_validator.gd`、`tools/validate-levels.mjs` | 无头加载、D1–D4 之外的全量校验、**独立 ChainModel** 搜索、报告/退出码、受控 `--write` 最优值。 | Core + Foundation；只读 monkey catalog | 调用运行时 commit_check/global state；自动修关或绕过失败检查。 |

方向（箭头表示调用/数据流；不得反向导入）：

```text
editor-authored scenes (.tscn)
        │ bind/read-only snapshots      ▲ read DTOs
        ▼                              │
presentation/ , ui/  ──intents──►  application/  ──commands/typed results──►  core/  ──►  foundation/
                                       │  │                                      ▲
                                       │  └──────── pure APIs / DTOs ───────────┘
                                       └── SaveStore / ContentGateway ──► persistence/

offline tools: tools/validate-levels.mjs → godot --headless → scripts/tools/validate_all.gd → core + foundation
```

**Layering rules**

1. 只有 Presentation/Application 可以持有 `Node`；Core、Foundation 的结果在 headless 测试中可独立重现。数值/ID 类型可以用 Godot 的 `Vector2`/`StringName`，但不能读场景。
2. Application 的命令是显式的、同步的、有返回值的函数调用。事件是调用已完成后的只读 DTO；**Godot signal 连接顺序、Node 添加顺序、`call_deferred` 和 `Tween` 都不能用来实现关键顺序**。#10 的 ⑤、#5 R13、#8 触水交接都在同一调用栈按 GDD 顺序派发。
3. 内容依赖的箭头只代表“读取该模块暴露的接口”，不代表可以反向写它的状态。每个字段只有表中的唯一 owner；跨模块需要修改时调用 owner 的命令，不能直接写它的字典/数组。
4. 运行时没有 worker/thread；固定 tick、输入和所有事务只在主线程。离线 validator 是另一个 headless 进程，只使用自己的局部 `ChainModel`，不与运行中游戏共享状态。

## Module Ownership

以下路径/类名是目标结构；正式薄切片已创建其中一部分：`foundation/units.gd`、`core/{monkey_catalog,strict_json,level_geometry,level_json,load_solver,moon_reach,star_rules}.gd`、`application/attempt_runtime.gd`、`persistence/save_store.gd`、`presentation/slice_board_view.gd`、`ui/slice_main.gd`（入口 `godot/scenes/first_playable.tscn`，测试 `godot/tests/slice/`）。切片中的 `AttemptRuntime`/`LoadEvaluator` 与最小 SaveStore 只实现部分合同，不是本表完整目标的完成证明；未出现的模块仍是计划目标。所有状态字段的唯一写者、接口与 GDD 的唯一 owner 约定一致；字段存在 `ChainModel` 不等于其他模块能绕过 controller 直接写它。

### Foundation 与 Core

| Module（目标路径） | Owns | Exposes | Consumes | Engine APIs |
|---|---|---|---|---|
| `foundation/value_types.gd` | DTO/值对象的字段形状：`PortSpec`、`MountEdge`、`JointEval`、`CommitCheck`、`CommitResult`、`WinEvent`、`FallFinishedEvent`、`RestorePhase`、`RestoreFinished`、`ResultRecord`、`WinSettlement`、快照包。不是玩法判断的所有者。 | 不可变字段、只读副本/构造函数 | 无 | `RefCounted`、`Resource`、`Vector2`、`StringName`、typed `Array`。不得含 `Node`。 |
| `foundation/units.gd` | 数值实现：十分位整数转换、`round1`/比较、稳定排序比较器。规则值仍由 GDD/常量 owner 定义。 | `round1`、tenths 转换、稳定排序 comparator | 无 | 数值/`floori`；无场景。 |
| `foundation/attempt_clock.gd` | 会话单调 tick `t`（跨重开/重试不重置）与固定步进 accumulator；输入 `dt`，输出本帧的 tick index。 | `advance(dt)` / `tick_index` | 无玩法状态 | 由 host 注入 `_physics_process` 的 delta；不用墙钟。 |
| `core/monkey_catalog.gd` + `monkey_kind.gd` + `resources/` 的 `.tres`（#2） | 启动时加载的只读图鉴和每个 kind 的 `id/weight/capacity/length/anchors/shear_factor`；不重写资源。 | `get_kind(id)`、类型表、类型参数 | 无 | `Resource`、`@export`、ResourceLoader；不读场景状态。 |
| `core/level_json.gd`、`level_model.gd`（#6/#1） | `LevelDef`、解析结果；D1 严格 JSON 与 `schema_version`，D2 必填字段集合的定义由 #6 持有。 | `parse_level(bytes, catalog) -> ParseResult`；只发布合法 `LevelDef` 或规范错误 | #2 catalog；#1 geometry 通过同一 DTO | `PackedByteArray`、`JSON`（仅探针通过时）；不建 Node。 |
| `core/level_geometry.gd`、`port_spec.gd`、`chain_layout.gd`（#1/#4/#6） | 坐标/端口/几何规则与纯函数：data grid 与 world px 互换、`ports_at`、`layout_chain`、几何校验。 | `ports_at(level, placements) -> Array[PortSpec]`、`layout_chain(level, edges) -> ChainLayout`、几何校验结果 | `LevelDef`、clamped placements | `Vector2`；不访问 `Node2D`、RID、Canvas。 |
| `core/chain_model.gd`（#2/#3/#5） | 运行时图的记录容器：nodes/joints/topology、`chain_version`、parent/child 引用；**变更 policy 不在此**，仅 `MountingController` 可调用写入口。 | 只读节点/关节查询、child_count、`chain_version`、`wind_active` 读取 | #2 kind、`LevelDef` 的节点/位置 seed | `RefCounted`、`Dictionary`、`Array`、`StringName`。 |
| `core/load_solver.gd`（#3） | 纯求值与**每个实例**的 evaluation cache，key 含 `chain_version`+`wind_active`；不保存全局/静态 cache。 | `evaluate`、`evaluate_all(chain) -> Array[JointEval]`、`preview_ratio(parent_node, ghost_pos, child_kind, child_sick)`、`band_of_lc` | `ChainModel` 只读、#2 kind、常量 | 无 `Node`/物理/时钟 API；纯算术。 |
| `core/moon_reach.gd`（#9） | 当前尝试的 `won` latch（只由 `#5 R14/reset_attempt` 经 `reset_attempt()` 清），以及纯几何候选与 tie-break。 | `check(now_frame) -> WinEvent or null`、`reset_attempt()`、`is_supporter` read dependency | `ChainModel` 只读、`LevelDef.moon`、`#10.RestoreState`、`#5.break_pending` 的 gate 读取 | 无场景；只算几何/序列化 DTO。 |
| `core/break_plan.gd`（#8） | 纯断链子树的 DFS/最低点/`t_fall`/`g_eff` 计算；不保存活动坠落。 | `plan_break(...) -> FallPlan`、`subtree(node_id)` 的只读结果 | `BreakEvent`、断裂后的只读图、`LevelDef.water_y` | 纯算术/数组。 |
| `core/star_rules.gd`（#11） | 纯 `F1` 星数计算、合法输入校验、`WinSettlement` 的派生 `remaining` 与比较用的纯 helper。 | `score_win(event, level, pool) -> WinSettlement or invalid`、best-record comparator | #9 `WinEvent` 快照、`LevelDef.optimal/pool` | 无；保存比较的实际替换由 `SaveStore` 做。 |
| `core/level_validator.gd`（#6，离线） | 纯 D5–D14/R1–R11 的搜索与报告逻辑；候选使用**局部** ChainModel、局部 `chain_version`/wind，不建模 supporter。 | `validate_level(level,catalog,options) -> Report`；枚举最小层解、验证 optimal | 同 `#1/#2/#3` 的纯 API；只读 catalog | 无 Node；无运行时状态。 |

### Application

| Module（目标路径） | Owns | Exposes | Consumes | Engine APIs |
|---|---|---|---|---|
| `application/content_gateway.gd` | 关卡加载事务、已载入 `LevelDef` 的引用与 `level_id` 冻结来源。 | `load_level(ref) -> ParseResult`、`current_level()` | `core/level_json/geometry` | `FileAccess` / `ResourceLoader`（只加载关卡，不写盘）。 |
| `application/attempt_coordinator.gd`（组合根） | 当前尝试的组合会话、主线程调用栈与固定 tick 的先后顺序、各 controller 的接线；不拥有其它 owner 的玩法字段。 | `boot()`、`on_pointer(event)`、`handle(intent)`、`logical_tick(t)`；固定 tick 顺序 `#5.tick_windows(t)`（B）→`#8` 断链/坠落交接→`#19` 槽→`#10.tick_restore(t)`；指针实时进 #4，不排队。 | 所有 controller 的公开 API 与只读结果 | `Node`/`SceneTree`/`_physics_process`；指针回调立即交 #4；可能改锁的步骤后同步 `observe_input_lock()`。 |
| `application/drag_controller.gd`（#4） | 鼠标/触屏转 `InputEventScreenTouch/Drag` 的唯一玩法拖拽路由；pointer/drag session、hover/落点、ghost follow、deadzone/timers/cooldown；提交调用 guard。不写 `#5/#2` 状态。 | `on_pointer(event)`、`tick_visual(delta)`、`cancel(reason)`、`observe_input_lock()`、`on_attempt_reset()`；`commit_check`/`commit` 只走 `#5` | `#5.can_pick/is_legal/commit_check/commit`、`#7.shelf_drop`、`#7.blocked_by`、`#1` ports | `InputEventScreenTouch`/`ScreenDrag`、`PhysicsDirectSpaceState2D.intersect_shape`、Transform2D；`Area2D` RID 只读。 |
| `application/mounting_controller.gd`（#5） | **#5 全部尝试状态**：`ChainNode.state`、`Joint.state/window_left`、`chain_version`、`terminal_won`/`last_win`、`break_pending`、`used/decoy_used`、`protected/is_supporter` 谓词、`input_locked` 的接收；提交/取下/窗口/断链/判胜/复位（R14/reset）的决定权。 | `can_pick(node)`、`is_legal(port,kind)`（纯 accepts 预筛）、`commit_check(parent,piece,port,replacing_joint=null)`、`commit(...,replacing_joint=null,checked=null)`、`detach_tip(node_id)`、`tick_windows(t)`、`check_win_a/b`、`set_input_locked(bool)`、`reset_attempt()` | `#3` 纯求值、`#9.check`、`#7` 回调、`#8` `BreakEvent` 出口、`#10` 只读/锁通道 | 纯调用，不应读 `Node`；不自己计时/读输入。 |
| `application/monkey_pool_state.gd`（#7） | `position_state`（Available/Staged/Mounted/Dragging/Restoring）、`pile_stack`、6 槽 `shelf`、`drag_origin`、`pile_snapshot`/`shelf_snapshot`、`snapshots_frozen`。 | `blocked_by`、`shelf_slot_at`、`shelf_drop`、`record_drag_started(node_id)`、`record_drag_canceled(node_id)`、`record_mount_success(node_id)`、`record_detach_to_pool(node_id)`、`on_restore_finished`、`reset_attempt` | `#5.detach_tip`（只在 shelf_drop 且 Mounted）/`#5` 计数回调、`#6 LevelDef` | 无 Node；几何来自 `#1` 的纯布局 DTO。 |
| `application/fall_controller.gd`（#8） | 当前活跃坠落实例、slip/fall 时间余量、`EMPTY_SUBTREE` 0.2s 防御计时、`BreakEvent` 到 `FallFinishedEvent` 的交接；不写 `#5` 状态。 | `on_break(event)`、`tick_fall(tick)`、`on_pause_changed(bool)` | `#5 BreakEvent`/只读图、`core/break_plan`、`#10.start_restore` | 无；显示动画由 `fall_view` 另走表现时钟。 |
| `application/restore_controller.gd`（#10） | `RestoreState`/timer/`elapsed`、`source`/`level_id` 冻结、`skipped_phase1`、`timeout_closed`、主线 `FailRecord` 会话内存、`input_locked` 的唯一置/清通道。 | `start_restore(evt) -> bool`、`on_restore_tap()`、`tick_restore(tick)`、`clear_fail_record(level_id)`、`enter_timeout_closeout`、`leave_timeout_closeout`、`reset_attempt_for_reload` | `#5`、`#7`、`#13` 的固定顺序回调；`#6 LevelDef.id`；`#19 mode port` | 纯状态/算术；不调用 UI 控件或 Tween。 |
| `application/win_results.gd`（#11） | `active_settlement`、合法 `WinEvent` 的幂等 gate/结算冻结；同帧 `clear_fail_record` / `accept_win` 的调用顺序。 | `on_win(event) -> WinSettlement or null`、`on_win_fx_done()`、`active_settlement` | #9 `WinEvent`、`core/star_rules`、`#10.clear_fail_record`、`#12`、`#19 mode port` | 无；#13 只读该冻结 settlement。 |
| `application/mode_port.gd`（#19 边界；MVP） | MVP 常量模式端口：`is_daily_run == false`；无每日倒数/记录实现。 | `is_daily_run() -> bool`；未来 `timeout_tick` 的调用点留作 #19 的 port | 无 | 无。MVP 不调用 `enter_timeout_closeout`。 |

### Persistence、Offline 与 Presentation

| Module（目标路径） | Owns | Exposes | Consumes | Engine APIs |
|---|---|---|---|---|
| `persistence/save_store.gd`（#12） | `sim.save` 的唯一内存文档与文件写事务、`run_id`/`pending`/`last_finalized_win`、校验和/恢复/迁移决策、`mode=READ_WRITE 或 READ_ONLY`、dirty/debounce、`stats.playtime_s` 累计。 | `load_or_recover`、`mark_dirty`、`flush`、`accept_win(record)`、`finalize_win(record)`、`clear_progress`、`add_playtime(dt)`、`flush_playtime` | Foundation/Core DTO；`#11` 结果；时钟只提供时间戳 | `FileAccess`、`DirAccess`、`Time`；唯一可写 `sim.save/.tmp/.bak` 的模块。 |
| `persistence/settings_store.gd`（#12 边界） | `settings.cfg` 的读写与设置；不碰进度文档。 | `read_settings`、`write_setting` | 无 | `ConfigFile`/`FileAccess`。 |
| `persistence/codec.gd`（#12） | 规范键排序、UTF-8 编码、checksum 计算/验证、schema v1→未来 V 的 migration entries。 | `canonical_body(doc)`、`crc32...`、`migrate_if_needed` | `foundation` | 纯字符串/字节；只由 `SaveStore` 调用。 |
| `godot/scripts/tools/validate_all.gd`（#6，根脚本） | 无头入口参数、报告 JSON、退出码 0/1/2/3、`--check`/`--write` 的受控写；每候选独立 `ChainModel`。 | `--levels --check/--write --json --state-cap --timeout-ms` | `core/level_validator`、`level_json`、`level_geometry`、catalog | `SceneTree`/`OS`/`FileAccess`；只在 tool 进程。 |
| `presentation/level_view.gd` + 场景（#1/#13） | 实例化的 `LevelView`、Camera2D/layer/z、`RID→ChainNode` view 映射、场景绑定；只读状态的可视差值不回流。 | `bind_level`、`rid_to_view`、`apply_snapshot`、`camera_pose` | `#1` 布局 DTO、仅表现用的 drift | `Node2D`、`Area2D`/`CollisionShape2D` RID、`Camera2D`、`CanvasLayer`、`@onready`。 |
| `presentation/monkey_view.gd`、`drag_ghost.gd`（#4/#8） | monkey/ghost/链节的外观、跟随插值、断链表现节点；不写逻辑节点位置；显示时间不驱动判定。 | `show_*`、`apply_ghost_pose(pose)`、`play_fall(plan)` | `#4` ghost pose 只读、`#5` 只读快照、`#8` 事件 | `Node2D`/`Sprite2D`/`Tween`（仅 cosmetic）；不得用 Tween 当 `#10` 钟。 |
| `ui/hud_controller.gd`、`results_panel.gd`、`pause_menu.gd`（#13） | HUD/结果/暂停的展示 UI 状态、可点项、按钮 intent、遮罩/暂停长按反馈；结果只读 `WinSettlement`；不写玩法/存档字段。 | `render_snapshot`、`show_result(settlement)`、`request_intent(...)`、`modal_pointer_filter` | `#5/#10/#11/#12` 只读 DTO、`#19.is_daily_run`；触发 `#10 R1b` 重载 intent | `CanvasLayer`/`Control`/`Button`；4.6 双焦点验收；路径按 `UILayer/UI` 短名。 |
| `presentation/fall_view.gd`（#8） | 坠落视觉路径、splash/shake 仅 FX；t_visible 展示时间不参与 `#10` 计时。 | `play`/`stop_for_pause` | `core/break_plan` 结果与 `fall_controller` 只读事件 | `Node2D`、`Tween`（仅表现）；不建逻辑 Joint/Node 状态。 |

## Data Flow

### 1. 启动与关卡实例化

1. 组合根（`AttemptCoordinator`）读取设置，并让 `SaveStore.load_or_recover` 在任何 UI 暴露前完成：先校验 `sim.save` → 有效则载入并清残留 tmp；缺失/无效时按 #12 R4 的 tmp→bak→default 顺序恢复；坏文件隔离改名；版本先比较，只在非只读路径迁移并执行 pending 补账。不得把 UI 提前显示在“可能被恢复替换”的文档上。
2. `ContentGateway` 读 `godot/data/levels/<act>/<id>.json` 的字节，交唯一 `parse(bytes,kind_db)`（`parse_level` 只能是别名）：至多去一个开头 UTF-8 BOM → D1 严格 RFC 8259/`schema_version` → D2 必填原始字段（含 `branches[].{id,pos,angle,length,grip,anchor}`）→ #1 的 `validate_geometry(level, VIEWPORT_GRID)` → D3–D4。运行时不做 D5–D14/R 的完整可达性搜索。任何错误返回规范 `ParseResult`，不构造半成品关卡。
3. 成功后生成只读 `LevelDef` 和纯几何布局：`ports_at(level, placements)` 同时用于校验与运行时，#1 的 `ports_at` / `layout_chain` 是几何唯一来源。`LevelView` 创建/绑定场景里的分支、月亮、池/栖架/各层；以 `RID→ChainNode`（view 绑定）和 `port.id→PortSpec` 建只读映射。没有 Node/Area2D 几何值泄漏进 Core。
4. `MonkeyPool` 按关卡原始 pool 顺序初始化 `pile_stack`、空 6 槽 shelf；`MountingController` 的初始 `used=decoy_used=0`、`terminal_won=false`、`break_pending=false`、无关节；`RestoreController` `RestoreState=IDLE`、`timeout_closed=false`、`input_locked=false`。`AttemptClock.t` 从会话开始累计，绝不在重开/重试时重置。
5. 这些状态全在 controller 中，Presentation 只拿只读快照/命令入口；HUD 和视图链接完成后才把输入开放给玩家。场景节点可先实例化，但任何 signal 只作为 intent，不按树序直接驱动物理/判定。

### 2. 持续循环：输入 → 拖拽 → 提交 → 窗口

**主循环。** Godot 的 `_physics_process(delta)` 把真实间隔交给 `AttemptClock` 的 accumulator；clock 只为每个 `1/60 s` 逻辑步产生一个 session tick。单个 host 帧最多执行 `TICK_MAX_STEPS=4` 步，超出部分丢弃而不是墙钟追赶；所有逻辑计时都用整数 tick/逻辑秒，不用引擎 `Time` 或渲染 `Tween`。`AttemptCoordinator.logical_tick(t)` 的固定顺序是：`#5.tick_windows(t)`（入口 B）→ `#8` 的断链交接与 `tick_fall(t)` → `#19` 时间槽 → `#10.tick_restore(t)`（只推进本 tick 前已在归位的尝试）→ 只读 `TickReport`。每一步 2–4 可能改 `input_locked` 后，协调器都在同调用栈调用 `#4.observe_input_lock()`。指针不排队：`AttemptCoordinator.on_pointer(event)` 立即交 #4，由 `tick_visual(delta)` 推进实时 PRESSED/弹簧。成功提交同步执行 `chain_version += 1`、`evaluate_all` 和入口 A `#9.check(now_frame)`；A 不在 logical_tick 内（ADR-0015）。MVP 的 #19 端口恒 false，所以其槽位为空；具体调用清单只在 `AttemptCoordinator` 一处维护。

**拖拽。** Pointer 事件只把 `InputEventScreenTouch`/`InputEventScreenDrag` 交给 `DragController`（#4）；启用 `emulate_touch_from_mouse=true`，不再为 `InputEventMouseMotion` 建第二条路径。它独占 pointer/drag session、deadzone、pick hold、hover、cooldown 与 ghost pose 计算：

```text
world_visual = inv(canvas_transform) * DragLayer.get_final_transform() * DragBody.position
to_world_px(g) = Vector2(g.x, -g.y) * 100
anchor_grid(port) = Vector2(port.anchor_pos.x, -port.anchor_pos.y) / 100
snap_pose(port, child_kind) = anchor_grid(port) - Vector2(0, child_kind.length / 2)
```

ghost、hover、距离与碰撞都以这个实体中心 `snap_pose` 比较，不能混用 `anchor_grid`。拾取查询在当前稳定 physics state（#4 规定时机）以半径 0.45 grid、area RID/mask 读取，并排除拖拽 RID；#5.can_pick 是能否拾取的唯一门。每帧对所有端口给出候选（含占用/不合法也在屏上），`#5.is_legal` 先过滤，最多一次 `commit_check`；预览不调用求解搜索。松手时以当帧视觉体位置重跑 R4 并 `commit_check` 一次，所得 `CommitResult` 不改直接交 `#5.commit(parent,piece,port,replacing_joint,checked)`（`replacing_joint=joint_of(dragged)` 或 null）；`checked` 非空时不再二次 `commit_check`。归属拒绝由 #5 返回，不用 UI 二次判断。

提交是带返回值的同步事务：`#5.commit` 使用同一次松手得到的 `checked`，不再重复决定提交；成功才写入唯一状态对象。成功路径强制先按 #5 更新 `chain_version += 1`，同调用栈调用 #3 `evaluate_all(chain)`，再立即由入口 A 调 `#9.check(now_frame)`；`checked` 不能省掉这些工作。被拒/预览/窗口变化不改变 `chain_version`。`#5 R13` 返回 `WinEvent` 时先置 `terminal_won=true / last_win=e`，同一对象原样转发给 #4/#11/#13 一次；随后任何 tick 不再做断链判定 B，也不再写窗口、used 或 supporter。否则 #3 的结果驱动 #5 自己的 `Joint.state/window_left` 迁移；#5 是这些字段的唯一写者。UI 预览只读求值 DTO，不写 #3 的 cache；cache key 必须包含版本与 wind flag。

### 3. 窗口耗尽 → 断链 → 坠落 → 归位（或判胜）

1. 每个逻辑 tick，`#5 R13` 处理 `STRAINING` 窗口并受最多 4 步限制。窗口降为 0 且仍超载时，入口 B 先调 `#9.check`；若返回 `WinEvent` 则和提交入口一样冻结，**不发 BreakEvent**。无胜时先收集所有归零候选，按 `(window_left 升序, depth 升序, String(joint.id) 升序)` 排全序，只断第一个。
2. 选定后同帧先置 `break_pending=true`，再将该关节及整棵后代子树标 `BROKEN`、从活动承载/求值树摘除（BROKEN 只读记录留到 R14）；对 `#8` 发恰好一个 `BreakEvent{joint_id,child_id,cause,overload_since}`，对 `#4/#7` 发只读 `BROKEN{joint_id,frame}`。若这次断开使仍有效托举者 T 失援，按 #5 R8 的一次性例外处理（清 T.supporter、版本 +1、重新求值，写 T 的 STABLE 或 STRAINING+全新窗口）；之后 `frozen` 冻结一整个坠落/归位期，不再发第二条 BreakEvent/WinEvent。**#5 不启动归位钟 / 不写 pool**。
3. `FallController`（#8）只消费一次 `BreakEvent`：用 `break_plan` 对断裂后的子树做 DFS、取最低 y 与 `h=max(0,min_y-water_y)`、按 GDD 公式算 `t_fall`/`g_eff`。先播 0.3 s `SLIP_DURATION`（此时逻辑已摘除，表现节点尚未下坠）；坠落表现只作 FX。坠落期没有归位输入锁，但 `break_pending` 已让 `can_pick=false`、提交 `TERMINAL`、不再判胜或递减窗口；输入不能借坠落空档插入。
4. 触水帧**先**调用 `#10.start_restore(evt)`，**再同帧**发 `FallFinishedEvent{break_point, first_slip_child_id, node_ids, cause, t_fall}`。`start_restore` 只在 `timeout_closed==false` 且 `RestoreState==IDLE` 时接受：冻结 `level_id`（从已载入 `LevelDef.id`）与 `source=&"OVERLOAD"`，置 `RestoreState=PHASE1`、通过唯一通道调 `#5.set_input_locked(true)`、发 `RestorePhase`；① 0.4 s 从交接帧起算。空子树的防御分支不发 `FallFinishedEvent`，0.2 s 后发 `RestoreTrigger(EMPTY_SUBTREE)`；它从 PHASE2 起、总 1.4 s、`skipped_phase1=true`，仍走同一入口。
5. #10 只写 `RestoreState/elapsed` 和固定阶段 0.4/0.5/0.6/0.3 s（从 0.5 s 的 tap 缩短，跨阶段边界逐个发 `RestorePhase`）。它不写 pool/chain/used。#8 的 splash 0.15 s 与 ① 并行，不算进归位钟。⑤ 是完成瞬间，同帧顺序固定为：① 仅主线 `source=OVERLOAD` 时写 `FailRecord`；② `RestoreState=IDLE`；③ 解锁；④ **按 `#7 → #5 → #13 → 其他纯表现` 固定同步派发 `RestoreFinished`**。不能依靠 Godot signal 的 connect 顺序。
6. #7 收到 `RestoreFinished` 先把 `pile_snapshot/shelf_snapshot` 还原，再把快照外的节点按 `String(id)` 升序补到 `pile_stack` 尾并置 `Available`；#5 R14 再清 `used/decoy_used`、关节/引用、`window_left=0`、`terminal_won=false`、`last_win=null`、`break_pending=false`；#9 的 `won` 只在 #5 的 R14/reset 内清一次。随后 #13 看到解锁后的 HUD 与（主线 source OVERLOAD）软提示。归位可以发生任意多次，永远不打开结果面板。

### 4. 判胜 → 星级 → 存档 → 结果界面

1. 判胜只在 `#5 R13` 的入口 A（成功提交写完全部状态并求值后，立即在实时提交调用栈内）或 B（fixed tick 的窗口归零前）发生（ADR-0015）。`#9.check` 只返回符合几何的 `WinEvent`（snapshot `used/decoy_used/t/level_id/...`），不写 `#5` 状态。`#5` 收到首条有效事件后在其它写入前置 `terminal_won/last_win`，原样转发给 `#4/#11/#13` 一次；`#8` 永远不接收。胜局不调用 `#10.start_restore`，不置输入锁；RestoreState 保持 IDLE。
2. `WinResults`（#11）是 `WinEvent` 的幂等门与结算 owner：先通过 R7/R5 校验并按 F1 算 3/2/1★（诱饵上限 2★），生成并冻结 `WinSettlement{record, optimal, pool, remaining}`。主线有效 settlement 同帧先调用 `#10.clear_fail_record(level_id)` 一次，再调用 `#12.accept_win(record)`；每日不调用两者中的主线写路径。重复 `WinEvent` 不产生第二份 settlement/记录。
3. `#12.accept_win(record)` 在非只读模式立刻把 `pending` 写入完整进度文档（幂等/补账逻辑按 GDD）；#13 的 WIN_FX 结束（`WIN_FX_DONE`）不等待磁盘 ack，随后 `#11` 调 `#12.finalize_win(record)` 将 pending 应用于主记录并清 pending（同一次原子写、重复调用幂等）。结果只读冻结的 `WinSettlement`，不读 `#12.pending`，也不由 UI 重算星级/剩余。
4. UI 状态由 `WinEvent→#13 WIN_FX→WIN_FX_DONE→RESULT_GAP→PANEL` 推进。所有按钮只是 intent：下一关/重试/主菜单/暂停由组合根决定调用；面板不直接改游戏字段。进度写失败走 #12 R15 的状态机（只读模式与 I/O 失败不同），不把部分写入当作已保存。

### 5. 存档事务与启动恢复

- `SaveStore` 是 **唯一**读写 `sim.save/.tmp/.bak` 的模块。其他模块只调用 `mark_dirty`/`accept_win`/`finalize_win`/`add_playtime` 等接口；不得各自拼 JSON、直接写文件或复制 `pending` 到结算记录。`settings.cfg` 只由 `SettingsStore` 管理。
- 全量写顺序固定为 W1 写 `sim.tmp` + flush/close → W2 校验并轮换 `sim.save→sim.bak`（main 无效就改名隔离，不覆盖好 bak；无 main 首启可跳过）→ W3 `sim.tmp→sim.save`。任何失败保留 tmp 与最后一份好档；断电不保证是 #12 已承认的边界。启动只按 `main→tmp→bak→default` 的固定判定表恢复，先 `version` 比较再迁移；非只读时迁移后、UI 暴露前做 pending 补账。版本高于代码 → `READ_ONLY`（玩法可继续，但所有进度写拒绝、pending 不补、不改变非只读语义）。I/O 失败不是 `READ_ONLY`，继续重试。
- 写入频率：`mark_dirty` 0.5 s 去抖、最长 2 s 强制 flush；win pending、finalize/启动恢复、首次 dex、清除进度、退出/后台、阈值 playtime/60 s checkpoint 等 #12 R2 的时点立即走对应事务。`run_id` 新建于 SaveStore init；`FrameRef{run_id,frame}` 的 `frame=record.t_win`，跨重开不伪造重复。`stats.playtime_s` 只由 #13 调 `add_playtime(dt)` 在活动帧（含归位、不含暂停/菜单/结果）累计，整秒/退出时落地；只读模式不累计、不写。
- `clear_fail_record` 只清 #10 的会话 `FailRecord` 与该关新信息收集器，不改存档/链；主线获胜调用，每日及空子树不写记录。MVP `sick_revealed` 恒空，`#14` 是 VS 未来。

### 6. 暂停、退出、重开、超时与输入锁

- 暂停只冻结逻辑步进与表现时钟：`#5` 窗口、`#8` t_fall 余量、`#10` elapsed 都不推进，恢复后不跳帧；UI 的淡出/动画可以另有时钟但不能回流判定。窗口/归位的计时不因暂停/焦点丢失改变口径。输入来自 `DragController`，UI 只在 modal 状态消费自己的按钮 intent；任何暂停/结果入口都不得绕过 `#10` 写锁。
- `input_locked` 的唯一置/清通道是 #10：R8 接受时置真、⑤ 清；R8b 超时置真/leave 清；R1b 重载清。它在 #4 的锁期上升沿取消当前拖拽；跨解锁仍按住的整段手势丢弃至所有指抬起；解锁期短按只经 #10 `on_restore_tap` 处理。普通胜不调用 `#10.start_restore`，也不设置锁；若为主线有效结算，仍按 #11 R13 同帧调用 `#10.clear_fail_record(level_id)`。
- **重开本关（`#10 R1b`）**：不是归位。`#10` 立即清 `RestoreState/计时/输入锁`、不发 `RestoreFinished`、不产生 FailRecord attempt；回主线的非每日才清该关 `FailRecord`，然后按顺序调 `#5.reset_attempt()` → `#7.reset_attempt()`（#5 内调 #9.reset_attempt 清 won）；协调器随即先 `DragController.observe_input_lock()`，再 `DragController.on_attempt_reset()`（保留物理触点与跨解锁作废，ADR-0015）。#7 清 `drag_origin/snapshots_frozen`，关卡再按 JSON 原始 pool 重摆并清空栖架。每日分支不读不写主线 FailRecord。
- **普通退出本关**：只有 `break_pending==false && RestoreState==IDLE && timeout_closed==false` 才由 #13 R9 放行；普通退出保持 `FailRecord`，不调 `#10.start_restore` / `clear_fail_record`；任意在途坠落/归位或 timeout_closed 时禁用退出、零写入。任何离开每日的 state flag 翻转由 #19 管理（MVP 不实现）。
- **每日超时（#19 非 MVP）**：预留在同一 tick 顺序 #5 R13 之后、#10 归位推进之前的时间槽。`enter_timeout_closeout` 只在 #19 R11 调用，先丢弃在途归位（不产生 ⑤/异常 FailRecord），再锁输入；迟到 `start_restore` 入口因 `timeout_closed` 拒绝并零写入。`leave_timeout_closeout` 清 flag/解锁，之后 #19 顺序调 `#5.reset_attempt()`、`#7.reset_attempt()`。若同 tick 的归位 ⑤ 与超时同时到期，#19 先接管、⑤ 不发生；TimeoutSnapshot.used 取丢弃前计数。MVP mode port 恒 false，绝不伪造一次每日超时。
- `#13` 的「退出本关」禁用是 UI 侧执行 #10 R1c 的闸门；它是保护，不是第二套状态机。退出按钮的启用条件及 #19 翻 flag 的时点只在 #13/#10/#19 已经批准的 GDD 行中定义。

### 7. 离线关卡验证与 canonical `--write` 流水线

1. 离线工具独立于运行时，只调用纯 Core/Foundation，不读取当前局、不调用 `#5.commit_check` 或 UI。入口为 `validate_all.gd` 的 CLI wrapper（ADR-0004 的 repo/`godot/` 路径适配）；退出码 `0/1/2/3` 按 GDD/ADR，超时、输入错误、验证结果不混为同一成功码。
2. 每个文件先由唯一 `parse(bytes,kind_db)` 得 `ParseResult`，通过后 `validate_level(level,catalog,options)` 运行 D5–D14/R1–R11：几何/分支/池/月亮/环境条件、`State{used,edges}` 搜索、终态 `MoonReach.can_reach_any`、`evaluate_all` 数值与 `optimal` 对照。任何候选都新建隔离 `ChainModel`、局部 `chain_version/wind_active/cache`，不共享运行时实例，也不建模 LIFT/supporter 捷径；最少使用数的解按 GDD/ADR 枚举，搜索有 StateCap=250000、`VALIDATE_TIMEOUT_MS=120000` 等预算。
3. `offline_structural_check(level,edges,parent_key,piece_key,piece_kind,port_spec)` 是 #5 的纯离线结构检查，独立于 `commit_check`，只返回 `OfflineCheck{ok,reason}`，reason 限于 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`；搜索/布局使用与运行时同一 `ports_at`、`layout_chain` 和几何函数。
4. `--check` 只读比较已声明的 `optimal`，不写文件，mismatch 是失败；`--write` 只在其他检查通过且唯一需修的是 `optimal` 时，整文件重写 canonical 字节（固定键顺序、规范数值、UTF-8 无 BOM），只语义改 `optimal`，随后重新跑全套检查。负例/结构失败/解析失败绝不进入写入。

## API Boundaries

本节给出模块之间**必须存在的边界形状**，不是可执行代码，也不替代已批准 GDD。类型名、调用顺序和所有权来自已批准 GDD；凡 ADR-0001–0008、0015 已固定签名、返回形状或顺序，本表按 Accepted ADR 同步；未钉的方法名仍只是架构建议，若与 GDD 冲突，保留 GDD 名和语义。跨层调用只走下列接口，禁止以读写对方字段代替命令。

### 6.1 通用规则

- **DTO 用值，不用 Node。** Core 的输入输出只含值类型、StringName/字符串 ID、整数十分位、枚举和不可变快照；不接收 `Area2D`、`RigidBody2D`、`NodePath`、场景树或渲染帧对象。游戏对象 ID 不靠实例引用相等，稳定 String ID 用于排序、存档和场景映射。
- **命令三件套。** 所有会影响权威状态的入口要么返回结果（`CommitResult`、`DropResult`、`bool`），要么是显式幂等的生命周期事件。拒绝＝零写入并返回原因；不得先改一半再 rollback。调用方保留结果对象，不依据私有字段做决定。
- **唯一写者。** 一个可变字段只能由 `Module Ownership` 指定的 owner 写；其他模块通过命令请求它写。求值缓存也属于 owner，可由提供的 `chain_version` 失效。读快照的调用方不得持有可被 owner 改写的内部数组/字典（见 6.3）。
- **同步、非重入。** 主线程一次只允许一个事务栈。`on_pointer` 和 `handle(intent)` 在主机回调边界立即分派，不在下一个 tick 排队；`logical_tick` 只含 ADR-0015 的固定步骤，而且 `logical_tick`、命令处理中或 owner 回调中重入 `handle/on_pointer` 必须被协调器拒绝、零写入并记录编程错误。一个命令的成功处理可同步派发其 GDD 规定的后续回调；处理中不得 `call_deferred`、等 `await`、依赖信号连接顺序或渲染完成回调来决定结果。只有 `SaveStore` 的 I/O 失败状态以外设返回值和后续重试呈现。
- **Presentation 只读。** UI/视图读一个只读快照或结算对象，发 intent。它不能改 mounted/used、缓存、restore 状态、当前 run 模式。按钮准入的重复判断只是禁用态的呈现，不能代替 owner 命令中的检查。
- **时间与随机。** `AttemptClock` 产生 tick 计数；窗口、坠落、归位和 `WinEvent.t` 等尝试级计时只用整数 tick/subtick，数值保留 #2 的十分位和 #3 的整型比较。#4 的实时 PRESSED 计时和真实 delta 弹簧是 Approved #4 的手势语义，可决定松手位置与提交结果（ADR-0015），但不得写窗口、坠落进度、归位钟或 `chain_version`；只有成功的 #5 提交按规则改状态并求值。#3 是纯函数，Core 不读系统时钟、不取 RNG；如果未来需要随机/抖动必须由显式输入传入并记录，不在本次 MVP 引入。

### 6.2 Core / Foundation 接口（纯）

| 模块 | 调用边界 | 保证 |
|---|---|---|
| `Units`（foundation） | `decimal²→int tenths`、`round1`、比较/四舍五入的纯函数 | 与 #2 的 `round1(x)=floori(x*10+0.5+1e-6)/10` 完全同一实现；禁止在别处重复实现。界面坐标 px→grid 只在坐标适配层做一次。 |
| `MonkeyCatalog` | `has_kind(id)` / `get_kind(id)`；目标生产形态为只读 `MonkeyKind` 资源（六种） | 下游不硬编码 `weight/capacity/length/anchors/max_children`。找不到 → 结构化错误；没有默认/半配置对象。当前薄切片用只读字典子集，不等于已交付 `.tres` 资产管线。 |
| `LevelParser` / `LevelGeometry` | `parse(bytes, kind_db) -> ParseResult`（`parse_level` 只能是别名）；`ports_at(level, placements) -> Array[PortSpec]`；`layout_chain(level, edges) -> ChainLayout`；`validate_geometry(level, viewport_grid=VIEWPORT_GRID) -> Array[ValidationIssue]`；运行时 `all_ports() -> Array[Port]`（含占用/非法端口、`owner`、世界 px `anchor_pos`、数据格 `normal/grid`、`accepts(kind)`）；`ports_at` 是同一生成规则的纯投影，不含 LIFT | D1→D2→#1→D3–D4 的唯一顺序；D1 独自拥有 `schema_version` 存在/等于 1，D2 不重复。失败不产生可玩 `LevelDef`。`ports_at` 与运行时端口解释、`layout_chain` 与实际视图使用同一几何函数；`all_ports` 只读。 |
| `LoadEvaluator`（GDD 名 `LoadSolver`；旧原型占用该 `class_name`，正式类名用 `LoadEvaluator`） | `evaluate_all(chain) -> Array[JointEval]`；`preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`（`target_tenths,target_c_tenths,target_band,parent_tenths,parent_c_tenths,parent_band,worst_band,worst_joint_id`）；`band_of_lc(...) -> int` | 纯函数；每实例仅按 `chain_version`+`wind_active` 读取缓存；返回按 `Joint.id` 排序的值拷贝。不写 `ChainNode/Joint`、不发事件、不查窗口/胜/场景。`overloaded` 用整型十分位严格比较，`JointEval.band:int`；preview 不写缓存、不建真关节/不改 used，不跨候选共享状态。 |
| `MoonReach` | `check(now_frame) -> WinEvent or null`；`can_reach_any(level,nodes,free_ports) -> bool`（离线/静态的纯终态谓词）；`reset_attempt()` | `check` 只由 `#5 R13` 入口 A（成功提交同调用栈）或 B（固定 tick 窗口归零前）在未被冻结时调用；A 是 ADR-0015 实时入口，选候选全序固定，最多一个结果。`can_reach_any` 只供隔离求解，不写状态。`won` 只由 #5 R14/reset 经此方法清。不调 #10，不写 #5。 |
| `BreakPlanner` / `StarRules` | `choose_break(candidates) -> BreakCandidate or null`；`plan_fall(event) -> FallPlan`；`settle(event, level_view) -> WinSettlement or null` | 全部纯计算、可 golden/单测；候选全序和下落公式在函数内一处实现。`settle` 的入参是 `WinEvent` 的冻结副本/只读 `LevelDef`，不读 `#12.pending`。输入无效时返回明确拒绝结果，不补默认值。 |
| `LevelValidator`；`#5` 的纯离线检查 | `validate_level(level,catalog,options) -> ValidationReport`（D5–D14/R1–R11，隔离 `ChainModel`）；`offline_structural_check(level,edges,parent_key,piece_key,piece_kind,port_spec) -> OfflineCheck{ok,reason}`；CLI 入口 `validate_all.gd` | `offline_structural_check` 归属 #5、纯函数，只允许 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`，不读运行时状态、不调 `commit_check`；不得使用旧架构误写的 `(placements,level,catalog)` / `StructuralCheck` 形状（ADR-0004 明文纠正）。求解器用隔离 `ChainModel`，不碰当前局；解析与校验共用 ADR-0004 的 pipeline。 |

**以 `LoadSolver` 为例的最小 DTO 约定**

```gdscript
class JointEval extends RefCounted:      # 一次求值返回的只读值对象
    var joint_id: StringName
    var w_sub: float
    var beta_eff: float
    var dx: float
    var l_eff: float
    var c_eff: float
    var ratio: float
    var band: int
    var l_tenths: int
    var c_tenths: int
    var overloaded: bool
    var supported: bool

# ADR-0015 已钉正式形状；LoadEvaluator 在切片中的类名替代旧原型。
func evaluate_all(chain: ChainModel) -> Array[JointEval]: ...
func preview_ratio(parent_node: ChainNode, ghost_pos: Vector2,
                   child_kind: MonkeyKind, child_sick: bool) -> Dictionary:
    # target_tenths, target_c_tenths, target_band, parent_tenths,
    # parent_c_tenths, parent_band, worst_band, worst_joint_id
    return {}
```

`JointEval.ratio` 只用于调试/表现；所有阈值/进入窗口/排序比较只能用整数 `l_tenths/c_tenths`。`c_tenths` 的无穷值使用统一的 `0x7fffffff` 哨兵。缓存不增加公开方法：同一 `ChainModel` 的版本键变化后读取者才重算，`preview_ratio` 总是即时算或按 #3 的短寿命局部缓存规则失效，禁止跨候选实例共享。

### 6.3 Application 命令边界

下列是事件流经过的唯一入口；ADR-0015 已钉的名称、对象参数与返回 DTO 是合同，GDD 仍是玩法语义权威。稳定 String/StringName 用于身份，不把 `Node` 或 `RID` 当身份。

| 所有者 | 代表接口 | 调用者 → 规则 |
|---|---|---|
| `AttemptCoordinator` | `boot(save_view)`；`on_pointer(event)`；`handle(intent)`；`logical_tick(t) -> TickReport` | 组合根与唯一两个外部入口；`start_level/reload/exit/continue` 是 `handle` 的 intent.kind，不是额外公开方法。`logical_tick` 只做固定清单：`#5.tick_windows(t)`（入口 B）→ `#8` 的断链交接与 `tick_fall(t)` → `#19` 时间槽 → `#10.tick_restore(t)`（只推进本 tick 前已在归位的尝试）→ `TickReport`。A 在成功的实时提交同调用栈内，不在 logical_tick。步骤 2–4 每步后及会改锁的 intent 后同栈调 #4.observe_input_lock()。`handle` 不含还原点按；重入拒绝零写入。不自己算 load/window/star，只编排 owner。 |
| `DragController` | `on_pointer(event)`；`tick_visual(delta)`；`cancel(reason)`；`observe_input_lock()`；`on_attempt_reset()` | 仅接 #4 的 ScreenTouch/ScreenDrag（单 active pointer）；#4 的 PRESSED 计时和真实 delta 弹簧可影响松手判定，是唯一用真实 delta 的手势路径。`tick_visual` 在主机 `_process` 驱动；只读 `#5.input_locked` 的 `observe_input_lock` 处理锁上升沿立即取消、以及跨解锁仍按/原始触点到全抬起的屏蔽。`on_attempt_reset` 只清尝试级手势，不清原始触点和屏蔽，也不调用 `#7` 回调（#7.reset_attempt 已清）。松手以当帧视觉体位置重跑 R4、`commit_check` 恰一次，原样把 `checked` 与非空 `replacing_joint=joint_of(dragged)` 传 `#5.commit`；还原点按只由 #4 校验后调 `#10.on_restore_tap()`。不写 `#5`、不调 `set_input_locked`；拖拽开始/取消/挂上只让 #7 对应回调处理。 |
| `MountingController`（#5） | `can_pick(node) -> bool`；`is_legal(port, kind) -> bool`（`Port` 或 `PortSpec`，仅 `port.accepts(kind)` 预筛）；`commit_check(parent, piece, port, replacing_joint=null) -> CommitResult`；`commit(parent, piece, port, replacing_joint=null, checked=null) -> CommitResult`；`detach_tip(node_id) -> bool`；`tick_windows(t)`；`check_win_a/b(t)`；`set_input_locked(bool)`；`reset_attempt()`；`record_supporter_success(...)` | **状态与窗口唯一写者。** `is_legal` 只查 accepts，不查占用/容量/成环；其对象形状（非 id 重载）是合同。#4 传同一松手检查结果的 `checked`，非空时只免第二次 commit_check/判定，不改 result；成功仍强制 `chain_version+=1`、同调用栈 `evaluate_all`、再入口 A `check`，失败零写入。`replacing_joint` 重挂为 `joint_of(dragged)`，新挂 null，松手检查与 commit 同值。`set_input_locked` 只允许 #10；`reset_attempt` 只允许 #10 R1b / #19 R11。`detach_tip` 语义逐字按 R6b，失败零写入。 |
| `MonkeyPoolState`（#7） | `pile_stack()/shelf_slots() -> 只读快照`；`shelf_slot_at(grid_point)`；`blocked_by(node_id) -> Array`；`record_drag_started(node_id)`；`record_drag_canceled(node_id)`；`record_mount_success(node_id)`；`record_detach_to_pool(node_id)`；`shelf_drop(node, slot) -> DropResult`；`on_restore_finished()`；`reset_attempt()` | 唯一写 `position_state/pile_stack/shelf/drag_origin/snapshots`。回调只收 node_id，不带 slot/reason 变形参数（ADR-0015）。`shelf_drop` 对 Mounted 通过校验后同一调用内先 `#5.detach_tip` 一次，成功才落槽；失败零写入。`on_restore_finished` 在固定 RestoreFinished 派发中最先到 #7，只读恢复自己的快照，不是重跑拖拽，也不调 #5。`blocked_by` 只读；取走/堆叠只能改 owner 接口。 |
| `FallController`（#8） | `on_break(event)`；`tick_fall(t)`；`on_pause_changed(bool)` | `on_break` 只由 `#5 R13-B` 的一个 `BreakEvent` 触发；记下 `break_point/cause/t_fall`，不写 `ChainNode/Joint/used`。触水回调先 `#10.start_restore` 再发 `FallFinishedEvent`（同帧）；被拒后不得重试或改变状态。`EMPTY_SUBTREE` 只走 #8 R12 的 `RestoreTrigger`，不生成伪造的 `FallFinishedEvent`。 |
| `RestoreController`（#10） | `start_restore(evt) -> bool`；`on_restore_tap()`；`tick_restore(t)`；`enter_timeout_closeout()`；`leave_timeout_closeout()`；`reset_attempt_for_reload()`；`clear_fail_record(level_id) -> void` | **唯一写 `RestoreState/elapsed`，唯一调用 `set_input_locked`。** `start_restore` 先拒 `timeout_closed`、再拒非 IDLE，接受时冻结 `level_id/source`。`⑤` 固定顺序 #7→#5→#13→FX。`enter/leave` 只由 #19 R11；`clear_fail_record` 只由 #11 R13 在主线上胜结算冻结后同一帧调用；`reset_attempt_for_reload` 只由 #10 R1b 自己调用并清 #5/#7。 |
| `WinResults`（#11） | `on_win(event) -> WinSettlement or null`；`on_win_fx_done()` | 只在通过幂等门+校验后冻结 settlement；保证对同一 `(level_id,t_win)` 只执行一次计算与后续主线写入。`on_win` 内调 `#10.clear_fail_record` 后调 `#12.accept_win`，同帧同步。重复 `WinEvent` 不调用这两者。 |
| `SaveStore`（#12） | `load_or_recover() -> SaveView`；`accept_win(record: ResultRecord)`；`finalize_win(record: ResultRecord)`；`mark_dirty()`；`add_playtime(seconds: float)`；`get_view() -> SaveView` | 所有持久化的唯一读写者；`SaveView` 为不可变快照。`accept_win` 立即写 pending（只读除外），`finalize_win` 与 `last_finalized_win` 幂等合并原子提交。`mark_dirty` 仅置脏计数；立即落盘由 SaveStore 的计时器/事务算法决定。它不解释星级（只收已算好的 `ResultRecord`）。 |
| `SettingsStore` | `load()/set(key,value)/save()` | 只读写 `settings.cfg`；与 `sim.save` 事务隔离；进度只读模式不禁用它，除非设置本身不可写。 |

**返回值的最小语义**

```gdscript
# 名称示意；字段/枚举拼写按各 GDD。
class CommitResult:                   # #5 commit_check / commit
    var ok: bool
    var reason: StringName               # NONE, NO_PORT, PORT_TAKEN,
                                           # OVERLOAD_WARN, CYCLE, NOT_MOUNTED,
                                           # PROTECTED, TERMINAL
    var allowed_load: int                # tenths
    var load_after: int                  # tenths
    # 成功后另有权威变更是 owner 方法副作用，不塞进 DTO 返回可变引用。

class DropResult:                     # #7 shelf_drop
    var accepted: bool
    var reason: StringName               # NONE, SHELF_FULL, SLOT_TAKEN,
                                           # INVALID_SLOT, INVALID_NODE

class WinSettlement:                  # #11 只读冻结值；深拷贝不可变
    var record: ResultRecord              # level_id/act/stars/used/decoy_used/t_win/won_at
    var optimal: int
    var pool: int
    var remaining: int

class WinEvent:                       # #9 产，#5 冻结并原样转发的同一个只读对象
    var level_id: StringName
    var used: int
    var decoy_used: int
    var path_tip_id: StringName
    var path_tip_node_id: StringName
    var point: Vector2                    # grid，按 #4 坐标约定解释
    var t: int                            # 会话起不重置的 monotonic tick
```

- `CommitResult` 只信任 `ok/reason` 作为提交分支；`allowed_load/load_after` 用整型十分位。`OVERLOAD_WARN` 是允许提交的警告，`NO_PORT/PORT_TAKEN` 是拒绝，`CYCLE/NOT_MOUNTED/PROTECTED/TERMINAL` 取消。调用方不自行算“还能挂吗”。`commit` 不得返回过期的预检结果。
- `DropResult` 的先后判定为 `INVALID_NODE→INVALID_SLOT→same-slot no-op true→SHELF_FULL→SLOT_TAKEN`（GDD R7 的既有顺序）；`shelf_drop` 对 `Mounted` 的 `detach_tip` 只在通过校验后发生一次；`accepted=false` 不消任何边/used。`shelf_slot_at` 返回 `slot` 或 `-1`，半开边界属 owner。`remaining` 每次由 `pool_size−used` 算，不缓存成另一份可变真相。
- `WinEvent` 的 `level_id/t` 是 `WinSettlement.record` 的源。`t_win` 在本次会话不因 reload/空子树重置；`won_at` 是 `#11` 结算时取的 UTC；`#12` 的 `FrameRef{run_id:String,frame:int}` 只用于去重/恢复，`frame=record.t_win`（ADR-0015）。`#13` 使用 `WinSettlement` 的只读字段，不自己重算星/余量。

### 6.4 初始化/解构与快照边界

- `boot` 只能用 `SaveStore` 返回的不可变 `SaveView` 显示主界面；`start_level` 是 `handle(intent)` 的 kind，只在保存版本/迁移/pending 恢复后才把新关卡交给控制器。若要进只读模式，进入时即读 `SaveStore.is_read_only`，并禁用所有进度写 intent（UI 给持续 banner）；玩法仍可进行。
- `snapshot` 的对象必须深拷贝值或写时复制不可变；`#7` 的 `pile_snapshot/shelf_snapshot` 不能用指向活数组的别名。`#10` 的 `TimeoutSnapshot.used` 在丢弃在途归位前读取并冻结。#13 一次动画读同一 `WinSettlement` 引用是只读共享；若表现层要延后读，必须保存不可变快照而非活对象引用。
- `#4` 的 `level_view.rid_to_chain_node`、`#1` 的 `PortSpec` 关系是只读映射；视图销毁/重建必须让 `RID` 缓存失效，不能跨重载保留旧 buffered RID。`#8` 的 `node_ids` 按 DFS 预序，是 ID 列表（不是活节点列表）；`#10` 在接收时冻结 `node_ids` 的拷贝。#13 `remaining` 只从 `WinSettlement` 读；`#7` 的摆放不因此被 UI 改写。
- 线程：MVP 单主线程。`SaveStore` 的磁盘写是同步小文档，不创建 worker；如果 ADR 以后要异步 I/O，只能换实现、不能把可见事务顺序分叉给 UI。离线验证器独立进程，只能调纯 Core/Foundation，不共用运行时 `ChainModel` 或缓存。

### 6.5 有意留到后续系统的边界

`#14`（可见承重表达）、`#15`（预吸附预览）、`#16`（音频）、`#19`（每日）在 MVP 是停用的扩展端口，不是未声明的旁路。`ModePort.is_daily_run` 在 v1 恒 `false`；`#10` 的时间槽和 `#19` 的 `enter/leave_timeout_closeout` 已定义，但没有激活计时器。`#4/#5` 不读取 `#14` 的展示状态来决定合法性；`#13` 的星预告只用 `#11 F1` 的纯计分。音频/动画监听只可读快照，不得回调写入权威状态。将来启用必须经独立 ADR/故事并更新 `ModePort` 与 `AttemptCoordinator` 的槽位，不允许直接复制主线 FailRecord 路径。

## ADR Audit

审计日期：2026-12-22（首次 `/architecture-review` 后同步）。范围是 13 本 MVP Approved GDD 的 **307 条 TR** 与 **9 份 Accepted ADR**（ADR-0001–0008、0015）。非 MVP Draft（#14–#20）只作接缝参考，不计覆盖率；它们不因 MVP 架构被自动批准。

| 审计对象 | 当前事实 | 结论 |
|---|---|---|
| Accepted ADR | ADR-0001–0008 与 ADR-0015 均已接受（0001–0008 在 2026-12-21；0015 在 2026-12-22 用户选择“接受，A”）；canonical hashes 与逐篇复核见 `architecture-review-2026-12-22.md` | 架构决定已存在；ADR-0015 只局部取代已点名的 ADR-0001/0004/0006 条款 |
| `docs/architecture/tr-registry.yaml` | 本次已从占位换成 `version: 2`、`last_updated: 2026-12-22`、307 条 active TR；ID 是稳定 ID，不再次编号 | 307 条已登记；不是 307 条都已 covered |
| `docs/architecture/requirements-traceability.md` | 本次已写全矩阵、覆盖摘要、Known Gaps 与 Superseded Requirements | 每条 TR 的 covered/partial/gap、Accepted ADR 和理由可追溯；实现/测试证据另计 |
| `docs/registry/architecture.yaml` | 仍是 `/architecture-decision` 写入的专属状态，不由本评审填；本评审没有改它的空占位 | 不是本评审的生成物 |
| Approved GDD | 13 本 MVP GDD 当前版本哈希与 review receipts 见报告；本评审未改任何 GDD | 规则/数值/content 的权威仍是 Approved GDD |
| 旧技术方案、原型、薄切片 | `docs/game-design/03-Godot技术方案.md` 为历史；`godot/src/game`/prototypes 是实验；正式 `godot/scripts` 子集与 3 关切片只证明一小部分边界 | 不是全架构覆盖或生产证明；不得用 80 px 或旧时序覆盖 GDD |

**定义。** `covered` = 至少一份 Accepted ADR 已钉住该 TR 所需的决定/接口/不变量，可据此实现；`partial` = 部分决定已钉、仍有缺口；`gap` = 尚无 Accepted ADR 作出该决定。覆盖是 ADR 文本覆盖，不等于实现、测试、性能或设备验证。初轮只读逐 TR 判读为 **179 covered / 101 partial / 27 gap**；用户接受 ADR-0015 后，主代理只复核列出的 10 条受影响行，其中 `TR-drag-snap-001` 与 `TR-drag-snap-010` 升为 covered（其冲突已消失且所需合同已明写），其余升/降级为无。**最终 181 covered / 99 partial / 27 gap**。这次修订未经专家签核（lean）。

| GDD / 系统 | TR 前缀 | 条数 | Covered | Partial | Gap | 主要 Accepted ADR |
|---|---|---:|---:|---:|---:|---|
| #1 场景与关卡结构 `scene-and-level-structure` | `TR-scene-level-NNN` | 20 | 10 | 9 | 1 | 0003, 0007, 0008 |
| #2 猴子数据模型 `monkey-data-model` | `TR-monkey-data-NNN` | 20 | 6 | 10 | 4 | 0003, 0015 |
| #3 承重求解器 `load-solver` | `TR-load-solver-NNN` | 16 | 6 | 10 | 0 | 0002, 0003, 0015 |
| #4 拖拽与吸附 `drag-and-snap` | `TR-drag-snap-NNN` | 24 | 12 | 10 | 2 | 0003, 0007, 0015 |
| #5 挂载状态机 `mounting-state-machine` | `TR-mounting-fsm-NNN` | 29 | 19 | 7 | 3 | 0001, 0002, 0006, 0015 |
| #6 关卡数据与验证 `level-data-and-validation` | `TR-level-data-NNN` | 32 | 26 | 6 | 0 | 0004, 0015 |
| #7 猴子池 `monkey-pool` | `TR-monkey-pool-NNN` | 22 | 10 | 7 | 5 | 0002, 0007 |
| #8 断链与坠落 `chain-break-and-fall` | `TR-chain-fall-NNN` | 22 | 13 | 6 | 3 | 0001, 0002, 0006 |
| #9 够到月亮 `moon-reach` | `TR-moon-reach-NNN` | 23 | 18 | 4 | 1 | 0003, 0006 |
| #10 失败与归位 `fail-and-restore` | `TR-fail-restore-NNN` | 31 | 23 | 6 | 2 | 0001, 0002, 0006 |
| #11 星级与结果 `stars-and-results` | `TR-stars-results-NNN` | 18 | 10 | 6 | 2 | 0002, 0006 |
| #12 存档与数据安全 `save-and-data-safety` | `TR-save-data-NNN` | 26 | 20 | 6 | 0 | 0005 |
| #13 HUD 与结果 `hud-and-results` | `TR-hud-results-NNN` | 24 | 8 | 12 | 4 | 0002, 0007 |
| **合计** | 13 前缀族 | **307** | **181** | **99** | **27** |  |

**27 条未覆盖的 GAP（完整 TR、建议 ADR 领域与引擎风险在报告第 3 节）：** `TR-monkey-data-002/013/014/015`、`TR-scene-level-004`、`TR-drag-snap-008/024`、`TR-mounting-fsm-003/006/022`、`TR-monkey-pool-002/011/015/016/019`、`TR-chain-fall-003/013/014`、`TR-moon-reach-007`、`TR-fail-restore-012/029`、`TR-stars-results-015/018`、`TR-hud-results-001/014/017/018`。主题包括猴种 Resource 字段/派生规则、完整负载与托举公式和窗口 owner、屏边安全区、输入迟滞、被保护/可取下定义、池/架/诱饵与掉落 DTO、坠落 FX、超时收集时点、F4 解锁阶梯、软提示和无障碍可读性。不能把它们当已决定或已测试。

**PARTIAL 也必须追。** 99 条中包括 #3 全字段/预览语义、#4 弹簧公式与悬停时序、#5 完整 replacing/detach 细节、#7 shelf_drop 事务/快照细节、#8 FallFinished DTO/恢复期间、#10 tap/缩放/纠偏旋钮、#11 星级边界/解锁、#12 每日/疾病/dex/pending schema 和 #13 状态/淡出/焦点/最大显示等。ADR 已经钉住核心骨架不等于这些可省略；以 `requirements-traceability.md` 的逐条理由为准。

**跨 ADR 冲突。** 初轮审查及后续只读复核发现 2 个阻断接口冲突（输入入口与 #5 的对象/DTO 形状）、BOM 与 tick 参数、旧 DTO 形状和双入口等；ADR-0015 接受后已统一到 Approved GDD 和唯一签名，局部取代了 ADR-0001 的 pointer FIFO/“仅表现 delta”，并在 ADR-0001/0002/0003/0004/0006 的相关句加了注。最终 **0 个未解决的 ADR 间阻断冲突**。ADR 依赖图现无环：0001/0003/0008 为根；0002→0001；0004/0007→0003,0008；0005→0001,0002；0006→0001,0002,0003；0015→0001/0002/0003/0004/0006/0007/0008。早先 0001↔0002 的假环是 0001 的 `Depends On` 行叙述里出现 `ADR-0002` 被图工具匹配；已移回 Ordering Note。

**Engine compatibility。** ADR-0008 的 4.7.1 headless 探针 11/11 exit0（见 `docs/engine-reference/godot/probes/4.7.1/RESULTS.md`）：picking/Area mask/RID 排除、PinJoint2D 位置/释放、RigidBody2D 质量/重力/睡眠、Canvas 公式、JSON 宽松行为/InputEvent.device 默认、120Hz/暂停时钟有实测。没有发现要更改玩法公式的引擎矛盾。仍 HIGH/未验证：Android/Web 文件原子性、真实窗口触摸/焦点/双焦点与手感、PBD FX 性能、目标设备预算/导出；这些是 ADR-0005/0007/0011/0012/0013 与 VS/UX 的后续证据，不能因 slice 215 条 headless 断言而视为完成。

**文档覆盖。** `/architecture-review` 的文档覆盖审计逐项检查了系统层图、ownership、数据流、API 边界和 ADR 追溯；发现并修正了旧 prototype 名、DTO 的类型、tick 参数、只胜不调 #10 的过宽句、FrameRef 字段，以及离线搜索入口/`offline_structural_check` 的旧签名。现在每项都有归属；缺口是上面逐 TR 的内容覆盖，不是缺章节。

## Required ADRs

**当前状态。** 原架构的 8 个 Must backlog 中，ADR-0001–0008 已全部 Accepted；ADR-0015（Attempt Input Ordering and Interface Reconciliation）也 Accepted，用于关闭初审冲突。当前没有因 Accepted-ADR 冲突而阻断的项；`CONCERNS` 来自覆盖 GAP/PARTIAL 与尚未取得的实现/平台证据。非 MVP #14–#20 依旧不进入 Required ADR 的立即范围。

| 后续项 | 优先级 | 要决定/验证的事 | 当前状态与下一步 |
|---|---|---|---|
| ADR-0009 Headless Regression, Golden Numerics and Engine-free Test Boundaries | Should | golden 数值/排序/恢复矩阵、headless 边界、正式 runner 与 commands/CI；把切片测试升级成可重复回归 | 尚未写；`/test-setup` 应最先处理。当前 `godot/tests/slice` 是脚本断言，不是标准 tests/unit/integration 或 CI |
| ADR-0010 Tuning Constants and Configuration Surface | Should | 固定验收常量 vs 可调范围、单一配置读取面、中文 @export 命名 | 尚未写；GDD 的数值仍唯一权威，slice 为少量常量 |
| ADR-0011 Pause, UI Dual Focus and Pointer Arbitration | Should | 真实设备焦点/暂停/触摸仲裁/模态 gate 的行为与测试 | 尚未写；ADR-0015 已定逻辑门，真实窗口未录证 |
| ADR-0012 Soft-Body Presentation Adapter and Performance Budget | Should | PBD 仅 FX 的适配、预算测量环境、软体稳定性 | 尚未写；2D 无内建软体、PBD 性能未测 |
| ADR-0013 Android/Web Storage Backend Semantics | Should | W1–W3 在 Android/Web 的真实 rename/flush/限额语义与降级不变量 | 尚未写；平台存储 HIGH |
| ADR-0014 Explicit Activation of Non-MVP Systems and Mode Boundary | Defer | #14/#16/#19 等启用边界与主线隔离 | 尚未写；MVP 的 ModePort 恒 false，不激活 |

ADR-0009–0014 的编号是架构 backlog，不代表已存在或已接受；执行前仍按 `/architecture-decision` 的依赖/用户接受。对 27 个 gap 的具体建议 ADR/领域和引擎风险见报告，不把建议当已决定，也不靠更改 Approved GDD 来消缺。

## Architecture Principles

1. **已批准 GDD 是玩法语义的唯一来源。** 本架构只决定模块和边界，不重写玩法规则、数值阈值、可调范围或验收标准。发现矛盾先回到 GDD/ADR 的变更流程，不在代码里悄悄选一个。已钉公式、排序和所有权逐字保留。
2. **纯核心先行，表现只观察。** #1/#2/#3 的坐标、解析、求值、胜距、星级、断链/下落计划应能在不实例化场景树的 headless 进程里验证；场景、Area2D、PinJoint2D、动画只属于适配层。每加一个 Node 前先问能否编辑器摆放（AGENTS §16）；动态 PinJoint2D 只用于挂载点取决于玩家拖到哪里，受力框架只画，断后重建仅限物理件。
3. **一个字段只有一个写者。** 所有状态变更经 owner 的带返回值命令；拒绝零写入，成功才有 `version` 变化再触发求值。读模块不缓存第二份可变真相；`JointEval/WinSettlement/LevelDef` 等为值/冻结对象。周期计时器只属于对应 owner。
4. **顺序是设计，不是事件连接顺序。** 固定 60Hz 的 `AttemptCoordinator.logical_tick(t)` 是 `#5.tick_windows(t)`（B）→ `#8.on_break/tick_fall(t)` → #19 时间槽 → `#10.tick_restore(t)` → `TickReport`；#5 R13 入口 A 在成功的实时提交同调用栈（先强制 version+=1、evaluate_all，再 `#9.check(now_frame)`），不在 logical_tick。实时 pointer 经 #4 的 PRESSED/真实 delta 弹簧决定手势，但不能写窗口/钟；协调器在每个可能改锁的步骤后同栈 `#4.observe_input_lock()`。⑤ 的 `#7→#5→#13→FX`、#11 的 clear→accept→(WIN_FX_DONE)→finalize 都用显式调用；禁止靠 signal 连接顺序、call_deferred、Tween 完成或引擎碰撞回调决定谁赢。
5. **坐标/端口/几何共享唯一实现。** 1 grid=100 px；数据 +y 向上、世界 `Vector2(x,−y)*100`；`anchor_grid` 是接触点，`snap_pose` 是实体中心（中心=P−(0,L/2)，HAND 向下延伸），`p_reach` 用同一 anchor_grid。Port 稳定 id=`owner_id+':'+PortType`；`ports_at` 纯投影与运行时 all_ports 同规则。四舍五入只在 `round1`，比较只用整型十分位。
6. **快照冻结，恢复走契约。** #7 的池/架快照、#10 的 level_id/source/node_ids、#11 的结算深拷贝或不可变；重置只走已批准链（#10 R1b/#19 R11→#5.reset_attempt→#9.reset_attempt；固定 RestoreFinished 顺序 #7 先）。不得用 UI 刷新、场景 reload 或“把 used 写回 0”冒充恢复。
7. **持久化只有 SaveStore。** 其他系统发 mark_dirty/accept_win/finalize_win 等请求；全量写、crc、版本、tmp→bak→main 原子恢复、pending 补账与 READ_ONLY 只在 #12。失败保留旧好档并暴露状态；不默默丢写，不把 I/O 失败当只读。`settings.cfg` 独立。
8. **引擎事实先有实证再承诺。** ADR-0008 的 4.7.1 headless 探针已 11/11 exit0，本文不把未探过的 API 说成已保证；FS 平台语义、真实输入/焦点、性能/导出仍是 HIGH 或 NOT ASSESSED，走 ADR-0011/0012/0013 和 VS。旧原型 80 px/旧时序不得越过本架构。
9. **MVP 的未启用扩展有明确接缝。** `ModePort.is_daily_run` 恒 false；#14 疾病展示/#15 预览/#16 音频/#19 超时等不混入出口。不能因 GDD 保留签名就默认激活/新建每日存档；启用需各自 GDD review 与 ADR-0014。

## Open Questions

以下只记录仍未取得证据/决定的点；已有 ADR 的旧问题标为已决定，不让已解决的 0.7 秒旧数字留在当前。没有实测的项目仍保持 NOT ASSESSED。

| # | 当前状态 / 未验证事实 | 影响 | 下一步 owner |
|---:|---|---|---|
| Q1 | 4.7.1 的 picking、PinJoint2D softness=0、RigidBody2D、Canvas 公式、JSON/时钟已用 headless 探针验证；真实窗口触摸/双焦点、Android/Web、PBD 性能未测。 | 表现/设备仍 HIGH | ADR-0007/0008 已钉可测公式；真实设备走 ADR-0011/0012/0013 与 VS |
| Q2 | 正式 12 关的真实 `data/levels` 尚缺；当前只有 3 个切片关卡，最优/难度/可解性不能从真实数据验证。 | 内容验收 NOT ASSESSED | 关卡 owner 按 #6 交齐 12 关并跑 `--check`；O2 的 gate concern 仍成立 |
| Q3 | `project.godot` 在 `godot/`、GDD 旧示例 `--path .` 的记忆差：ADR-0004 已明定 `--path godot` 与 `res://` 映射；GDD 语义目录不改。 | 命令/打包边界 | 实现文档与 wrapper 使用 ADR-0004；不编辑 Approved GDD |
| Q4 | `commands.build` 仍 TBD，gdUnit4 未安装、无 export preset/CI；已有 `godot/tests/slice` 脚本断言（215 条），不等同标准 tests/unit、integration 或 pipeline。 | 回归证据/自动化门禁不足 | `/test-setup` + ADR-0009；别把 slice 的 215 条当完整生产覆盖 |
| Q5 | Android/Web 的 W1–W3 rename/flush/限额语义未在 4.7.1 真机验证。 | HIGH：唯一存档主线 | ADR-0013 目标平台探针/导出；不能保证就不放行 H5 |
| Q6 | 120Hz host→60Hz tick、`TICK_MAX_STEPS=4`、入口 B/#19/#10 顺序与暂停边界已有 ADR-0001/0006/0015；#4 实时按压/真实 delta 的边界已定（逻辑钟仍只整 tick）。 | 边界/行为已定，设备感未证 | 按 ADR-0015 回放注入 delta；真设备录证在前述风险 |
| Q7 | Godot 4.6+ Control 双焦点/模态/背景焦点/失焦取消的真实行为未验；ADR-0007 定单通道与 input_locked 门，不等于设备保证。 | 键盘/手柄误触、暂停卡手 | `/ux-design` + ADR-0011 真窗口用例 |
| Q8 | 调参面：验收固定常量 vs 可调范围、@export 中文名/单源与保存版本隔离未成 ADR。 | golden 漂移/检查器误调 | ADR-0010；默认仍按 GDD |
| Q9 | PBD/旧 board 原型抽取边界：正式 JD 已新建子集与切片，旧 80px/60Hz 原型非生产；PBD FX/perf 未证。 | 返工/错把实验数值当权威 | ADR-0008/0012 后按测试提取，不直接进主 scene |
| Q10 | 性能预算（evaluate_all ≤50µs、preview ≤5µs、H5 首包 8MB、3×3 堆叠、设备基线）未有测量；3×3 只是充分条件。 | 低端设备掉帧/首包失败 | ADR-0012 + VS 实测；当前 NOT ASSESSED |
| Q11 | #13/#17 HUD 文案、动画毫秒级观感、触摸目标/对比度/双编码、无障碍/布局及 AudioStreamPlayer2D.area_mask 默认等体验项未验收。 | Pillar/可读性、W1/W4/W7/W8 风险可能在 VS 暴露 | `/ux-design` + 真机 VS；非 MVP 不扩范围 |

**本文件的裁定状态：** 本架构稿已按 2026-12-22 `/architecture-review` 结果同步；它不是 Accepted ADR 本身，也不替代 Approved GDD。评审结论为 **CONCERNS**：跨 ADR 无未解决的阻断冲突，但仍有 99 条 PARTIAL 与 27 条 GAP TR，以及未验证的平台/性能/真实输入证据。registry、矩阵、报告与 canonical hashes 见 `docs/architecture/architecture-review-2026-12-22.md`、`docs/architecture/requirements-traceability.md`、`docs/architecture/tr-registry.yaml`。此时不提供 `/gate-check`：标准 pre-gate 产物（`tests/unit`、`tests/integration`、`.github/workflows/tests.yml`、`design/accessibility-requirements.md`、`design/ux/interaction-patterns.md`）缺失；下一步是 `/test-setup`、`/ux-design` 与目标 ADR，不宣称 PASS。
