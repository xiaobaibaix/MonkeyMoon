# Control Manifest

> **Engine**: Godot 4.7.1 (GDScript, Compatibility renderer)
> **Last Updated**: 2026-12-22
> **Manifest Version**: 2026-12-22
> **ADRs Covered**: ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007, ADR-0008, ADR-0015
> **Status**: Active — regenerate with `/create-control-manifest update` when ADRs change

This manifest is a programmer's quick-reference extracted from all Accepted ADRs,
technical preferences, and engine reference docs. For the reasoning behind each
rule, see the referenced ADR. Where the ADRs and this sheet disagree, the ADR
wins; fix the sheet.

`Manifest Version` is the date this manifest was generated. Story files embed
this date when created. `/story-readiness` compares a story's embedded version
to this field to detect stories written against stale rules. Always matches
`Last Updated` — they are the same date, serving different consumers.

---

## Foundation Layer Rules

*Applies to: state ownership, save/load, content loading, engine initialisation*

### Required Patterns
- **每个状态字段只有一个写者**：赋值只能出现在 owner 的 GDScript 文件里；其它模块只能通过公开命令与只读 DTO 读取。`@export` 配置不属于状态。 — source: ADR-0002
- **命令三序**：先校验（frozen / terminal / protected / accepted slot / schema）→ 用局部变量计算新值 → 校验通过后一次写入全部相关字段并递增版本 → 同一调用内返回结果；任一拒绝点零赋值、零版本增量、零通知。 — source: ADR-0002
- **公开读取返回副本**：`duplicate(true)` 深拷贝或新构造的 DTO；值对象一旦交出不得修改；不得暴露 owner 的 `Array`/`Dictionary`/`Joint` 引用；`RID→ChainNode` 只读查表，节点重建后必须刷新。 — source: ADR-0002
- **`chain_version` 只归 #5**：成功 commit（含换端口、托举）、`detach_tip`、supporter 失效清理、restore 清零后递增；失败 commit/check 不递增；#3 缓存键是 `(chain_version, wind_active)`，缓存归 #3；`evaluate_all` 不回写 #5；预览不写缓存。 — source: ADR-0002
- **#7 快照写入时点**：#5 R8 `BROKEN` 同帧、任何池/架写入前复制 `pile_snapshot`/`shelf_snapshot`；`EMPTY_SUBTREE` 时在 `RestoreState` IDLE→非 IDLE 同帧、写入前冻结；冻结后忽略 snapshot refresh 直到恢复/复位。 — source: ADR-0002
- **`SaveStore.load_or_recover()` 是唯一启动入口**：完成 R4 恢复、校验、版本门禁、迁移与 pending 补账并设置 `mode` 后才返回；任何 UI 与 `start_level` 不得先于它。 — source: ADR-0005
- **进度写入只能经 SaveStore 的命令**（`mark_dirty` / `flush` / `accept_win` / `finalize_win` / `clear_progress` / `add_playtime` / `flush_playtime` 等），写点限于 #12 R2 的 ①–⑪；无旁路 JSON 写、无第二份 pending 缓存。 — source: ADR-0005
- **v1 落盘文档严格按 ADR-0005 的形状与默认值**；不添加 `act_unlocked`、`stats.falls` 或其它字段（新增字段必须走下一版本迁移）；读入后把整数字段从 float 规范化为 int。 — source: ADR-0005
- **canonical 与校验和**：`codec.canonical_body(doc)` 递归按字典键升序、无空白、UTF-8、字符串正确转义；`checksum = "crc32:" + crc32_hex(canonical_body(doc 去掉 checksum))`；编码与验证共用同一函数；校验在 JSON 解析后、任何应用/迁移前进行。 — source: ADR-0005
- **任何写盘都走 W1→W2→W3，顺序不可交换**：预检（先恢复有效档）→ W1 写 `sim.tmp` + flush + close + 读回复算 checksum → W2 仅当 main 有效时 `rename sim.save → sim.bak`（首启跳过）→ W3 `rename sim.tmp → sim.save`；内存 `doc` 只在 W3 成功后换成新值；失败保留 dirty 与原值，由 F1 重试。 — source: ADR-0005
- **启动恢复严格按序、命中即停**：main 有效 → 读 main、删遗留 tmp、保留 bak；main 缺失/无效且 tmp 有效 → 若 main 存在先隔离为 `sim.corrupt-<ts>`，再 `rename sim.tmp → sim.save`；否则 bak 有效 → 隔离 main 后 `copy sim.bak → sim.save`（不 move）；否则隔离坏档、删坏 tmp、按 W1→W3 写 v1 默认 main。有效 main 永远优先于有效 tmp；`version > code` 且 checksum 有效的档是有效档，绝不回退到 bak/默认。 — source: ADR-0005
- **版本分派**：`CURRENT_VERSION = 1`；`version > code` → 置 `READ_ONLY`，不迁移、不清 pending、不补账、不写盘；`version < code` → 逐版本迁移，只加字段不删除不重命名，写回成功后才算完成；绝不降级。 — source: ADR-0005
- **`run_id` 与 FrameRef**：`run_id` 每次 `SaveStore` 初始化新生成（UTC ISO-8601 毫秒 + `-` + 4 位 hex），不从旧档读；键 `(run_id, frame)`，`frame = ResultRecord.t_win`；`best_t_win`/`last_finalized_win` 始终写 pending 原 ref；accept/finalize/启动补账/坏 pending 分支严格按 ADR-0005 第 8 条（含 `duplicate`/`invalid`/`io_error` 语义）。 — source: ADR-0005
- **`apply_main` 比较**：`stars` 高者优，`used` 低者优，`won_at` 更早（UTC 毫秒）优，全等保留旧条；每条新 key 的结算都 `stats.wins += 1`；整条记录来自同一 `record` 与原 ref，不拼字段。 — source: ADR-0005
- **去抖与立即写**：`SAVE_DEBOUNCE = 0.5 s`、`SAVE_MAX_WAIT = 2.0 s`；`mark_dirty` 只标脏并重臂；`accept_win` / `finalize_win` / 退出 / 切后台 / `clear_progress` / 启动补账 / 首启恢复默认档立即整档写；退出/切后台先 `flush_playtime()` 再 `flush()`。 — source: ADR-0005
- **`READ_ONLY` 与 I/O 失败分开建模**：`mode` 只在加载时由 `version > CURRENT_VERSION` 置 `READ_ONLY`；磁盘/权限/rename 失败 → `io_error` 且 `mode` 仍 `READ_WRITE`，dirty 保留重试；`write_failed` 每个失败态只发一次，`write_recovered` 每次从失败态成功转出只发一次。 — source: ADR-0005
- **`SettingsStore` 独占 `settings.cfg`**，不经 W1–W3，不受进度 `READ_ONLY` 影响；`clear_progress()` 只写回进度默认档、不动 `settings.cfg`；`purchases.cfg` 仅 v2 存在，v1 不创建不读不写。 — source: ADR-0005
- **游玩时长**：`add_playtime(dt)` 只在游玩中调用（含 #10 恢复期），暂停/切后台/胜利演出/结算/菜单不调用；`acc` 永不落盘、不进 `SaveView`；`PLAYTIME_CHECKPOINT_S = 60`；`flush_playtime()` 取 `floor(acc)` 并清 `acc`。 — source: ADR-0005
- **SaveStore 的文件系统与时钟是可注入端口**；测试用内存/临时目录与冻结时钟，覆盖预检/W1/W2/W3 各断点、只读目录与 `io_error`，断言文件字节与状态。 — source: ADR-0005
- **`ContentGateway.load_level(ref)`** 以只读方式读 `res://data/levels/<act>/<id>.json` 字节，且只调用一次 `level_json.parse(bytes, kind_db)`；成功才给出只读 `LevelDef`，失败返回带完整 `issues` 的 `ParseResult`（无半成品、不抛异常）；运行时绝不调用 `level_validator`，不跑 D5–D14/R1–R11 搜索。 — source: ADR-0004
- **解析顺序 D1→D2→#1→D3–D4**，失败立即停在该段；离线在 D1–D4 通过后按 D5–D14 → R1–R11 顺序。 — source: ADR-0004
- **D1 是自写的严格 RFC 8259 gate**：不用 `JSON.parse_string` 作准入门；通过后 `JSON.new().parse(text)` 检查 `err`；整数以严格门保留的 number token 原文解析；入口先剥除至多一个前导 BOM，第二个/中途 BOM 拒绝；`schema_version` 只在此判定；正式目录出现 `fixture:true` 归 D1 FAIL。 — source: ADR-0004, ADR-0015
- **D2 读原始字典，先必填后缺省**：顶层必填 `id/act/index/title/branches/pool/moon_type/moon_pos/moon_radius/water_y/par/optimal`，每个 branch 必填 `id/pos/angle/length/grip/anchor`；缺省只按 #1 E10（`teaches=[]`、`wind=0.0`、`env={}`、`tutorial=null`）；未知顶层键 → `D2_UNKNOWN_KEY` WARN；之后构造 `LevelDef` 并 `validate_geometry(level, VIEWPORT_GRID)`。 — source: ADR-0004
- **D5–D14 与 R1–R11 只在离线独立进程**：不实例化运行时场景、不订阅 `BreakEvent/WinEvent`、不调 `#5 R13 check`、不读写 `terminal_won`/`window_left`/运行时 `used`/缓存/窗口；D7 证据取所有 `|used| == min_used` 合法终态解的 `used` 并集。 — source: ADR-0004
- **离线搜索隔离**：`State{used, edges}`；每状态由 `#4.layout_chain(level, edges)` 得 `nodes/joints`，`#1.ports_at` 得候选 `PortSpec`，先 `#5.is_legal` 预筛，再 `#5.offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec)` 接受；自建独有 `ChainModel` 只调 `#3.evaluate_all`，任一 overloaded 剪枝；终态复用 `#9 F4 can_reach_any`，不产生 `WinEvent`；绝不调用 `commit_check`。 — source: ADR-0004
- **确定性搜索与预算**：按 `|used|` 分层 BFS；去重键 `(used_bitset, edges canonical 排序串)`；无 RNG/seed；`SEARCH_STATE_CAP` 默认 250000、`VALIDATE_TIMEOUT_MS` 默认 120000（整次运行）；去重状态数 > cap → `V8` FAIL；超时 → 退出 3；`states_explored > F1 界` → `V9` FAIL；`--state-cap`/`--timeout-ms` 可覆盖。 — source: ADR-0004
- **`validate_all.gd` 必须 `extends SceneTree`**，参数 `--levels <dir> [--check|--write] [--json <path>] [--state-cap <n>] [--timeout-ms <n>]`；退出码 0 通过 / 1 FAIL / 2 参数或 IO / 3 超时；`tools/validate-levels.mjs` 是 CI 唯一入口（探测 Godot、传 `--path godot`、透传退出码），CI 不直接调 Godot。 — source: ADR-0004
- **`--check` 只读**：`optimal_declared != min_used` → `R6` FAIL 且不写；**`--write` 只允许修这一项 R6 mismatch**，条件为文件 RFC 8259 合法、除 R6 外全部规则 PASS（WARN 可）、`par ≥ min_used`、`min_used > 0`、`optimal_declared ≤ par`；只改 `optimal` 为 `min_used`，不改 `par` 与语义字段，整文件按 R11 canonical 重写，写后重跑 `--check` 必须 PASS、重复 `--write` 逐字节相同；负例跳过写入。 — source: ADR-0004
- **canonical writer 不用 `JSON.stringify`**：固定顶层键序 `schema_version,id,act,index,title,teaches,branches,pool,moon_type,moon_pos,moon_radius,water_y,wind,env,tutorial,par,optimal,fixture,solution,assert`；缺省可选键不补；未知顶层键依序附后；2 空格缩进、LF、无 BOM、单尾换行、最短往返数字（`3` 不是 `3.0`）、嵌套键按 UTF-8 码点排序、数组保序。 — source: ADR-0004
- **物理工程根是 `godot/`**（`res://` 映射它）；GDD 语义目录 `data/levels` → 物理 `godot/data/levels/<act>/<id>.json`；文档示例必须带 `--path godot`（或由 wrapper 提供）；旧原型 `godot/src/game/` 不是基线。 — source: ADR-0004
- **术语对齐**：`parse()` 将 kind 经 `kind_db` 解析为 `MonkeyKind`（未知 → D10；sick 只在 normal → D11）；D10/D11 是加载期解析错误，不是搜索；运行时只跑 D1–D4 轻量检查加 D10/D11，绝不跑其余 D5–D14/R1–R11。 — source: ADR-0004
- **接口名以 GDD 为准**：`parse(bytes: PackedByteArray, kind_db: Dictionary[StringName, MonkeyKind]) -> ParseResult`；`offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck`；不新增别名或另一种形状。 — source: ADR-0004

