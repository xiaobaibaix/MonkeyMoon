# ADR-0015: Attempt Input Ordering and Cross-ADR Interface Reconciliation

## Status

Accepted

## Date

2026-12-21

## Last Verified

2026-12-22 — 用户明确接受 ADR-0015（回复“接受，A”，同时选择 Phase8 A 的 report + RTM + registry 写盘范围）：Accepted。2026-12-21 的只读合同审计发现 2 个 blocker、3 个 warning，已修订并获 technical-director 与 cross-consistency 只读复核 PASS（lean，未经专家代理签核）；用户接受后按 Decision 8 做旧 ADR 交叉引用与架构同步。

## Decision Makers

- 用户 — 2026-12-22 明确接受 ADR-0015（同次选择 Phase8 A）
- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode
- Engine specialist validation — skipped — lean mode

## Summary

本 ADR 只裁决 /architecture-review 查出的合同冲突，不改已批准 GDD 的玩法规则。已批准 #4 的按住计时与真实 delta 跟随会参与拾取/松手是否成功的判定，因此把指针手势作为主机实时回调进入 #4；窗口、坠落、归位等尝试级时钟仍只在固定逻辑 tick 前进。所有非指针意图只有一个公开入口 `AttemptCoordinator.handle(intent)`，在主轴事务边界立即分派给对应 owner；指针只有一个公开入口 `AttemptCoordinator.on_pointer(event)`。两者不排入下一 tick 的队列，也不靠 signal 连接顺序或 Tween。锁门禁由 #4 只读采样；协调器在每次可能改锁的步骤后同步调用 `observe_input_lock()`，不等待下一次指针或 `_process`。函数签名统一采用 Approved GDD 的对象/DTO 形状；#8/#10 的时间参数统一为整数 tick/subtick。严格 JSON 入口按 #6 去至多一个 UTF-8 BOM，canonical 输出不带 BOM。旧 ADR 与本 ADR 冲突的条款由本 ADR 取代，其余内容不变。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1；GDScript 4；Compatibility |
| Domain | 主机输入回调、实时表现计时与固定 tick 的分界、对象/DTO 类型、UTF-8 BOM 入口 |
| Knowledge Risk | **HIGH** — 真实窗口下的 ScreenTouch/ScreenDrag 顺序、焦点/canceled 与 _process 的相对时刻未在设备上录证；headless 探针只证明固定物理步与查询/变换 API，见 ADR-0008。BOM 与字符串解析是纯数据规则。 |
| References Consulted | 13 本 Approved GDD 的 #4/#5/#6/#7/#8/#9/#10 合同；ADR-0001/0002/0003/0004/0006/0007/0008；ADR-0008 的 4.7.1 探针 RESULTS.md；Godot 4.7 引擎参考的输入与 JSON 限制 |
| Post-Cutoff APIs Used | InputEventScreenTouch/ScreenDrag 的既有字段；不新增引擎 API、不使用 get_screen_transform()，不依赖 MouseButton/MouseMotion 双路径 |
| Verification Required | 用注入的 delta/事件顺序重放 #4 的 PRESSED、跟随、松手判定；断言 tick_visual/on_pointer 不写窗口、坠落或归位钟；测试暂停时 control intent 仍可分派且在 logical_tick 内重入会被拒；真实窗口与 Android/Web 上的输入节奏仍属待验证项 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | ADR-0001、ADR-0002、ADR-0003、ADR-0004、ADR-0006、ADR-0007、ADR-0008；这些文件目前均为 Accepted，本 ADR 据此澄清它们之间的合同冲突 |
| **Enables** | 按统一入口实现 AttemptCoordinator、DragController、MountingController 与离线验证器；/architecture-review 的合同一致性判定 |
| **Blocks** | 在入口名、实时输入归属和 BOM 规则未统一前合并依赖这些 ADR 的应用层实现 |
| **Ordering Note** | 已接受的决定不原地改写。用户明确接受本 ADR 后，再对 ADR-0001/0002/0003/0004/0006/0007/0008 和 architecture.md 加“被 ADR-0015 局部取代”的交叉引用与勘误，不改变其它决定。ADR-0006 中所有把入口 A 限定在 logical_tick 输入段/同一 tick 调用栈的规范句——至少 Summary、Constraints、架构图时间表第 1 步、Key Interfaces 的 logical_tick 与 check_win_a、Implementation Guidelines 2/3、VC-6.2/VC-6.15——都只在这一限制上被取代：实时成功提交的 A 在提交调用栈同步执行，B、#19 超时与 ⑤ 的固定 tick 断言保留。 |

## Context

### Problem Statement

