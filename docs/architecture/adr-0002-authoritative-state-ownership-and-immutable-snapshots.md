# ADR-0002: Authoritative State Ownership and Immutable Snapshots

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的接口勘误：** 下文 id 参数与控制器旧名仅作历史说明，公开接口以 ADR-0015 Key Interfaces 为准：`AttemptCoordinator.on_pointer(event)`、`handle(intent)`、`logical_tick(t)`；#4 新增只读 `observe_input_lock()` 与尝试级 `on_attempt_reset()`。`is_legal` 用对象/DTO，仅作 accepts 预筛；#5 用 `can_pick(node)`、`commit_check(parent,piece,port,replacing_joint=null)`、`commit(..., checked=null)`；时间参数只用整数 tick。所有权与不可变快照的其余决定不变。

## Date

2026-12-21

## Last Verified

2026-12-21 — 用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adrs-0001-0002-0003-0008`，选择“接受这 4 份 ADR 为 Accepted”），依赖的 ADR-0001 已接受；lean 自查，未经专家代理复核。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode

## Summary

每个可变玩法字段只有一个 owner。其他系统只能调用该 owner 的、带返回值和前置校验的命令，只能读每次生成的新 DTO，不能拿内部 Array/Dictionary/对象引用去改。命令拒绝时不写任何字段、不加版本；成功才原子完成。需要冻结的东西（#7 池/栖架快照、#10 的 level_id/source、#11 的 WinSettlement、#5 的 WinEvent 载荷）在交接时复制或成为不可变值。#5 的 `chain_version` 是唯一让 #3 缓存失效的版本号。实测与断言直接检查写点，不能只靠文档约定。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1；GDScript 4；Compatibility |
| Domain | Object/reference semantics, typed arrays, Resource ownership, DTO immutability |
| Knowledge Risk | **LOW/MEDIUM** — GDScript Array/Dictionary 是引用语义，PackedArray 元素写不回整属性 setter 的规则见于项目参考；不依赖集合的只读修饰符 |
| References Consulted | 13 本 Approved GDD 的状态/边界；architecture.md 的 Module Ownership/API Boundaries；`docs/engine-reference/godot/breaking-changes.md` packed array 规则 |
| Post-Cutoff APIs Used | 无新 API；只用 GDScript 4 类与 `duplicate(true)`/显式 clone |
| Verification Required | 单写者 grep/代码审查；拒绝零写入（字段指纹前后相同）；快照与 owner 后续变更互不影响；WinSettlement/WinEvent 不可变 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | ADR-0001（先于本文接受；固定 tick 与调用序是 ownership 的执行边界） |
| **Enables** | ADR-0006、ADR-0009、ADR-0011、ADR-0012；各 controller 的实现 |
| **Blocks** | 从 Presentation/UI 直接改玩法字段；跨 controller 直接写状态；共享可变快照 |
| **Ordering Note** | 0001 → 0002 后实现状态模型。#3 只读求值、#13 只读 HUD 可先用冻结值测试。 |

## Context

### Problem Statement

MVP 有多个同名/重叠概念：#2 的五态 position 与 #5 的节点/关节态；`used` 与 `decoy_used`；#5 的 `terminal_won` 与 #9 的 `won` latch；#10 的 RestoreState、input_locked、timeout_closed。已批准 GDD 还要求同一帧多步原子事务、#5 只在成功提交后增加 `chain_version`、#7 的池/栖架快照可回滚、#10 ⑤ 读的是冻结的 level_id/source。GDScript 的 Array/Dictionary/RefCounted 默认共享引用；如果某个“只读”DTO 实际暴露 owner 的内部容器，调用方稍后修改就会绕过唯一写者，产生无法复现的失败。

### Constraints

- #5 = 唯一写 ChainNode.state / Joint.state / window_left / used / decoy_used / supporter / chain_version / terminal_won / last_win / break_pending；#7 = 唯一写 position_state、pile_stack、shelf_slots、snapshots、drag_origin、snapshots_frozen。
- #10 = 唯一写 RestoreState/elapsed/level_id/source/FailRecord；它只可通过 `#5.set_input_locked(bool)` 改 input_locked（字段存储归 #5），不能直接写其它 #5 字段。
- #9 = 唯一写 `won` latch；只能由 #5 在其 R14/reset 里调用 #9.reset_attempt()。#11 = 唯一写 WinSettlement；#12 SaveStore = 唯一写盘。
- 拒绝零写入；失败不改变 `chain_version`；成功结构变化只由 #5 增版本。读 #3 的 `evaluate_all` 不写状态。
- 快照/事件必须是值语义或显式冻结；不能把临时列表在发布后再改。
- 不靠 signal 连接顺序、`call_deferred`、Tween 完成、场景树子节点顺序做权威；调用是同步的、带返回。

