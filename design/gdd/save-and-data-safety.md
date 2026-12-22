# 存档与数据安全（Save & Data Integrity）

> **Implements Pillar**: Pillar 2（失败也是演出）、Pillar 3（30 秒一局的节奏）

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Source**: `docs/game-design/02-设计方案.md` §5.8.1/§11.2/§12.2、`docs/game-design/03-Godot技术方案.md` §10（`SaveData` 骨架，本文件取代其字段口径）、`design/gdd/systems-index.md`（系统 #12）
> **Revision (2026-12-21)**: lead lean 自查修订（未经专家代理复核）：补崩溃恢复表（main 缺失时 tmp 可恢复）、`last_finalized_win` 与 pending 清账谓词、只读阻断写入、60s 游玩检查点、每日最佳单条与稳定猴 id；`run_id` 改由每次 `SaveStore` 初始化生成。

## Overview

只有一处需要绝对可靠：**玩家来过一次的证据**。三星、图鉴首见、体检揭示的永久标记、每日挑战成绩——这些一旦丢，玩家就再也不想回来。

本系统把“存档”定义成三层：**内存真值**（运行期唯一事实来源）→ **落盘快照**（原子写 + 备份）→ **启动校验/恢复/迁移**（损坏可恢复、版本可前进）。不碰反作弊、不存个人身份信息。

## Player Fantasy