### Forbidden Approaches
- **Never 让非 owner 模块给 owner 字段赋值**，也不得把 owner 的内部数组/字典/`Joint` 引用交出去修改；UI 不得写 `terminal_won/won/window_left/used/RestoreState/input_locked/timeout_closed`。 — source: ADR-0002
- **Never 让 AttemptCoordinator 拥有全部状态**、靠下划线“私有”、用共享可变 Resource + signals 当权威模型、或每次读都深拷贝整张图。 — source: ADR-0002
- **Never 用 Godot `JSON.parse_string`/`JSON.parse()` 当 D1 准入门，也 Never 用 `JSON.stringify` 当 R11 canonical writer**。 — source: ADR-0004, ADR-0008
- **Never 在运行时 `ContentGateway.load_level` 里跑 D5–D14 或 R1–R11**。 — source: ADR-0004
- **Never 复用运行时 `commit_check` / `MountingController` / `chain_version` / 缓存做离线校验**。 — source: ADR-0004
- **Never 让 `--write` 自动修超过 R6 `optimal` 一项**（不改 `par`、不清洗非法 JSON）。 — source: ADR-0004
- **Never 把仓库根当 Godot 根，也 Never 移动 `project.godot`**。 — source: ADR-0004
- **Never 直接覆盖 `sim.save` 或只做一次 `tmp → rename`**；Never A/B 双槽 + generation 指针；Never WAL；Never 用引擎 JSON 做存档；Never 用 SQLite/ConfigFile 当进度存档；MVP Never 后台异步写。 — source: ADR-0005
- **Never 把 `version > code` 且 checksum 有效的档当损坏**，Never 回退到旧 bak/默认，Never 降级。 — source: ADR-0005
- **Never 把 `settings.cfg` 放进 W1–W3 / `sim.save`**；v1 Never 创建、读、写 `purchases.cfg`。 — source: ADR-0005
- **Never 给 v1 文档加字段**（如 `act_unlocked`、`stats.falls`）。 — source: ADR-0005
- **Never 把 `playtime_acc` 落盘或放进 `SaveView`**。 — source: ADR-0005

