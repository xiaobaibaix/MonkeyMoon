# ADR-0005: SaveStore — Atomic Persistence, Recovery, and Schema Migration

## Status

Accepted

## Date

2026-12-21

## Last Verified

2026-12-21 — 对照已批准 GDD #12（并交叉 #10/#11/#13 的读取点）、`docs/architecture/architecture.md`、`docs/engine-reference/godot/VERSION.md` 与 `docs/engine-reference/godot/probes/4.7.1/RESULTS.md`。lean 自查，未经专家代理复核；存储 API 与平台行为未验证（见 Engine Compatibility 与 Risks）。 用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adr-0004-0007-2026-12-21`，选择“接受 ADR-0004–0007 为 Accepted，并继续 /architecture-review”）。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode
- Engine specialist validation — skipped — lean mode

## Summary

`SaveStore`（`godot/scripts/persistence/save_store.gd`）是进度文档 `sim.save` 与 `sim.save/.tmp/.bak` 文件的唯一 owner 和唯一写者。它用整份文档的 W1（写 tmp + flush + close）→ W2（仅 main 有效才 rename 到 bak）→ W3（rename tmp → main）事务、启动时 main → tmp → bak → default 的固定恢复优先级与损坏隔离保存 #12 的进度；`crc32:` 校验和覆盖规范化（键排序、无空白、UTF-8）后的 body。高于代码的 `version` 只读不写，低于代码的走 `migrate[n]` 链；胜局用 `run_id + frame` 的 `pending`/`last_finalized_win` 账本保证跨会话恰好一次；`mark_dirty` 走 0.5 s 去抖与 2 s 强制 flush，游玩时长每 60 s 记账，`settings.cfg` 由独立的 `SettingsStore` 管理。切片里 99 行的最小 SaveStore 不是本 ADR 的实现。

## Engine Compatibility

| Field | Value |
|---|---|
| **Engine** | Godot 4.7.1.stable.official.a13da4feb；GDScript 4；Compatibility |
| **Domain** | Core — persistence / file I/O / serialization（`FileAccess`、`DirAccess`、`Time`、JSON） |
| **Layer** | Foundation |
| **Knowledge Risk** | **HIGH** — 4.5–4.7 在 LLM 训练截止之后，引擎参考中没有 `FileAccess` / `DirAccess` / `rename` / `flush` 条目；4.7.1 探针只在 macOS headless 跑、11/11 PASS，未测存储 API、Android 或 Web。 |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/probes/4.7.1/RESULTS.md`（JSON 探针）；`docs/architecture/architecture.md`（Persistence、Q5）；`design/gdd/save-and-data-safety.md`（Approved）；`design/gdd/stars-and-results.md`、`fail-and-restore.md`、`hud-and-results.md` 的读取点 |
| **Post-Cutoff APIs Used** | `FileAccess.open` / `store_string` / `get_as_text` / `flush` / `close`；`DirAccess.rename_absolute` / `copy_absolute` / `remove_absolute`；`Time` 的 UTC 时间戳（`run_id` 与隔离后缀）。引擎参考未覆盖这些调用，全部按待验证处理。 |
| **Verification Required** | 4.7.1 headless 探针：写 tmp → flush/close → 读回；`rename_absolute` 目标已存在时的替换语义与失败返回；`copy_absolute` 后原 bak 仍在；缺源文件/无权限的返回；`user://` 目录；JSON 往返（canonical 输出、整数精度、Unicode/控制字符、重复键/尾逗号输入不得被当作有效档）。Android app-private 路径、Web/IndexedDB 持久化、容量/驱逐、刷新恢复与断电（无 fsync）都未验证；Android/Web 的验证由 ADR-0013（Proposed）负责，不能由本 ADR 宣称通过。 |

## ADR Dependencies

| Field | Value |
|---|---|
| **Depends On** | ADR-0001（Accepted；固定 tick 的帧号是 `FrameRef.frame` 的来源）、ADR-0002（Accepted；SaveStore 是 #12 的唯一 owner，读 View 必须是不可变拷贝） |
| **Enables** | ADR-0009（Proposed；测试架构可把本 ADR 的失败注入与确定性验收作为基线）、ADR-0013（Proposed；平台存储探针以本 ADR 的 W1–W3 与恢复表为不变量）；#12 的实现 story、#11/#13 的存档接线 |
| **Blocks** | 任何声称完整 #12 的实现 story；依赖“胜局恰好一次 / 清档 / I/O 重试”的验收；发布前的平台存储门禁 |
| **Ordering Note** | 0001、0002 已 Accepted，本 ADR 才可接受。ADR-0009 与 ADR-0013 仍是 Proposed，**不作 Depends On**；它们可在本决定落地后推进。`architecture.md` 的主线顺序：0001 → 0002 → 0005。 |

## Context

### Problem Statement

#12 的进度写入点分散在 #11 判胜帧、#2/#7 图鉴首见、#14 揭示后的永久虚弱、#19 每日完成、#13 清档/时长等位置；`SaveStore` 是内存真值，任何落盘都是整份文档。若写盘时进程被杀、文件被截断或校验不过，玩家丢掉的不是一行数字而是整份进度；若旧代码把新版本档当损坏而回退，玩家会丢失更新版本写入的进度；若 `pending` 在判胜帧与 finalize 之间崩溃，计票可能漏也可能重。必须先钉住写序列、恢复优先级、版本门禁和幂等键，否则每个调用点都会各自决定写盘时机与失败语义。#12 已把这些规则定稿（R1–R15、F1–F5、AC），本 ADR 只把规则落成模块边界与可执行顺序，不改任何数值或公式。

### Current State

`godot/scripts/persistence/save_store.gd` 目前是 99 行的薄切片实现，文件头写明 `VERTICAL SLICE - NOT FOR PRODUCTION`。它只在 `user://monkeymoon_first_playable_save.json` 存 `{version: 1, levels: {}}`；`_persist` 写 `.tmp` 后做一次 `DirAccess.rename_absolute(tmp, abs)`；读取用 `JSON.parse_string`，版本不等就新建；`record_win` 只比较 stars/used/won_at。没有 checksum、没有 W1–W3 轮换、没有恢复表、没有 `pending`/`finalize_win`、没有 `run_id`、playtime、去抖与迁移，也没有 settings。切片报告记录三关 215 条 headless 断言通过，同时明确列出“完整 #12 存档”未做。这段代码只用于闭合 first-playable 闭环；若把它当生产契约，会静默漏掉 GDD 要求。

### Constraints

- 引擎是 Godot 4.7.1 / GDScript；文件原语只有 `FileAccess`/`DirAccess` 等，GDScript 没有 fsync。R3 明确把断电保证排除在外，只保证进程崩溃/被杀不会接受半份文件。
- 4.7.1 存储 API 超出训练截止且没有引擎参考覆盖；Android/Web 的 `FileAccess`/rename/flush 语义、容量、IndexedDB 持久化未验证（ADR-0013 仍是 Proposed）。不能把它们写成低风险或已验证。
- MVP 单主线程，保存是同步小文档写入，不创建 worker（architecture §6.4）；未来的实现变化不得改变可见事务顺序。
- checksum 只防损坏，不防篡改（R12）；不引入签名、加密或反作弊。
- `settings.cfg` 与 v2 的 `purchases.cfg` 是独立文件；不进本进度事务，清档不得删除它们。
- 固定值取自 GDD：`SAVE_DEBOUNCE=0.5s`、`SAVE_MAX_WAIT=2.0s`、`PLAYTIME_CHECKPOINT_S=60s`、`DAILY_RETENTION=7`、`BACKUP_KEEP=1`（固定，不做旋钮）；不新增或重命名 GDD 已批准的字段（v1 没有 `act_unlocked`，也没有 `stats.falls`）。