不存在的界面。玩家永远不该看到“存档中”——只该在下次打开时发现：咦，我上次 3★ 还在，那只生病的小猴子还带着标记（`02 §5.8.1` 的“体检后转永久”）。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **内存真值 → 落盘快照** | 运行期 `SaveStore` 是唯一可读写的进度对象；任何写盘都是它的整份序列化，没有“部分字段单独写盘”。 |
| R2 | **写入点（枚举，唯一）** | ① 主线判胜帧：同步写 `pending`（R13）② 主线 `finalize_win` / 启动 pending 补账：写 `levels`（R6 整条取优）与 `stats.wins` ③ 图鉴首见 ④ **通关或退出本关时**写永久虚弱标记（揭示发生在局内，R8）⑤ **每日挑战完成且获胜**写 `daily.days`/`streak`（R9）⑥ 设置变更（写 `settings.cfg`，R10）⑦ 退出到主菜单/切后台 ⑧ 首启建档 ⑨ 损坏恢复后重建 ⑩ 每 60s 游玩时间检查点（R14）⑪ 清档重建（R11）。除此之外不写进度文件。**只读模式（R4/R15）禁止 ①–⑤、⑦–⑪ 中一切对 `sim.save/.tmp/.bak` 的写**；`settings.cfg` 是独立文件。 |
| R3 | **原子写序列（顺序固定）** | W1：`写 sim.tmp → flush+close`；W2：`rename(sim.save → sim.bak)`；W3：`rename(sim.tmp → sim.save)`。W2 前校验 main：有效才轮换，**无效则改名为 `sim.corrupt-<ts>`，不覆盖 `.bak`**；无 main（首启）跳过 W2。任一步失败都保留 tmp 与最后一个好备份。**保证范围**：崩溃/被杀不会接受半份文件，main 在 W2–W3 之间缺失时由 W1 的完整 tmp 恢复（R4 表）；**断电不保证**（GDScript 无 fsync，需 OS 级支持，列为已知限制）。 |
| R4 | **启动判定顺序（固定）** | 先校验 main：有效 → 载入 main，删除残留 tmp。main 缺失/无效 → 按下方**启动恢复表**：有效 tmp 优先提升，其次有效 bak，全部无效才默认档；坏文件改名 `sim.corrupt-<ts>`（`.bak` 坏则 `sim.corrupt-bak-<ts>`）保留。取得有效文档后才分派 `version`：**版本 > 代码** → `READ_ONLY`（可玩不写；不迁移、不清 pending）；**版本 < 代码** → 迁移链（R5）；**版本相等** → 继续。非只读时，迁移后、把 UI 暴露给玩家前执行 R13 pending 补账。**新版本绝不走“损坏→回退旧档”路径**。 |
| R5 | **版本迁移** | `version` 单调递增；迁移函数表 `migrate[n] : (old) → (old+1)`；升级后**只增字段、不删不重命名**。未知更高版本只读（R4）。迁移落盘用 R3 正常写。 |
| R6 | **最佳星与最佳局同源** | `levels[id] = { best_stars, best_used, best_decoy_used, best_won_at, best_t_win }`，整条一起取“星更高”那局（`#11 R9`）；**星相同时取 `used` 更少（更省）的那局**，再相同才取 `best_won_at`（UTC ISO-8601 毫秒）更早者，仍相同保留旧条。`best_t_win = {run_id, frame}`（`frame = #11 ResultRecord.t_win`）；`run_id` 只作幂等键，不用于排序。比较是整条 record：`best_used`/`best_decoy_used`/`best_won_at`/`best_t_win` 都取同一条胜局，**绝不**把不同局的 `best_used` 与 `best_won_at` 拼接；同星更低 used 的重玩可以刷新 `best_used`，这才是“最佳用猴数”。迁移/导入不得降级。 |
| R7 | **图鉴首见** | `dex_seen[kind] = true` 一旦置位不清除；首见时间戳可缺省（图鉴排序用，缺失按 id 排）。 |
| R8 | **永久虚弱标记（猴粒度）** | `sick_permanent[level_id] = [monkey_id, ...]`。`monkey_id` **只用 `#6` 的稳定 `pool[].id`**（如 `normal#1`、`longtail#2`，按 pool 顺序生成，`#6` 行 71），不用会随重排变化的 `m_*`。触发：该猴**受力暴露**（`#14 F4`）→ 本关内标记；**通关或退出本关**后由本系统转永久并落盘（R8 自写，监听 `#14 SickRevealed` 收集本关已揭示集合；不是 `#10` 的写盘动作）。它不改 `#2` 数据模型，只让 `#14` 知道画在哪只猴上。**MVP 边界**：#14 F4（Vertical Slice）未运行时没有 `SickRevealed`，MVP 内 `sick_permanent` 不产生条目（字段/默认值 `{}` 保留，等 #14 接线后启用）。 |
| R9 | **每日挑战本地记录** | `daily = { days: [{date, seed, level_id, results: [{used, time_ms, decoy_used}]}], streak }`；`level_id` 为当日首次进入时冻结的关卡（`#19 R2`）；`days` 按 `DAILY_RETENTION` 裁剪（保最新 7 天，**保留期只有这一个旋钮**）；`streak`：连续有 `results` 的日 +1，断一天清零。`results` 每日最多 1 条、只留最佳（先比 `used` 少，再比 `time_ms` 短，平手保留旧值；`#19 R8`）；`stars` 不落盘。每日超时/中途退出不增记录；不碰 `levels`/`pending`。 |
| R10 | **设置归 #12 的 `SettingsStore`** | `settings.cfg` 的键：`audio.master/music/sfx/ui/ambience`（音量 0–1 与 mute）、`haptics.enabled`、`graphics.quality`、`lang`；**v2 扩展键**：`ads_day`、`ads_attempted_today`、`ads_watched_today`、`pending_ad_reward`、`skin_trial_end`（均为字符串/整数，缺省安全）。与进度文件分离；`#13` 只调 `SettingsStore.get/set`，不直接碰文件。清进度不影响设置。 |
| R10b | **权益文件独立（v2 用）** | 内购权益写 `purchases.cfg`（与 `settings.cfg` 同目录、同 `ConfigFile` 实现），不放进 `sim.save`：清进度（R11）不删权益；v1 该文件不存在（零商业化，`#20 R1`）。写入点仅 ①购买成功 ②恢复购买；`#20` 只读 `has_purchase(id)`。 |
| R11 | **清档 = 长按确认 + 全量重建** | 暂停菜单的“清除进度”需长按确认（`#13 R9` 的暂停菜单）；清档后写默认存档（本文件《默认档》表，含 `pending = null`、`last_finalized_win = null`），不删设置文件。只读模式下拒绝清档（不改写文件，`#13 R16`）。 |
| R12 | **防篡改不在范围** | 单人游戏；仅做 `checksum` 完整性校验（防损坏，不防修改）。匿名统计（v2，归 `#20`）仅发送玩家明示同意的计数。 |
| R13 | **pending 账本（判胜帧先落盘，finalize 幂等）** | `pending = {record, phase: "won", run_id, frame}`，`frame == record.t_win`。`accept_win(record)`：非只读时设 pending 并**立即整档保存**（不走去抖）；同键（`run_id+frame`）重复 → 返回 duplicate、不重写；有其它 pending → 先补账那笔，成功后才接受新笔。`finalize_win(record)` 与启动补账：若 `last_finalized_win == key` 则只清 pending；否则按 `R13 F4` 应用一次（写 `levels` + `stats.wins + 1` + `last_finalized_win = key`），再清 pending；这些变更在同一次整档原子写里提交。只读下 `accept_win/finalize_win` 返回 read_only，pending 保持原值。 |
| R14 | **游玩时长记账** | 运行期浮点 `playtime_acc`（不落盘）；`#13 R15` 每帧只在“对局中（含 `#10` 归位）”调 `add_playtime(dt)`，暂停/后台/判胜后/结算/菜单不计。`acc` 每累计到 60s：`n = floor(acc); stats.playtime_s += n; acc -= n; mark_dirty()`。`flush_playtime()` 在退出/切后台时把 `floor(acc)` 并入 `stats.playtime_s`，余数丢弃并清零。只读下不累加、不 mark_dirty、不写盘。 |
| R15 | **只读与 I/O 失败是两种状态** | `SaveStore.mode = READ_WRITE | READ_ONLY`：`READ_ONLY` 只在 `version > 代码` 时置位（R4），此时 R2 的进度写全部被拒（返回 `read_only`），**不清 pending、不执行补账**，内存进度仍可玩但不保证保留。磁盘只读/无权限属于 I/O 失败：不切换语义模式，不停游戏，保留脏数据由 F1 重试；`write_failed` 只提示一次（`#13 R16`），后续一次成功保存后发 `write_recovered`。 |

