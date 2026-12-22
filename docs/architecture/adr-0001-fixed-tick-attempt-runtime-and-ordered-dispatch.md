# ADR-0001: Fixed-Tick Attempt Runtime and Ordered Dispatch

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的局部取代注：** 外部 pointer 不再入 FIFO——`AttemptCoordinator.on_pointer(event)` 实时交 #4；唯一非指针入口是 `AttemptCoordinator.handle(intent)`，在事务边界立即分派，`enqueue_input`/`handle_intent` 不是公开接口。指针手势的 PRESSED 计时、真实 delta 跟随与其松手判定属于 #4 已批准语义；只有成功 commit 才写 `chain_version` 并求值。`logical_tick` 固定步骤 2–6 仍按本 ADR 顺序；入口 B、#19、#10 的固定 tick 断言不变。成功提交的 #5 R13 入口 A 改为在该实时提交调用栈内同步执行，开始 logical tick 时不再额外调用。原文的 FIFO/仅视觉/入口 A 位于 tick 输入段的表述由 ADR-0015 取代，其余决定不变。

## Date

2026-12-21

## Last Verified

2026-12-21 — 用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adrs-0001-0002-0003-0008`，选择“接受这 4 份 ADR 为 Accepted”）；lean 自查，未经专家代理复核。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode
- Engine specialist validation — skipped — lean mode；4.7.1 运行事实另见 ADR-0008

## Summary

把 Godot 的 120 Hz `_physics_process` 当作时钟脉冲，由 `AttemptClock` 以整数子刻（1/600 s）累加，只有攒够 10 子刻才产生一个 60 Hz 逻辑 tick。每个逻辑 tick 的玩法调用是一份固定、同步、单线程的清单：先排空入队输入事务（含成功提交后的 `#5 R13` 入口 A）→ `#5 R13` 窗口段（含入口 B）与 `#8` 坠落推进 → `#19` 时间槽 → `#10` 归位钟 → 发布只读报告。单 host 帧最多执行 4 个 tick；超过的整 tick 直接丢弃，不欠账、不追赶。暂停期间不调用时钟、不排空输入，因此计时自然冻结。判定不读墙钟、frame 号、signal 连接顺序、`call_deferred` 或 Tween 完成。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1.stable.official.a13da4feb；GDScript；Compatibility |
| Domain | Main loop, fixed timestep, pause, deterministic dispatch |
| Knowledge Risk | **MEDIUM** — 120 Hz 的 `_physics_process(delta)` 与暂停行为需在 4.7.1 实测；调度本身故意不依赖引擎回调间的未定义先后 |
| References Consulted | 已批准的 #4/#5/#8/#10/#19；`docs/architecture/architecture.md` 的 Main Loop 与 Required ADRs；`godot/project.godot`（`physics_ticks_per_second=120`）；ADR-0008 的时钟/暂停探针结果 |
| Post-Cutoff APIs Used | `Node._physics_process(delta)` / SceneTree pause 的 4.7.1 实测行为由 ADR-0008 记录；不使用 Tween、物理碰撞回调或匿名 signal 顺序作玩法计时 |
| Verification Required | 120 次 1/120 s 脉冲 → 60 tick；单帧 0.3 s 最多 4 tick 且不放欠账；暂停其间 0 tick，恢复不补；`#8` 触水同 tick 的 #10.start_restore → FallFinishedEvent；`#10` ⑤ 的固定 #7→#5→#13→FX 顺序。上述为 headless 可测断言 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | None |
| **Enables** | ADR-0002、ADR-0006、ADR-0009；`AttemptCoordinator` 的 tick/输入/暂停实现 |
| **Blocks** | 任何以真实 delta 递减窗口、或用 signal/Tween 决定归位/胜负的实现 |
| **Ordering Note** | 本 ADR 无前置；`ADR-0002` 声明对本 ADR 的依赖，故它是下游，不能反过来形成环。0003 与 0008 可并行。 |

## Context

### Problem Statement

GDD 把状态变化约束到固定 60 Hz 逻辑 tick，并给出多处同帧全序：提交成功先走 `#5 R13` 入口 A 再衰减窗口；同 tick 有窗口会归零时先走入口 B，只有返回 null 才断链；`#10 R8b` 在同一 tick 的 #19 时间槽先于 #10 归位推进；`#10` ⑤ 必须固定派发 #7→#5→#13→FX。项目实际 physics 为 120 Hz，且 Godot 的回调、节点顺序、signal 连接顺序、`call_deferred`、Tween 都不是玩法权威。若让每处代码自行 `_process(delta)` 或监听彼此 signal，窗口、胜局、归位会按帧率和连接顺序漂移。