### Requirements

- **唯一写者、整份快照（R1–R2）。** `SaveStore` 是唯一可读写的进度对象；只在 R2 枚举的写点写盘，每次都写整份 canonical 文档。其它系统只能调用命令/读取不可变 `SaveView`，不得直接写 `sim.*`、拼 JSON 或各存一份 `pending`。
- **原子事务（R3）。** 固定 W1 `sim.tmp` 写入 + flush + close → W2 `sim.save → sim.bak`（先校验 main；仅 main 有效才轮换，无效先隔离且不得覆盖好 bak；无 main 的首启跳过 W2）→ W3 `sim.tmp → sim.save`。任一步失败都保留 tmp 与最后一个好 bak；写入前 main 无效要先按 R4 恢复。
- **启动恢复（R4）。** main 有效始终优先于 tmp；只有 main 缺失/无效才依序尝试有效 tmp → 有效 bak → default。坏 main→`sim.corrupt-<ts>`，坏 bak→`sim.corrupt-bak-<ts>`，坏 tmp 删除；从 bak 恢复是复制而非移动。取得有效文档后才分派版本：`version > code` → `READ_ONLY`（不迁移、不清 pending、不补账）；`version < code` → `migrate[n]` 链；相等才继续。非只读时，在 UI 暴露前执行 R13 pending 补账。
- **数据与版本（R5–R9）。** 使用 #12 的 v1 字段与默认档；版本单调、迁移表 `migrate[n]:(old)→(old+1)` 只增字段不删除不重命名；未知更高版本只读；迁移写回用正常 R3。`levels[id]` 必须整条来自同一胜局，排序为星更高 → 同星 `used` 更少 → 同 `used` 更早的 `won_at`（UTC ISO-8601 毫秒）→ 保留旧条；`run_id` 不作排序。
- **pending 账本（R13 + F4）。** `key(run_id, frame)`、`accept_win`（判胜帧立即写 pending）、`finalize_win` 与启动补账按 `last_finalized_win` 幂等；`last_finalized_win == key` 只清 pending；`best_t_win`/`last_finalized_win` 的 ref 必须用 `pending` 原 `run_id`。有其它 pending → 先补账成功后才接受新笔。只读下 `accept_win`/`finalize_win` 返回 read_only，pending 不变。
- **去抖与时长（F1/F5）。** `mark_dirty` 走 0.5 s 静默去抖，自首个 dirty 起最长 2.0 s 强制 flush；进入 pending、退出/切后台、清档、启动补账、finalize 立即写。`add_playtime(dt)` 每 60 s 把 `floor(acc)` 并入 `stats.playtime_s` 并 `mark_dirty`；退出/切后台 `flush_playtime()` 把余下整秒并入、余数丢弃；只读不累计不写。
- **只读与 I/O 失败不同（R15）。** `READ_ONLY` 只能由 `version > code` 置位；它拒绝全部进度写（含清档、pending、补账、playtime）。磁盘只读/无权限等 I/O 失败不切换模式，游戏继续，dirty 留给 F1 重试；`write_failed` 只提示一次，之后一次成功保存发 `write_recovered`。
- **设置与清档（R10/R10b/R11）。** `SettingsStore` 独占 `settings.cfg`，与 `sim.save` 事务隔离；清档写默认档（`pending=null`、`last_finalized_win=null`），不动设置；只读拒绝清档；v1 不创建 `purchases.cfg`。
- **可验证。** 所有 W1/W2/W3 中断、checksum 损坏、版本门禁、pending 重放、去抖与时长场景都可在 headless 中用注入的文件端口/时钟重放，断言不依赖墙钟。

## Decision

采用单文档、单写者、三阶段文件事务的方案。`godot/scripts/persistence/` 拆为三个模块：`save_store.gd`（唯一进度 owner / 写者）、`codec.gd`（纯函数：canonical、CRC32、迁移）、`settings_store.gd`（只写 `settings.cfg`）。公开命令以 `architecture.md` 的签名为基线，不新增 GDD 之外的持久字段。

### Architecture Diagram

```text
                         boot / AttemptCoordinator
                                   │ load_or_recover() — 所有 UI 暴露之前
                                   ▼
┌─────────────────────────── SaveStore — sim.* 唯一 owner / 写者 ───────────────────────────┐
│ doc v1（内存真值） · mode: READ_WRITE | READ_ONLY · run_id · pending · last_finalized_win    │
│ dirty + quiet_timer + max_wait_timer · stats.playtime_s · playtime_acc（不落盘）           │
└───▲──────────────────────▲──────────────────────────────┬────────────────────────────────┘
    │ #11: accept_win      │ #13: clear_progress           │ canonical_body → crc32 → 写入
    │      finalize_win    │      add_playtime / flush_*   ▼
    │ 其它 #12 R2 写点      │                      codec.gd（纯：排序键 / UTF-8 / crc32 / migrate[n]）
    │ mark_dirty           │                               │
    │                      │                      W1  sim.tmp ← 整份 canonical 文档 + flush + close
    │                      │                      W2  sim.save → sim.bak   （仅 main 有效才轮换）
    │                      │                      W3  sim.tmp → sim.save
    │                      │
    │                      └──► SaveView（深拷贝、不可变）
    │
    └── SettingsStore（独立）──► settings.cfg（不进 W1–W3，不受进度 READ_ONLY 影响）
```

### Key Interfaces

`SaveResult`：`ok | duplicate | read_only | io_error | invalid`。`ok`/`duplicate`/`read_only` 对应 #12 R13 的返回语义；`io_error` 对应 R15 的写失败；`invalid` 只表示调用入参或不变量错误，不落盘。`ResultRecord` 是 #11 已算好的结果（`level_id, act, stars, used, decoy_used, t_win, won_at`），`SaveStore` 不重算星级。`FrameRef = {run_id: String, frame: int}`，`frame` 是 `ResultRecord.t_win`。

| 名称 / 签名 | 约定 |
|---|---|
| `SaveStore.load_or_recover() -> SaveView` | 唯一启动入口。完成 R4 恢复、校验、版本门禁、迁移与 pending 补账，设置 `mode` 后才返回；任何 UI / `start_level` 不得先于本调用。 |
| `SaveStore.get_view() -> SaveView` | 返回深拷贝快照（不暴露内部 `doc` / 可写字典），至少含 `version`、`levels`、`stats`、`dex_seen`、`sick_permanent`、`daily`、`consent`、`mode`；`playtime_acc` 不出现在视图里。 |
| `SaveStore.mark_dirty() -> void` | 只标脏并重臂 F1 计时器；READ_ONLY 直接返回。没有其它参数，也不直接落盘（F1 到点才 `flush`）。 |
| `SaveStore.flush() -> SaveResult` | 立即尝试 R3 的整档写。无 dirty → `ok` 不写；READ_ONLY → `read_only`；写失败 → `io_error`，dirty 保留并重臂 F1。 |
| `SaveStore.accept_win(record: ResultRecord) -> SaveResult` | R13：先处置已有 pending，再置本局 pending 并同步整档写（不去抖）；`duplicate` / `read_only` / `io_error` 语义见指南第 8 条。 |
| `SaveStore.finalize_win(record: ResultRecord) -> SaveResult` | R13/F4 的幂等结算；与 `accept_win` 一样立即整档写。`record` 只用于核对 `t_win`；有 pending 时以 `pending.record` 为准。 |
| `SaveStore.clear_progress() -> SaveResult` | 写回 v1 默认档（`pending=null`、`last_finalized_win=null`），立即写；不改 `settings.cfg`；READ_ONLY → `read_only`。 |
| `SaveStore.add_playtime(seconds: float) -> void` / `flush_playtime() -> void` | F5 的累计与整秒并入；READ_ONLY 不动作；`acc` 永不落盘。 |
| `SaveStore.mode: SaveMode` / `is_read_only() -> bool` | 枚举 `READ_WRITE | READ_ONLY`；只由 `version > code` 置只读；供 #13 R16 判断全局只读条与禁用清档。 |
| `signal write_failed` / `signal write_recovered` | 升沿事件：进入失败态发一次 `write_failed`，从失败态因成功保存转出时发一次 `write_recovered`；供 #13 R16 的非阻断 toast 消失。 |
| `SaveStore.run_id: String` | 每次初始化新生成（UTC ISO-8601 毫秒 + `-` + 4 hex），不是从旧档读出的会话值；写盘时顶层 `run_id` 写它。 |
| `codec.canonical_body(doc) -> String` / `codec.crc32_hex(body: String) -> String` / `codec.migrate_if_needed(doc, current_version: int) -> Dictionary` | 纯函数、无 I/O；canonical、CRC 与迁移都只经此模块。 |
| `SettingsStore.read_settings()` / `write_setting(key, value)` / `save()` | 只读写 `settings.cfg`（R10 的键）；ConfigFile/FileAccess；不经 W1–W3，不读写 `sim.*`。 |