### Performance Guardrails
- **#3 `evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs**（测量归 ADR-0012）；ownership 层不得超此目标；`commit_check` 必须 O(1) 零写入；`duplicate(true)` 只在 #7 冻结、#10 接受、#11 settlement 等低频边界，不进每帧。 — source: ADR-0002
- **离线搜索**：`SEARCH_STATE_CAP=250000`、`VALIDATE_TIMEOUT_MS=120000`；`states_explored`/`elapsed_ms` 入 report；F1 界 95,860 (pool4) / 3,433,285 (pool5) 只作参考，不因界 > cap 拒合法关卡。 — source: ADR-0004
- **运行时加载**每关一次线性扫描 + parse + #1 几何，无搜索；60 Hz tick 不承担加载。 — source: ADR-0004
- **Save（候选、未测）**：flush p95 < 8 ms（120 Hz 一帧）；内存 < 256 KB；desktop 启动加载 < 50 ms；网络 0；实测超限须记录并回到 GDD/性能决定，不能默认为 PASS。 — source: ADR-0005
- **保存同步、单主线程（MVP）**；`mark_dirty` O(1)；canonical/CRC 只在 flush 时做；去抖合并连续 dirty。 — source: ADR-0005
- **去抖示例**：0.2 s 内两次 `mark_dirty` → 静默 0.5 s 后只写 1 次；t=0/4/8 s 三胜 → 3 次写；`accept_win` 遇旧 pending 同帧 2 次整档写。 — source: ADR-0005

### Engine API Constraints
- Godot 4.7.1 的 `JSON.parse_string` 接受尾逗号、raw newline/tab/CR、前导零、`1.`、raw U+0001，重复键 last-wins，数字全 float；`JSON.stringify` 输出 `3.0`、原样输出 control、默认精度损失；不得作 D1/R11 依据。 — source: ADR-0004, ADR-0008
- `FileAccess` / `DirAccess`（`rename_absolute`/`copy_absolute`/`remove_absolute`/`flush`/`close`）/`Time` 在 4.7.1 引擎参考中没有条目、未探针验证；按待验证处理。 — source: ADR-0005
- Android/Web 存储、容量/驱逐、断电（无 fsync）NOT ASSESSED；由 ADR-0013（Proposed）负责，不得宣称通过。 — source: ADR-0005
- `SceneTree` CLI 入口、`OS.get_cmdline_user_args()`、`Time`/墙钟超时测量待 4.7.1 验证。 — source: ADR-0004
- 4.7 在 LLM 知识截止（2025-05）之后；使用 4.5–4.7 API 前查 `docs/engine-reference/godot/`，未验证不得写成已测。 — source: ADR-0004, ADR-0008

---

## Core Layer Rules

*Applies to: attempt runtime, fixed tick, input ordering, drag/mount/load/win lifecycle*

