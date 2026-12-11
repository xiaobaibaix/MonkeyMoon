# 存档与数据安全（Save & Data Integrity）

> **Status**: Draft
> **Author**: 主设计师
> **Last Updated**: 2026-12-10
> **Source**: `docs/game-design/02-设计方案.md` §5.8.1/§11.2/§12.2、`docs/game-design/03-Godot技术方案.md` §10（`SaveData` 骨架，本文件取代其字段口径）、`design/gdd/systems-index.md`（系统 #12）

## Overview

只有一处需要绝对可靠：**玩家来过一次的证据**。三星、图鉴首见、体检揭示的永久标记、每日挑战成绩——这些一旦丢，玩家就再也不想回来。

本系统把“存档”定义成三层：**内存真值**（运行期唯一事实来源）→ **落盘快照**（原子写 + 备份）→ **启动校验/迁移**（损坏可恢复、版本可前进）。不碰反作弊、不存个人身份信息。

## Player Fantasy

不存在的界面。玩家永远不该看到“存档中”——只该在下次打开时发现：咦，我上次 3★ 还在，那只生病的小猴子还带着标记（`02 §5.8.1` 的“体检后转永久”）。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **内存真值 → 落盘快照** | 运行期 `SaveStore` 是唯一可读写的进度对象；任何写盘都是它的整份序列化，没有“部分字段单独写盘”。 |
| R2 | **写入点（枚举，唯一）** | ① 通关结算 `ResultRecord`（含 pending，见 R13）② 拿到**新最高星** ③ 图鉴首见 ④ **退出本关时**写永久虚弱标记（揭示发生在局内，`R8`） ⑤ 每日挑战完成 ⑥ 设置变更（写 `settings.cfg`，R10）⑦ 退出到主菜单/切后台 ⑧ **首启建档** ⑨ **损坏恢复后重建**。除此之外不写盘。 |
| R3 | **原子写四步（顺序固定）** | `写 sim.tmp → flush+close → rename(sim.save→sim.bak) → rename(sim.tmp→sim.save)`；任一步失败即中止并保留 tmp，不删最后一个好备份；第 3 步前若主文件自身校验失败，**跳过第 3 步**，把坏主文件改名为 `sim.corrupt-<ts>`（不覆盖 `.bak`）。**保证范围**：进程被杀/崩溃时不出现半份文件；**断电不保证**（GDScript 无 fsync，需 OS 级支持，列为已知限制）。 |
| R4 | **启动判定顺序（固定）** | 读主文件 → JSON 解析 → 剥离 `checksum`、对 body 规范序列化算 CRC32 比对 → `version` 分派：**版本 > 代码** → 只读模式（可玩不写，提示更新）；**版本 < 代码** → 迁移链（R5）；**校验/解析失败** → 读 `.bak`（同样四步校验）→ 均失败则默认档并把坏文件存为 `sim.corrupt-<ts>` 并保留。**新版本绝不走“损坏→回退旧档”路径**。 |
| R5 | **版本迁移** | `version` 单调递增；迁移函数表 `migrate[n] : (old) → (old+1)`；升级后**只增字段、不删不重命名**。未知更高版本只读（R4）。 |
| R6 | **最佳星与最佳局同源** | `levels[id] = { best_stars, best_used, best_decoy_used, best_t_win, best_won_at }`，整条一起取“星更高”那局（`#11 R9`）；星相同时取 `best_won_at`（ISO 时间戳）更早者；`run_id` 只作幂等键，不用于排序。**不**单独对 `used` 取 min，避免“3★ 却显示用了 6 只”。迁移/导入不得降级。 |
| R7 | **图鉴首见** | `dex_seen[kind] = true` 一旦置位不清除；首见时间戳可缺省（图鉴排序用，缺失按 id 排）。 |
| R8 | **永久虚弱标记（猴粒度）** | `sick_permanent[level_id] = [monkey_id, ...]`（03 §10 同粒度）。触发：该猴**受力暴露**（`#14 F4`）→ 本关内标记；**通关或退出本关**后转永久并落盘（`#10 R7`）。它不改 `#2` 数据模型，只让 `#14` 知道画在哪只猴上。 |
| R9 | **每日挑战本地记录** | `daily = { days: [{date, seed, level_id, results[]}], streak }`；`level_id` 为当日首次进入时冻结的关卡（`#19 R2`）；`days` 按 `DAILY_RETENTION` 裁剪（保最新 7 天，**保留期只有这一个旋钮**）；`streak`：连续有 `results` 的日 +1，断一天清零。 |
| R10 | **设置归 #12 的 `SettingsStore`** | `settings.cfg` 的键：`audio.master/music/sfx/ui/ambience`（音量 0–1 与 mute）、`haptics.enabled`、`graphics.quality`、`lang`；**v2 扩展键**：`ads_day`、`ads_attempted_today`、`ads_watched_today`、`pending_ad_reward`、`skin_trial_end`（均为字符串/整数，缺省安全）。与进度文件分离；`#13` 只调 `SettingsStore.get/set`，不直接碰文件。清进度不影响设置。 |
| R10b | **权益文件独立（v2 用）** | 内购权益写 `purchases.cfg`（与 `settings.cfg` 同目录、同 `ConfigFile` 实现），不放进 `sim.save`：清进度（R11）不删权益；v1 该文件不存在（零商业化，`#20 R1`）。写入点仅 ①购买成功 ②恢复购买；`#20` 只读 `has_purchase(id)`。 |
| R11 | **清档 = 二次确认 + 全量重建** | 暂停菜单的“清除进度”需长按确认（`#13 R9` 的暂停菜单）；清档后写默认存档（R2 ⑧ 的默认表），不删设置文件。 |
| R12 | **防篡改不在范围** | 单人游戏；仅做 `checksum` 完整性校验（防损坏，不防修改）。匿名统计（v2，归 `#20`）仅发送玩家明示同意的计数。 |
| R13 | **pending 结果（判胜帧先落盘）** | `pending = {record, phase: "won", run_id, frame}`；判胜帧**同步写**（不入去抖，R2 ①）；`#11` 演出结束后 finalize（清 pending、写最佳局）。启动时若有 pending 且与 `levels` 不一致 → 按 `#11 F1` 重算并补写（幂等，`run_id + frame` 为键）。finalize **只升不降**：新记录星 < `best_stars` 时丢弃本次 best。 |