只读合同审计发现 Accepted ADR 和 architecture.md 之间存在不可同时实现的表述。第一，ADR-0001 说外部 pointer 只入 FIFO、在下一个 logical_tick 排空，且到达时间不影响结果，又说只有 #4 的可视跟随用真实 delta 不影响判定；但 Approved #4 R1/R3/R4/R12 规定 _process 的按住计时决定 PRESSED，真实 delta 阻尼的视觉体位置是松手判定与 commit_check 的输入。第二，单入口有三个名字：ADR-0001 的 enqueue_input、ADR-0002 的 handle_intent、ADR-0007/architecture 的 handle；同组调用又有 id 参数与对象参数两种形状。第三，ADR-0002 的 tick_fall(tick, dt) 与 ADR-0001/0006 的 tick_fall(t) 冲突，tick_restore(dt) 也有同样问题。ADR-0004 不许 BOM，Approved #6 R8 却要求去 BOM 后解析。第四，architecture.md 的 PreviewRatio、JointEval.band、FrameRef 等形状与已接受 ADR/GDD 不一致。#5 的 commit 在 architecture.md 写“以当前状态重新检查”，但 Approved #4 要求把松手得到的 CommitResult 直接交给 #5，不二次计算。

### Constraints

- Approved GDD 是玩法语义的权威。不得把 #4 的真实 delta 手势改成固定 tick，也不得修改已批准数值、阈值、排序、验收标准或 GDD 状态。
- 已接受的 ADR 不靠主代理静默改写；语义更正由本新 ADR 显式取代冲突条款，并等待用户的选择。
- 尝试级时间（#5 window、#8 fall、#10 restore、#9 WinEvent.t）只用整数逻辑 tick/subtick。真实 delta 不得让这些时钟多走或少走一步。
- 每个 owner 仍独占自己的字段；拒绝零写入、chain_version 只由 #5 在成功结构修改后增加等所有权规则不变。
- 指针只接受 ScreenTouch/ScreenDrag；按钮/暂停/重试/退出等都是 intent，不直接调用 owner 写方法。
- 单主线程。一个事务执行中不得插入另一个回调；不靠 call_deferred、Tween、await 或自定义 signal 连接顺序实现固定的派发顺序。

### Requirements

- 一个公开名字对应一个入口。对象 vs id 的参数形状、返回值和单位必须能直接从 ADR/GDD 查出，不能靠调用者猜。
- 松手命中端口后，#4 用同一帧最新视觉体位置跑一次 commit_check，并把该结果交给 #5；#5 不因重新取预览而改变结果。持久化的时钟仍按固定 tick。
- 暂停时菜单的继续、重载、退出等 control intent 仍能进入并被 owner 按自己的门禁处理；暂停只冻结时钟和受冻结的玩法状态。
- JSON 入口支持至多一个开头 UTF-8 BOM（EF BB BF）后做严格 RFC 8259 扫描；失败的字节偏移相对原输入，canonical writer 始终写无 BOM 的 UTF-8。
- 审计报告中的 B1/B2、BOM、tick 参数、DTO 与入口冲突必须有唯一处理，不以“看情况”留两套接口。

## Decision

### Architecture Diagram

```text
主机 _input (ScreenTouch/ScreenDrag，modal gate 之后)
  └─ AttemptCoordinator.on_pointer(event)        [实时；先 #4.observe_input_lock()，再立即进入 #4]
       └─ DragController.on_pointer(event)
            ├─ tick_visual(delta) 来自主机 _process：先 observe_input_lock()，再 PRESSED 计时、弹簧视觉体、候选
            ├─ can_pick(node) / is_legal(port,kind) 仅预筛
            ├─ 松手：用当前视觉体位置 commit_check(parent,piece,port, replacing_joint)
            │        replacing_joint = joint_of(dragged) 若为已挂重挂，否则 null
            └─ ok → MountingController.commit(..., replacing_joint, checked) [原子写入；同步求值并判胜 A]

主机 _physics_process → AttemptClock.advance(delta) → AttemptCoordinator.logical_tick(t)
  1. #5.tick_windows(t)：R13 B → 至多一个 BreakEvent
  2. #8.on_break(evt) + #8.tick_fall(t)；触水同帧先 #10.start_restore 再 FallFinishedEvent
     ↳ step 完成后 coordinator 同步调 #4.observe_input_lock()：上升沿立即取消，不等到下一 tick
  3. #19 时间槽（MVP ModePort 恒 false，不实现每日）
     ↳ step 完成后 coordinator 同步调 #4.observe_input_lock()：超时置锁也在同一 tick 取消
  4. 本 tick 之前已在归位的 #10.tick_restore(t) → ⑤ #7→#5→#13→FX
     ↳ step 完成后 coordinator 同步调 #4.observe_input_lock()：⑤ 清锁后仍按住者整段作废
  5. 返回只读 TickReport

UI 按钮/暂停重载/继续/退出 → AttemptCoordinator.handle(intent) [立即分派]
  （不含还原点按；不等待下一个 tick；不得在 logical_tick 执行中调用。owner 自己按规则拒绝或写入。
    重载或开始一次新尝试成功分派后，coordinator 在 #10/#5/#7 复位之后先调 observe_input_lock()
    再调 DragController.on_attempt_reset()；原始触点按下集合与跨解锁屏蔽不会被这次复位清掉。）
```