### Required Patterns
- **`AttemptClock`**：整数子刻 = 1/600 s，1 逻辑 tick = 10 子刻；`tick_index: int = -1`；`advance(delta)` 在 host `_physics_process` 调；`acc_subtick += round(delta * 600)`；`due = floor(acc_subtick / 10)`；每帧最多 `min(due, 4)` 个连续 tick，多余丢弃；暂停不产生 tick、恢复不补。 — source: ADR-0001
- **`AttemptCoordinator.logical_tick(t)` 是唯一玩法顺序表**：`#5.tick_windows(t)`（内部可调 `#9.check` B → 至多一个 `BreakEvent`）→ `#8.on_break(evt)` + `#8.tick_fall(t)` → `#19` 时间槽 → `#10.tick_restore(t)` → 发布只读 `TickReport`。 — source: ADR-0001, ADR-0015
- **输入入口唯一**：`AttemptCoordinator.on_pointer(event)` 只接 `InputEventScreenTouch`/`InputEventScreenDrag`，实时进 #4，无 pointer FIFO；`handle(intent)` 是唯一非指针入口、立即分派（暂停中也可处理继续/重载/退出）；`logical_tick` 内或 owner 回调内重入 `handle`/`on_pointer` 必须拒绝且零写入。 — source: ADR-0015
- **测试只以 awaited physics frame 计数**，不用 `Time.get_ticks_msec`/sleep 等墙钟；headless 不实时节流。 — source: ADR-0008
- **入口 A 与 B**：A 在成功提交写完全部状态、`chain_version += 1` 且同栈 `evaluate_all` 完成后、`frozen==false` 时立即执行；B 在 `tick_windows` 中 `window_left` 归零、写 `BROKEN`/`BreakEvent` 前、`frozen==false` 时执行；只有 #5 调 #9；A 返回 `WinEvent` 后下一 tick 的 B 段全部跳过。 — source: ADR-0006, ADR-0015
- **唯一冻结谓词（在 #5）**：`frozen := terminal_won or break_pending or timeout_closed or input_locked`；`can_pick`、`commit_check`、入口 A/B 都调它；`frozen` 时 `can_pick=false`、`commit_check` 返回 `{ok:false, reason:TERMINAL}`、入口 A/B 不调 `#9.check`、零写入；#4/#9/#10/#13 不另算 gate。 — source: ADR-0006
- **`WinEvent` 立即冻结与单次转发**：入口 A/B 任一返回 `WinEvent` 时，先置 `terminal_won=true`、`last_win=e`，再做其它写；同一 `e` 对象原样同步转发一次 `#4 → #11 → #13`，`#8` 永不接收；普通胜不调用 `#10.start_restore`。 — source: ADR-0006
- **入口 B 断链写入边界**：`#9.check` 返回 null 后先置 `break_pending=true` 再写 `BROKEN`/发 `BreakEvent`；多个归零按 `(window_left, depth, String(joint.id))` 排序只断第一个，其余保持 STRAINING、窗口不重置；`break_pending` 不是输入锁。 — source: ADR-0006
- **`start_restore(evt)` 只从 #8 触水交接进入**（同帧先 `start_restore` 再 `FallFinishedEvent`）或 `RestoreTrigger(EMPTY_SUBTREE)`；三道门：`timeout_closed` → false 零写；非 `IDLE` → false 告警；`IDLE` → 清计时、按 source 映射阶段、调 `#5.set_input_locked(true)`、发 `RestorePhase`；接受时冻结 `level_id`/`source`；本 tick 新接受 `elapsed=0`，本 tick 不推进。 — source: ADR-0006
- **⑤ 固定同步顺序（同一个 #10 调用栈）**：仅 `source==OVERLOAD` 且 `is_daily_run==false` 写 `FailRecord` → `RestoreState=IDLE` → `#5.set_input_locked(false)` → 同一个 `RestoreFinished` 显式同步 `#7.on_restore_finished` → #5 R14 → #13 → 其他纯表现；不得用 signal connect/Node 顺序/`call_deferred`/Tween 替代。 — source: ADR-0006
- **`reset_attempt` 调用者仅 #10 R1b 与 #19 R11**；#10 R1b 先 `reset_attempt_for_reload()`（清 RestoreState/计时/输入锁，不发 `RestoreFinished`）再 `#5.reset_attempt()` → `#7.reset_attempt()`；主线 R1b 清本关 FailRecord，每日不清；`#9.reset_attempt()` 只由 #5 R14/reset_attempt 调一次；#5 不调 `#7.reset_attempt()`。 — source: ADR-0006
- **退出闸门 `#13 R9`**：当且仅当 `break_pending==false ∧ RestoreState==IDLE ∧ timeout_closed==false` 可退出；否则按钮禁用、不响应、零写入；合法退出不调 `start_restore`/`clear_fail_record`、不改 FailRecord；不得加第四个条件。 — source: ADR-0006
- **#19 时间槽在 #5 R13 A/B 之后、#10 `tick_restore` 之前**：本尝试有新胜 → #19 记账停表，不调 `enter_timeout_closeout`；否则超时同帧调 `#10.enter_timeout_closeout()`；同 tick 超时与 ⑤ 同刻到期 → #19 先接管、⑤ 不发生；`TimeoutSnapshot.used` 取丢弃前 #5 R5 的已挂载数。 — source: ADR-0006
- **MVP**：`ModePort.is_daily_run()` 常量 false；#19 时间槽是空步骤；保留 `timeout_closed` 与 `enter_timeout_closeout`/`leave_timeout_closeout` 接口，不删除、不伪造 timeout。 — source: ADR-0006
- **#11 幂等与校验门**：`on_win` 先 R7 `(level_id,t)` 幂等检查（重复返回 null，不 clear/accept），再 R5 校验（`optimal<1`、`used<=0` 或 `used>pool`、`decoy_used<0` 或 `>used` 或 `>池内诱饵数`、`pool<=0` → 只告警、返回 null、不写盘、不得 3★）；通过后按 F1/F2 一次算 `ResultRecord` 并冻结 `WinSettlement`。 — source: ADR-0006
- **clear 先于 accept**：仅首个通过 R7 与 R5 的主线 `WinEvent`，同帧先 `#10.clear_fail_record(level_id)` 再 `#12.accept_win(record)`，与 accept 的只读/IO 结果无关；重复事件、R5 脏数据、每日都不调。 — source: ADR-0006
- **accept/finalize 时点**：判胜帧（clear 之后）调 `accept_win(record)`；`WIN_FX_DONE` 前由 `#11.on_win_fx_done()` 调一次 `finalize_win(record)`，不等 ack；重复 `WIN_FX_DONE` 不得再 finalize；`WIN_FX_DONE` 之后 UI 只读已冻结 settlement。 — source: ADR-0006
- **DTO 只读**：`WinEvent`/`WinSettlement`/`RestorePhase`/`RestoreFinished` 接收者不得写回；`TickReport` 只供表现层，不能反写玩法；生命周期可观察事件序由 TickReport 与调用序测试核验。 — source: ADR-0006
- **`observe_input_lock()` 采样时点**：每次 `on_pointer` 进 #4 前、每次 `tick_visual(delta)` 输入判断前、`logical_tick` 步骤 2/3/4 各完成后、会置锁/清锁的 `handle(intent)` 分派后；0→1 在同一 tick/调用栈立即取消 PRESSED/DRAGGING（回原点、`#7.record_drag_canceled(node_id)` 恰一次、不灰不摇不提交）；锁期起手不 `can_pick`；锁期按下且解锁前松开、位移 ≤ DEADZONE 只由 #4 校验后调 `#10.on_restore_tap()` 一次；跨解锁仍按住的整段手势丢弃直到全指抬起。 — source: ADR-0015
- **`commit` 的 `checked`** 必须来自同一状态、同一调用栈的 `commit_check`，只免第二次检查，绝不免 `chain_version += 1`、`evaluate_all` 与入口 A；生产 #4 必须传非空；重挂传 `replacing_joint = joint_of(dragged)`，新挂才 null；`checked` 为空只供测试/内部重建。 — source: ADR-0015
- **时间参数统一**：`tick_windows(t)`、`tick_fall(t)`、`tick_restore(t)` 为整数逻辑 tick；`check(now_frame)` 只接 #5 的 `now_frame`；`tick_visual(delta)` 是唯一真实 delta 参数且只由 host `_process` 调。 — source: ADR-0015
- **重载/新尝试**：`#10 R1b` 清锁并依序 `#5.reset_attempt` → `#7.reset_attempt` 后，协调器同调用栈先 `observe_input_lock()`（若锁 1→0 先标整段作废）再 `DragController.on_attempt_reset()`；保留原始触点集合与跨解锁屏蔽，直到真实全指抬起；`on_attempt_reset` 不调 `#7.record_drag_canceled`、不写 owner 字段。 — source: ADR-0015
- **几何唯一权威 #1**：`units.gd: to_world_px(p)->Vector2 / world_to_grid(q)->Vector2` 仅边界换算，核心不用 px；`anchor_grid(port)`、`snap_pose(port, child_kind) = anchor_grid − Vector2(0, child_kind.length/2.0)`、`layout_chain(level, edges)` 全项目一份；端口 id `port_id(owner_id,type)` 装载后生成一次；`ports_at` 纯函数不建 Node；LIFT 只动态出现。 — source: ADR-0003
- **舍入与整数比较**：`to_tenths(x) = floori(x*10.0+0.5+1e-6)`，`round1 = to_tenths/10.0`；`overloaded = (l_tenths > c_tenths)`（相等安全）；`c_tenths` 不可达用 `0x7fffffff`；`round1` 只用于 GDD 明说 round 的量；tie/sort 用 GDD 原键。 — source: ADR-0003
- **bbox 与半开边界**：`lo = Vector2(min(pos.x,anchor.x), min(pos.y,anchor.y)) − Vector2(.1,.1)`，`hi = max(...) + (.1,.1)`，`Rect2(lo, hi−lo)`；`shelf_slot_at` 用 `floor` 与逐轴半开 `[r.min, r.max)`，row0 底、col 左到右，出界/贴右边/上边界 −1；`String(id)` 字典序 tie-break 不得改。 — source: ADR-0003
- **2D 物理只作表现**：`RigidBody2D`/`PinJoint2D` 不是负载/下落权威；`softness=0.0` 硬铰不是物理真实感证明；权威 #8 触水时间 = g/h 公式、#3 负载/窗口纯整数，不得因刚体位置/碰撞回调改写；PBD 只可经 ADR-0012 适配器、性能预算未测前不进核心路径。 — source: ADR-0008
- **拾取**：在 `_physics_process` 调 `intersect_shape`，`CircleShape2D` 半径 45 px（0.45 格）、layer1/mask1、`collide_with_areas=true`、`bodies=false`、`exclude=[dragged RID]`；新 `add_child` 的 Area 等至少 1 个物理步后才可命中；边界 inclusive（distance ≤ radius，不用半开比较）。 — source: ADR-0008
- **输入只处理 `InputEventScreenTouch`/`InputEventScreenDrag` 的 index/position**（首指）；`project.godot` 保持 `emulate_touch_from_mouse=true`；设备字段只作诊断，不能以 `device==0` 判未设置（4.7：keyboard=16、mouse=32、emulation=−1，0 是合法默认）。 — source: ADR-0008, ADR-0007
- **权威倒计时只用 `AttemptClock` 的整数 tick**；不得以引擎 pause 替代业务 `RestoreState`/`frozen` 规则。 — source: ADR-0008, ADR-0001