### Constraints

- 已批准 GDD 是玩法语义的唯一权威；ADR 只能选时钟/边界实现，不能改窗口公式、1.8 s 四阶段或同帧优先级。
- 逻辑上限 `TICK_MAX_STEPS=4`（#5 调参表）；切后台、暂停、焦点丢失不稳定时不得补帧。
- 无 worker/thread；所有玩法状态只在主线程；离线 validator 单独进程，不共享受理时钟。
- [ADR-0015] #4 的 PRESSED 计时、真实 delta 跟随与松手位置参与手势成功与否的判定；只可影响该手势，不可写窗口/坠落/归位等尝试级时钟。
- `#19` 是非 MVP；保留同一 tick 的时间槽和 `is_daily_run=false` 端口，不实现每日计时。

### Requirements

- 逻辑 tick 的会话编号 `t` 单调递增，跨重开/尝试不重置；重载只重置该尝试的状态与计时。
- 每个逻辑 tick 至多一次固定全序；拒绝与成功都在同一个同步调用栈完成到可观察的结果，不靠下一帧的 signal。
- 全部逻辑时长能用整数表示并精确对齐：1 tick = 10 子刻 = 1/60 s；0.4/0.5/0.6/0.3 s、0.06 s 错峰、0.3 s run、0.5 s tap、0.2 s 空子树防御计时都可整除为整数子刻。
- 暂停/焦点丢失边界不能改变任何 window_left、elapsed 或结算。

## Decision

### Architecture Diagram

```
host _physics_process(delta)                         [120 Hz 脉冲, 可暂停]
        │
        ▼
AttemptClock.advance(delta)                         [主线程; 唯一 tick 源]
  acc_subtick += round(delta * 600)
  due = floor(acc_subtick / 10)
  emit = min(due, 4) 个连续 t                （due>4 时丢弃其余整 tick）
        │  Array[t]
        ▼
AttemptCoordinator.logical_tick(t)                 [唯一玩法顺序表]
  [ADR-0015：pointer 实时于回调、非指针经 handle(intent)，不在此排空 FIFO；成功提交在同栈完成 evaluate_all → #5 R13 入口 A]
  2. #5.tick_windows(t)（R13 窗口段；内部按需 #9 check B → 至多一单 BreakEvent）
  3. 若本 tick 有 BreakEvent：#8.on_break(evt)（同调用栈）；随后 #8.tick_fall(t)
       └─ 触水同帧：#10.start_restore(evt) → FallFinishedEvent（已冻结 source）
  4. #19 时间槽（MVP：mode_port.is_daily_run() 恒 false，空操作）
  5. 若 #10 在本 tick 之前已在归位：#10.tick_restore(t)
       └─ ⑤ 到期：固定 #7 → #5 → #13 → 其他纯表现（同调用栈、一步不少）
  6. 发布只读 TickReport 给表现层（不反写玩法）
```

### Key Interfaces

```gdscript
class_name AttemptClock extends RefCounted
# 整数子刻 = 1/600 s；1 逻辑 tick = 10 子刻；常量由 ADR-0001 唯一指定。
var tick_index: int = -1
var acc_subtick: int = 0

## 每个未暂停的 host physics 脉冲调用一次。
## 返回本次产生的会话 tick 编号（连续，0..）；最多 TICK_MAX_STEPS 个。
func advance(dt_seconds: float) -> PackedInt32Array
## 暂停/焦点丢失：host 不调用 advance；或调用 set_paused(true) 后 advance 返回空、acc 不变。
func set_paused(paused: bool) -> void

class_name AttemptCoordinator
## 每个返回的 t 恰好调用一次；调用完成前不得开启下一个 tick。
func logical_tick(t: int) -> TickReport
## [ADR-0015] 唯一非指针入口；事务边界立即分派，不排入 FIFO。
func handle(intent: Dictionary) -> void
## [ADR-0015] 唯一 pointer 入口；_input 的 modal/焦点门后即时交 #4。
func on_pointer(event: InputEvent) -> void

class_name TickReport extends RefCounted   # 只读 DTO，不含 owner 内部容器
var tick: int
var events: Array[Dictionary]              # 已按发生序记录，如 RestorePhase/RestoreFinished/WinEvent
```