### 存档结构（v1）

```jsonc
{
  "version": 1,
  "checksum": "crc32:7f3a9b21",
  "run_id": "2026-12-10T13:20:05.123-8f2a",
  "levels": {
    "A1-05": { "best_stars": 3, "best_used": 3, "best_decoy_used": 0, "best_won_at": "2026-12-10T13:20:05+08:00", "best_t_win": { "run_id": "e3b0", "frame": 8412 } }
  },
  "pending": null,
  "dex_seen": { "normal": true, "longtail": true },
  "sick_permanent": { "A1-06": ["m_0031"] },
  "daily": { "days": [ { "date": "2025-12-10", "seed": 20432, "level_id": "A1-07", "results": [ { "used": 4, "time_ms": 38200, "decoy_used": 0 } ] } ], "streak": 4 },
  "stats": { "wins": 24, "playtime_s": 4820 },
  "consent": { "anonymous_stats": false }
}
```

- 关卡键 = `level.id`（`#6 R1`/`D9`，形如 `A1-05`，三处一致）。
- **无 `act_unlocked`**：解锁由 `#18` 从 `levels` 纯推导（单一真值）。
- `best_t_win` 用 `{run_id, frame}`（跨会话可比），不用裸帧号（重启归零会撞键）。
- `stats.falls` **不存**（`#10 R11` 失败不落盘）；`playtime_s` 由 `#13` 每 60s 累加并 `mark_dirty`。

### 读写时机（谁在写）

| 时机 | 谁触发 | 写什么 |
|---|---|---|
| 判胜帧 | `#11` | `pending`（同步写，R13） |
| 结算 finalize | `#11` | `levels[id]`（R6 整条）、`stats.wins` |
| 图鉴首见 | `#2`/`#7` | `dex_seen` |
| 体检转永久 | `#10` | `sick_permanent[id] = [monkey_id]` |
| 每日挑战完成 | `#19` | `daily.days`/`streak` |
| 设置变更 | `#13` → `SettingsStore` | `settings.cfg` |
| 切后台/退出 | 本系统 | 全量快照 |
| 首启/损坏恢复 | 本系统 | 默认档（R2 ⑧⑨） |