### Forbidden Approaches
- **Never 把指针输入排进每 tick 的 FIFO**，也 Never 让 #5 R13 A/B 之外的任何地方调 `#9.check`。 — source: ADR-0001, ADR-0006, ADR-0015
- **Never 让每个节点各自用引擎 delta 计时**、Never 把 120 Hz 当逻辑 tick、Never 用浮点 accumulator 补帧到墙钟、Never 用 `call_deferred`/signal/Tween await 做 ⑤ 或交接。 — source: ADR-0001
- **Never 在 #4/#9/#10/#13 复制第二份 frozen 谓词**。 — source: ADR-0006
- **Never 等 `accept_win` 成功后才 `clear_fail_record`**。 — source: ADR-0006
- **Never 在退出/重开前调 `start_restore` 或顺手清 FailRecord**。 — source: ADR-0006
- **Never 让 ⑤ 在同 tick 超时前先完成**。 — source: ADR-0006
- **MVP Never 删除 `is_daily_run`/超时接口或伪造 timeout**。 — source: ADR-0006
- **Never 用 `PinJoint2D`/`RigidBody2D` 当权威负载/下落**；Never 用 `get_screen_transform` 或窗口/鼠标 px 求 `anchor_grid`；Never 假设有内建 `SoftBody2D`；Never 用系统时钟等 headless 测试；Never 把探针 PASS 当作所有平台已验证。 — source: ADR-0008
- **Never 让 PRESSED 计时/弹簧/松手位置写 `window_left`/fall/`elapsed`/`WinEvent.t`/`chain_version`**；只有成功 commit 才按 #5 写版本。 — source: ADR-0015
- **Never 在各 owner 自己放角度/偏移常量**；Never 在屏幕 px 层做吸附/胜负；Never 让孩子中心等于端口（漏 `L/2`）；Never 用浮点直接比 ratio；Never 复活 `LVL_BRANCH_PILE` 的几何放宽。 — source: ADR-0003
- **Never 让 `commit_check`/`is_legal` 触发 `solve()`**。 — source: ADR-0007