[ADR-0015] `on_pointer(event)` 与 `handle(intent)` 都在主机实时回调中同步处理；指针手势的按住计时及真实 delta 位置可影响松手能否提交。尝试级的窗口/坠落/归位只能由 `logical_tick(t)` 的整数时钟推进。`t` 不是 pointer 事务的判定时间。`AttemptCoordinator.logical_tick(t)` 必须自行持有上述步骤清单，controller 之间不得通过 signal 互调，也不需要注册回调顺序。

### Implementation Guidelines

1. **整数时间。** `SUBS_PER_SECOND=600`，`SUBS_PER_TICK=10`，`TICK_MAX_STEPS=4` 都由 ADR-0001 定义并由 `AttemptClock` 唯一持有。#5 的 `window_left` 存 tick 数：`round1(seconds)*6`（即每 tick 减 1；#3 用整型十分位比较）；#10 的 elapsed/阶段边界存子刻：P1=240、P2=300、P3=360、P4=180，总 1080；空子树从 P2=300 起、总 840；`TAP_REMAINING=300`；#8 的 SLIP=180、EMPTY_DELAY=120、t_fall 用 `ceil(sqrt(2h/g)*600)` 向上取整到 u。只有 #4 的可视跟随及手势计时使用真实 delta（ADR-0015）；它只能影响手势成败，不写窗口、坠落或归位钟。
2. **不从零散的浮点小时长分别取整。** 所有 GDD 的秒值在边界现场只经 `units.to_subticks(seconds)` 或有来源的整型常量；窗口公式先按 #2 的 `round1` 得十分之一秒，再乘 6 得 tick；不对半 tick 单独切 phase。
3. **累积与丢弃。** `advance(dt)` 先把 dt 换算成整数子刻：`roundi(dt*600)`。`due=floori(acc/10)`；若 due>4，只发出 4 个连续 tick，随后把 acc 置为不足 1 tick 的余数（丢弃多出的整 tick，不留给下一帧追账）。若 due≤4，扣掉 10×发出数，余数保留。绝不能把 wall-clock 或 `Engine.get_frames_drawn()` 用作时间。
4. **暂停/焦点。** 暂停帧、应用失焦、看门狗冻结期间不调用 advance；不存在要排空的 pointer FIFO。恢复从原 acc 继续，不补过去的时间。暂停 UI 触发的 continue/reload/exit 经 `handle(intent)` 实时处理（ADR-0015），不改由时钟累加器决定的时间；被冻结的 pointer 手势不得透传。
5. **每 tick 的固定清单。** 严格按上图 1→6；1 的提交在 #5 内部按 R13 入口 A 调 #9 check，一旦返回 WinEvent #5 立即冻结且本 tick 不再运行 #5 窗口段；2 的窗口段按 R13 B 在写 BROKEN 前调用 #9 check，返回 null 后由 #5 排序并只发一单 BreakEvent。#8 的 `on_break` 若产生触水/空子树交班，它调用 #10 是在本 tick 的 3 步；#10 对「本 tick 新接受」的归位不推进 elapsed（elapsed=0），从下一 tick 才 +10 u。
6. **#19 槽位。** 第 4 步是 #19 R11/R12 的唯一插入点（在 #5 窗口段后、#10 推进前）；MVP `mode_port.is_daily_run()==false`，只保留顺序不实现每日。若未来同一 tick #19 超时和 #10 ⑤ 同时到期，#19 先 `enter_timeout_closeout`，⑤ 不发生（#10 R8b）；MVP 不伪造超时。
7. **同步交接。** 事件对象是调用完成后的只读 DTO；必须使用同一对象的场景沿用 #5 R13 的「原样转发一次」。`#10` ⑤ 的 #7→#5→#13→FX 是 AttemptCoordinator 持有的显式调用，不由 Node 子节点顺序或自定义 signal connect 顺序实现。失败/拒绝零写入，只有成功才改变模型。
8. **重载与重开。** `request_reload`/`start_level` 是对应 intent，在下一个 tick 的输入段完成；AttemptClock 的 `tick_index` 不归零。重载只清该尝试的 #5/#7/#10/#9 字段（顺序按已批准 GDD）。暂停期间的 UI 状态与自动存档去抖可在 host 上用真实时间，但不得写游戏判定状态；#12 的强制 flush 时点沿用 #12 R8。
9. **报告替代轮询。** `AttemptCoordinator.logical_tick` 返回的 `TickReport` 只供表现层刷新。外部代码读状态只能读没有可写引用的 DTO 或常量；不得直接写 controller 的字段。

