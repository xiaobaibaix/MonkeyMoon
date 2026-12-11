# 星级与结算（Stars & Settlement）

> **Status**: Draft
> **Author**: 主设计师
> **Last Updated**: 2026-12-10
> **Source**: `docs/game-design/02-设计方案.md` §5.9/§5.9.1/§8.4/§8.6/§6.3.1、`docs/game-design/03-Godot技术方案.md` §4.2（`ResultRecord`）、`design/gdd/systems-index.md`（系统 #11）

## Overview

先把一件事说死：**星级只衡量一件事——你用几只猴子完成了可能的最优解**。

它不衡量快、不衡量稳、不衡量看了广告、不衡量失败几次。它读一个数：判胜帧的 `used`（锁定的诱饵计入其中），再读本关的理论最优 `optimal`（`#6 D3`），两数一比，星就定了。剩下的全是表现层：星星怎么亮、面板怎么出现、下一关是谁。

## Player Fantasy

“我用了三只猴子，跟我猜的一样。”——三星不是奖励，是**确认**：你理解了这个谜题的结构，而且你用最短的解把它解开了。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **星级公式唯一出处** | 唯一实现是本文件 `F1`。其它文档（含 `#6 F2`、`02 §5.9.1`）**只引用，不另立**。`#6` 的校验器只算 `min_used`/`optimal`，不判星。 |
| R2 | **唯一输入 = 判胜帧快照** | 星级只读 `WinEvent` 携带的 `used`（`#9 R6` 判胜帧冻结值）与 `decoy_used`（同帧快照）。它不读 `#5` 的实时计数器、不读存档历史。 |
| R3 | **诱饵封顶** | `decoy_used ≥ 1` ⇒ 本局星级**最多 2★**（`02 §6.3.1`：看穿诱饵才算真理解）。`decoy_used` 从判胜帧已挂载集合推导（`F2`），集合与计数器不一致 → **不结算 + 告警**，绝不 fail-open 给 3★。 |
| R4 | **`used` 语义与不变量** | `used` = **已提交猴数**（`#5 R5` 首次提交即 +1，含链尖与诱饵）；判胜帧要求 `1 ≤ used ≤ pool`，不满足按 `R5` 兜底（不结算、不触发断言）。`remaining = pool − used` 仅用于显示（`F3`），不参与星级、不落盘。 |
| R5 | **脏数据不结算** | `optimal` 缺失或 0（`#6 D3` 应已 FAIL 不加载）、`used == 0`、`used > pool` → 不生成 `ResultRecord`、不写存档、只告警。**任何脏数据都不得给 3★**。 |
| R6 | **判胜帧先算，演出后 finalize** | 判胜帧即计算 `stars`/`used`/`decoy_used` 并**发一次 `ResultRecord` 给 `#12`**（`#12 R13` 据此写 pending，进程被杀可恢复）；演出只做表现，结束后只发 finalize 信号，不重发记录（`R12`）。 |
| R7 | **幂等** | 同一 `WinEvent`（`level_id` + `t`，`t` = `WinEvent.t` 判胜帧号、本会话内唯一；本系统记录为 `t_win`）重复到达 → 直接丢弃；跨会话幂等由 `#12 R13` 的 `run_id` + `frame` 兜底（两种键服务不同层，不冲突）。不做“重放/回看”式二次计算。 |
| R8 | **结算内容归 `#13`** | 本系统只提供 pending `ResultRecord` 与 `remaining`（仅显示口径）；面板形态（三行 + 三星 `#13 F2` + 上枝）由 `#13 R3` 定义（Q1 已裁决）。**不显示**失败次数、诱饵标记、用时（`02 R5`）。 |
| R9 | **星与历史分离** | 存档同时保留：`best_stars`（历史最高星）与“达成该星那一局”的 `used`/`decoy_used`/`t_win`（`#12` 落盘）。二者同源，不出现“3★ / 用 6 只”的自相矛盾。 |
| R10 | **不判解锁** | 解锁由 `#18` 读 `#12` 存档计算（`02 §12.2`）；本系统不参与。 |
| R11 | **不显示、不惩罚失败** | 本系统不读 `#10 FailRecord`、不出失败次数、不做隐藏扣分：连续失败 3 次后以 `optimal` 通关仍是 3★。 |
| R12 | **提交一次，补偿归 #12** | 本系统在**判胜帧**只向 `#12` 发一次 `ResultRecord`（`R6`），finalize 只发信号并读 ack；重试、去抖、崩溃补偿全归 `#12`（单一写盘者）。 |