### 启动恢复表（R3/R4 展开）

| 磁盘现场（按优先级判定） | 启动采用 | 动作 |
|---|---|---|
| main 存在且校验有效 | main | 删除残留 `sim.tmp`；进入 R4 的 version 分派 |
| main 缺失/无效，`sim.tmp` 存且校验有效 | tmp（W1 已完成的新完整档） | main 若存在先改名 `sim.corrupt-<ts>`；`rename(tmp→main)` 后载入；保留 `.bak` |
| main 缺失/无效，有效 tmp 不存在，`sim.bak` 校验有效 | bak | main 若存在先改名 `.corrupt-<ts>`；把 bak 完整复制为 main（**不移动/不覆盖 bak**），载入 |
| main/tmp/bak 均无效或皆不存在 | 新建默认档 | main 存在则改名 `.corrupt-<ts>`，坏 bak 改名 `.corrupt-bak-<ts>`（保留）；坏 tmp 删除；写新默认 main |

- **W1 完成前被杀**：main 仍是旧完整档 → 采用 main、删 tmp，丢本次未提交写。**W1 后、W2 前**：main 有效 → 采用 main、删 tmp（同前）。**W2 后、W3 前**：main 缺失、tmp 为新完整档 → 采用 tmp（上表第 2 行），旧 bak 保留。**W3 后**：main 已新、bak 为旧 → 采用 main。
- 写盘开始前先校验 main；若 main 无效，先按本表恢复，**绝不拿坏 main 去覆盖好 bak**。恢复完成后的下一次正常写盘才按 R3 轮换。
- 任何时刻若 main 有效且还有 tmp，**不用 tmp**；tmp 只是未完成事务的残留。