实时路径与固定 tick 都只在主线程执行，完整返回值后才允许另一个回调进入。一个成功提交若在 tick 之间发生，其窗口从之后的第一个 tick 开始扣减；若同一主线程回调序中 tick 先发生，则先按当时的窗口判定。记录/重放的是主机回调顺序与 delta，不依赖 Godot 内部 signal 次序。

### Key Interfaces

以下是唯一公开入口与跨 controller 合同形状；局部 helper、字段私有名不构成第二套 API。类型为 GDScript 意图形式，对象按 owner 的可变类型，DTO 为只读值。

```gdscript
# AttemptCoordinator
func boot(save_view: SaveView) -> void
func handle(intent: Dictionary) -> void        # 唯一非指针入口；立即分派，不进入下一 tick
func on_pointer(event: InputEvent) -> void     # 唯一指针入口；仅 ScreenTouch/ScreenDrag，立即调 #4
func logical_tick(t: int) -> TickReport        # 只做固定 tick 清单；不可重入
# start_level / request_reload / request_exit 是 handle 的 intent.kind，不是额外公开方法。

# DragController（#4）
func on_pointer(event: InputEvent) -> void
func cancel(reason: StringName) -> void
func observe_input_lock() -> void             # 只读 #5.input_locked，处理 0→1 立即取消与 1→0 弃手势
func on_attempt_reset() -> void               # 只清 #4 尝试级手势；保留原始触点/跨解锁屏蔽；不写玩法、不调 #7
func tick_visual(delta: float) -> void        # 只由主机 _process 驱动；唯一允许真实 delta 的玩法相关姿态钟
# 主机适配层负责发事件和 _process 时钟；它不写游戏状态，也不把指针排进 FIFO。

# MountingController（#5）的公开查询/命令均按 Approved GDD #5；#4 只传对象与 DTO：
func can_pick(node: ChainNode) -> bool
func is_legal(port, kind: KindDef) -> bool   # port 为 Port 或 PortSpec；仅 port.accepts(kind) 的预筛
func commit_check(parent: ChainNode, piece: ChainNode, port: Port,
                  replacing_joint: Joint = null) -> CommitResult
func commit(parent: ChainNode, piece: ChainNode, port: Port,
            replacing_joint: Joint = null, checked: CommitResult = null) -> CommitResult
# #4 松手时在同一调用栈把刚得到的 checked 传给 commit；checked 非空只免第二次 commit_check/提交判定，
# 绝不免成功后的 chain_version += 1、同帧 #3.evaluate_all(chain) 与 R13 A #9.check(now_frame)。
# checked 只能来自同一状态、同一调用栈的 commit_check；不可复用上一帧或别的 piece。默认 null 仅供内部/测试
# 重新取得同一检查结果的入口；生产 #4 必须传非空 checked。

func tick_windows(t: int) -> void
func offline_structural_check(level: LevelDef, edges: Array[MountEdge], parent_key: String,
                              piece_key: String, piece_kind: KindDef,
                              port_spec: PortSpec) -> OfflineCheck

# FallController（#8）
func on_break(evt: BreakEvent) -> void
func tick_fall(t: int) -> void

# MoonReach（#9）
func check(now_frame: int) -> WinEvent         # 可为 null；只由 #5 R13 A/B 调用

# RestoreController（#10）
func tick_restore(t: int) -> void
func on_restore_tap() -> void                  # 仅 #4 校验锁定手势后调用一次；handle 不接收还原点按
# tick_windows/tick_fall/tick_restore 的参数都是整数逻辑 tick，不再带 dt。

# MonkeyPoolState（#7）回调：node_id，不带 slot/reason 的 alternative 参数名
func record_drag_started(node_id: StringName) -> void
func record_drag_canceled(node_id: StringName) -> void
func record_mount_success(node_id: StringName) -> void
func record_detach_to_pool(node_id: StringName) -> void

# LoadEvaluator（#3）：band 是整数档位，preview_ratio 返回八个键的 Dictionary。
func evaluate_all(chain: ChainModel) -> Array[JointEval]   # JointEval.band: int
func preview_ratio(parent_node: ChainNode, ghost_pos: Vector2,
                   child_kind: KindDef, child_sick: bool) -> Dictionary
# target_tenths,target_c_tenths,target_band,parent_tenths,parent_c_tenths,parent_band,worst_band,worst_joint_id

# SaveStore（#12）：FrameRef 的字段名以 Approved #12 为准。
# FrameRef { run_id: String, frame: int }；frame = record.t_win，不叫 t_win。
```

`port.accepts(kind)` 对运行时 Port 与离线 PortSpec 同样可用。`offline_structural_check` 是 #5 的纯离线检查，允许只有 NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED，不读取运行时状态；与 commit_check 分开。`#6 parse(bytes,kind_db)` 是唯一解析入口，`parse_level` 只能是别名，不得有第二套规则。

