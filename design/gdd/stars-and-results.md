# 星级与结算（Stars & Settlement）

> **Implements Pillar**: Pillar 3（30 秒一局的节奏）

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Source**: `docs/game-design/02-设计方案.md` §5.9/§5.9.1/§8.4/§8.6/§6.3.1、`docs/game-design/03-Godot技术方案.md` §4.2（`ResultRecord`）、`design/gdd/systems-index.md`（系统 #11）
> **Revision (2026-12-21)**: lead lean 自查修订（未经专家代理复核）：`used` 对齐 `#5 R5` 的判胜帧已挂载节点数（含托举者，退池即减）；删除“已提交数 / used<optimal 不可能”；新增 `won_at`、只读 `WinSettlement` 结算视图和 `#12` pending/finalize 幂等重试口径。
> **Revision 3 (2026-12-21)**: 只补主线通关清失败记录通道（`R13`）：合法主线 `WinSettlement` 冻结时同帧调 `#10.clear_fail_record(level_id)`；不读 `FailRecord` 内容。
> **Revision 2 (2026-12-21)**: lead lean 自查修订（未经专家代理复核）：对齐 `#5 R13/R14` 与 `#9 R4/R5`：`WinEvent` 只由 `#5` 的入口 A/B 原样转发，胜后冻结归 `#5 terminal_won`（`#9` 不写状态/不冻结/不取消拖拽，`#5` 不调 `set_input_locked`）；补全 `WinEvent.path_tip_node_id`；明确 `#10.RestoreFinished` 才触发 `#5 R14` 清 `used`。

## Overview

先把一件事说死：**星级只衡量一件事——你用几只猴子完成了可能的最优解**。

它不衡量快、不衡量稳、不衡量看了广告、不衡量失败几次。它读判胜帧的两个整数：`used`（判胜帧**仍在挂载**的节点数，含托举者与诱饵）与 `decoy_used`；再读本关的理论最优 `optimal`（`#6 D3`）。星定下来以后，`#11` 冻结一份只读的 `WinSettlement`，面板如何出现、如何点亮归 `#13`。

## Player Fantasy