### Requirements

- 每个 owner 提供命令前校验（frozen、protected、capacity、重复等）与零写入失败语义；调用方不自己复制规则。
- 一切跨系统状态通过 DTO/只读查询取得；DTO 不包含可变的 owner 内部引用。
- 成功事务的 version 增量、owner 状态、冻结快照、外部通知发生在同一同步调用栈，且只一次。
- 测试能在没有渲染的 headless 进程中重放同一序列并得到同一字段（含 Array 顺序）。

## Decision

### Architecture Diagram

```
Presentation (HUD/LevelView/Ghost/FallView)  ── intent / readonly DTO ──►  AttemptCoordinator
                                                                              │ explicit calls
                       ┌────────────────── Application controllers ─────────────┤
                       │ #4 gesture/session: transient only                     │
                       │ #5 MountingController  ✎ chain, joint, window, used    │
                       │ #7 MonkeyPoolState     ✎ position, pile/shelf, snapshot│
                       │ #8 FallController      ✎ active fall plan/timers       │
                       │ #10 RestoreController  ✎ restore, input_locked via #5  │
                       │ #11 WinResults         ✎ settlement, star outcome      │
                       │ #12 SaveStore          ✎ all save file writes          │
                       └───────────────┬────────────────────────────────────────┘
                                       │ pure reads/calls           ▲ explicit synchronous return
                                       ▼                            │
 Core: #2 MonkeyKind / #3 LoadSolver (cache + JointEval) / #9 MoonReach (won latch)
       #11 star_rules (pure) / #1 geometry→specs → #4 layout
       (no Node, no owner field writes except its own state)
```

### Key Interfaces

以 architecture.md §API Boundaries 为接口基线；本 ADR 补上所有权的写入口：

| owner | 只由它改的字段 | 公开命令（设计签名；返回值显式） | 只读视图/约束 |
|---|---|---|---|
| #5 MountingController | `nodes[*].state/parent_joint`、`joints[*]`、`window_left`、`used/decoy_used`、`terminal_won/last_win/break_pending`、`chain_version`、`supporter`；input_locked 的字段本身 | `can_pick(node)->bool`、`is_legal(port,kind)->bool`（仅 accepts 预筛）、`commit_check(parent,piece,port,replacing_joint=null)->CommitResult`、`commit(parent,piece,port,replacing_joint=null,checked=null)->CommitResult`、`detach_tip(node_id)->bool`、`tick_windows(t)`、`set_input_locked(bool)`（仅 #10 调）、`reset_attempt()`（仅 #10 R1b/#19 调）、`record_supporter_success(...)->bool` | `get_chain_view()/JointEval` 为复制值；#5 不返回可变内部数组 |
| #7 MonkeyPoolState | 五态位置、pile_stack、shelf_slots、drag_origin、snapshots、snapshots_frozen | `record_drag_started(node_id)`、`record_drag_canceled(node_id)`、`record_mount_success(node_id)`、`record_detach_to_pool(node_id)`；`shelf_drop(node,slot)->DropResult`；`on_restore_finished(level_view)`；`reset_attempt()`；`shelf_slot_at(p)->int` | `pile_stack()/shelf_slots()` 返回副本；剩余只读 |
| #9 MoonReach | `won` latch / 最近判定只读 DTO | `check(t)->WinEvent`（只读上下文，成功时 #9 内部置 latch）、`reset_attempt()`（仅 #5 调） | `is_win_candidate(...)` 纯查询；不写 #5 状态 |
| #10 RestoreController | RestoreState、elapsed、冻结的 level_id/source、timeout_closed、FailRecord/sick collector、input lock 的调用权 | `start_restore(evt)->bool`、`on_restore_tap()`、`tick_restore(t)`、`enter/leave_timeout_closeout()`、`reset_attempt_for_reload()`、`clear_fail_record(level_id)` | 只读状态给 #4/#5/#13；只经 #5.set_input_locked 改锁；不写池/链/used |
| #11 WinResults | active WinSettlement、WinEvent 判定后的结算结果 | `on_win(evt)->WinSettlement|null`、`on_win_fx_done()` | 冻结 DTO 给 #13/#12；不读 FailRecord 内容 |
| #8 FallController | active fall plan、elapsed、break_point 等本次坠落 | `on_break(evt)`、`tick_fall(t: int)`、`on_pause_changed(bool)` | #5/#4/#7 状态由对应 owner；#8 不写 chain/pool |
| #12 SaveStore | sim.save/.tmp/.bak 全部字节、内存 save document/pending/last_finalized | `load_or_recover()`、`accept_win(record)`、`finalize_win(record)`、`mark_dirty()`、`add_playtime(seconds)`、`get_view()` | 读结果须复制；SettingsStore 独立唯一写 settings.cfg |
| #4 DragController | 本次手势的 transient 状态/ghost（仅 #4 自己） | `on_pointer(event)`、`tick_visual(delta)`、`observe_input_lock()`、`on_attempt_reset()`；取消只清除尝试级手势，原始触点直到全指抬起前保留 | 不写 #5/#7 字段，只调用其命令并读 DTO |
| #1 LevelDef / #2 MonkeyKind | 加载后只读资源 | 由 ContentGateway 创建/加载；无运行命令 | 不可被玩法运行时改写；作为 frozen input 传入 |
| AttemptClock | tick_index/acc | `advance(dt)`、`set_paused(bool)` | 唯一会话时钟（见 ADR-0001） |
| AttemptCoordinator | 调用序列/当前 attempt 的组合 id；不拥有玩法字段 | `on_pointer(event)`、`handle(intent)`、`logical_tick(t)`；start_level/reload/exit 是 intent.kind | 只编排；同栈采样锁并派发，不重算规则 |