### Implementation Guidelines

1. **Owner 与调用边界。** 只有 `godot/scripts/persistence/save_store.gd` 读写 `sim.save` / `sim.tmp` / `sim.bak` 及隔离文件；`persistence/codec.gd` 是纯函数（无 I/O、无全局状态）；`persistence/settings_store.gd` 独占 `settings.cfg`。`SaveView` 必须深拷贝（ADR-0002 的不可变约定），外部不得持有 `doc` 引用。其它系统只通过上表命令写入，写入点限于 #12 R2 的 ①–⑪，没有旁路 JSON 写，也不在别处缓存一份 pending。`settings.cfg` 不参与 W1–W3。

2. **v1 文档形状与默认值。** 落盘 JSON 的字段严格为：

```json
{
  "version": 1,
  "checksum": "crc32:7f3a9b21",
  "run_id": "2026-12-21T11:20:05.123Z-8f2a",
  "levels": {
    "<level_id>": {
      "best_stars": 3,
      "best_used": 2,
      "best_decoy_used": 0,
      "best_won_at": "2026-12-20T13:20:05.123Z",
      "best_t_win": {"run_id": "2026-12-21T11:20:05.123Z-8f2a", "frame": 2478}
    }
  },
  "pending": {
    "record": {"level_id": "...", "act": 1, "stars": 3, "used": 2, "decoy_used": 0, "t_win": 2478, "won_at": "2026-12-21T11:20:04.000Z"},
    "phase": "won",
    "run_id": "2026-12-21T11:20:05.123Z-8f2a",
    "frame": 2478
  },
  "last_finalized_win": {"run_id": "2026-12-21T11:20:05.123Z-8f2a", "frame": 2478},
  "dex_seen": {},
  "sick_permanent": {},
  "daily": {"days": [], "streak": 0},
  "stats": {"wins": 0, "playtime_s": 0},
  "consent": {"anonymous_stats": false}
}
```

   `pending` 也可为 `null`，`last_finalized_win` 也可为 `null`。**默认档**：`levels={}`、`pending=null`、`last_finalized_win=null`、`dex_seen={}`、`sick_permanent={}`、`daily={days:[],streak:0}`、`stats={wins:0,playtime_s:0}`、`consent={anonymous_stats:false}`；写第一份默认档时 `run_id` 用当前会话值。v1 **没有** `act_unlocked`，**没有** `stats.falls`；不在 v1 顺手加字段（新增字段必须走下一版本迁移）。`version`、`stars`、`used`、`frame`、`t_win`、`wins`、`playtime_s` 归整为 int；4.7.1 JSON 读回的数字一律是 float，解析边界要验证为整数值并转回 int，再做校验与 canonical 化。`won_at`/`best_won_at` 是 UTC ISO-8601 毫秒字符串；`run_id` 是 UTC 毫秒 + `-` + 4 位十六进制。

3. **Canonical 序列化与校验和（F3）。** `canonical_body(doc)` 递归按字典键升序输出 JSON 对象、无空白、UTF-8、字符串正确转义；`checksum = "crc32:" + crc32_hex(canonical_body(doc 去掉 checksum 后的 body))`；写入时在 body 加回 `checksum` 字段再落盘。编码与验证共用同一函数。**不要**用引擎 JSON 结果充当 canonical：4.7.1 探针显示 `JSON.parse_string` 接受尾逗号、原始换行、前导零、`1.`、原始 U+0001 和重复键（最后胜出），所有数字都是 float；`JSON.stringify` 虽排序键但会输出 `3.0`、把 U+0001 原样写出、默认有精度损失。读入后必须显式校验结构/类型并规范化整数；重编码不能还原的输入判无效。校验和不匹配只表示损坏（R12），**不是**反篡改；校验在 JSON 解析后、任何应用/迁移前进行，失败走第 6 条恢复表。

4. **有效性判定。** checksum 复算成功是 hard gate；顶层必须是对象，`version` 是 ≥1 的整数（更高版本的合法 checksum 档也是**有效档**，不得当损坏）。核心字段的类型要成立：`levels`/`dex_seen`/`sick_permanent` 为对象，`daily` 为对象，`stats` 有整数 `wins`/`playtime_s`，`consent.anonymous_stats` 为 bool。字段缺失时按默认值补齐，但不删除旧字段。`pending` 形状错误（缺字段、`phase != "won"`、`frame != record.t_win`）**不**让整份档作废：按第 8 条的坏 pending 分支处理，只在内存清 pending，下一次用户写盘才带走。若读入/解析失败或校验失败 → invalid → 第 6 条恢复表。

5. **W1 → W2 → W3 写事务。** 任何写盘（`flush`、`accept_win`、`finalize_win`、`clear_progress`、启动补账、默认档）都按 R3、顺序不可交换：
   - **预检。** 若现 main 存在但无效，先按第 6 条隔离并选出有效文档（main→tmp→bak→default）。绝不拿无效 main 去轮换好 bak；恢复成功后才继续本次写。
   - **W1。** 把候选整份 doc 的 canonical 字节写 `sim.tmp`，`flush()` 后 `close()`；随后读回复算 checksum 核对。写/刷新/关闭/读回任一失败 → `io_error`，不进 W2。
   - **W2。** main 不存在（首启）→ 跳过；main 有效 → `rename sim.save → sim.bak`。失败 → `io_error`，此时 main 仍在、tmp 保留。
   - **W3。** `rename sim.tmp → sim.save`。成功后新 main 生效、bak 是上一份好档；清 `dirty` 与 F1 计时器，若此前在失败态发一次 `write_recovered`。失败 → `io_error`：main 可能缺席，但有效 tmp 与旧好 bak 都应在；**下一次写入前的预检要先按 R4 提升 tmp**，不能因 main 缺失就再走一次 W2 挤掉 bak。
   - 内存 `doc` 只在 W3 成功后换成新值；失败时保留上一个成功值，dirty 不动，由 F1 重试。进程被杀（不是正常失败）时没有内存，下次启动按第 6 条恢复。
   - **杀掉时序（验收）**：W1 后 → 旧 main 有效且 tmp 被删；W2 后、W3 前 → main 缺失，有效 tmp 被提升；W3 后 → 新 main，旧 bak 仍在。

6. **启动恢复表（严格按序，命中即停）。**