“我用了三只猴子，跟我猜的一样。”——三星不是奖励，是**确认**：你理解了这个谜题的结构，而且你用最短的解把它解开了。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **星级公式唯一出处** | 唯一实现是本文件 `F1`。其它文档（含 `#6 F2`、`02 §5.9.1`、`#13 R8`）**只引用，不另立**。`#6` 的校验器只算 `min_used`/`optimal`，不判星。 |
| R2 | **唯一输入 = 判胜帧快照** | 星级只读 `#5 R13` 的入口 A/B 后原样转发的 `WinEvent` 携带的 `used` 与 `decoy_used`（`#9 R5` 判胜帧快照）、本关的 `optimal` 与 `pool`（`#6`）。它**不读** `#5` 的实时计数器，也不读存档历史。 |
| R3 | **诱饵封顶** | `decoy_used ≥ 1` ⇒ 本局星级**最多 2★**（`02 §6.3.1`）。`decoy_used` 是 `WinEvent` 的判胜帧快照，含义为“判胜帧已挂载的 `piece.decoy == true` 节点数（含链尖诱饵）”；`WinEvent` 只有计数与判定锚点字段、不含 mounted-id 集合（`#9 R5`），因此 `#11` 不声称用集合复算，只用 `F2` 的范围与容量校验。校验失败 → **不结算 + 告警**，绝不 fail-open。 |
| R4 | **`used` 语义与不变量** | `used = |M_win|` = **判胜帧已挂载节点数**（`#5 R5`），含链尖、托举者和有效诱饵；**不是**“曾提交猴数”。取消挂载/退回池即少计，重新提交再计，重教连接不变，PROTECTED 诱饵不退。判胜帧要求 `1 ≤ used ≤ pool`；`used < optimal` **不是脏数据**（`#6 R5` 不建模托举，可能出现更少链节点 + 托举者的解，按 `F1` 仍是 3★）。`remaining = pool − used` 仅用于显示（`F3`），不参与星级、不落盘。 |
| R5 | **脏数据不结算** | `optimal` 缺失或 `< 1`；`used` 缺失、`≤ 0` 或 `> pool`；`decoy_used` 缺失、`< 0`、`> used`，或大于本关池内诱饵数；`pool` 缺失或 `≤ 0` → 不生成 `ResultRecord`、不生成 `WinSettlement`、不写存档，只告警。**任何脏数据都不得给 3★**。 |
| R6 | **判胜帧先算，演出后 finalize** | 判胜帧按 `F1/F2` 一次性算出 `ResultRecord`，并冻结**一份不可变 `WinSettlement`**；同一帧调 `#12.accept_win(record)` 请求同步写 pending。胜利演出结束、发 `WIN_FX_DONE` **之前**调一次 `#12.finalize_win(record)`；`WIN_FX_DONE` 不等待、也不依赖 finalize 的 ack。finalize 不重发/重算记录（`R12`）。 |
| R7 | **幂等** | 同一 `WinEvent`（`level_id` + `t`，`t_win = WinEvent.t` 在本会话内唯一）重复到达 → 直接丢弃；跨会话按 `#12 R13` 的 `pending`/`last_finalized_win` + `FrameRef{run_id, frame}` 兜底（两种键服务不同层）。不做“重放/回看”式二次计算。 |
| R8 | **结算内容归 `#13`** | 本系统只提供 `WinSettlement{record, optimal, pool, remaining}` 这个只读视图（主线与每日共用），**不提供 pending**。面板形态（三行 + 三星 `#13 R3/F2` + 上枝）由 `#13 R3` 定义。**不显示**失败次数、诱饵标记、用时（`02 R5`）。每日只复用本视图与 `F1`，**不调用** `#12.accept_win/finalize_win`，不写主线 `levels`/`pending`（`#19 R5/R6`）。 |
| R9 | **星与历史分离** | `#12` 的 `levels[id]` 同时保留 `best_stars` 与“达成该星那一局”的 `best_used`/`best_decoy_used`/`best_won_at`/`best_t_win`。`best_t_win = {run_id, frame}`，其中 `frame` 即本记录 `t_win`；`best_won_at` 取记录 `won_at`。`#12 R6` 的整条比较顺序：更高星 → 同星更少 `used` → 同 used 更早 `won_at` → 仍同则保留旧条；较低 `used` 的合法重玩能刷新 `best_used`，且四个字段始终来自同一局，不出现“3★ / 用 6 只”的自相矛盾。 |
| R10 | **不判解锁** | 解锁由 `#18` 读 `#12` 存档计算（`02 §12.2`）；本系统不参与。 |
| R11 | **不显示、不惩罚失败** | 本系统不读 `#10 FailRecord`、不出失败次数、不做隐藏扣分：连续失败 3 次后以 `optimal` 通关仍是 3★。 |
| R12 | **提交一次，补偿归 #12** | 判胜帧只调 `#12.accept_win(record)` 一次，finalize 只调 `#12.finalize_win(record)`；重试、去抖、崩溃补偿全归 `#12`（单一写盘者）。`#12` 在只读/写失败时返回状态、本系统不重试；`#13 R16` 只显示提示，UI 仍使用已冻结的 `WinSettlement`。 |
| R13 | **主线通关清失败记录（唯一外部调用点）** | 对首个通过 `R7` 幂等门、且经 `R5` 校验并冻结有效 `WinSettlement` 的主线 `WinEvent`（`#19.is_daily_run==false`），本系统在同一帧、调 `#12.accept_win(record)` 之前调用 `#10.clear_fail_record(WinEvent.level_id)` 一次；与 `#12` 只读/接受结果无关。`R5` 脏数据未生成 `WinSettlement`、重复的 `WinEvent` 或每日（`is_daily_run==true`）不调用。此调用只清记录，不让本系统读取 `FailRecord` 内容（`R11`）；不调 `#10.start_restore`。 |

### 结算演出（表现层，与 `#1 SL4` 对齐）