### Implementation Guidelines

1. **取代 ADR-0001 的指针 FIFO 与“只影响画面”句。** 删除 enqueue_input 的公开地位；不存在等待下一 tick 的 pointer FIFO。#4 的 PRESSED 计时、真实 delta 弹簧位置、松手位置选择及基于它的提交检查是经批准的手势语义，可以影响拾取/松手能否成功。它们不能写 #5 的 window_left、#8 的 fall 进度、#10 的 elapsed/subtick、#9 的 WinEvent.t 或 chain_version；只有成功 commit 才按 #5 的规则写版本并求值。提交完成、拒绝或取消都不得改变逻辑 tick。
2. **取代 ADR-0001 的输入段和暂停句。** logical_tick 的步骤是上方 1→5，不再有“排空 pointer FIFO”。#5 R13 入口 A 仍只发生在成功结构提交的同调用栈内，不在启动时额外跑一次。handle(intent) 在主机回调边界立即处理，因此暂停期间仍能处理继续/重载/退出等 intent，暂停只让 AttemptClock 不产生 due tick；其他状态变化由对应 owner 的规则决定。若从 logical_tick 或 owner 回调内重入 handle/on_pointer，协调器必须拒绝该重入且零写入，并记录编程错误；不能把重入留到队列里当正常流程。
3. **一个入口名。** AttemptCoordinator.handle(intent) 是唯一非指针入口；enqueue_input 和 handle_intent 不再是公开接口。start_level、request_reload、request_exit 作为 intent.kind，由 handle 分派；不是额外的公开命令。attempt_tick/时钟只由 host 经 AttemptClock.advance 和 logical_tick 驱动。on_pointer 是唯一公开指针入口，_input 的 modal/焦点 gate 通过后才调用；不把两者混成第二个 handle。UI 只发 intent，结果读只读 DTO/快照。
4. **对象与 DTO 统一；checked 只免重复判定。** can_pick、is_legal、commit_check、commit 用上面的对象和返回值；不允许以 id 为正式签名的同名重载代替。is_legal 只检查 accepts，绝不顺带查占用；commit_check 是唯一判定源。commit 的 checked 来自 #4 同一次松手重跑 R4；有非空 checked 时不再做第二次 commit_check 或提交判定，不改它、把它作为返回值交回。它不能省掉任何成功提交后的强制工作：先按 #5 R13/版本规则增加 `chain_version`，同调用栈执行 `#3.evaluate_all(chain)` 并更新窗口状态，再执行入口 A `#9.check(now_frame)` 与通常的 R13 后续。commit 失败返回同一副本且零写入。不得传上一帧结果或跨 piece 复用；checked 为空只供直接测试/内部重建，不进入生产的 #4 松手路径。ADR-0002 关于 interface 列表中的 id 简写不再是权威签名。重挂必须用 `replacing_joint = joint_of(dragged)`，新挂才是 null；松手重跑 R4 和最终 commit 必须传同一旧关节参数，不能把重挂写成固定 null。
5. **时间参数统一。** tick_windows(t)、tick_fall(t)、tick_restore(t) 均为整数逻辑 tick（#10 把它换算成整数 subticks）；check(now_frame) 只接 #5 的 now_frame。删除旧的 tick_fall(tick, dt) 与 tick_restore(dt)；#8.on_break(evt) 只接 #5 的一个 BreakEvent。#4 的 tick_visual(delta) 保持唯一的真实 delta 参数，且仅由主机 _process 调。
6. **BOM 以 Approved #6 R8 为准。** parse(bytes, kind_db) 先跳过至多一个开头 EF BB BF，然后从余下字节严格扫描；出现第二个 BOM 或中途 BOM 仍按非法 token 处理。任何 D1 失败字节偏移相对原始输入（前有 BOM 时首个内容字节偏移是 3）。canonical writer/R11 只输出无 BOM 的 UTF-8。ADR-0004 正文与 AC 中“BOM 不允许”均被本段取代；其余 D1 规则不变。
7. **记录与回放。** 实时手势的输入是主机回调序列（事件 + tick_visual 的 delta 序列），固定时钟的输入是 AttemptClock 产生的连续 tick。headless 测试可用注入 delta 重放相同的拾取、松手与窗口序列；真实窗口的 callback 顺序与设备差异在未录证前列为 HIGH，不把桌面的经验当保证。
8. **文档同步是勘误，不改决定。** 用户接受本 ADR 后，给 ADR-0001/0002/0003/0004/0006/0007/0008 的受影响句加指向本 ADR 的“局部取代”注；点名 ADR-0006 VC-6.2、VC-6.15 中“入口 A 也必须在 logical_tick 调用栈”的部分只对实时成功提交被本 ADR 取代，B、超时与 ⑤ 的固定 tick 断言原样保留。修复错误的 get_final_transform 归属（正确是 Viewport.get_canvas_transform、CanvasLayer.get_final_transform、CanvasItem.get_global_transform_with_canvas）、把“Proposed”过时状态字和已存在探针的 pending 话改对。更新 architecture.md 的 Module Ownership/API Boundaries/Data Flow/DTO 与审计状态；不修改 13 本 Approved GDD。若用户不接受本 ADR，仅可做不改变语义的勘误，冲突仍保留在 review 报告，不能宣称已闭合。