### Implementation Guidelines

1. **唯一写入通道。** 任何字段的赋值只出现在其 owner 的 GDScript 文件里。`@export` 配置不属于状态；只读常量集中在各自 owner 的 `core/units.gd`（见 0003）。其他模块拿不到 owner 的内部容器；公开查询返回 `duplicate(true)` 的值或专门构造的新 DTO。
2. **命令三序。** (a) 入口先校验（frozen / terminal / protected / accepted slot / schema），(b) 以局部变量计算新值，校验通过后一次写入所有相关字段并递增该 owner 的版本（若适用），(c) 在同一调用内产生返回结果；任一拒绝点直接返回、零赋值、零版本增量、零通知。任何验证或副作用不得在拒绝后发生。
3. **版本的唯一含义。** `chain_version` 只归 #5；在成功 commit（含换端口、托举）、detach_tip、supporter 失效清理、restore 的 #5 清零等使 #3 输入边/载荷改变的成功操作后增加；#5 成功后同帧调用 #3.evaluate_all 并读结果。失败的 commit/check 不增加。#3 的缓存键是 `(chain_version, wind_active)`，缓存实例由 #3 自己持有；`evaluate_all` 不把结果写回 #5。预览不写缓存。
4. **冻结与拷贝。** 值对象（JointEval、CommitResult、DropResult、WinSettlement 的 record/snapshot）一旦交出不得修改；用新实例传值。Array/Dictionary 在 snapshot 时 `duplicate(true)` 做深拷贝；不要通过让引用“冻结”来省复制。`WinEvent` 按 #5 R13 原样转发给 #4/#11/#13，三者视为只读，任一方不得修改字段。`#10` 在接受点从已载入 LevelDef 复制 level_id 和 source，后续读也只是副本；已完成的 FailRecord 是一个新字典/值对象，#11 的 `clear_fail_record` 是一次命令而非 #11 改它的字段。
5. **快照的写入时点。** #7 在 #5 R8 BROKEN 同帧，在断链造成任何池/架写入前，复制 pool/shelf 成员（`pile_snapshot`、`shelf_snapshot`）；`EMPTY_SUBTREE` 时在 RestoreState IDLE→非 IDLE 的同一帧、写入前冻结。冻结后 #7 忽略任一 snapshot refresh 直到恢复/复位。`#10 ⑤` 时 coordinator 必须按固定顺序先 #7.on_restore_finished(level_view)，再 #5.reset_attempt/清零。#7 用快照重建再把缺失的节点按 String(id) 升序加池尾，随后刷新只读视图；#5 R14 只改它自己字段。#11 WinSettlement 和 #10 的 record 是独立副本，不共用嵌套数组。
6. **禁止的捷径。** 任何 boundary 不得把 owner 的 `Array[ChainNode]`、`Dictionary`、`Joint` 对象引用直接拿去做修改；PlayView 的 `RID→ChainNode` 映射是只读查表，节点重建后必须刷新。禁止从 UI 修改 `terminal_won/won/window_left/used/RestoreState/input_locked/timeout_closed`，即使 Godot 脚本未私有化字段也不允许；代码审查和单测按此拒绝。
7. **测试可观察性。** 每次 owner 命令前后可拍一个内置的字段指纹（深度复制）用于断言零写入。对“无反向依赖”用 headless grep + 运行时钩子检查：只有 owner 文件出现该字段的赋值，其他文件只有读取。若为了单测注入假时钟，通过构造参数注入 `AttemptClock`，不在 owner 故意写特例。
8. **不是新的玩法规则。** 本 ADR 不增删 GDD 数值、排序或时间；它只是让 GDD 的 owner 边界在 GDScript 可执行。出现矛盾先回 GDD review，不在此处“修公式”。