### 存档结构（v1）

```jsonc
{
  "version": 1,
  "checksum": "crc32:7f3a9b21",
  "run_id": "2026-12-21T11:20:05.123Z-8f2a",
  "levels": {
    "A1-05": { "best_stars": 3, "best_used": 3, "best_decoy_used": 0, "best_won_at": "2026-12-20T13:20:05.123Z", "best_t_win": { "run_id": "2026-12-20T09:15:42.104Z-3c9a", "frame": 8412 } }
  },
  "pending": { "record": { "level_id": "A1-06", "act": 1, "stars": 2, "used": 4, "decoy_used": 0, "t_win": 9320, "won_at": "2026-12-21T11:21:02.500Z" }, "phase": "won", "run_id": "2026-12-21T11:20:05.123Z-8f2a", "frame": 9320 },
  "last_finalized_win": { "run_id": "2026-12-20T09:15:42.104Z-3c9a", "frame": 8412 },
  "dex_seen": { "normal": true, "longtail": true },
  "sick_permanent": { "A1-06": ["normal#3", "longtail#2"] },
  "daily": { "days": [ { "date": "2026-12-20", "seed": 20797, "level_id": "A1-07", "results": [ { "used": 4, "time_ms": 38200, "decoy_used": 0 } ] } ], "streak": 4 },
  "stats": { "wins": 24, "playtime_s": 4820 },
  "consent": { "anonymous_stats": false }
}
```

- 关卡键 = `level.id`（`#6 R1`/`D9`，形如 `A1-05`，三处一致）。**无 `act_unlocked`**：解锁由 `#18` 从 `levels` 纯推导（单一真值）。
- `best_t_win` 用 `FrameRef {run_id, frame}`（跨会话可比），不用裸帧号（重启归零会撞键）；`frame` 来自 `#11 ResultRecord.t_win`。`run_id` 每次 `SaveStore` 初始化新生成：UTC 毫秒时间 + `-` + 4 位十六进制随机数；不读取旧档里的 `run_id` 作当前会话 ID，不使用排序。示例中的 pending 与顶层 `run_id` 属于当前会话，`best_t_win`/`last_finalized_win` 可属于旧会话。
- `pending` 的 `record` 是 `#11 ResultRecord`（含 `won_at`）；`phase` 目前只有 `"won"`；`run_id` + `frame` 是该 pending 的幂等键。`last_finalized_win` 是最近一次已写入 `stats.wins` 的主线判胜键（`FrameRef`），无记录时为 `null`。
- `stats.falls` **不存**（`#10 R11` 失败不落盘）；`playtime_s` 为整数秒、由 `#13 R15` 驱动（R14：每 60s 检查点 + 退出/切后台 flush，`playtime_acc` 不落盘）。

### 读写时机（谁在写）

| 时机 | 谁触发 | 写什么 |
|---|---|---|
| 主线判胜帧 | `#11` → `SaveStore.accept_win(record)` | `pending`（同步写，R13） |
| 主线结算 finalize | `#11` → `SaveStore.finalize_win(record)` | `levels[id]`（R6 整条）、`stats.wins`、`last_finalized_win`、清 `pending` |
| 启动 pending 补账 | 本系统（R4 之后） | 同上；仅当非只读 |
| 图鉴首见 | `#2`/`#7` | `dex_seen` |
| 主线通关或退出本关，转永久虚弱 | 本系统（`#12 R8` 自写） | `sick_permanent[id] = [monkey_id, ...]`（`#6` 稳定 id；仅追加本关已由 `#14 SickRevealed` 揭示的 id，去重，集合同样顺序落盘） |
| 每日挑战完成并获胜 | `#19` | `daily.days`/`streak`（R9） |
| 设置变更 | `#13` → `SettingsStore` | `settings.cfg` |
| 切后台/退出 | 本系统 | 整份快照（含 `flush_playtime()`，R14） |
| 每 60s 游玩检查点 | `#13 R15` → `add_playtime` | `stats.playtime_s`（`mark_dirty()`，R14） |
| 首启/损坏恢复/清档 | 本系统 | 默认档（R2 ⑧⑨⑪） |