- **无相机运动**：不使用 `Camera2D` 移动/拉远/缩放（`#1 SL4`）。结算的“拉远”用**结算专用 FX 层**在屏幕空间做位移/构图（与 `#8 R7` 的裁决方式一致），树与月亮坐标不动。
- 判胜后**没有归位**（链未断，`#10 R1`）：胜利演出由 `#11` 自身（上枝亮相，数量 = `WinSettlement.remaining`）承接，结束发 `WIN_FX_DONE`，随后 `#13 F1` 出现面板。
- 这些表演不占用 UI 模态锁：判胜后由 `#5 R13` 置 `terminal_won` 冻结新拾取/提交，并原样转发 `WinEvent` 给 `#4/#11/#13`（`#4 R9` 随即取消当前拖拽）；`#5` **不调用** `set_input_locked`（输入锁的唯一通道是 `#10 R8/R8b/R1b`；本系统不调 `set_input_locked`）。本系统**不额外加 UI 模态锁**，点按只用于跳过演出。

### `ResultRecord` 与 `WinSettlement`（GDScript 结构，供 `#12` / `#13`）

```gdscript
class ResultRecord:
    var level_id: StringName     # #6 D1
    var act: int                 # 1..3（02 §8.3 三幕；首版仅 1），由 #6 关卡表反查，供 #18 统计
    var stars: int               # 1..3（F1）
    var used: int                # 1 ≤ used ≤ pool（R4；判胜帧已挂载节点数，含托举者/诱饵）
    var decoy_used: int          # 0 ≤ decoy_used ≤ used（F2 快照）
    var t_win: int               # 判胜帧号 = WinEvent.t；会话内幂等键（R7）
    var won_at: String           # 判胜帧墙钟 UTC ISO-8601 毫秒；例 2026-12-21T03:20:05.123Z；比较同星取更早者

class WinSettlement:
    var record: ResultRecord
    var optimal: int             # 来自 #6 D3；判胜帧读取后冻结
    var pool: int                # 来自 #6；判胜帧读取后冻结
    var remaining: int           # pool - record.used；只显示，不落盘
```

- `WinSettlement` 在判胜帧由 `#11` 冻结一次后只读；`#13` 持有并读取它，**不读 `#12.pending`**。
- `t_win` 是帧号不是时间；`won_at` 是 UTC 字符串，不用于幂等键。`#12 R13` 把 `{run_id: SaveStore.run_id, frame: t_win}` 写入 pending 与 `best_t_win`。

## Formulas

### F1 星级

```
if used <= optimal:          stars = 3
elif used <= optimal + 1:    stars = 2
else:                        stars = 1
stars = min(stars, 2) if decoy_used >= 1 else stars          # R3 封顶
```

- **定义**：`used` = 判胜帧已挂载节点数（含托举者与诱饵，`R4`）；`optimal` = 本关理论最少链节点数（`#6 D3`；`#6 R5` 搜索不建模托举、`optimal` 不得依赖托举）；`decoy_used` = 判胜帧已挂载的 `piece.decoy == true` 节点数。
- **范围**：`optimal ∈ [1, 9]`，`used ∈ [1, pool]`，`pool ≤ 9`，`decoy_used ∈ [0, used]`；`stars` 恒 `∈ [1,3]`。`#13 R8` 的预览可传入 `used = 0`（尚无挂载，`F1` 自然得 3★）；`used = 0` 只用于预览，永不生成 `ResultRecord`（`R5`）。
- 示例 1：`optimal = 3`，`used = 3` → 3★。示例 2：`optimal = 3`，`used = 2` → 3★（`used < optimal` 合法：托举者计入 `used`、但不进 `#6` 的最优解搜索）。示例 3：`used = 4` → 2★。示例 4：`optimal = 3`，`used = 3`，`decoy_used = 1` → `min(3,2) = 2★`。示例 5：`used = 5`，`decoy_used = 1` → 1★（封顶不回涨）。

### F2 `decoy_used` 与一致性校验

```
decoy_used = WinEvent.decoy_used                         # #9 R5 判胜帧同帧快照
# 先按 R5 校验 optimal/pool/used/decoy_used 均已定义且在范围内
invalid = decoy_used < 0 or decoy_used > used
          or decoy_used > decoy_in_pool(level_id)    # decoy_in_pool 由 #6 level.pool 统计
          or used < 1 or used > pool                  # R5
if invalid:
    不结算 + 告警（R3）
```