## Alternatives Considered

1. **让 AttemptCoordinator 统一管所有状态（集中状态袋）。** Pros：单文件易读。Cons：破坏已批准 owner。例如 #5 的窗口、#7 的位置态、#10 归位钟写者分明；单一协调器会成为多写者争议中心。Rejected。
2. **用 GDScript internal/private 下划线约定而不回传副本。** Pros：不写 clone。Cons：下划线不阻止别的脚本读写；暴露数组后消费者可改，导致绕过 version 和测试。Rejected；必须返回值/副本。
3. **用 Resource 当共享可变模型后靠 signals 同步。** Pros：编辑器可视化。Cons：Resource 是共享引用；信号顺序无法保证权威顺序，也难测零写入和冻结。Rejected；运行态只保留纯 RefCounted/对象值，不依赖节点或 signals 写规则。
4. **每次读都 deep copy 全部图（最保守）。** Pros：绝无泄漏。Cons：开销大且频繁分配。Rejected；按所有权边界返回必要的冻结 DTO/小副本即可，内部热路径可在 owner 内直接读自有字段。缓存/快照只在指定时点复制。

## Consequences

### Positive

- 同一帧的胜负、窗口归位、存档先后可审计；写错 owner 会被测试发现。
- #7 的池/架快照与 #11 结算不会随之变；重入/重复事件是幂等的可测行为。
- #3 的缓存失效条件可以简单、无条件地由 #5 的版本驱动。

### Negative

- 每个 DTO 与快照要写明确复制规则，内存分配比直接共享多。
- “只读”靠 clone/不可变约定与测试，不是语言硬保证；需要评审纪律。
- #5 是所有结构性修改的串行瓶颈；单线程下是期望的，但热点要有 microbenchmark。

## Risks

| 风险 | 等级 | 缓解/验证 |
|---|---|---|
| GDScript Array/Dictionary 复制浅/引用，快照仍被后续改 | 高 | 用专用 clone、断言 post-⑤ 状态与 pre-break 快照深度相等；不通过 alias 更新 |
| #5 之外的代码直接改字段（包括为了 UI 方便） | 高 | owner 字段写点的 grep/审查；测试拒绝零写入；把 setter 私有化不是硬保证 |
| `chain_version` 在失败提交或 check 后增加，缓存错乱 | 高 | 成功才 +1；失败前后指纹完全相同；evaluate_all 不写 state |
| #10 接受后读“当前关”而 later 换关 | 高 | 接受时复制 level_id/source；后续阶段只读复制值；测试接受后切换 loaded level 不影响进行中的 RestoreFinished |
| #11 freeze 后嵌套数组被 #12 或 UI 改 | 高 | WinSettlement 值对象深拷贝；record 单次冻结；#12 接受值不写回 #11 |
| 测试/调试代码直接暴露内部数组 | 中 | 只在 debug_report 返回值副本；不进生产读取路径 |

## GDD Requirements Addressed