| 情况 | 动作 |
|---|---|
| main 有效 | 读取 main；删除遗留 tmp；保留 bak。 |
| main 缺失/无效，且 tmp 有效 | 若 main 存在，先 `rename main → sim.corrupt-<ts>`；`rename sim.tmp → sim.save`；读取；保留 bak。 |
| 前两条不成立，且 bak 有效 | 若 main 存在，先 `rename main → sim.corrupt-<ts>`；**copy** `sim.bak → sim.save`（不是 move，不覆盖/不动 bak）；读取。 |
| 其余 | 坏 main → `sim.corrupt-<ts>`，坏 bak → `sim.corrupt-bak-<ts>`（存在才做），删坏 tmp；按 W1→W3（首启无 main，跳过 W2）写入 v1 默认 main；使用默认档。 |

   - 有效 main 永远优先于有效 tmp；tmp 只在 main 缺失/无效时使用。恢复必须在版本分派之前完成；`version > code` 的 checksum 有效档是有效 main，**绝不**走损坏→旧 bak/默认回退。
   - 隔离文件名带 UTC 时间戳；不覆盖已有隔离文件，也不自动删除（GDD 没有规定清理策略）。从 bak 恢复是复制，bak 始终保留。恢复提升/复制本身不算一次玩家写；默认档的新 main 按 W1→W3 写入。

7. **版本分派与迁移（R4/R5）。** `CURRENT_VERSION = 1`，当前迁移表为空。读入有效档后：若 `version > code` → 置 `READ_ONLY`，不迁移、不清 pending、不补账、不写盘；若 `version < code` → `while doc.version < CURRENT_VERSION: doc = migrate[doc.version](doc); doc.version += 1`，迁移只加字段不删除不重命名，旧星级/最佳局/图鉴/永久虚弱完整保留；补齐默认字段后用正常 R3 写回；成功后才算迁移完成。不得原地修改迁移函数的输入；失败不覆盖旧档。新版本绝不降级，旧步骤不重跑。

8. **`run_id`、FrameRef 与 pending 生命周期。** `run_id` 每次 `SaveStore` 初始化新生成（UTC ISO-8601 毫秒 + `-` + 4 位 hex，如 `2026-12-21T11:20:05.123Z-8f2a`）；不从旧档顶层读当前值；写盘时顶层写当前值。`key(ref) = (ref.run_id, ref.frame)`，`frame` 即 #11 `ResultRecord.t_win` 的固定 tick 帧号；`run_id` 只作幂等身份，不参与排序。
   - `accept_win(record)`：READ_ONLY → `read_only`（内存和盘都不动）；缺字段 → `invalid`。令 `k = (当前 run_id, record.t_win)`。当前 pending 的 key == k，或 pending 为空且 `last_finalized_win == k` → `duplicate`，不写。pending 非空且 key 不同 → 先按 F4 结算旧 pending 并成功写盘，成功后才继续；失败 → `io_error`，旧 pending 保留，不接受新局。之后置 `pending = {record: 深拷贝, phase: "won", run_id: 当前 run_id, frame: record.t_win}`，**立即整档写（不走去抖）**；成功 `ok`，失败 `io_error`（内存 pending 与 dirty 留着供 F1 重试）。
   - `finalize_win(record)`：READ_ONLY → `read_only`。有 pending 时用 `pending.record` 和 `{pending.run_id, pending.frame}` 为输入，`record` 只核对 `t_win == pending.frame`（不等 → `invalid`，不写）。无 pending：仅当 `(当前 run_id, record.t_win) == last_finalized_win` 时视为重复；否则 `invalid`（#11 R6 保证先 accept）。若 key == `last_finalized_win`：有 pending 则只清空它并整档写（成功 `ok`、失败 `io_error`），**不调 `apply_main`、不加 `stats.wins`、不动 levels**；无 pending → `duplicate`。否则 `apply_main(pending.record, pending 原 ref)`，置 `last_finalized_win = key`，清 pending，同一次整档写；成功才换内存 doc；失败 `io_error`，pending 仍可重试。
   - **启动补账**（load/migrate 之后、UI 暴露之前）：READ_ONLY 或 pending 为空 → 跳过；`last_finalized_win == key` → 只清 pending；否则 `apply_main(pending.record, {pending.run_id, pending.frame})`，`last_finalized_win = key`，清 pending；立即整档写。重复启动/重复 finalize 都不会二次加 wins。
   - **坏 pending**：缺字段、`phase != "won"` 或 `frame != record.t_win` → 不 apply、不涨 wins；warn 一次；只在内存清 pending（不额外写，下一次用户写盘带走）。坏 pending 不影响整份文档的 checksum 有效性。
   - `best_t_win` 与 `last_finalized_win` 始终写 `{run_id: pending.run_id, frame: pending.frame}`，**不得**用当前 `SaveStore.run_id` 改写旧 pending 的归属。

9. **`apply_main` 的比较（F4/R6）。** 每次新 key 的结算都 `stats.wins += 1`，无论是否替换 `levels[level_id]`。`stars` 由 #11 给定，SaveStore 不重算任一星；`decoy_used`、`t_win` 只在整条替换时随附写入，不参与比较。

```gdscript
func apply_main(record: ResultRecord, ref: FrameRef) -> void:
    stats.wins += 1
    var old = levels.get(record.level_id)
    if old == null or better_than(record, old):
        levels[record.level_id] = {
            "best_stars": record.stars,
            "best_used": record.used,
            "best_decoy_used": record.decoy_used,
            "best_won_at": record.won_at,
            "best_t_win": {"run_id": ref.run_id, "frame": ref.frame},
        }

func better_than(record: ResultRecord, old: Dictionary) -> bool:
    if record.stars != old.best_stars:
        return record.stars > old.best_stars
    if record.used != old.best_used:
        return record.used < old.best_used
    if record.won_at != old.best_won_at:
        return record.won_at < old.best_won_at   # 更早的 UTC 毫秒时间胜出
    return false                                   # 完全相等保留旧条
```

   整条记录来自同一个 `record` 与它的 pending 原 ref，**绝不**从不同胜局拼字段。`last_finalized_win` 只在 `apply_main` 真正发生时推进；只清 pending 的 duplicate 分支不推进。

10. **`mark_dirty` / 去抖 / 强制 flush（F1）。** READ_WRITE 下 `mark_dirty()` 标脏、`quiet_timer = SAVE_DEBOUNCE = 0.5s`；本轮首次标脏同时记 `max_wait_timer = SAVE_MAX_WAIT = 2.0s`；READ_ONLY 立即返回且不改变状态。时钟 tick 每帧推进两计时器：`quiet_timer -= dt`、`max_wait_timer -= dt`；dirty 且 `quiet_timer <= 0` 或 `max_wait_timer <= 0` → `flush()`。成功清 dirty 与两个计时器；失败保留 dirty 并**重臂 F1**（不是永久丢）。`flush()` 无 dirty → `ok` 不写，READ_ONLY → `read_only`。**立即写**（不等去抖）：`accept_win` 进 pending、`finalize_win` 提交、退出/切后台、`clear_progress`、启动补账、首启/恢复的默认档。示例：0.2 s 内两次 `mark_dirty` → 静默 0.5 s 后只写 1 次；t=0/4/8 s 三胜 → 3 次写。退出/切后台由调用方**先 `flush_playtime()` 再 `flush()`**（或等价的同一次整档写），保证余秒与 dirty 在同一份快照里；暂停只停止 `add_playtime`，不 flush（#13 R15）。