- **单一写者（进度文件）**：只有 `SaveStore.save()` 触碰 `sim.save`；其它系统调 `mark_dirty(reason)` 合并写（F1）。`settings.cfg` 的唯一写者是 `SettingsStore`（R10）。

### 默认档（首启/恢复，逐字段）

| 字段 | 默认 |
|---|---|
| `version` | `1` |
| `checksum` | 写入时计算 |
| `levels` / `pending` / `sick_permanent` / `dex_seen` | `{}` / `null` / `{}` / `{}` |
| `daily` | `{ days: [], streak: 0 }` |
| `stats` | `{ wins: 0, playtime_s: 0 }` |
| `consent` | `{ anonymous_stats: false }`；v2 起扩为 `consent = {anonymous_stats, ads: {granted, ts, policy_version}}`（`#20 R7`，v1 不写 `ads`） |

## Formulas

### F1 写盘去抖（真去抖）

```
on mark_dirty: quiet_timer = SAVE_DEBOUNCE          # 0.5s
每帧: quiet_timer -= dt；if quiet_timer <= 0 且 dirty 非空 → flush()
最长延迟: 自首个 dirty 起 ≤ SAVE_MAX_WAIT(2.0s) 强制 flush
立即 flush（不看去抖）: 进 pending（R13）、退出/切后台、清档
```

- 示例：3 关三星分别在 t=0、4、8s 达成 → 每次相隔 >0.5s，**各写一次**（3 次），不是合并成 1 次；“合并”只发生在同一 0.5s 窗口内的事件。
- 示例：0.2s 内连拿两星 → 1 次写盘。

### F2 迁移链

```
while save.version < CURRENT_VERSION: save = migrate[save.version](save); save.version += 1
```

- 示例：v1→v2 新增 `consent`（若 v1 未含）→ 补 `{anonymous_stats:false}`。

### F3 校验和

```
checksum = "crc32:" + crc32(规范序列化(body_without_checksum))
规范序列化 = 键按字典序、无空白、UTF-8
写入顺序：body → checksum → 落盘
```

- 示例：`checksum` 不匹配 → 按 R4 读 `.bak`；`.bak` 也不匹配 → 默认档 + `.corrupt-*`。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 写盘中进程被杀 | 主文件仍是旧完整档；tmp 残留启动时清理。 |
| 断电 | **不保证**（R3 已知限制）；最坏丢最后一次写盘，不出现半份。 |
| 主文件 JSON 截断 / checksum 不符 | 走 R4：读 `.bak`；也坏 → 默认档 + `.corrupt-*`。 |
| 存档版本比代码新 | 只读模式：可玩但**不写盘**，提示“游戏已更新”（R4）。 |
| 主文件损坏且存在好 `.bak` | R3 第 3 步会先 `rename(main→bak)`；**保护规则**：重命名前若主文件校验失败，则**不覆盖** `.bak`（把坏主文件改名为 `.corrupt-*`）。 |
| 关卡 id 在存档里但已从 JSON 移除 | 保留条目不清除（图鉴/统计可能引用），读取时跳过。 |
| 磁盘只读/无权限 | 本会话内存档照常玩；提示一次“进度无法保存”；不阻断游戏。 |
| 同一天多次进入每日挑战 | `days` 里当日只保留最佳结果（`used` 少者优先，同数取用时短）。 |
| 玩家切后台恰在结算动画中 | pending 已同步写（R13），切后台只补 `stats.playtime_s`。 |
| 清档后立刻切后台 | 清档写默认档已 flush（R11），不会“复活”旧档。 |
| `BACKUP_KEEP` | 固定 1（R3 写死四步）；不提供轮转旋钮。 |

## Dependencies

**本系统依赖**（硬）：

- `#11 星级与结算`：`ResultRecord`（`stars`/`used`/`decoy_used`/`t_win` 的唯一来源）与 pending/finalize 时点（`R6`/`R13`）。
- `#6 关卡数据与校验`：稳定的 `level.id`（存档键）与内容移除规则。

**依赖本系统**（硬）：