### 结算演出（表现层，与 `#1 SL4` 对齐）

- **无相机运动**：不使用 `Camera2D` 移动/拉远/缩放（`#1 SL4`）。结算的“拉远”用**结算专用 FX 层**在屏幕空间做位移/构图（与 `#8 R7` 的裁决方式一致），树与月亮坐标不动。
- 判胜后**没有归位**（链未断，`#10 R1`）：胜利演出由 `#11` 自身（上枝亮相，数量 = `remaining`）承接，结束发 `WIN_FX_DONE`，随后 `#13 F1` 出现面板。
- 这些表演不占用玩法输入锁：玩法输入由 `#9 R4` 在判胜时冻结，本系统**不额外加 UI 模态锁**，点按只用于跳过演出。

### `ResultRecord`（GDScript 结构，供 `#12`）

```gdscript
class ResultRecord:
    var level_id: StringName     # #6 D1
    var act: int                 # 1..3（02 §8.3 三幕；首版仅 1），由 #6 关卡表反查，供 #18 统计
    var stars: int               # 1..3（F1）
    var used: int                # >0 且 ≤ pool（R4）
    var decoy_used: int          # ≥0（F2 快照）
    var t_win: int               # 判胜帧号（单调），幂等键（R7）
    # remaining 仅显示派生，不落盘（R4）
```

## Formulas

### F1 星级

```
if used <= optimal:          stars = 3
elif used <= optimal + 1:    stars = 2
else:                        stars = 1
stars = min(stars, 2) if decoy_used >= 1 else stars          # R3 封顶
```

- **定义**：`used` = 判胜帧已提交猴数（含诱饵，`R4`）；`optimal` = 本关理论最少猴数（`#6 D3`；**`#6 R5` 的搜索不允许诱饵入解，因此 `optimal` 永不含诱饵**）；`decoy_used` = 已挂载且 `piece.decoy == true` 的节点数。
- **范围**：`optimal ∈ [1, 9]`，`used ∈ [1, pool]`，`pool ≤ 9`；`stars` 恒 `∈ [1,3]`。
- 示例 1：`optimal = 3`，`used = 3` → 3★（`used == optimal`；因 `optimal = min_used`，`used < optimal` 不会出现）。示例 2：`optimal = 3`，`used = 4`，`decoy_used = 0` → 2★。示例 3：`optimal = 3`，`used = 3`，`decoy_used = 1` → `min(3,2) = 2★`。示例 4：`optimal = 3`，`used = 6` → 1★。

### F2 `decoy_used` 推导

```
decoy_used = |{ n ∈ submitted : n.piece.decoy }|       # 判胜帧快照，含链尖诱饵，与 used 同帧
# 一致性断言只用判胜帧快照本身：
assert decoy_used <= used and used <= pool or 不结算
```

- 由 `#9` 与 `used` **同帧**快照进 `WinEvent`（`#9 R6` 已增字段）。本系统**不读** `#5` 的实时计数器（它跨帧，且归位时会清零）。

### F3 `remaining`（仅显示）

```
remaining = max(0, pool - used)
```

- 示例：`pool = 5`，`used = 4` → `remaining = 1`。它只驱动 HUD “还剩几只猴”，不进 F1、不落盘（`R4`）。

### F4 幕内星级和（只读，供 `#18`）

```
stars_sum(act) = Σ_{level ∈ act} best_stars[level]        # 原始和
if level_count(act) == 0: return 1.0
stars_ratio(act) = stars_sum(act) / (3 × level_count(act))
```

- 本系统只提供**原始和**与带 guard 的比率；解锁门槛的最终判定在 `#18`（`R10`）。

## Edge Cases

| 情况 | 结果 |
|---|---|
| `decoy_used` 缺失 | 按已挂载集合推导；推不出 → **不结算 + 告警**（`R3`），不得给 3★。 |
| `optimal` 缺失/0 | 不生成 `ResultRecord`、不写盘、告警（`R5`；`#6 D2` 应已拦）。 |
| `used == 0` 或 `> pool` | 同上，不结算 + 告警（`R5`/`R4`）。 |
| 毫无新意的重复通关（同 `used`） | 照常结算；`best_stars` 不变、`best 局`记录不变。 |
| 重玩更差（`used` 变大、星下降） | `best_stars` 与 `best 局`（`used`/`decoy_used`/`t_win`）都**不降**（`R9`）。 |
| 同一关同时 2★ 与 3★ 各一局 | `best_stars = 3`；`best 局` 取 3★ 那一局。 |
| `#12` 回 ack 失败 | 本系统只提示 `#13`；重试/补偿归 `#12`（`R12`）。 |
| 重复 `WinEvent` | 幂等丢弃（`R7`）。 |
| 结算演出期间进程被杀 | pending 记录已存（`R6`），下次启动由 `#12` 恢复并 finalize。 |
| 第 3 次失败后（`#10 F4`）以 `optimal` 通关 | 3★（`R11` 无隐藏扣分）。 |