- **单一写者（进度文件）**：只有 `SaveStore` 触碰 `sim.save`；其它系统调用 `mark_dirty(reason)` 合并写（F1）。`accept_win`（R13）是唯一同步写入口。`settings.cfg` 的唯一写者是 `SettingsStore`（R10）。
- **只读关闭写入**：`SaveStore.mode == READ_ONLY` 时，`mark_dirty`、F1 flush、`accept_win`、`finalize_win`、pending 补账、`flush_playtime` 的磁盘部分、清档全部 no-op/拒写；只在内存可玩。

### 默认档（首启/恢复，逐字段）

| 字段 | 默认 |
|---|---|
| `version` | `1` |
| `checksum` | 写入时计算 |
| `run_id` | 每次 `SaveStore` 初始化新生成（R13 说明的格式），写入时取当前值 |
| `levels` / `pending` / `last_finalized_win` / `sick_permanent` / `dex_seen` | `{}` / `null` / `null` / `{}` / `{}` |
| `daily` | `{ days: [], streak: 0 }` |
| `stats` | `{ wins: 0, playtime_s: 0 }` |
| `consent` | `{ anonymous_stats: false }`；v2 起扩为 `consent = {anonymous_stats, ads: {granted, ts, policy_version}}`（`#20 R7`，v1 不写 `ads`） |

## Formulas

### F1 写盘去抖（真去抖）

```
on mark_dirty: quiet_timer = SAVE_DEBOUNCE          # 0.5s
每帧: quiet_timer -= dt；if quiet_timer <= 0 且 dirty 非空 → flush()
最长延迟: 自首个 dirty 起 ≤ SAVE_MAX_WAIT(2.0s) 强制 flush
立即 flush（不看去抖）: 进 pending（R13）、退出/切后台、清档、启动补账
```

- 示例：3 关三星分别在 t=0、4、8s 达成 → 每次相隔 >0.5s，**各写一次**（3 次），不是合并成 1 次；“合并”只发生在同一 0.5s 窗口内的事件。
- 示例：0.2s 内连拿两星 → 1 次写盘。

### F2 迁移链

```
while save.version < CURRENT_VERSION: save = migrate[save.version](save); save.version += 1
```

- 示例：v1→v2 新增 `consent`（若 v1 未含）→ 补 `{anonymous_stats:false}`。迁移后字段缺省按默认表补齐（绝不删旧字段）。

### F3 校验和

```
checksum = "crc32:" + crc32(规范序列化(body_without_checksum))
规范序列化 = 键按字典序、无空白、UTF-8
写入顺序：body → checksum → 落盘
```

- 示例：`checksum` 不匹配 → 按 R4 恢复表走（tmp → bak → 默认档）。

### F4 pending 补账与幂等

```
key(ref) = (ref.run_id, ref.frame)

apply_main(record, ref):                              # 只写内存，随后与标记同一次 save()
    stats.wins += 1
    old = levels[record.level_id]
    if old == null or record.stars > old.best_stars
       or (record.stars == old.best_stars
           and (record.used < old.best_used
                or (record.used == old.best_used and record.won_at < old.best_won_at))):
        levels[record.level_id] = {best_stars: record.stars, best_used: record.used,
            best_decoy_used: record.decoy_used, best_won_at: record.won_at,
            best_t_win: {run_id: ref.run_id, frame: ref.frame}}

on startup after load/migrate:
    if mode == READ_ONLY or pending == null: return   # 只读不动磁盘/pending
    k = key({pending.run_id, pending.frame})
    if last_finalized_win == k: pending = null        # 已计过票：只清账
    else: apply_main(pending.record, {run_id: pending.run_id, frame: pending.frame}); last_finalized_win = k; pending = null
    save_now()
```