- `WinEvent` 不携带 mounted-id 列表；本系统**不**声称按集合作双算，也不读 `#5` 的实时计数（它会跨帧变化、归位时清掉）。`decoy_used` 的可信范围由上述不变量与 `#6` 容量约束检查；越界按 `R5`，不会 fail-open 给 3★。
- 例：`optimal = 3`、`used = 4`、`decoy_used = 4`、本关池内只有 2 只诱饵 → `decoy_used > decoy_in_pool`，不结算 + 告警。

### F3 `remaining`（仅显示）

```
remaining = pool - used                                  # 经 R5 校验后必 ∈ [0, pool-1]
```

- 示例：`pool = 5`，`used = 4` → `remaining = 1`。不回填 `max(0, …)`：越界是 `R5` 的脏数据，不显示/不结算。它只驱动结算行与上枝数量，不进 F1、不落盘（`R4`）。

### F4 幕内星级和（只读，供 `#18`）

```
level_ids(act) = #6 已打包的该幕关卡 id 列表
stars_sum(act) = Σ_{level ∈ level_ids(act)} best_stars[level]       # 缺 best_stars 按 0
level_count(act) = |level_ids(act)|
if level_count(act) == 0: return 1.0
stars_ratio(act) = stars_sum(act) / (3 × level_count(act))
```

- 分母只含 `#6` 已打包的关卡；未打包的幕不入分母（`#18 F2` 的同一口径：A1 20 关全 3★ = 60/60 = 1.0）。缺 `best_stars` 的关按 0，不按缺失跳过。
- 本系统只提供**原始和**与带 guard 的比率；解锁门槛的最终判定在 `#18`（`R10`）。

## Edge Cases

| 情况 | 结果 |
|---|---|
| `decoy_used` 缺失/越界 | 不结算 + 告警（`R3/R5`），不得给 3★。 |
| `optimal` 缺失/`≤0`、`pool` 缺失/`≤0` | 不生成 `ResultRecord`/`WinSettlement`、不写盘、告警（`R5`；`#6 D2/D3` 应已拦）。 |
| `used <= 0` 或 `> pool` | 同上（`R5`）。 |
| `used < optimal` | 合法；按 `F1` 得 3★（托举者计入 `used`，`#6 R5` 搜索不建模托举）。 |
| 同一只退池后重新提交 | 记录取判胜帧的**当前挂载节点数**，不是历史累计：退池少计入，再提交重新计入（`R4`）。 |
| 毫无新意的重复通关（同 `used`） | 照常结算；`stats.wins` 增 1，`best_stars` 与 `best` 局不变（`#12 R13`）。 |
| 重玩更差（`used` 变大、星下降） | `best_stars` 与 `best` 局（`used`/`decoy_used`/`t_win`/`won_at`）都**不降**（`R9`）。 |
| 同一关同时 2★ 与 3★ 各一局 | `best_stars = 3`；`best` 局取 3★ 那一局。 |
| `#12` 返回 `read_only` | 仍显示已冻结的 `WinSettlement` 面板，提示归 `#13 R16`；**不写** pending/levels/stats。 |
| `#12` 写失败（I/O） | 本系统不重试；`#12` 保留脏数据并回报状态，`#13 R16` 提示；崩溃后最多丢未落盘的一次赢局。 |
| 重复 `WinEvent` | 幂等丢弃（`R7`）。 |
| 结算演出期间进程被杀 | pending 已存（`R6`），下次启动由 `#12 R13` 按 `last_finalized_win` 补账一次；不重放结算画面。 |
| 第 3 次失败后（`#10 F4`）以 `optimal` 通关 | 3★（`R11` 无隐藏扣分）。 |
| 判胜帧 `used` 含托举者 | 按 `R4` 计入；`optimal` 不含托举者，故可能是 `used == optimal` 或 `used < optimal`，均按 `F1` 判断。 |

## Dependencies

**本系统依赖**（硬）：