### Performance Guardrails
- 每 host 帧一次 `advance`，O(1)；每 tick 至多一趟端口扫描/求值（由 owner 计）；`TickReport` 为小 DTO，不创建每 tick 线程/async；不用 Tween 或每帧新建 Timer 节点。 — source: ADR-0001
- gate 求值 O(1)；每 tick 至多一次 `WinEvent` 候选、至多一个 `BreakEvent`；⑤ 一次固定 4 步派发 + 一次 O(n) 快照恢复（n≤9）；不做逐帧 DTO 老化拷贝。 — source: ADR-0006
- #4 R12：按下最多 1 次 shape 查询，拖拽帧最多 1 趟端口扫描，悬停最多 1 次 `preview_ratio`，松手 1 次 `commit_check`；`commit_check`/`is_legal` 不得触发 `solve()`。 — source: ADR-0007
- 吸附数学 O(1)；端口/布局纯函数只在装载/placement 后计算；不得每次吸附重新解析关卡或重算全局派生表；渲染适配可缓存当帧变换，但权威计算不得以缓存为结果。 — source: ADR-0003
- `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs（ADR-0012 测量）；`commit_check` O(1) 零写入。 — source: ADR-0002

### Engine API Constraints
- 120 Hz `_physics_process(delta)` 的 delta = 1/120（0.008333333），headless 实测；headless 不实时节流（24 帧 146.5 ms ≈157 Hz）。 — source: ADR-0008
- Tree pause：PAUSABLE 节点停、`PROCESS_MODE_ALWAYS` 仍走；逻辑 60 Hz accumulator 是权威，不靠 Tree pause 物理帧数；暂停用显式状态。 — source: ADR-0008
- Area2D / 半径45 / layer1 / mask1 / `intersect_shape` baseline 1 hit；exclude→0、mask2→0；新 `add_child` 的 Area 下一个物理步后才有 1 hit（立即 ready 查询 0）。 — source: ADR-0008
- `PinJoint2D`：两个 RigidBody2D（mass1、gravity_scale0、damp0、collision0、sleep false）、中点 joint、`softness=0.0`、用 `joint.get_path_to(body)` 设 node_a/node_b；探针最大 gap 0.49–0.52 px——仅数值 sanity，不证明碰撞/手感/多体。 — source: ADR-0008
- 2D 空间是 GodotPhysics 2D；gravity_scale 0/1/2 → 30 帧位移 0/29.375/58.750；mass1 vs 4 中央冲量速度约 4:1；精确接触/摩擦/堆叠/连接体碰撞/平台重演 NOT ASSESSED。 — source: ADR-0008
- `world_visual = inv(canvas_transform) * DragLayer.get_final_transform() * DragBody.position` 已验证；`get_screen_transform` 不是世界逆变换。 — source: ADR-0008
- `InputEvent.device`：0 是 ScreenTouch/ScreenDrag/Action/JoypadButton 的合法默认；Keyboard=16、Mouse=32、Emulation=−1；`DEVICE_ID_EMULATION`。 — source: ADR-0008
- 没有内建 2D 软体：ClassDB 只有 `SoftBody3D`，`PhysicsServer2D` 无 soft 方法；纯 GDScript PBD 仅自定义表现，性能/视觉 NOT ASSESSED。 — source: ADR-0008

---

## Feature Layer Rules

*Applies to: secondary mechanics, AI systems, secondary features*

### Required Patterns
- 当前没有 Accepted ADR 覆盖 Feature 层系统（音频、新手引导、每日挑战、商业化、章节进度仍是 Draft GDD，且无对应 Accepted ADR）。本节故意为空；空不等于允许——涉及这些系统时先走 `/architecture-decision`。

### Forbidden Approaches
- 无（无 Accepted ADR 来源）。

---

## Presentation Layer Rules

*Applies to: scene composition, input routing, UI, rendering, animation, VFX*

### Required Patterns
- **场景优先**：`LevelView`（`Camera2D/Background/Tree/Pond/Moon/ChainLayer/MonkeyLayer/Pile/Shelf/FX`）、`UILayer/UI`、`DragLayer/DragBody/DragGhost` 和每只可拾取猴的 `MonkeyPickArea`（Area2D + 正中 CircleShape2D）都要在 `.tscn` 摆好；参数走 `@export`；面向设计者的调参先试中文名。 — source: ADR-0007
- **运行时 `new` 只允许三类封闭例外**，每处代码注释写明“为什么数据/物理决定”：① `PinJoint2D` 仅在成功提交后按实际 anchor 创建，断链/重载删除，不得关卡加载时预摆，不得用其物理结果做合法性；② 受力框架（三角网格）只画，不参与物理/碰撞/状态；③ 断链/补枝后重建的物理件，只重建确实需要的那一个，保持 owner id。 — source: ADR-0007
- **硬层级与层号**：世界 `z_index` 按 #1（Background −20、Pond/WaterSurface −10、Moon −9、树枝 Anchor 0、ChainLayer 10、MonkeyLayer 20、Pile/Shelf 30、FX 40），运行时不得改序；`UILayer.layer == 1`、`DragLayer.layer == 2` 且是 `LevelView` 直接子节点；`UILayer/UI` 是唯一 Control 根（`mouse_filter=MOUSE_FILTER_IGNORE`）；`UI/DeviceMask` 最上层全屏；不得再藏第三套 HUD 根或第二条 `DragLayer`。 — source: ADR-0007
- **组合根顺序**：`start_level` intent 只在 `SaveStore.load_or_recover` 完成且关卡解析成功、得到只读 `LevelDef` + 纯 `layout_chain` 后处理；用 `PackedScene` 实例化编辑器 `LevelView` + HUD；`LevelView.bind_level(...)`；建 `RID → ChainNode` 与 `port.id → PortSpec` 映射；绑 HUD；全部完成才开输入闸门；`logical_tick`/`on_pointer`/`handle` 全部同步串行（不靠树序、`call_deferred`、`await`、信号顺序）；卸载先关闸门并取消 pointer、清 RID 映射，再释放 view；HUD 不得握上关 `WinSettlement` 或旧 view。 — source: ADR-0007
- **输入单一路径**：保持 `emulate_touch_from_mouse=true`；生产代码不得注册 `InputEventMouseButton`/`InputEventMouseMotion` 的玩法拖拽，也不得在 `Control._gui_input` 自建拖拽；`_input` 只把 `InputEventScreenTouch`/`ScreenDrag` 交给 #4；进 #4 前检查 `get_viewport().is_input_handled()`。 — source: ADR-0007
- **单活动 pointer**：按下记 `_active_index = event.index`；之后所有 ScreenDrag/released/canceled 先判 `event.index == _active_index`，不同就丢弃；第二指的 press/drag/release 不产生第二个拖拽；只有主指抬起才结束；`ScreenTouch.canceled`、焦点丢失、`BROKEN` 同帧、`input_locked` 上升沿按 #4 R9 同一取消路径（清活动 pointer、回起点、不自动续接）；跨解锁仍按住的手势丢弃到全指抬起；解锁期短按只转发 `#10.on_restore_tap`。 — source: ADR-0007
- **modal 阻断在 controller**，不只靠全屏 Control：modal 指暂停菜单、结果 `PANEL`、`UI/DeviceMask`、设置/确认/清进度弹窗及同等阻断态；`WIN_FX` 不占模态锁；modal 生效时新 pointer 在进 `DragController` 前被 gate 挡住；拖拽中 modal 到达必须先按 #4 取消活动 pointer 再显示 modal；全屏遮罩/`mouse_filter` 只是表现层保护，不替代 controller gate；modal 解除后必须等新的 `ScreenTouch`。 — source: ADR-0007
- **失焦与 4.6+ 双焦点**：`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT`、`ScreenTouch.canceled` 都按 #4 R9 取消 PRESSED/DRAGGING；回前台后不接受旧 index/旧位置，必须新按下；鼠标/触摸焦点与键盘/手柄焦点是两套；`grab_focus()` 只作键盘/手柄焦点的视觉操作，不是 pointer arbiter 或 modal 证明。 — source: ADR-0007
- **坐标公式**：`world_pointer = get_viewport().get_canvas_transform().affine_inverse() * event.position`；`world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position`；`visual_grid = Vector2(world_visual.x, -world_visual.y) / 100`；`to_world_px(g) = Vector2(g.x, -g.y) * 100`；`anchor_grid(port) = Vector2(port.anchor_pos.x, -port.anchor_pos.y) / 100`；`snap_pose(port, child_kind) = anchor_grid(port) - Vector2(0, child_kind.length / 2)`；`world_target_px = to_world_px(snap_pose(...))`；`layer_target = DragLayer.get_final_transform().affine_inverse() * get_viewport().get_canvas_transform() * world_target_px`；不得用 `get_screen_transform()`、Node `global_position`、相对 Node 的 `get_canvas_transform()`。 — source: ADR-0007
- **拾取只查 `LevelView.chain_node_for_rid(rid)`**；`#5.can_pick` 是唯一拾取门；候选/`is_legal` 预筛与最多一次 `commit_check` 按 #4 R4/R12；预览/提交不得调求解搜索；新 `Area2D` 等一个物理步才可拾取。 — source: ADR-0007
- **展示层只读**：`LevelView`/各 View/HUD/结果/暂停只能写自己的 Node2D 变换、颜色、动画、Tween 等纯视觉状态；其余只读不可变快照/DTO/冻结 `WinSettlement`；禁止写 `used/decoy_used/terminal_won/chain_version/input_locked/timeout_closed/break_pending`、Chain/Pool/Restore 字段或 `#12.pending`；禁止调 `#5.commit`、`#10.start_restore`、`#10.set_input_locked`、SaveStore 写接口、`LoadSolver.evaluate_all`；星只能是 #11 F1 投影；`remaining` 只从 `WinSettlement` 读。 — source: ADR-0007
- **动画/暂停/intent 不回流判定**：Tween/UI 动画/淡出/长按视觉反馈只作表现；暂停冻结逻辑与表现时钟，UI 局部动画不得改窗口/坠落/归位窗口或 `t_fall`；所有按钮、滑杆、弹窗按钮都发 intent 到 `AttemptCoordinator.handle(intent)`；Button `pressed` 不得直连 owner 写方法；0.3 s 结果延迟只是显示时刻，不决定结果。 — source: ADR-0007
- **Gate 与 UI 禁用态**：退出按钮在 `#5.break_pending==false && #10.RestoreState==IDLE && #10.timeout_closed==false` 之外必须禁用、无响应、零写入；`timeout_closed==true` 时没有暂停菜单；暂停菜单可按同一只读状态显示禁用样式，但 `handle(intent)` 仍须以权威状态复核；拒绝不调 `start_restore`/`clear_fail_record`、不写存档；普通退出保留 FailRecord；`#10` RestoreState 不因 UI 禁用判断而改变；`#10 R1b` 重载、`#12` clear-progress 也先过 controller gate；UI 不直接调 owner。 — source: ADR-0007