- `accept_win` 用 `this_run_id = SaveStore.run_id`（本会话初始化时生成）与 `record.t_win` 组成 `FrameRef`；`pending.frame = record.t_win`。`finalize_win` 走与启动补账相同的 `key`/`last_finalized_win` 判据。
- `apply_main(record, ref)` 的 `ref` 必须是该 pending 的 `{run_id, frame}`（来自 `pending.run_id`），不能拿当前会话的 `this_run_id` 重写历史 `best_t_win`；启动补账与 finalize 一律使用 pending 原 ref。
- 示例：判胜 05.0s 后崩溃（pending 已落盘、`last_finalized_win` 仍是更早一局）：重启时 `apply_main` 一次、`stats.wins +1`、清 pending、写 `last_finalized_win`；再次重启相同存档时 `pending == null`，不重计。
- 若 `last_finalized_win` 已等于 pending 的键（重放/重试留下的 pending）：**只**清 pending，绝不再加 `stats.wins` 或降级 `levels`。

### F5 游玩时长

```
add_playtime(dt):
    if mode == READ_ONLY: return                      # 只读：不 mark_dirty、不写盘
    playtime_acc += dt
    if playtime_acc >= PLAYTIME_CHECKPOINT_S:
        n = floor(playtime_acc); stats.playtime_s += n; playtime_acc -= n; mark_dirty()
flush_playtime():                                    # 退出/切后台
    if mode == READ_ONLY: return                     # 只读：不累计、不写盘
    n = floor(playtime_acc); stats.playtime_s += n; playtime_acc = 0
```

- 示例：`PLAYTIME_CHECKPOINT_S = 60`，连续游玩 60.25s → `playtime_s +60`、`acc=0.25`、一次 `mark_dirty`；随后 2.6s 退出 → 再并入 2 秒（余下 0.85s 丢弃）。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 写盘中进程被杀 | 按 R4 恢复表：W1 前/W1 后 W2 前用旧 main 并清 tmp；W2 后 W3 前 main 缺失时用有效 tmp；W3 后用新 main。不会接受校验失败的半份文件。 |
| 断电 | **不保证**（R3 已知限制）；最坏丢最后一次写盘，不出现被接受的部分 JSON。 |
| 主文件 JSON 截断 / checksum 不符 | 按 R4 恢复表：有效 tmp → 提升；否则有效 `.bak` → 复制为主（保 bak）；都失败 → 默认档 + `.corrupt-*`。 |
| 主文件损坏且存在好 `.bak` | R3 写前校验 main；坏 main 改名 `.corrupt-<ts>`，**不覆盖 `.bak`**。恢复时先看有效 tmp，再回 bak（R4 表）。 |
| 存档版本比代码新 | `READ_ONLY`：可玩但**不写盘**（含 pending、补账、clear、playtime）；提示“游戏已更新”（R4/R15）。 |
| `version > code` 且待补 pending | 不补账、不清 pending；版本更新后仍可按其 `last_finalized_win` 判断。 |
| 关卡 id 在存档里但已从 JSON 移除 | 保留条目不清除（图鉴/统计可能引用），读取时跳过。 |
| 磁盘只读/无权限（I/O 失败） | 不切 `READ_ONLY`；本会话内存档照常玩；提示一次“进度无法保存”；`dirty` 继续由 F1 重试；成功一次后清提示（R15）。 |
| 同一天多次进入每日挑战 | `days[].results` 只保留 1 条最佳：`used` 少者优先，同数取 `time_ms` 短；再平手保留旧值（R9）。 |
| 玩家切后台恰在结算动画中 | pending 已同步写（R13）；切后台只补 `stats.playtime_s` 残秒（R14）。 |
| 清档后立刻切后台 | 清档写默认档已 flush（R11），不会“复活”旧档。 |
| 重开/重试后 `pending` 与 `last_finalized_win` 同键 | 只清 pending，`stats.wins` 不增、`levels` 不动（R13/F4）。 |
| `pending` 存在而玩家又赢一局 | `accept_win` 先补账旧 pending 并成功写盘，再接受新笔；失败则返回 io_error 且保留旧 pending。 |
| 坏 `pending` 记录（缺字段、`frame != record.t_win`） | 不应用、不写 stats；告警并清 pending（需下一次用户写入保存）。 |
| `playtime` 暂停/菜单/结算 | 不计入；`#10` 归位期间仍算（R14；`#13 R15`）。 |
| `BACKUP_KEEP` | 固定 1（R3 写死）；不提供轮转旋钮。 |