11. **`READ_ONLY` 与 I/O 失败分开建模（R15）。** `mode` 只在加载时由 `version > CURRENT_VERSION` 置 `READ_ONLY`，其它条件不得置位。此后所有进度写路径（`accept_win` / `finalize_win` / 启动补账 / `clear_progress` / `mark_dirty` / `flush` / `add_playtime` / `flush_playtime`）返回 `read_only` 或不动作：不迁移、不动 pending、不改盘、不累计时长；内存可玩。磁盘只读、权限、路径不可写、rename 失败等 → `io_error` / `write_failed`，`mode` 仍是 `READ_WRITE`：游戏继续，dirty 保留给 F1 或下一个写点重试。`write_failed` 在一个失败态只发一次；从失败态经成功保存转出时 `write_recovered` 只发一次。`mode` 与这两个信号是 #13 R16 的来源；全局只读条与一次性 toast 不是同一状态。`SettingsStore` 的读写不因进度 `READ_ONLY` 被禁用；settings 自身写不进是它自己的 I/O 失败。

12. **设置、清档与购买文件边界。** `SettingsStore` 独占 `settings.cfg`（R10 的 `audio.master` / `music` / `sfx` / `ui` / `ambience`、`haptics.enabled`、`graphics.quality`、`lang`；v2 才加广告相关键）；ConfigFile/FileAccess 实现；不经 W1–W3，不进 `sim.save`。`clear_progress()` 只在 READ_WRITE 下把整份默认档（`pending=null`、`last_finalized_win=null`）立即经 R3 写入，**不**动 `settings.cfg`；READ_ONLY 返回 `read_only`；成功后没有旧 pending 可复活。清档只由 #13 R11 的 2 s 长按确认触发。`purchases.cfg` 仅 v2 才有，v1 不创建、不读、不写。

13. **游玩时长（F5）。** #13 R15 在游玩中每帧调用 `add_playtime(dt)`（含 #10 恢复期）；暂停、切后台、胜利演出、结算、菜单都不调用。READ_ONLY 直接 return；否则 `acc += dt`；`acc >= 60` 时 `n = floor(acc)`，`stats.playtime_s += n`，`acc -= n`，`mark_dirty()`。`flush_playtime()`：READ_ONLY return；`n = floor(acc)`，`stats.playtime_s += n`，`acc = 0`（余数丢弃）。`acc` 永不写盘、不进 `SaveView`；`PLAYTIME_CHECKPOINT_S = 60`。退出/切后台须紧接 `flush()`，否则并入的秒只留在内存（见第 10 条）。

14. **调用接线（只照读取点，不改 GDD）。** #11 R6：判胜帧 `accept_win(record)`，`WIN_FX_DONE` 前恰好一次 `finalize_win(record)`，`WIN_FX_DONE` 不等写盘 ack；#11 不因 `read_only` / `io_error` 重试，重试/去抖/补偿由 SaveStore 的 pending/F1 负责（#11 R12）。#11 R13：`#10.clear_fail_record(level_id)` 在同一帧先于 `accept_win(record)`，且不依赖 accept 是否成功；#10 从不写盘（FailRecord 仅内存，无 `stats.falls`）。#11 R7/R9：同 `(level_id, t_win)` 的 WinEvent 由 #11 去重；跨会话靠 #12 的 `pending` / `last_finalized_win`；最佳局整条写入。daily 写点不调 `accept_win` / `finalize_win`，成功后 `mark_dirty()`。#13 R11 清档只在长按确认后调用 `clear_progress()`（READ_ONLY 时禁用）；#13 R15 每帧 in-play `add_playtime`、后台/退出 `flush_playtime()`；#13 R16 只读 `SaveStore.mode` / `write_failed` / `write_recovered`，不读 pending，不因只读阻断游戏。启动顺序：`load_or_recover()` → 版本门禁/迁移 → pending 补账 → `SaveView` → 才允许 UI 与 `start_level`。

15. **测试接缝。** 把文件系统与时钟收进可在构造时注入的端口（生产默认 FileAccess/DirAccess；测试用内存/临时目录与冻结时钟），不依赖墙钟或真实杀进程。断点：预检 / W1 写后 / flush-close 后 / W2 rename 后 / W3 rename 后；每个断点模拟 kill 后用新 `SaveStore` 启动并断言恢复结果。用只读目录或注入失败创造 `io_error`（断言 mode 未变），用固定 dt 推 0.5/2.0 s 计时器。测试断言文件字节与状态都相符，不只查返回值。

16. **明确不在本 ADR。** 不做防篡改、不做断电安全（无 fsync，见 Risks）、不做 Android/Web 存储后端（ADR-0013）、不做云端同步/多设备冲突、不实现星级/结果公式（#11）、不把切片 SaveStore 当正式实现。


## Alternatives Considered

### Alternative 1: 直接覆盖 `sim.save`，或切片的「写 tmp → 一次 rename」

- **Description:** 序列化整份 doc，直接写 `sim.save`；或写 `sim.tmp` 后只做一次 `DirAccess.rename_absolute(tmp, save)`（当前切片 `_persist` 的做法）。
- **Pros:** 最少代码、最少文件；单次 rename 在 POSIX 语义上通常是原子的。
- **Cons:** 没有上一份好档可供恢复；写到一半被杀可只剩截断的 main；单次 rename 没有 W2 备份轮换；遗留 tmp 与新 tmp 无法区分，也没有 isolation/优先级规则；下一份写会覆盖损坏 main 之上的唯一线索。
- **Estimated Effort:** 低（约本决定的 0.2×）。
- **Rejection Reason:** 不满足 #12 R3/R4 的 W1–W3、main 有效性与 bak 恢复；切片明确是 `VERTICAL SLICE - NOT FOR PRODUCTION`，不能当生产实现。

### Alternative 2: 双槽轮换（A/B 两份完整存档 + generation 指针）

- **Description:** 每次写到非活动槽，成功后更新一个小指针文件指向最新代；启动检查两槽的 generation/checksum 取最新有效者。
- **Pros:** 天然保留上一代；不必在覆盖 main 前先 rename 它。
- **Cons:** 引入 GDD 未批准的指针文件与 generation 概念；指针本身的更新仍要原子性并有自己的损坏恢复；文件名、启动优先级与 #12 R3/R4 的恢复表不一致，测试与玩家支持文档都要重写。
- **Estimated Effort:** 中（约 1.2×）。
- **Rejection Reason:** 已批准 GDD 固定了 `sim.save`/`sim.tmp`/`sim.bak` 和恢复顺序；要换存储形态须先改 GDD。

### Alternative 3: 追加日志（WAL）+ 定期压缩

- **Description:** 把 accept/finalize/最佳局/图鉴等作为事件 append 到日志，启动重放；日志膨胀后压缩成整档。
- **Pros:** 单次写入延迟低、理论上可保留历史、少写整份文档。
- **Cons:** 与 R1 的“唯一进度对象、整份快照”和 R2 的有限写点冲突；需要重放、重复过滤、压缩与日志截断的全套恢复语义；日志无界膨胀，崩溃在压缩中间还会引入第二种 WAL 状态。
- **Estimated Effort:** 高（约 2× 以上）。
- **Rejection Reason:** 对很小的 v1 文档收益不足，却引入超出 GDD 的状态机；本 ADR 以整份文档为核心。

### Alternative 4: 信任引擎 `JSON.stringify`/`parse_string`，对原始文本算 CRC

- **Description:** `JSON.stringify(doc)` 作为落盘文本，读回时 `JSON.parse_string`，对外层文本或字段直接 CRC。
- **Pros:** 代码最短；无需自写编码器。
- **Cons:** 4.7.1 探针显示 `parse_string` 接受尾逗号、原始换行、前导零、`1.`、U+0001 与重复键，数字一律 float；`stringify` 虽排序键但会输出 `3.0`、原样输出控制字符、默认精度损失。原始文本 CRC 只证明字节没变，不能从 body 复算 canonical checksum，也无法区分不同编码的同一文档。
- **Estimated Effort:** 低（约 0.4×）。
- **Rejection Reason:** 不满足 F3「键排序、无空白、UTF-8 的 canonical」与严格有效性；格式化与整数规范化必须自立一套 codec。