## Dependencies

**本系统依赖**（硬）：

- `#9 够月判定`：`WinEvent`（含 `used`/`decoy_used`/`t_win`/`level_id`，`F2`/`R2`）。
- `#6 关卡数据与校验`：`optimal` 与 `pool`（`D7`/`D6`）；`optimal` 的排除关系（`R5`/`F1`）。
- `#12 存档`：`ResultRecord` 的落盘、ack、pending 恢复（`R6`/`R12`）。

**依赖本系统**（硬）：

- `#13 HUD 与结算界面`：三维内容与星级动画（`R8`；面板布局归 `#13`）。
- `#18 进度与每日挑战`：读存档既有星（`#18` 自己算解锁/收集，`R10`）；`F4` 只读便于对齐。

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
- **GIVEN** `optimal = 3`，**WHEN** `used = 3`、`decoy_used = 1`，**THEN** `stars = 2`（封顶生效，`R3`）。
- **GIVEN** `optimal = 3`，**WHEN** `used = 3`、`decoy_used = 2`，**THEN** `stars = 2`（封顶只生效一次，不叠成 1★）。
- **GIVEN** `optimal = 3`，**WHEN** `used = 5`、`decoy_used = 1`，**THEN** `stars = 1`（先按 `used` 得 1★，封顶不回升）。
- **GIVEN** `optimal` 缺省，**WHEN** 判胜，**THEN** 不生成 `ResultRecord`、不写存档，日志有关警，游戏继续（`R5`）。
- **GIVEN** 判胜帧 `used = 4`，**WHEN** 判胜后 0.2s 进程被杀，**THEN** 重启后 pending 记录存在、`stars` 与 `used` 与判胜帧一致（`R6`）。
- **GIVEN** 同一 `WinEvent` 被投递两次，**WHEN** 第二次到达，**THEN** 无重复结算、无重复写盘（`R7`）。
- **GIVEN** 玩家先以 `used = 2`（3★）通关，再以 `used = 6`（1★）通关，**WHEN** 查询存档，**THEN** `best_stars = 3` 且 `best 局.used = 2`，两者同源不矛盾（`R9`）。
- **GIVEN** 空幕（`level_count = 0`），**WHEN** 调 `F4`，**THEN** 比率返回 `1.0` 而非除零（`F4`）。
- **GIVEN** 连续失败 3 次后以 `optimal` 通关，**WHEN** 结算，**THEN** `stars = 3`（`R11`）。
- **GIVEN** 判胜演出中玩家点屏，**WHEN** 跳过，**THEN** 玩法输入仍冻结、无额外 UI 锁、`ResultRecord` 内容不变。
- **GIVEN** 结算面板，**WHEN** 检查内容，**THEN** 由 `#13 R3/F2` 决定形态（三行 + 三星 + 上枝），无失败次数、无诱饵标记（`R8`）。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 三星是否要给一次“额外提示音/光环”以强化确认感 | 待定 | 音频设计 | 音频系统立项时 |
| Q2 | `best 局` 是否需要在游戏内可见（如关卡选择的“个人最佳”） | 待定 | 主设计师 | 关卡选择实现前 |
| Q3 | 每日挑战（`#19`）的星级是否复用本公式 | 已决：复用（`#19 R5` 直接引用 `F1`；每日的“挑战口径”是档位差，不是另一套星级） | 主设计师 | 已关闭 |

## 相关文档

- `docs/game-design/02-设计方案.md` §5.9（结算流程）、§5.9.1（星级公式原文）、§8.4（样例关卡星级）、§6.3.1（诱饵封顶）
- `docs/game-design/03-Godot技术方案.md` §4.2（`ResultRecord` 骨架、`apply_result`）
- `design/gdd/moon-reach.md`（`#9 R6` `WinEvent`，含 `decoy_used`）
- `design/gdd/level-data-and-validation.md`（`#6 D7` `optimal`、`R5` 排除关系、`F2` 只算 `min_used`）
- `design/gdd/save-and-data-safety.md`（`#12 R2/R6` 写入点与星级单调、pending 恢复）
- `design/gdd/hud-and-results.md`（`#13 F1` 面板时机、`R8` 单一真值）