- `#5 挂载状态机`：`R5` 的 `used` 定义（判胜帧已挂载节点数，含托举者、退池减计）与诱饵 PROTECTED 语义；`R13` 的入口 A/B、`terminal_won` 终局冻结和 `WinEvent` 原样转发（不调 `set_input_locked`）；`R14` 仅在 `#10.RestoreFinished` 清 `used`（本文件 `R2/R4`）。
- `#9 够月判定`：`WinEvent`（`level_id/used/decoy_used/path_tip_id/path_tip_node_id/point/t`）、`R5` 的 `used/decoy_used` 判胜帧快照、`R4` 的只回报不写状态（本文件 `R2/F2`）。
- `#6 关卡数据与校验`：`optimal`、`pool`、诱饵容量（`D3/D7`）和已打包幕关列表（`R1/R5`、`F4`）。
- `#12 存档与数据安全`：`accept_win` 同步 pending、`finalize_win` 补账、`last_finalized_win` 幂等、`best_*` 落盘与只读/失败状态（`R13/R6`）。
- `#10 失败与归位`：只在 `R13` 合法主线冻结时调用 `clear_fail_record(level_id)`；不读 `FailRecord` 内容（`R11`）。
- `#19 每日挑战`：只读 `is_daily_run` 判定 `R13` 是否调用（`#19 R12`）；每日还复用本视图与 `F1`（`R8`）。

**依赖本系统**（硬）：

- `#13 HUD 与结算界面`：`WinSettlement`（三行 + 三星动画 + 上枝）、实时预览引用 `F1`（`R8`）。
- `#18 章节解锁与进度`：读存档既有星；`F4` 只读便于对齐。
- `#19 每日挑战`：只复用 `F1` 与 `WinSettlement` 只读视图，不写主线 `pending`。

**硬依赖**：`#16 音频系统`（星级点亮音、胜利短乐 `R6`）。

**软依赖**：`#14 表情与体态`（结算亮相用静态体态兜底，`#14` 上线后只作增强）。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `STAR_2_MARGIN`（公式常量，**不可调**） | `1` | 固定 1 | `F1` 的 2★ 宽容度；改动需先回写 `02 §5.9.1` 与 `#6`，故不列为旋钮 |
| `DECOY_CAP_STARS`（公式常量，不可调） | `2` | 固定 2 | 用诱饵封顶（`R3`） |

- **本系统没有数值旋钮**：星级只有两个常量，且都与 `02` 的硬口径绑定；面板延迟、星级动画时长等表现参数归 `#13` 的旋钮（`#13 F1/F2`）。

## Acceptance Criteria