## Dependencies

**本系统依赖**（硬）：

- `#11 星级与结算`：`ResultRecord`（`level_id/act/stars/used/decoy_used/t_win/won_at` 的唯一来源）、`accept_win`/`finalize_win` 的判胜/finalize 时点与 `last_finalized_win` 幂等（`R13`）。
- `#6 关卡数据与校验`：稳定的 `level.id`（存档键）、`pool[].id`（R8 的 `monkey_id`）与内容移除规则。

**依赖本系统**（硬）：

- `#18 章节解锁与进度`：读 `levels` 推导解锁；不写进度（只 `mark_dirty`）。
- `#19 每日挑战`：写 `daily.days/results/streak`（R9）。
- `#11`：读 `best_stars`/best 局（跨局比较、幂等补写）。
- `#13 HUD 与结算界面`：设置读写（经 `SettingsStore`）、清档入口、图鉴页面读 `dex_seen`、`add_playtime` 驱动（R14）、只读/I/O 提示读 `SaveStore.mode`/写失败状态（R15）。
- `#10 失败与归位`：只提供本关结束后的退出/继续流程通知；不写 `sick_permanent`，无“体检”或“转永久”接口（R8）。
- `#14 表情与姿态`：运行期发 `SickRevealed(monkey_id)`（`#14 R5`）；本系统只收集、在本关通关或退出时按 R8 转永久，不由 `#14` 写盘。

**软依赖**：`#2`（图鉴排序）、`#14`（按 `#6` 稳定 `monkey_id` 画永久标记）、`#20`（匿名统计，v2）。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `SAVE_DEBOUNCE` | `0.5` s | `0.2–2.0` | 静默窗口；越大越省 IO，崩溃丢失窗口越大 |
| `SAVE_MAX_WAIT` | `2.0` s | `1.0–5.0` | 强制写盘上限（脏数据不无限累积） |
| `DAILY_RETENTION` | `7` 天 | `1–14` | `daily.days` 保留天数（R9） |
| `PLAYTIME_CHECKPOINT_S` | `60` s | `30–120` | 游玩时长多久触发一次 `mark_dirty`（R14/F5）；只影响落盘频率，不改累计口径 |

## Acceptance Criteria