### Forbidden Approaches
- **Never 运行时用脚本构建整棵 Level/HUD 场景树**（`.tscn` 只做空壳）。 — source: ADR-0007
- **Never 保留鼠标 + 触摸双路拖拽**（`MouseButton/MouseMotion` 与 `ScreenTouch/ScreenDrag` 都拖）。 — source: ADR-0007
- **Never 把拖拽放进 `Control._gui_input`**（包括切片 `SliceBoardView` 的做法）；HUD 根必须常驻 `IGNORE`，`_gui_input` 不能成为第二拖拽路径。 — source: ADR-0007
- **Never 让 Presentation 持有镜像权威状态**、Never 读 `#12.pending` 裁决结果与退出。 — source: ADR-0007
- **Never 用 `get_screen_transform()` / Node `global_position` / 相对 Node 的 `get_canvas_transform()` 反算世界坐标**。 — source: ADR-0007
- **Never 把 `grab_focus()` 成功当 pointer/modal 验收**。 — source: ADR-0007

### Performance Guardrails
- 场景静态化把大部分节点创建移到 `.tscn`；`LevelView`/HUD 用场景实例化，不为静态层/HUD/ghost 每帧 `new`；运行时例外只随实际断链/挂接量增长（pool≤9），断链/重载时释放。 — source: ADR-0007
- #4 R12 预算（按下 1 次 shape 查询、拖拽帧 1 趟端口扫描、悬停 1 次 `preview_ratio`、松手 1 次 `commit_check`）；`commit_check`/`is_legal` 不得触发 `solve()`；UI 不得重复查询或重算。 — source: ADR-0007
- 坐标/ghost 只做 O(1) Canvas 变换乘法；不遍历 Node 树、不靠 `get_global_transform` 链反推世界；每帧 ghost 插值只更新 `DragBody` 视觉位置，不回写权威数据。 — source: ADR-0007
- 快照只在明确状态变化时读取；结果动画重复读同一个冻结 `WinSettlement` 引用，避免每帧深拷贝或重算；UI 动画不用固定 tick 时钟。 — source: ADR-0007
- headless 探针 11/11 不测真实帧耗时；不得声称帧率/内存 PASS；真实设备布局/绘制/动态预算由 ADR-0012 / 真实窗口测量。 — source: ADR-0007

### Engine API Constraints
- 4.6+ 鼠标/触摸焦点与键盘/手柄焦点是两套；`grab_focus()` 只作键盘/手柄焦点视觉操作。 — source: ADR-0007
- `InputEvent.index`、`InputEvent.device`、`Viewport.get_canvas_transform()`、`CanvasLayer.get_final_transform()`、`Viewport.is_input_handled()`、`PhysicsDirectSpaceState2D.intersect_shape()`、`Area2D.get_rid()`、`Control.mouse_filter`、`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT` 均为 post-cutoff API；真实窗口行为 NOT ASSESSED。 — source: ADR-0007
- 真实窗口待验：`emulate_touch_from_mouse` 点击只产生一条拖拽；双焦点不串扰、modal 前后焦点转移/恢复（不得以 `grab_focus()` 成功为验收）；`_input` 中 `is_input_handled()` 时序；不同设备宽高比/窗口变化下 Canvas 公式；新 `Area2D` 到下一物理步前不可拾取。未完成前记 NOT ASSESSED，不得写 PASS。 — source: ADR-0007

---

## Global Rules (All Layers)

### Naming Conventions
| Element | Convention | Example | Source |
|---------|-----------|---------|--------|
| Classes | PascalCase | `AttemptCoordinator` | `naming.classes` in project.yaml |
| Variables | snake_case | `chain_version` | `naming.variables` in project.yaml |
| Signals/Events | past_tense | `write_failed` | `naming.signals` in project.yaml |
| Files | snake_case | `level_json.gd` | `naming.files` in project.yaml |
| Scenes | snake_case | `first_playable.tscn` | `naming.scenes` in project.yaml |
| Constants | SCREAMING_SNAKE | `SAVE_DEBOUNCE` | `naming.constants` in project.yaml |