- **GIVEN** `optimal = 3`、`pool = 5`，**WHEN** 一局以 `used = 4`、`decoy_used = 0` 判胜，**THEN** `stars = 2`（`F1`）。
- **GIVEN** `optimal = 3`、`pool = 5`，**WHEN** 一局以 `used = 2`（例如 1 个链尖 + 1 个托举者，`#5 R5/R7`）、`decoy_used = 0` 判胜，**THEN** `stars = 3`，不得把 `used < optimal` 当脏数据。
- **GIVEN** `optimal = 3`，**WHEN** `used = 3`、`decoy_used = 1`，**THEN** `stars = 2`（封顶生效，`R3`）。
- **GIVEN** `optimal = 3`，**WHEN** `used = 3`、`decoy_used = 2`，**THEN** `stars = 2`（封顶只生效一次，不叠成 1★）。
- **GIVEN** `optimal = 3`，**WHEN** `used = 5`、`decoy_used = 1`，**THEN** `stars = 1`（先按 `used` 得 1★，封顶不回升）。
- **GIVEN** 判胜帧 `used = 4`、`decoy_used = 0`，**WHEN** 判胜后 0.2s 进程被杀，**THEN** 重启后 `pending.record` 存在且 `stars/used/decoy_used/t_win/won_at` 与判胜帧一致（`R6`、`#12 R13`）。
- **GIVEN** 同一 `WinEvent` 被投递两次，**WHEN** 第二次到达，**THEN** 无重复 `ResultRecord`、无重复 pending、`stats.wins` 不重复加（`R7`、`#12 R13`）。
- **GIVEN** 玩家先以 `used = 2`（3★）通关，再以 `used = 6`（1★）通关，**WHEN** 查询存档，**THEN** `best_stars = 3`、`best_used = 2`，且 `best_won_at`/`best_t_win` 同属 3★ 那局（`R9`）。
- **GIVEN** 空幕（`level_count = 0`），**WHEN** 调 `F4`，**THEN** 比率返回 `1.0` 而非除零；只统计 `#6` 已打包关卡，缺 `best_stars` 按 0（`F4`）。
- **GIVEN** 连续失败 3 次后以 `optimal` 通关，**WHEN** 结算，**THEN** `stars = 3`（`R11`）。
- **GIVEN** 判胜演出中玩家点屏，**WHEN** 跳过，**THEN** `#5 R13` 的 `terminal_won` 仍冻结新拾取/提交，当前拖拽已由 `#4 R9` 取消；本系统无额外 UI 锁，`ResultRecord` 与 `WinSettlement` 内容不变（`R6`；`#5 R13`）。
- **GIVEN** `#5 R13` 的入口 A（提交成功）或入口 B（窗口耗尽）返回 `WinEvent`（含 `path_tip_id` 与 `path_tip_node_id`），**WHEN** `#5` 原样转发给 `#11`，**THEN** `#11` 用同一对象的 `used`/`decoy_used` 算星并把 `event.t` 存为 `t_win`；不调 `#9.check`、不读 `#5` 实时计数、不写 `#5` 状态（`R2/R7`）。
- **GIVEN** 结算面板，**WHEN** 检查内容，**THEN** 只读 `WinSettlement.record.stars/used/decoy_used` 与 `WinSettlement.remaining`（= `pool − used`），不再读 `#5` 或 `#12.pending`；面板形态由 `#13 R3/F2` 决定。
- **GIVEN** `#12` 处于只读模式，**WHEN** 玩家判胜，**THEN** 仍生成并显示 `WinSettlement` 面板，但不生成可落盘的 pending、不写 levels/stats（`R12`、`#13 R16`）。
- **GIVEN** `#19.is_daily_run==false` 且一个主线 `WinEvent` 首次通过 `R7` 并冻结有效 `WinSettlement`，**WHEN** 同帧处理，**THEN** 调 `#12.accept_win(record)` 之前先调 `#10.clear_fail_record(WinEvent.level_id)` 一次（即使 `#12` 只读也一样）；该关原 `FailRecord` 与收集器清空，之后首次主线失败 `attempt=1`、`has_new_info=true`。**GIVEN** `is_daily_run==true`、`R5` 无有效 `WinSettlement` 或同一 `WinEvent` 重复到达，**THEN** 不调用清除。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 三星是否要给一次“额外提示音/光环”以强化确认感 | 待定 | 音频设计 | 音频系统立项时 |
| Q2 | `best 局` 是否需要在游戏内可见（如关卡选择的“个人最佳”） | 已决（2026-12-21）：关卡选择显示 `best_stars` 与 `best_used`（同一条记录，`#18 R6`）；不显示 `optimal`/`remaining` | 主设计师 | 已完成 |
| Q3 | 每日挑战（`#19`）的星级是否复用本公式 | 已决：复用（`#19 R5` 直接引用 `F1`；每日的“挑战口径”是档位差，不是另一套星级） | 主设计师 | 已关闭 |

## 相关文档

- `docs/game-design/02-设计方案.md` §5.9（结算流程）、§5.9.1（星级公式原文）、§8.4（样例关卡星级）、§6.3.1（诱饵封顶）
- `docs/game-design/03-Godot技术方案.md` §4.2（`ResultRecord` 骨架、`apply_result`）
- `design/gdd/mounting-state-machine.md`（`#5 R5/R7`：`used` 与托举者）
- `design/gdd/moon-reach.md`（`#9 R4/R5` 的 `WinEvent` 与快照，由 `#5 R13` 原样转发）
- `design/gdd/level-data-and-validation.md`（`#6 D7` `optimal`、`R5` 排除关系、`F2` 只算 `min_used`）
- `design/gdd/save-and-data-safety.md`（`#12 R6/R13` 最佳局、pending/finalize 幂等）
- `design/gdd/hud-and-results.md`（`#13 F1` 面板时机、`R8` 预览真值）