### Alternative 5: SQLite / ConfigFile 作为存档主体

- **Description:** 用 SQLite（需额外插件/依赖）或引擎 ConfigFile 保存进度表；靠数据库事务或 ConfigFile 的保存机制。
- **Pros:** 可能省去手工 W1–W3；查询/单字段更新方便。
- **Cons:** 需新增依赖并改变 GDD 的 v1 JSON 文档形状与文件名；`ConfigFile` 用于设置（R10）而非校验和/恢复表，引擎参考没有它的崩溃原子性保证；迁移与全部测试要围绕另一套语义重写。
- **Estimated Effort:** 高（约 2×）。
- **Rejection Reason:** 与 architecture 的 `sim.save` JSON 契约和 #12 结构不符；仅保留 ConfigFile 给 `settings.cfg`。

### Alternative 6: 后台线程异步写（队列）

- **Description:** 主线程只把 dirty/待写快照入队，worker 线程按相同 W1–W3 落盘；UI 不等待写盘。
- **Pros:** 可能降低高延迟存储上的帧抖动。
- **Cons:** 需处理退出/切后台的队列顺序、accept/finalize 的立即写、读取时的内存/磁盘一致性、线程安全与测试确定性；MVP 架构 §6.4 明确是单主线程同步小文档。写入顺序仍是同一套 W1–W3，收益必须由 profile 证明。
- **Estimated Effort:** 高（约 1.8×）。
- **Rejection Reason:** 当前没有测得阻塞预算；可在不改变本 ADR 可见顺序的前提下后补，先保持同步。

## Consequences

### Positive

- 崩溃/被杀时虽然可能丢最后一次未写盘的改动，但不会把截断或校验不匹配的文档当作有效进度；有效 main 优先，损坏 main 先隔离，上一份好 bak 可恢复。
- `pending` + `last_finalized_win` 让跨会话的胜局结算恰好一次，重复 finalize/重复启动不会重复加 `stats.wins`。
- 版本门禁阻止旧代码把新版本档当损坏回退；迁移链有固定顺序、只增字段，旧进度可保留。
- I/O 失败不阻断游玩，也不假装是只读；重试成功后的 `write_recovered` 给 UI 一个清楚的退出条件。
- `settings.cfg` 与进度事务分离，清档或进度只读不会误删偏好；settings 仍可独立工作。
- 一个 owner 管全部写盘，端到端失败注入与恢复测试可以覆盖全部写点，不在每个调用点复制去抖/重试逻辑。

### Negative

- 每次 flush 至少有一次 canonical 编码、CRC、tmp 写、flush/close、验证与 rename（W2 通常再加一次 rename），比切片的一次写入更重；慢存储上可能出现帧抖动。
- 状态机与文件组合多（main/tmp/bak/corrupt/quarantine），实现和测试成本高；只有严格按顺序代码与失败注入测试才能保持正确。
- 进程被杀仍可能丢最多约 2 s 的普通 dirty 进度（去抖/强制的上限）；但 accept 的 pending 和 finalize 都是立即写。
- 无 fsync：断电可能留下文件系统层面的不一致，R3 已明确不保证；校验和能检出部分损坏但不能恢复未落盘数据。
- Android/Web 上 `FileAccess`/rename/flush/持久化的真实语义未知，平台就绪仍可能被 ADR-0013 的探针挡住。
- 隔离文件可能随多次损坏累积，GDD 没有清理策略；需要运维/支持说明或后续专门的清理决定。

### Neutral

- 顶层 `run_id` 每次启动变化；`pending`/`best_t_win`/`last_finalized_win` 会多带一个小对象，但对玩家不可见。
- 用户目录会同时出现 `sim.save`、`sim.tmp`、`sim.bak` 与隔离文件；支持文档需解释其存在。
- 当前实现是主线程同步写；以后改为异步只会改变实现调度，不改变事务顺序与验收。

## Risks

| 风险 | Probability | Impact | Mitigation / Verification |
|---|---|---|---|
| **Android/Web 存储语义未验证**：`FileAccess` 路径、rename/flush 持久性、容量与驱逐都未测；ADR-0013 仍是 Proposed。 | **高** | **高** | 发布前先做平台探针（app-private 路径、rename、flush、重启后文件仍在、容量行为），把结果记入引擎参考；本 ADR 不声称已支持 Android/Web。若平台不满足 W1–W3 语义，先更新 ADR 再实现。 |
| **断电无 fsync**：只保证进程崩溃/被杀；真实掉电可能让已 rename 的文件或目录元数据未落稳。 | 中 | 高 | R3 明确排除断电保证；对外不宣传断电安全。校验和 + main/tmp/bak 恢复减轻可检出的损坏；未来若需更强保证，按平台提供 fsync 能力再开新 ADR。 |
| **超出训练截止的 FileAccess/DirAccess 行为**：`flush`/`close` 是否真的写完缓冲、rename 目标存在时是否覆盖、copy 的语义与返回值，参考没有记载。 | **高** | **高** | 4.7.1 headless 探针实测上述调用与失败返回后才能标记；若 rename 不允许覆盖目标，需按探针结果设计等价序列并同步 ADR-0013。不要把文档中的 API 名当已验证。 |
| **canonical JSON 细节出错**（整数/浮点、字符串转义、控制字符、重复键、数字精度）。 | 中 | 中 | 使用自己的递归排序编码器与严格读入校验；固化 fixtures 覆盖非 ASCII、控制字符、U+0001、大整数、重复键、尾逗号、`1.`；校验“解析→规范化→再编码”一致。 |
| **恢复优先级写反**：顺手用有效 tmp 覆盖有效 main，或损坏 main 覆盖好 bak。 | 低 | 高 | 第 6 条表逐行写单元测试；特别断言 main 有效时 tmp 被删而不是被提升；assert 有效 main 绝不触发 tmp 路径。 |
| **pending 重复计数或漏计**：finalize 重放/重启/新 `run_id` 使用错误。 | 中 | 高 | 严格 `last_finalized_win` 比较在 `apply_main` 之前；永远用 `pending` 原 ref；测试重复 finalize、崩溃在 pending 与 W3 之间、跨会话重启。 |
| **I/O 失败被误当 READ_ONLY**（或反过来）：玩家被错误告知“更新导致只读”，或 I/O 失败后丢失重试。 | 中 | 中 | `mode` 只在 version 比较处设置；I/O 只发 `io_error`/`write_failed` 并保留 dirty；测试磁盘只读但 version 正常时必须仍可重试。 |
| **W2 后 rename 失败**：内存看到 main 缺失，若直接重试可能用 W2 挤掉好 bak。 | 中 | 中 | 失败后的下一次写先 preflight：main 缺失就按 R4 用有效 tmp 提升；有测试覆盖 W2 成功 W3 失败后的重试。 |
| **切片的 SaveStore 被误当生产实现**：99 行实现无 checksum/pending/备份，接入后静默丢要求。 | 中 | 高 | 迁移计划强制替换；review/grep 检查切片路径与 `VERTICAL SLICE` 标记；切片报告明确 #12 未做，story 验收以本 ADR 指标为准。 |
| **隔离文件累积**（反复损坏/测试残留）。 | 中 | 低 | 不自动删除（GDD 未授权）；用 UTC 名称避免覆盖；测试验证有上限样例，支持文档说明。后续若要清理，先补策略。 |


## GDD Requirements Addressed