| GDD / TR 族 | 本 ADR 覆盖的条款 |
|---|---|
| #3 load-solver / TR-load-solver-NNN | 纯求值、per-instance cache key(chain_version, wind_active)、JointEval只读 |
| #5 mounting-state-machine / TR-mounting-fsm-NNN | 单写者、拒绝零写入、chain_version、成功才提交、terminal_won/break_pending freeze、reset entry ownership |
| #7 monkey-pool / TR-monkey-pool-NNN | position state/pool/shelf/snapshot owner；snapshot freeze/lifecycle |
| #9 moon-reach / TR-moon-reach-NNN | won latch owner；#5 唯一 reset 调者；只读判定 |
| #10 fail-and-restore / TR-fail-restore-NNN | state/elapsed/input_lock via #5、frozen level_id/source、FailRecord/sick collector owner、clear command |
| #11 stars-and-results / TR-stars-results-NNN | WinSettlement freeze；#11 sole settlement；#12 accept/finalize calls |
| #12 save-and-data-safety / TR-save-data-NNN | SaveStore 唯一 file writer；pending/last_finalized/whole-document ownership |
| #13 hud-and-results / TR-hud-results-NNN | HUD reads DTO only、不写权威、不能自算结果 |

## Performance Implications

- 每次公开读取复制的是小 DTO 或明确需要的快照，不复制整张图到 hot loop；#3 在只读视图和自有缓存上求值。
- `duplicate(true)` 只发生在 #7 的冻结时点、#10 接受/事件、#11 settlement 等低频边界，不计入每帧。#5 commit_check 必须 O(1) 零写入。
- 目标不因 ownership 层超过 #3 evaluate_all ≤50 µs / preview ≤5 µs（测量归 ADR-0012）；本 ADR 的分配不超过事件频率。

## Migration Plan

- 现有的 `godot/src/game/board.gd` 等是原型，其单文件跨字段写入不复制到正式模块。新 `godot/scripts/core`、`application` 按 architecture 的层建。
- 先实现纯值 DTO 与 owner 最小字段，再接 #4/#5/#10 的命令；每个命令写单测验证接受与拒绝零写入。
- 旧原型 PBD 与测试片段仅在 ADR-0008/0012 证据下提取，不能因为“已有代码”越过所有权。

## Validation Criteria

1. **AC-2.1** 逐个 owner 在 GDScript 扫描：允许的文件之外无该字段赋值；#5 之外无 `window_left/chain_version/terminal_won` 赋值；#10 之外无 `RestoreState/elapsed` 赋值；#12 之外无 save 文件写入。
2. **AC-2.2** 每次拒绝（不合法端/保护/终局/重复槽等）前后深度指纹不变，chain_version 不增，事件数组为空。
3. **AC-2.3** 成功提交后 chain_version 恰增 1，evaluate_all 结果为新值；失败 commit_check 和 preview 不增；同版本同 wind 返回缓存，wind 切换后重算，两个 solver 实例互不影响。
4. **AC-2.4** #7 在 snapshot 时点后若 owner 的 pool/shelf 被另一命令改动（合法测试路径），快照数据不变；RestoreFinished 后得到 snapshot 的深度拷贝而非相同引用；缺失 ids 按 String 升序。
5. **AC-2.5** 接受 #10 后更改当前 level 指针，进行中的 level_id/source 以及随后 RestoreFinished 的字段保持接受点值。
6. **AC-2.6** #11 settlement 产生后，修改用于构造它的 `WinEvent`/临时数组不会改 settlement；#13 的 HUD 读取不改变任何 owner 字段。
7. **AC-2.7** #7 的 `pile_stack`/`shelf_slots` 外部返回值修改后，owner 原数据不变；#3 的 `evaluate_all` 结果不能写回 #5。

## Related

`docs/architecture/architecture.md` §Module Ownership、§API Boundaries；`design/gdd/load-solver.md`、`design/gdd/mounting-state-machine.md` R11a/R13/R14、`design/gdd/monkey-pool.md`、`design/gdd/moon-reach.md`、`design/gdd/fail-and-restore.md`、`design/gdd/stars-and-results.md`、`design/gdd/save-and-data-safety.md`、`design/gdd/hud-and-results.md`。ADR-0001（tick 边界）、ADR-0006（生命周期）、ADR-0009（测试）。