## Alternatives Considered

1. **每个节点各自 `_process/_physics_process(delta)` 计时（原型做法）。** Description：让窗口、归位、坠落分别用引擎 delta。Pros：代码最少。Cons：120 Hz host 上不是 60 Hz 语义；调用顺序由场景树、暂停、帧率决定，无法满足 R13 B 与 #10 ⑤ 的全序。Rejection Reason：违反已批准 GDD 的确定性要求。
2. **120 Hz 直接当逻辑 tick。** Description：每个 host 脉冲当一步。Pros：无 accumulator。Cons：所有 1/60 秒窗口、时长都变成两倍速度；GDD 的所有 AC 需要改义。Rejection Reason：改变玩法语义且无设计批准。
3. **浮点 accumulator，允许补帧到墙钟。** Description：累积真实 dt，欠 10 tick 就在下一帧补还。Pros：视觉上追击快。Cons：#5 AC12 明确 300ms 最多 4 tick；补帧会瞬间清零窗口、跳过归位阶段，且浮点漂移会让 golden 不稳定。Rejection Reason：直接违反有界补帧与“所有时长可测”的目标。
4. **用 call_deferred/signal/Tween await 做 ⑤ 或交接。** Description：各 owner 发事件，等下一个帧回调继续。Pros：贴近 Godot 习惯。Cons：无法保证固定顺序和“同帧”语义；Tween 会被暂停/时间缩放影响。Rejection Reason：#10 ⑤ 的 #7→#5→#13→FX 和 #8 触水先 #10.start_restore 再 FallFinishedEvent 被批准为同步顺序。

## Consequences

### Positive

- 120 Hz 项目与 60 Hz GDD 解耦；同一输入和 tick 序列在无渲染 headless 与有渲染游戏中产生同一状态序列。
- 所有“同帧”规则集中在一处，可用录制 tick 序列重现，不靠 Node 顺序。
- 子刻 1/600 s 精确容纳 0.06 s 错峰与 0.5 s TAP 的边界，无需每段独立取整。

### Negative

- 每个输入延后到下一个逻辑边界才生效，最多约 16.7 ms；拖拽视觉跟随仍需 #4 即时反馈。
- 补帧超 4 tick 时必须丢弃欠账；设备极慢时游戏时间变慢，而不是跳帧追回。
- `AttemptCoordinator` 成为热点/严格顺序所在，必须有专门单测，且任意新增系统要明确槽位。

## Risks

| 风险 | 等级 | 缓解/验证 |
|---|---|---|
| 第 1 步输入排空后 #5 成功提交已判胜但后续代码继续消耗窗口 | 高 | TickReport/terminal guard；AC 用同 tick 窗口归零构造必须仅 WinEvent、无 BreakEvent；步骤 2 前检查 terminal_won |
| `#10` 新接受的归位被同 tick 立即推进，1.8 s 少一 tick | 中 | ⑤ elapsed=0 且本 tick 不 +10 u；下一次 logical_tick 才推进；记 `accepted_tick` 保护 |
| 0.3 s host 帧边界误补帧或余数累积 | 高 | due>4 时发前 4 tick 后只保留 sub-tick 余数；golden：随后 100 次 1/120 脉冲不再突发多个 tick |
| 暂停恢复后因为暂停期间没调用 advance 而 acc 未清 | 低 | 暂停时 acc 原样保留；恢复先花原余数，不补已过时间；同一帧暂停/继续测试 |
| GDScript signal 暴露的 DTO 被消费者缓存又修改 | 中 | 只读 DTO + 深拷贝，见 ADR-0002；事件以发生顺序记录在 TickReport |
| #10 ⑤ 完成后同 tick 有人调用 #5.commit 插入 | 中 | 1 仅为输入入口；⑤ 入队后不允许再处理同 tick 新交易；下一个 tick 输入先由锁定/终局门拒绝。测试重放 |

## GDD Requirements Addressed

以下为架构 provisional baseline 的候选 TR 标识（尚未登记进 tr-registry；数值范围见 architecture.md §ADR Audit）。