9. **锁门禁与实时上升沿：不再等下一次输入或 `_process`。** 只由 `#4.observe_input_lock()` 读取 `#5.input_locked` 并改 #4 自己的手势局部状态；#4 永不调用 `set_input_locked`，#10 也不直接改 #4。协调器在每次 `on_pointer` 进入 #4 前、每次 `tick_visual(delta)` 的输入判断前先调用它；在 `logical_tick` 的步骤 2（#8 的 start_restore）、步骤 3（#19 enter_timeout_closeout/leave）、步骤 4（#10 的 R8/R8b 置锁、⑤ 或 leave 清锁）各自完成后立即同步调用它，并在会置锁或清锁的 `handle(intent)` 分派完成后、下一个主机回调前调用。即使中间没有指针事件，采样也不漏。0→1 时，在同一 tick/调用栈内立即取消当前 PRESSED/DRAGGING（回原点、#7.record_drag_canceled(node_id) 恰一次、不灰不摇不提交）；锁期起手不 can_pick、不拾取、不拖动。锁期按下且解锁前松开、位移 ≤ DEADZONE 的，只由 #4 校验后调用 `#10.on_restore_tap()` 一次；位移过大或跨过任一 1→0 解锁仍按住的整段手势丢弃，直到全部手指抬起前不接受新的按下/拾取。还原点按不是 handle intent，不得绕过 #4 的位移与跨解锁判断。锁上升沿不能等下一个 `_process`、下一个 pointer 或下一 tick 才取消。

10. **实时入口 A 的局部取代范围。** ADR-0006 中所有把入口 A 也限定在 `logical_tick` 输入段或同一 tick 调用栈的规范句（至少 Summary、Constraints、架构图时间表第 1 步、Key Interfaces 的 logical_tick/check_win_a、Implementation Guidelines 2/3、VC-6.2 与 VC-6.15）只对“入口 A 由一个成功提交触发时也在 tick 内”这一点被本条取代；不是只改两个验收号而留下正文旧句。该提交若在两次 tick 之间由 `on_pointer` 的成功路径发生，入口 A 必须在该实时提交调用栈内同步执行（先强制 `evaluate_all`，再 `check`），把 `terminal_won=true` 在任何后续窗口/B 之前立起；下一 `logical_tick` 的 #5 R13 B 因终局冻结必须跳过，不再发 WinEvent 或 BreakEvent。实时入口 A 不得等下一 tick、不借 `call_deferred`/Tween/signal 连接顺序。入口 B、#19 超时、#10 ⑤ 及其 #7→#5→#13 派发仍在固定 `logical_tick` 内按原顺序同步进行，不因入口 A 改实时而挪动；前一个 tick 已发生的 B 也不因下一实时提交被改写。若提交发生在一次 tick 调用之后，它只对之后的状态生效。

11. **重载/新尝试清掉尚未结束的尝试级手势，但保留手指物理按压历史。** 被接受的 reload/start_level 等尝试重建路径中，#10 R1b 清锁并依序调 #5.reset_attempt、#7.reset_attempt 结束后，协调器必须同调用栈先调 `DragController.observe_input_lock()`（若锁 1→0，先按 Approved #4 R9/AC20 把锁定跨解锁的按压标为整段作废），再调 `DragController.on_attempt_reset()`。该复位只清当前尝试的 PRESSED/DRAGGING 与旧 `drag_origin` 语义状态，不清原始触点集合，不把仍按着的手指假装成已抬起。原始触点集合与“直到全指抬起前不得再按下/拾取”的屏蔽必须存活：重载时旧指仍按住，之后新落下的手指在全部原始触点 up 前也不得拾取。只有真实的全指抬起才解除屏蔽；不能因尝试重建提前解除。`on_attempt_reset` 不调用 `#7.record_drag_canceled`（#7.reset_attempt 已经清 drag_origin/链态，再写会污染新尝试），不写任何 owner 字段。若从锁定状态返回，也不得把旧按压当成锁定点按转发给 #10；旧手势不得在新尝试里复活。该复位与入口 A 一样只在主轴调用栈完成。

## Alternatives Considered

### Alternative 1: 所有指针事件仍入 FIFO，在下一固定 tick 才判