| GDD Document | System | Requirement | How This ADR Satisfies It |
|---|---|---|---|
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R1–R2：唯一进度对象、写点枚举、整份快照、只读禁写 | `SaveStore` 唯一 owner/写者；只有 R2 的写点触发；`SaveView` 深拷贝；不合法写入方式没有接口。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R3：W1→W2→W3、main 有效才轮换、失败保留 tmp 与 bak | 指南第 5 条（预检、W1–W3、失败语义）；AC-5.2。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R4：启动 main→tmp→bak→default、隔离；新版本不走损坏回退 | 指南第 6 条恢复表；AC-5.3、5.4、5.5。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R5：版本单调、`migrate[n]` 链、只增字段 | 指南第 7 条；AC-5.5。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R6：`levels[id]` 整条最佳局比较（星→used→won_at→旧） | 指南第 9 条；AC-5.6。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R7–R9：图鉴、永久虚弱、每日的 v1 字段与默认值；`DAILY_RETENTION=7` | 指南第 2 条 schema；默认档；不删除/重命名已有字段。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R10/R10b/R11：设置独立、清档、购买 v2 才存在 | 指南第 12 条；`settings.cfg` 只由 `SettingsStore` 写；清档走默认档且不动设置。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R12：checksum 仅防损坏 | 指南第 3 条；不引入签名/反篡改。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R13 + F4：`pending`、`last_finalized_win`、accept/finalize/启动补账幂等 | 指南第 8 条；AC-5.7。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R14 + F5：每 60s 记账、`flush_playtime` 整秒 | 指南第 13 条；AC-5.9。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | R15：`READ_ONLY` 与 I/O 失败不同；`write_failed` / `write_recovered` | 指南第 11 条；AC-5.10。 |
| `design/gdd/save-and-data-safety.md` | Save & Data Safety (#12) | F1/F2/F3：去抖、迁移、canonical CRC32 | 指南第 3、7、10 条；AC-5.5、5.8、5.11。 |
| `design/gdd/stars-and-results.md` | Stars & Results (#11) | R6/R7/R9/R12/R13：accept/finalize 时点、跨会话幂等、整条记录、清失败记录先于 accept | 指南第 14 条接线；`SaveStore` 不重算星；#11 不重试、由 SaveStore 账本补偿。 |
| `design/gdd/fail-and-restore.md` | Fail & Restore (#10) | FailRecord 不落盘；无 `stats.falls`；不写 sick_permanent | v1 schema 无 `stats.falls`；指南第 14 条：`clear_fail_record` 仅在内存且先于 accept；无 #10 写入口。 |
| `design/gdd/hud-and-results.md` | HUD & Results (#13) | R11/R15/R16：长按清档、每帧时长、只读条与 I/O toast | 指南第 11–14 条：`clear_progress()`、`add_playtime`/`flush_playtime`；`mode` 与 `write_failed`/`write_recovered` 供 #13 读取，不读 pending。 |

**GDD sync check（2026-12-21）**：核对 4 份 Approved GDD——`design/gdd/save-and-data-safety.md`（权威）、`design/gdd/stars-and-results.md`、`design/gdd/fail-and-restore.md`、`design/gdd/hud-and-results.md` 的相关读取点。#10「FailRecord 不落盘、无 `stats.falls`、不写 sick_permanent」、#11「accept/finalize 时点、跨会话幂等、整条最佳局、清 fail record 先于 accept」、#13「长按清档、每帧时长、只读条/I/O toast」与 #12 一致；**0 冲突，4 份 GDD 未修改**。

## Performance Implications

| Metric | Before | Expected After | Budget |
|---|---|---|---|
| CPU — frame path | 切片每次写盘同步 JSON + 一次 rename，未测 | `mark_dirty` 为 O(1)；canonical/CRC 只在 flush 时做；去抖把连续 dirty 合并 | 无 GDD 数值预算；建议 gate：flush p95 < 8 ms（120 Hz 的一帧，**未测候选**） |
| CPU — flush | 未测 | 1 次 canonical + CRC + W1 写；通常再 1 次 W2 rename + 1 次 W3 rename；accept 遇到旧 pending 时同帧 2 次整档写 | 同上；实测超限须记录并回到 GDD/性能决定，不能默认为 PASS |
| Memory | 1 份 doc，未测 | 1 份 doc + 一份 `SaveView` 深拷贝 + flush 期间序列化字符串 | 待测；候选目标 < 256 KB（v1 小文档） |
| Load time | 单次 JSON.parse，未测 | 通常读 1 份 main，最坏读 3 份候选 + CRC + 迁移；启动 UI 之前完成 | 待测；候选 < 50 ms（desktop；Android/Web 未验证） |
| Network | 0 | 0（无网络写入） | 0 |

- 上述“Expected After”是设计预期，不是实测结果；GDD 没有给数值预算，`architecture.md` 的 Q10 也记录未测。先以候选值做 gate，在 `/perf-profile` / `/test-setup` 里量，不能把手算数字写成已达成。
- 写盘频率由 F1 有界：普通 dirty 在 0.5 s 静默后合并，自首脏最长 2.0 s；示例 0.2 s 两胜 = 1 次写、t=0/4/8 s 三胜 = 3 次写。accept/finalize/退出/清档/补账是立即写，不受去抖限制。
- #13 每帧 `add_playtime` 仅浮点加法；只有跨 60 s 才 `mark_dirty` 并最终触发一次 flush。保存调用是同步的（MVP，单主线程）；本 ADR 不引入 worker，未来若异步不得改变可见顺序。

## Migration Plan

1. **冻结切片，不导入其数据。** `godot/scripts/persistence/save_store.gd` 当前 99 行 `VERTICAL SLICE - NOT FOR PRODUCTION` 实现只作 first-playable 测试资产保留；它的 `user://monkeymoon_first_playable_save.json` 与 `{version:1, levels:{}}` 不是生产 v1 档，**不迁移、不当作缺字段的 v1 导入**。实现 story 用正式的 `persistence/save_store.gd` 替换切片实现，并让三关场景改接正式 SaveStore（或保留切片为明确的测试 fixture）；在替换前切片代码不得被其它系统 import。
2. **先落地 `persistence/codec.gd` 与 fixtures。** canonical 编码、`crc32:`、严格读入/整数规范化、v1 默认档、`migrate[n]` 空表与 `CURRENT_VERSION=1`，加单元测试（含 4.7.1 JSON 探针里发现的宽松输入）。没有 codec 通过前不写 SaveStore。
3. **实现 SaveStore 核心。** `load_or_recover`、validity、恢复表、W1–W3、dirty/计时器、`flush`、`mode`、信号；先以受控的测试文件端口实现，逐断点复现 W1/W2/W3 kill 与隔离。
4. **补齐 R13/R14。** `run_id` 生成、`pending`/`last_finalized_win`、accept/finalize/启动补账幂等、坏 pending 分支、`add_playtime`/`flush_playtime`、`clear_progress`。
5. **接调用点。** #11 的判胜帧与 `WIN_FX_DONE` 前 finalize、#10 的 `clear_fail_record` 先于 accept；#13 清档/时长/只读条；#2/#7 图鉴首见、#14 永久虚弱、daily 的 `mark_dirty`；只读与 I/O 的 UI 状态。禁止任何旁路写入。
6. **引擎探针与平台门禁。** 先在 4.7.1 headless 实测 `FileAccess`/`DirAccess` 的写、flush/close、rename（目标存在）、copy、失败返回与 `user://`；结果写入引擎参考并回填本 ADR 的 Verification Required。Android/Web 归 ADR-0013，未通过前不标平台就绪。
7. **完成标准。** 第 Validation Criteria 的检查项都有自动化或可复现证据；更新切片报告/架构时明确“完整 #12 已实现”的范围；由主代理负责 registry/状态迁移，本 ADR 的作者不修改其它文件。将来 v2 只有经 GDD 变更才加 `migrate[1]`，不接受“先写新字段再说”。

**Rollback plan.** 回滚到切片只能在生产 v1 档从未写出之前发生；若已有生产 `sim.save`，回滚后的切片代码不得读写它（切片不识别 checksum/pending，写回会丢字段）。回滚用上一版构建加保留的备份副本，不删除已产生的 `sim.save`/`sim.bak`/`sim.corrupt-*`；若已出现 `version > code`，旧代码只可按 R4 走 READ_ONLY。实现阶段用单 story/可回退的提交边界，回滚不改 GDD。

## Validation Criteria

- [ ] **AC-5.1（唯一写者与 schema）** 代码审查/grep 断言只有 `godot/scripts/persistence/save_store.gd` 读写 `sim.*`；`settings_store.gd` 只碰 `settings.cfg`；除 R2 写点外无 FileAccess 写这些文件名；首启默认档逐字段等于第 2 条，且无 `act_unlocked`、`stats.falls`。
- [ ] **AC-5.2（W1/W2/W3 被杀）** 在 W1 后/W2 前中断 → 启动用旧 main 并删 tmp；W2 后/W3 前中断 → 启动提升有效 tmp、旧 bak 仍在；W3 后中断 → 新 main、bak 是上一份好档。任一中断都不接受截断/checksum 不匹配的文档。
- [ ] **AC-5.3（main 优先）** main 有效且另外存在有效 tmp 时选 main 并删 tmp；绝不提升 tmp。
- [ ] **AC-5.4（损坏恢复与隔离）** main checksum 坏、无 tmp、bak 有效 → 隔离 main 后 **copy** bak→main，bak 仍在；main+bak+tmp 全坏或缺失 → 默认 v1，main 进 `.corrupt-<ts>`、坏 bak 进 `.corrupt-bak-<ts>`、坏 tmp 删除；main 损坏后下一次写盘先隔离、绝不覆盖好 bak。
- [ ] **AC-5.5（版本门禁）** 合成 `version=2` + 当前 code 1 + 有 pending → 加载后 `READ_ONLY`，不迁移、不补账、pending 未清、写操作返回 `read_only`、sim.* 字节不变；不把新版本当损坏回退。合成的 v1→v2 迁移链按序执行、旧 3★ 最佳局/图鉴保留、仅增默认字段、经 R3 写回。
- [ ] **AC-5.6（整条最佳局）** 3★/used=2 后 used=4 再胜 → `best_stars=3`、`best_used=2`，其余最佳字段不动，`stats.wins` +1；同星 used=1 的更晚 `won_at` → 整条替换（`best_used=1`、该局 `best_won_at`/`best_decoy_used`/`best_t_win`）；同星同 used 时更早 `won_at` 胜出、完全相等保留旧条；`best_t_win.run_id` 始终来自 pending 原 ref，不是当前 run_id。
- [ ] **AC-5.7（pending 与幂等）** 判胜帧 `accept_win` 立即整档写（无去抖）；同 key 重发 → `duplicate` 不写；有旧 pending → 先补账成功才接新；kill 后重启 pending 恰好补账一次（wins +1、levels 更新、pending=null）；`last_finalized_win == key` 只清 pending 不加 wins；坏 pending 不 apply；finalize 与启动补账都用 pending 原 ref，且 win 变更同一次整档写。
- [ ] **AC-5.8（去抖/强制 flush）** 0.2 s 内两次 `mark_dirty` → 0.5 s 静默后 1 次写；t=0/4/8 s 三胜 → 3 次写；首次 dirty 起 ≤2.0 s 必 flush；退出/切后台、清档、accept、finalize、启动补账立即 flush；成功后清 dirty，失败后保留并由 F1 重试。
- [ ] **AC-5.9（游玩时长）** acc=59.9 时 add_playtime(0.2) → `stats.playtime_s` +60、acc=0.1 并 `mark_dirty`；退出时 acc=2.6 → +2、acc=0（余数丢弃）；暂停/菜单/结算不调用；READ_ONLY 不累计不写；acc 从不落盘。
- [ ] **AC-5.10（READ_ONLY ≠ I/O 失败）** 模拟目录只读/无权限时 mode 不变、返回 `io_error`、dirty 保留、仍可玩；`write_failed` 只发一次，随后一次成功保存发 `write_recovered` 一次；READ_ONLY 下 accept/finalize/clear/mark_dirty/flush/playtime 均不写且 pending 不变；settings 不因进度 READ_ONLY 被禁用。
- [ ] **AC-5.11（canonical 与校验和）** 写出 body 递归键排序、无空白、UTF-8、整数正确（不是 `3.0`）；对去 checksum 的 canonical body 复算 CRC32 得 `crc32:xxxxxxxx`；改任意字节 → 校验失败走恢复；`JSON.parse_string` 的尾逗号、重复键、`1.`、原始 U+0001 等输入不得被当作有效档。
- [ ] **AC-5.12（设置与清档）** `SettingsStore` 只写 `settings.cfg`、不经 W1–W3；进度 READ_ONLY 不禁用设置；READ_WRITE 清档写默认档（`pending=null`、`last_finalized_win=null`）且不改 `settings.cfg`；READ_ONLY 清档返回 `read_only` 且盘不变；v1 不创建 `purchases.cfg`。
- [ ] **AC-5.13（启动顺序）** UI 只在 `load_or_recover` 返回后；恢复、版本门禁、迁移、pending 补账都在 UI/`start_level` 之前完成，并有顺序断言。
- [ ] **AC-5.14（引擎探针门禁）** 4.7.1 headless 已记录 `FileAccess` 写/读回/`flush`+`close`、rename（含目标存在）、copy、缺源/无权限的返回与 `user://` 路径结果；通过前不把平台存储标为支持；Android/Web 的验证记在 ADR-0013，未通过不宣称就绪。
- [ ] **AC-5.15（GDD AC 对照）** `design/gdd/save-and-data-safety.md` 的 16 条 Acceptance Criteria（lines 239–254）逐条有自动化或可复现验证对应，且不改阈值/公式/字段名；验证报告明确写出哪些是 headless 证据、哪些仍是 NOT ASSESSED。

## Related

- `docs/architecture/architecture.md` — Persistence 层、`SaveStore`/`codec`/`SettingsStore`、§6.3–6.4、Q5（平台存储未验证）与 Q10（性能预算未测）；本 ADR 把该层的 SaveStore 行具体化。
- `docs/architecture/adr-0001-fixed-tick-attempt-runtime-and-ordered-dispatch.md`（Accepted，FrameRef 的固定 tick 帧号）、`docs/architecture/adr-0002-authoritative-state-ownership-and-immutable-snapshots.md`（Accepted，模块边界与不可变视图/数据所有权）。
- ADR-0009（Proposed，测试架构）与 ADR-0013（Proposed，Android/Web 存储语义）——**不是**本 ADR 的 Depends On；本 ADR 为它们提供失败注入、恢复表与平台不变量。
- `design/gdd/save-and-data-safety.md`（Approved，权威）：R1–R15、F1–F5、Acceptance Criteria；`design/gdd/stars-and-results.md`、`fail-and-restore.md`、`hud-and-results.md` 的读取点。
- `docs/engine-reference/godot/VERSION.md`、`docs/engine-reference/godot/probes/4.7.1/RESULTS.md` — 版本与 JSON 探针证据；FileAccess/DirAccess 探针尚待补。
- `godot/scripts/persistence/save_store.gd`（99 行切片，`VERTICAL SLICE - NOT FOR PRODUCTION`）与 `production/reports/first-playable-slice-2026-12-21.md` — 只能证明切片闭环；不构成本 ADR 的实现。
- ADR-0003（Accepted）的架构/接口/Validation 写法是本文件格式参照。