| GDD / TR 族 | 本 ADR 覆盖的条款（摘要） |
|---|---|
| #5 `mounting-state-machine` / `TR-mounting-fsm-NNN` | R13 固定 tick 入口 A/B 与 terminal_won 冻结；`TICK_MAX_STEPS=4`；同一窗口不能 STRAINING+0；不靠连接顺序 |
| #8 `chain-break-and-fall` / `TR-chain-fall-NNN` | 断链帧同调用栈交接、触水先 start_restore 再 FallFinished、暂停冻结、空子树 0.2s 防御计时 |
| #10 `fail-and-restore` / `TR-fail-restore-NNN` | R1/R8/R8b 时间顺序、0.4/0.5/0.6/0.3 与 1.4s 总长、TAP 0.5s、⑤ 固定派发、每 tick 顺序 |
| #13 `hud-and-results` / `TR-hud-results-NNN` | R9 以只读事件驱动 UI 状态；没有自跑计时器盖过 owner |
| #19 `daily-challenge` / (non-MVP boundary) | R11/R12 时间槽与 is_daily_run port；MVP 空槽、不激活每日 |
| #4 `drag-and-snap` / `TR-drag-snap-NNN` | R9 同帧取消与锁边界只消费；视觉 delta 不用于判定 |

## Performance Implications

- 每 host 帧一次 `advance`，O(1)；每 tick 最多一趟端口扫描/求值，由对应 owner 计。TickReport 为小 DTO，不创建每 tick 线程/async 任务。
- 不用 Tween 或每帧新建 Timer 节点；固定循环避免因场景节点数增加顺序抖动。
- 120 Hz → 60 Hz 的除法只在整数累加器发生，不在每次判定重算浮点。

## Migration Plan

- 旧 `godot/src/game/board.gd` 的 `_physics_process` 计时与 `godot/prototypes` 的 delta 驱动计时不是生产基线；不把它们的时序搬入。新 `godot/scripts/foundation/attempt_clock.gd` 与 `application/attempt_coordinator.gd` 先于各系统控制器落地。
- 第一次落地仅需 #1/#2/#3/#4/#5/#8/#9/#10/#11/#13 的薄闭环和第 12 内核；#19 保留空 mode_port 方法。
- 测试：headless 的 AttemptClock 单测与 AttemptCoordinator 顺序测试（见 Validation Criteria），不以场景渲染为依赖。ADR 接受后接入 ADR-0009 的测试入口。

## Validation Criteria

1. **AC-1.1** 120 次 `advance(1.0/120.0)` 返回恰好 60 个连续 tick（首 tick=0）；`tick_index` 只增不减。
2. **AC-1.2** 单次 `advance(0.3)` 最多返回 4 个 tick；紧接 100 次 `advance(1.0/120.0)` 总共不产生超过 50 个 ticks（无追账爆发）。
3. **AC-1.3** 暂停期间 `advance` 返回空、acc 与 tick_index 不变；恢复后首个 tick 不早于恢复后的 10 u。
4. **AC-1.4** 同一 tick 入口 A 判胜时，即使窗口也归零，只出现 WinEvent、无 BreakEvent/#10.start_restore；入口 B 判胜时无 BROKEN、无窗口写入。
5. **AC-1.5** #8 触水帧的 TickReport 中 `#10.start_restore` 发生在 FallFinishedEvent 前、两者同一逻辑 tick；#10 elapsed 在该 tick 仍为 0，下一个 tick 为 10 u。
6. **AC-1.6** 空子树 RestoreTrigger 从 PHASE2 起、总 840 u；正常归位从 PHASE1 起 1080 u，阶段边界在 240/540/900 u（空子树 300/660/1020 u）；点击后总剩余按 #10 F3 的精确子刻实现，不延长。
7. **AC-1.7** #10 ⑤ 的显式派发顺序始终 #7→#5→#13→FX；交换 Node 顺序、断开 signal 或改用 deferred 不改变结果；测试里用 RecordingSink 记录调用序。

## Related

- `docs/architecture/architecture.md` §Data Flow、§Required ADRs #1；`design/gdd/mounting-state-machine.md` R13；`design/gdd/fail-and-restore.md` R1/R8/R8b/F1–F4；`design/gdd/chain-break-and-fall.md` R5/R10；`design/gdd/hud-and-results.md` R9。
- ADR-0002（所有权/快照）、ADR-0006（生命周期门）、ADR-0008（4.7.1 时钟/暂停探针）、ADR-0009（headless 与 golden）。
- 探针证据（待 ADR-0008 写定）：`docs/engine-reference/godot/probes/4.7.1/`。