- **Description**: 保留 ADR-0001:109–117 的 enqueue_input，把 press/release 放到下一 logical_tick 第 1 步。
- **Pros**: 只有一种时间来源。
- **Cons**: 最多延迟一个 60 Hz tick；按住计时、真实 delta 的松手位置和目标选择与 Approved #4 的 _process 语义不符；暂停时 pointer 还会积压。
- **Rejection Reason**: 需要改写已批准 GDD #4 的玩家手势与验收，且不能以架构决定偷改玩法。

### Alternative 2: 把 #4 的按住计时与弹簧也改成固定 tick

- **Description**: PRESSED 计时、跟随都用整数 tick，释出逻辑体位置作为唯一判定姿态。
- **Pros**: 全体系统只用同一时钟，重放更简单。
- **Cons**: 已批准 #4 的 FOLLOW_TAU、MAX_LAG 与 _process 行为改变；帧率/手感验收需重新设计。
- **Rejection Reason**: 这是 GDD 变更，不在本架构决定的权限内；正确方向是保留实时手势边界。

### Alternative 3: 保留各 ADR 的入口别名，让实现者自行择一

- **Description**: enqueue_input、handle_intent、handle 与 id/对象重载并存。
- **Pros**: 不碰已接受文本。
- **Cons**: 同一次松手可能被两个入口处理；对象/id 参数与 DTO 不一致会让 #4/#5 各自重算；测试无法确认真实接口。
- **Rejection Reason**: 这正是审计 B1/B2 的 blocker，不能成为最终决定。

### Alternative 4: canonical 写入时接受/保留 BOM，或禁止输入 BOM

- **Description**: 在 ADR-0004 维持“BOM 不允许”，或让 canonical writer 也保留 BOM。
- **Pros**: 都不用动旧 ADR 的 BOM 句。
- **Cons**: 违反 Approved #6 R8 的明确去 BOM 规则和 canonical 输出约束；保留 BOM 会让哈希/字节比较产生第二形态。
- **Rejection Reason**: 已批准 GDD 是内容规则权威，输入去一个 BOM、输出不带 BOM 是唯一兼容选择。

### Alternative 5: 将 commit_check 的结论丢弃，commit 时重新检查

- **Description**: 保留 architecture.md 的“commit 以当前状态重新检查”，#4 传对象而非结果。
- **Pros**: commit 自己防守状态变化。
- **Cons**: Approved #4 明确说把松手结果交给 #5、不二次计算；在调用栈中重算 preview 会违反一次检查与 DTO 值语义，也可能因即时状态造成不同结果。
- **Rejection Reason**: 单线程同一调用栈内没有竞态可修；应传 checked 并禁止跨帧复用。

## Consequences

### Positive

- 保留已批准 #4 的手势手感与 #5 判定唯一源；窗口/归位/坠落等仍可用整数 tick 重放和精确验证。
- 一个公开入口、一套对象/DTO 签名，应用层和测试都能按同一合同实现。
- 暂停菜单的控制 intent 不会因为时钟暂停而永远排不到。
- JSON BOM 行为与 Approved #6 一致；canonical 输出只有一种字节形态。

### Negative

- 输入处理分散在实时指针路径与固定 tick 路径；需要明确测试两者在同一主线程回调顺序下的状态，不能只测 tick。
- 释放/按住/弹簧手感在真实设备上的节奏尚未录证；headless 注入 delta 只能证明状态规则，不能证明手感。
- 新 ADR 增加了文档交叉引用，旧 Accepted ADR 的冲突句须在用户接受后加注；不考虑历史说明的读者可能误读旧句。

## Risks

- **HIGH：真实窗口的 _input 与 _process 顺序。** 此 ADR 只规定应用层：每次回调用当时已算出的手势状态，immediate 提交；不假定 Godot 在每一帧先跑哪一个。若实机录证显示松手最多错过一帧更新，需要用户回到 #4 的 GDD 变更流程，不能改时钟或偷加双路径。
- **MEDIUM：提交与 tick 同帧。** 固定 tick 前后的提交顺序会决定窗口是否立刻参与该 tick。#5 R13 A 已在成功提交中同步判胜；窗口 tick 仍在之后的 logical_tick。若同一主机帧两个回调都有，以实际主线程回调顺序为准；录制两者以复现。
- **MEDIUM：重入误用。** 在 logical_tick 或 owner 回调中调用 handle/on_pointer 是代码错误，必须拒绝；不能靠 Godot signal 顺序兜底。
- **LOW：BOM 偏移与编码。** 需测试只有开头 BOM 可跳过、第二 BOM/非 UTF-8/空输入分别失败；失败偏移相对原输入。

## GDD Requirements Addressed