### Performance Budgets
| Target | Value | Source |
|--------|-------|--------|
| Framerate | NOT CONFIGURED — no `performance.*` in project.yaml; technical-preferences.md is placeholder | `project.yaml` / `.dsh/docs/technical-preferences.md` |
| Frame budget | NOT CONFIGURED | same |
| Draw calls | NOT CONFIGURED | same |
| Memory ceiling | NOT CONFIGURED | same |

- ADR 派生的具体 guardrail 见各层 `Performance Guardrails`（#3 evaluate_all ≤50 µs、preview ≤5 µs；#4 R12 查询预算；离线 cap 250000 / 120000 ms；Save 候选 8 ms / 256 KB / 50 ms 未测）。 — source: ADR-0002, ADR-0004, ADR-0005, ADR-0007
- 不得把“候选”数字写成已达成；测量归 ADR-0012 / `/perf-profile` / 真实窗口。 — source: ADR-0002, ADR-0005, ADR-0007

### Approved Libraries / Addons
- **gdUnit4 6.2.3** — 测试框架，已安装在 `godot/addons/gdUnit4`，由 `project.yaml` 的 `commands.test` 调用 — source: `project.yaml` (`commands.test`)
- 其它第三方库/插件：未批准（`.dsh/docs/technical-preferences.md` Allowed Libraries 仍为 `[None configured yet]`）。新增依赖需先走 ADR。 — source: `.dsh/docs/technical-preferences.md`
- 引擎内置 API 之外不引入 SQLite 等存储依赖。 — source: ADR-0005

### Forbidden APIs (Godot 4.7)
- `TileMap` — deprecated since 4.3；use `TileMapLayer`
- `VisibilityNotifier2D` — renamed 4.0；use `VisibleOnScreenNotifier2D`
- `YSort` — since 4.0；use `Node2D.y_sort_enabled`
- `yield()` — since 4.0；use `await signal`
- `connect("signal", obj, "method")` — since 4.0；use `signal.connect(callable)`
- `instance()` / `PackedScene.instance()` — since 4.0；use `instantiate()`
- `OS.get_ticks_msec()` — since 4.0；use `Time.get_ticks_msec()`
- `duplicate()` for nested resources — since 4.5；use `duplicate_deep()`
- `AnimationPlayer.method_call_mode` — since 4.3；use `AnimationMixer.callback_mode_method`
- `AnimationPlayer.playback_active` — since 4.3；use `AnimationMixer.active`
- `RichTextLabel.ImageUpdateMask.UPDATE_WIDTH_IN_PERCENT` — renamed 4.7；use `UPDATE_WIDTH_UNIT`
- `add_image()` / `update_image()` `width_in_percent`, `height_in_percent` (bool) — renamed 4.7；use `width_unit`, `height_unit` (`RichTextLabel.ImageUnit`)
- `DisplayServer.AccessibilityLiveMode` for `Control.accessibility_live` — moved 4.7；use `AccessibilityServer.AccessibilityLiveMode`
- `AudioEffectSpectrumAnalyzer.tap_back_pos` — removed in 4.7
- `event.device == 0` to detect mouse/keyboard — since 4.7 mouse/keyboard no longer report device 0；use `event is InputEventMouse`/`InputEventKey` or `InputEvent.DEVICE_ID_MOUSE`/`DEVICE_ID_KEYBOARD`（本项目只按 `InputEventScreenTouch`/`ScreenDrag` 拖拽）
- `$NodePath` in `_process()` — use `@onready var` cached reference
- Untyped `Array`/`Dictionary` — use `Array[Type]`/typed variables
- `Texture2D` in `Shader.set_default_texture_parameter()`/`get_default_texture_parameter()` — use `Texture` base type (4.4)
- Manual post-process viewport chains — use `Compositor` + `CompositorEffect` (4.3+)
- Source: `docs/engine-reference/godot/deprecated-apis.md`
- 已过滤掉不适用条目：3D 专用（Jolt Physics 3D / `VisibilityNotifier3D` / `get_world()`→`get_world_3d()` / `Skeleton3D` / `Navigation3D`）与纯编辑器导入/Asset Store 行（本项目 2D、无 3D 物理、无编辑器导入工具）。

### Cross-Cutting Constraints
- **引擎钉死 Godot 4.7.1.stable.official.a13da4feb**（`project.yaml` `engine.version: 4.7`；实测安装 4.7.1）；GDScript 4；Compatibility 渲染；`physics_ticks_per_second=120`；viewport 1080×1920 / override 540×960 / `canvas_items`。 — source: project.yaml, ADR-0007, ADR-0008
- **工程根 `godot/`**，`res://` 映射它；命令必须带 `--path godot`；`commands.build` 的 export preset 仍是 `[TO BE CONFIGURED]`，未配置前不得声称可导出。 — source: project.yaml, ADR-0004
- **4.5–4.7 是 post-cutoff 版本**：使用前查 `docs/engine-reference/godot/`；探针证据只覆盖 macOS headless 4.7.1，不得跨平台/跨版本外推；未验证项标 NOT ASSESSED，不写 PASS。 — source: ADR-0008, `docs/engine-reference/godot/VERSION.md`
- **120 Hz host → 60 Hz 逻辑**：所有权威时长用整数 sub-tick；测试用 awaited physics frame，不用墙钟。 — source: ADR-0001, ADR-0008
- **玩法数值只来自 Approved GDD**；ADR 不增删 GDD 数值/排序/时间；发现矛盾先回 GDD review，不在实现里“修公式”。 — source: ADR-0002, ADR-0003
- **表现层不得成为负载/下落/胜负/持久化的权威**；任何 UI 显示值来自 owner 只读 DTO/快照。 — source: ADR-0002, ADR-0006, ADR-0007
- **无新增第三方依赖**（除已批准的 gdUnit4 测试框架）；无网络依赖；`tools/validate-levels.mjs` 是关卡校验的 CI 唯一入口。 — source: `.dsh/docs/technical-preferences.md`, ADR-0004
- **测试命令**：`project.yaml` `commands.test` 跑 gdUnit4 6.2.3（`godot/tests/{unit,integration}`）；切片回归 `bash godot/tests/slice/run_all.sh`（215 项 headless 断言）仍可用。 — source: project.yaml
- **未知/未配置项**：`performance.*` 全部未配置；`commands.build` preset 未配置；Android/Web 存储、真实触摸/焦点、PBD 性能视觉、真实设备帧率均 NOT ASSESSED。 — source: project.yaml, ADR-0005, ADR-0007, ADR-0008