- **GIVEN** 首启无存档，**WHEN** 启动，**THEN** 生成 v1 档，`levels == {}`、`pending == null`、`last_finalized_win == null`、`daily == {days:[],streak:0}`、`stats == {wins:0,playtime_s:0}`、`consent.anonymous_stats == false`（默认表逐字段断言）。
- **GIVEN** 写盘 W1（tmp flush）后、W2 前进程被杀，**WHEN** 重启，**THEN** 主文件仍是旧完整档、`sim.tmp` 残留被清理，按旧 main 载入（R3/R4 表）。
- **GIVEN** 写盘 W2 后（main→bak 完成）、W3 前进程被杀，**WHEN** 重启，**THEN** main 缺失但有效 tmp 被提升为 main、采用新档，`.bak` 仍是旧档（R4 表）。
- **GIVEN** 写盘 W3 全部完成，**WHEN** 重启，**THEN** main 为新完整档、`.bak` 为上一版（R3）。
- **GIVEN** 主文件 checksum 不符、无 tmp 且 `.bak` 有效，**WHEN** 启动，**THEN** 从 `.bak` 复制恢复 main、`.bak` 仍在；`.bak` 也坏 → 默认档 + `.corrupt-*`（R4/F3）。
- **GIVEN** 主文件损坏，**WHEN** 下次写盘，**THEN** 不覆盖 `.bak`，坏文件改名 `.corrupt-*`（R3/Edge）。
- **GIVEN** 存档 `version = 2`、代码 `version = 1` 且存在 pending，**WHEN** 启动，**THEN** 进入 `READ_ONLY`、不迁移、不补账、不清 pending、不写盘、有提示（R4/R15）。
- **GIVEN** v1 档、v2 代码新增字段，**WHEN** 启动，**THEN** `version == 2` 且旧 3★/图鉴保留（F2）。
- **GIVEN** 某关已 3★（`best_used=2`），**WHEN** 以 `used=4` 再胜，**THEN** `best_stars=3`、`best_used=2` 整条不降，`stats.wins` 仍 +1（R6/R13）。
- **GIVEN** 某关已 3★（`best_used=2`、更早的 `best_won_at`），**WHEN** 以同星 `used=1`、更晚的 `won_at` 再胜，**THEN** 整条记录改为新局的 `best_used=1`、`best_won_at` 与 `best_t_win`，同一次写盘 `stats.wins` +1；同星同 `used` 才比更早 `won_at`，仍相同保留旧条（R6/F4，finalize 与启动补账同判）。
- **GIVEN** 判胜帧同步落 pending，**WHEN** 0.2s 后进程被杀，**THEN** 重启后 pending 存在，`stars/used` 与判胜帧一致；启动后补账一次，`stats.wins` 仅 +1、pending 为 null（R13/F4）。
- **GIVEN** 某 pending 的键已等于 `last_finalized_win`，**WHEN** 再次执行 pending 补账，**THEN** 只清 pending，`stats.wins` 与 `levels` 不变（R13）。
- **GIVEN** 3 次拿星间隔 >0.5s、10s 内切后台，**WHEN** 计数写盘，**THEN** 为 3 次去抖写 + 1 次退出 flush（F1）。
- **GIVEN** 病猴受力暴露并通关，**WHEN** 重启，**THEN** `sick_permanent[level]` 含该 `#6 pool[].id`（如 `normal#3`），不是 `m_*`（R8）。
- **GIVEN** `PLAYTIME_CHECKPOINT_S = 60` 的连续游玩，**WHEN** `add_playtime(0.2)` 使 `acc` 从 59.9 到 60.1，**THEN** `stats.playtime_s += 60`、`acc = 0.1`、一次 `mark_dirty`；暂停/菜单不调 `add_playtime`（R14/F5）。
- **GIVEN** 退出时 `playtime_acc = 2.6`，**WHEN** 退出快照，**THEN** `playtime_s += 2` 且 `acc = 0`（F5）。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 云存档（v2？）与多设备冲突合并 | 待定 | 技术总监 | 上线版本规划 |
| Q2 | 图鉴首见时间戳是否需要精确值 | 待定 | 主设计师 | 图鉴设计开始前 |
| Q3 | `playtime_s` 是否需要每 60s 落盘（还是仅退出时） | 已决：保留每 60s 检查点 + 退出/切后台 flush 残秒（R14/F5）；`PLAYTIME_CHECKPOINT_S` 默认 60 | 技术总监 | 已关闭 |
| Q4 | `02 §5.8.1` 的“暴露即永久”与本设计“通关/退出后转永久”（R8）需回写 02 统一 | 待定 | 主设计师 | 02 修订时 |

## 相关文档

- `docs/game-design/03-Godot技术方案.md` §10（`SaveData` 骨架；字段口径以本文件为准）
- `docs/game-design/02-设计方案.md` §5.8.1/§11.2/§12.2
- `design/gdd/stars-and-results.md`（`#11 R6/R9/R12`、`WinSettlement`、`won_at`、`F1`）
- `design/gdd/fail-and-restore.md`（`#10 R7/R11`）
- `design/gdd/level-data-and-validation.md`（`#6 R1`/`D9` 关卡 id、`pool[].id`）