| GDD | 要求 / 验收 | 本 ADR 的决定 |
|---|---|---|
| 01 Scene and Level Structure | Port 类型、坐标与场景层 | 仅统一 API 形状和引用，不改几何；architecture 的坐标合同与 ADR-0003/0007 对齐 |
| 02 Monkey Data Model | Kind 为只读定义（TR-monkey-data） | 使用 KindDef 对象，不在本 ADR 新增数据字段；计算仍只由 #3 |
| 03 Load Solver | preview_ratio 八键、band 整数、纯求值（TR-load-solver） | 固定 Dictionary 形状与 JointEval.band:int，本次不改变公式 |
| 04 Drag and Snap | R1/R3/R4/R12：_process 按住计时、真实 delta 跟随、松手用视觉体位置并传同一 CommitResult | Decision 1–4；直接冲突时取代 ADR-0001 的“只影响画面”与 FIFO 句 |
| 05 Mounting State Machine | R11a/R11b：对象/DTO 参数、is_legal 仅 accepts、commit_check 唯一判据、#7 回调 node_id | Decision 4 的规范形状；#5 行为与所有权不变 |
| 06 Level Data and Validation | R8 BOM 去后解析，D1 失败报字节偏移；D1/D2 顺序 | Decision 6；输出无 BOM，其余仍按 #6/ADR-0004 |
| 07 Monkey Pool | 回调只带 node_id、堆/架快照、归位交接 | Decision 4 统一回调名；不改变 #7 规则 |
| 08 Chain Break and Fall | 由 #5 tick 驱动坠落；同帧触水先 start_restore 再 FallFinishedEvent | tick_fall(t) 只接整数逻辑 tick；不新增 dt 判定 |
| 09 Moon Reach | check(now_frame) 只由 #5 R13 A/B | 在提交同调用栈内执行；WinEvent.t 仍为逻辑 tick，不读取 #4 的 delta |
| 10 Fail and Restore | tick_restore(t)、R8/R8b 置锁与 R9 锁期点按、暂停仍可重载/退出按门禁 | Decision 2/9/11；elapsed/subtick 只由固定 tick 推进。还原点按只由 #4 校验后转送，不经 handle；锁上升沿同 tick 取消，重载清手势 |
| 11 Stars and Results | 冻结 WinSettlement、幂等结算 | 不改变规则；同步派发仍沿用 ADR-0006 |
| 12 Save and Data Safety | FrameRef{run_id, frame}、唯一 SaveStore writer | 修正 architecture 的字段名；frame=record.t_win，不改存档事务 |
| 13 HUD and Results | UI 仅 intent/只读 DTO，暂停按钮 | UI 全部走 handle；不写 owner 字段；暂停只停时钟。还原点按属指针通道，不属 UI/handle |
| 19 Daily Challenge（Draft，仅边界） | is_daily_run 只读、时间槽 | 不实现每日；固定 tick 的第 3 步保留，不改变 ModePort 默认 false |

GDD 同步检查：已核对 13 本 Approved GDD 的目标合同与 #19 Draft 的边界，未修改已批准文件；冲突条款只存在于架构/ADR 层（BOM 以 #6 规则为准）。本 ADR 不改任何 GDD 内容。

## Performance Implications

没有新增周期间计算、缓存或线程。on_pointer 直接调用 #4，不增加一帧延迟；handle 立即分派，不再等待时钟。commit_check 仍只做至多一次 preview 口径，commit 复用 checked，避免单次松手第二次提交判定；这不省掉成功提交必须的 chain_version 更新、evaluate_all 与入口 A 判胜。observe_input_lock 只读一个布尔值并在边沿做 O(1) 手势状态处理，不求解全链，也不写游戏字段。#4 的 tick_visual 仍只用主机 _process 的时间，不驱动任何全链求值循环。ADR-0001 的 tick 有界（最多 4）和 #3 的性能预算不变；无实测数字，不能声称预算已达成。

## Migration Plan

1. 用户明确接受本 ADR 后，把 Status 改为 Accepted；按 Decision 8 给旧 ADR 与 architecture.md 加交叉引用和已确认的勘误（只改接口名/时钟参数/BOM/过时状态，不改其它决定）。记录父 ADR 的 canonical hash 变化。
2. 在实现 AttemptCoordinator 时只暴露 handle/on_pointer/logical_tick；移除或设为私有任何 enqueue_input/handle_intent 别名。#4 的 tick_visual 由主机 _process 驱动，#4 新增只读的 observe_input_lock 与局部的 on_attempt_reset；后者把“原始触点按下集合/全指抬起前屏蔽”与可清的尝试级手势状态分开存，不能顺手清空触点记录。测试通过注入 delta 与 event 序列，并在每个可改锁步后断言采样与取消同栈完成。
3. 新实现不得扩大本 ADR：真实移动端输入、PBD 物理、完整每日/存档事务不在这里实现；ADR-0009/0010/0011/0012/0013 的 backlog 仍独立存在。
4. 重跑 /architecture-review：用更新后的文档生成有覆盖证据的 registry/report；本 ADR 接受本身不等于所有 TR 已实现或已覆盖。

## Validation Criteria