- `#18 章节解锁与进度`：读 `levels` 推导解锁；不写进度（只 `mark_dirty`）。
- `#19 每日挑战`：写 `daily.days`/`streak`。
- `#11`：读 `best_stars`/best 局（跨局比较、幂等补写）。
- `#13 HUD 与结算界面`：设置读写（经 `SettingsStore`）、清档入口、图鉴页面读 `dex_seen`。
- `#10 失败与归位`：体检转永久（`sick_permanent`，R8）。

**软依赖**：`#2`（图鉴排序）、`#14`（按 `monkey_id` 画永久标记）、`#20`（匿名统计，v2）。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `SAVE_DEBOUNCE` | `0.5` s | `0.2–2.0` | 静默窗口；越大越省 IO，崩溃丢失窗口越大 |
| `SAVE_MAX_WAIT` | `2.0` s | `1.0–5.0` | 强制写盘上限（脏数据不无限累积） |
| `DAILY_RETENTION` | `7` 天 | `1–14` | `daily.days` 保留天数（R9） |

## Acceptance Criteria

- **GIVEN** 首启无存档，**WHEN** 启动，**THEN** 生成 v1 档，`levels == {}`、`daily == {days:[],streak:0}`、`stats == {wins:0,playtime_s:0}`、`consent.anonymous_stats == false`（默认表逐字段断言）。
- **GIVEN** 写盘 4 步中第 2 步后（`rename` 前）进程被杀，**WHEN** 重启，**THEN** 主文件仍是旧完整档、`sim.tmp` 残留被启动清理、不进入回退路径（R3）。
- **GIVEN** 写盘 4 步全部完成，**WHEN** 重启，**THEN** 主文件为新完整档、`.bak` 为上一版（R3）。
- **GIVEN** 主文件 checksum 不符，**WHEN** 启动，**THEN** 从 `.bak` 恢复；`.bak` 也坏 → 默认档 + `.corrupt-*`（R4/F3）。
- **GIVEN** 主文件损坏，**WHEN** 下次写盘，**THEN** 不覆盖 `.bak`，坏文件改名 `.corrupt-*`（Edge）。
- **GIVEN** 存档 `version = 2`、代码 `version = 1`，**WHEN** 启动，**THEN** 进入只读模式、不写盘、有提示（R4）。
- **GIVEN** v1 档、v2 代码新增字段，**WHEN** 启动，**THEN** `version == 2` 且旧 3★/图鉴保留（F2）。
- **GIVEN** 某关已 3★（`best_used=2`），**WHEN** 以 `used=4` 再胜，**THEN** `best_stars=3`、`best_used=2` 整条不降（R6）。
- **GIVEN** 判胜帧同步落 pending，**WHEN** 0.2s 后进程被杀，**THEN** 重启后 pending 存在，`stars/used` 与判胜帧一致，finalize 幂等（R13）。
- **GIVEN** 3 次拿星间隔 >0.5s、10s 内切后台，**WHEN** 计数写盘，**THEN** 为 3 次去抖写 + 1 次退出 flush（F1）。
- **GIVEN** 病猴受力暴露并通关，**WHEN** 重启，**THEN** `sick_permanent[level]` 含该 `monkey_id`（R8）。
- **GIVEN** `playtime_s` 每 60s 累加，**WHEN** 查看存档，**THEN** 与累计值一致且不写 `falls`（边界）。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 云存档（v2？）与多设备冲突合并 | 待定 | 技术总监 | 上线版本规划 |
| Q2 | 图鉴首见时间戳是否需要精确值 | 待定 | 主设计师 | 图鉴设计开始前 |
| Q3 | `playtime_s` 是否需要每 60s 落盘（还是仅退出时） | 待定 | 技术总监 | 性能复核 |
| Q4 | `02 §5.8.1` 的“暴露即永久”与本设计“通关/退出后转永久”（R8）需回写 02 统一 | 待定 | 主设计师 | 02 修订时 |

## 相关文档

- `docs/game-design/03-Godot技术方案.md` §10（`SaveData` 骨架；字段口径以本文件为准）
- `docs/game-design/02-设计方案.md` §5.8.1/§11.2/§12.2
- `design/gdd/stars-and-results.md`（`#11 R6/R9/R12`、F1）
- `design/gdd/fail-and-restore.md`（`#10 R7/R11`）
- `design/gdd/level-data-and-validation.md`（`#6 R1`/`D9` 关卡 id）