- VC1：对同一 delta + event 序列重放 #4 PRESSED/跟随/松手段，结果一致；把 tick_visual 的 delta 改大可以让手势判定变化，但任一窗口/坠落/归位整数时间不因它改变。
- VC2：公共入口只有 AttemptCoordinator.handle(intent) 与 on_pointer(event)；grep/API 检查不存在公开 enqueue_input、handle_intent 或同义别名。#4 的 release 通过非空 checked 提交且 commit 不第二次做提交判定。用 spy 断言成功 commit 仍 `chain_version += 1`、同栈 `evaluate_all(chain)` 一次、再 `check(now_frame)`；重挂传 `joint_of(dragged)`，新挂传 null。
- VC3：暂停时 handle(continue/reload/exit) 仍进入，按 owner 规则成功或被拒；无时钟 tick 被伪造。logical_tick/handle owner 回调内重入入口被拒且零写入。
- VC4：can_pick/is_legal/commit_check/commit 的对象与 DTO 类型可由静态检查或测试确认；is_legal 不查占用，commit_check 是唯一判定源。
- VC5：tick_fall、tick_restore、tick_windows 只接整数 tick；不存在 tick_fall(tick,dt) 或 tick_restore(dt) 的正式接口。
- VC6：parse 入口分别接收无 BOM、单前导 BOM 的同一 JSON 产生同一 LevelDef；第二 BOM/中途 BOM 被拒，错误字节偏移相对原输入；canonical 输出首字节不是 EF。
- VC7：#7 回调只带 node_id；architecture 的 FrameRef 为 run_id/frame，JointEval.band 为 int，preview_ratio 返回八个规定键。
- VC8：13 本 Approved GDD 的 review receipt 不改；旧 ADR 的 accepted 决策除本 ADR 指向的局部外仍有效；没有任何把未实现测试/性能/真实设备写成已通过的断言。
- VC9：实时成功提交在 `logical_tick` 之外调用栈内同步得到 `terminal_won=true`；紧随的下一 tick 不产生 BreakEvent，不以窗口归零写子树，不再发第二个 WinEvent，窗口/used/supporter 无后续写，#8 为 0 次，`start_restore` 为 0 次。无胜的实时提交在下一 tick 正常按窗口 B 计时。ADR-0006 中把入口 A 写入 tick 输入段/同 tick 调用栈的全部规范句（Summary、Constraints、时间表第 1 步、logical_tick/check_win_a、Implementation Guidelines 2/3、VC-6.2/VC-6.15）只在实时入口 A 的调用栈位置上按本 ADR 读；B、超时、⑤ 仍在 tick 调用栈内。
- VC10：在 #5 tick_windows 之后由 #8.start_restore/#10 R8 或 #19 enter_timeout_closeout 触发锁 0→1 时，紧随该步骤同步采样且在同一 `logical_tick` 调用栈内、下一指针/_process 前已取消 PRESSED/DRAGGING 并调用 `record_drag_canceled(node_id)` 恰一次；不灰、不摇、不提交，锁中无残留手势。不调用 `set_input_locked` 的 #4 被 spy 证明没有写锁。锁定按下释放 ≤ DEADZONE 于解锁前只由 #4 转发 `#10.on_restore_tap()` 恰一次；位移超阈值或跨 1→0 仍按到解锁后则零 tap，直到全指抬起才可再按。
- VC11：一次重载/新尝试的 #5.reset_attempt、#7.reset_attempt 后，协调器同栈先 observe_input_lock()、再调 `DragController.on_attempt_reset()`；旧 PRESSED/DRAGGING 不再提交或点按，旧 `drag_origin` 语义被清。#7 的 `record_drag_canceled` 不被这次复位调用（spy 0 次），新尝试仍从池顶开始。**锁定期间按住、R1b 清锁并重载时**：原始触点集合与跨解锁作废屏蔽保留；旧指尚未抬时再落第二根手指也不得拾取/提交/点按，全部真实触点收到 up 后才可开始新的按压。复位不得把仍有手指按下的记录清空。
- VC12：handle 的任何 intent 都不用于传递还原点按；只有 #4 的 `on_pointer` 路径会在校验位移与解锁边沿后调用 `#10.on_restore_tap()`。即使用句柄伪造 tap intent 也不得到达 #10 触发归位加速。

## Related

- ADR-0001: fixed-tick attempt runtime and ordered dispatch（本 ADR 取代其指针 FIFO 与“只有视觉跟随”范围）
- ADR-0002: authoritative state ownership and immutable snapshots（取代接口简写与 tick_fall/ tick_restore 参数）
- ADR-0003/0004/0007/0008（坐标、解析、场景输入、探针中的指针/引擎措辞）
- ADR-0006: attempt lifecycle gates（维持固定 tick 与 gate 顺序）
- docs/architecture/architecture.md 的 Module Ownership/API Boundaries（待本次接受后同步）
- design/gdd/drag-and-snap.md R1/R3/R4/R12；mounting-state-machine.md R11a/R11b；level-data-and-validation.md R8；moon-reach.md R4
