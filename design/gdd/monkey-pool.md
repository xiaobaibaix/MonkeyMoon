# 猴池与翻找（Monkey Pool & Foraging）

> **Status**: Draft
> **Author**: 主设计师（AI 起草）+ 用户批准
> **Last Updated**: 2026-12-10
> **Implements Pillar**: Pillar 1「物理直觉优先」 / Pillar 3「一眼可读，两手可玩」
> **Systems Index**: #7 · MVP: Yes · MVP Block: 3（铺量：池配比与翻找手感）
> **Category**: Gameplay

## Overview

猴池与翻找负责“这一关你手里有什么猴、它们怎么被拿到”：池内配比与摆放（猴山 `pile_rect`）、拾取交互（拖起 / 放回）、栖架暂存（`shelf`，6 格）、以及**辨识成本**——玩家必须靠身体线索（胖瘦、呼吸、拖起时的手感）判断哪只值得用，而不是靠菜单筛选或概率抽卡。

它**不**拥有：数值（`#2` 的 `w/C/L`）、吸附与提交（`#4`/`#5`）、关卡合法性（`#6` 的 `pool_size ≤ 9`、病猴/诱饵节奏）、星级（`#11` 的 `used` 计数）。本系统只回答三件事：**池里有谁、玩家怎么拿到它、拿错/拿对了怎么反馈**。

## Player Fantasy

“我扫一眼就知道先拿哪只。”池子不是仓库，是一堆**身体**：胖的沉、病的飘、诱饵看着最像能用的那只。翻找的乐趣在于**用眼睛和手感做判断**，而不是点开列表比数字——所以本系统故意不给排序、不给筛选、不给数值预览。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **池容量 ≤ 9** | 与 `#6 D4` 同一上限（`02 §5.2`：超过 9 只，翻找从“找”退化为“数”）。超出 → 关卡校验 FAIL，本系统不做运行期截断。 |
| R2 | **池是“堆”，不是“格”** | 池内按 `pool[]` 数组序自下而上堆叠（`#1 F6` 的 `pile_rect`），后放的在上层。**抽走一只 → 上方猴按重力塌落**（`02 §5.2` 的轻微塌落）；被压住的猴**抽不出来**，判据 = `blocked_by`：堆叠序中位于自己**上方**且绘制矩形与自己相交的猴。塌落后不恢复原坑位（这一点与 R4 的“池内拖起回原位”不冲突：R4 只在**没有发生位移**的拾取里生效）。 |
| R3 | **单指拾取，进入拖拽那帧才置 `Dragging`** | 按下先经 `#4` 的 `PICK_RADIUS`（`drag-and-snap.md` R2，本系统**不另立半径**）：按下命中只记候选，手指移动超过 `DRAG_THRESHOLD` 且满 `0.15s`、`#4` 进入 `DRAGGING` 的那一帧，本系统才把该猴置为 `Dragging`（`#2` 的五态之一）。**没有“锁定/解锁”按钮**（`02 §5.7` 的锁定是“挂上后不可自由拖走”，不是拾取前置）。 |
| R4 | **池内拖起回本坑位；栖架拖回落堆顶** | 从**池内**拖起、没离开池区就松手 → 回本坑位（`R2` 的堆叠坐标）；从**栖架**拖回池区 → 落到当前堆顶（`02 §5.3`“从栖架拖回猴山会掉进猴山、不回收”），不回原坑位。回位后 `Available`，`used` 不计数。 |
| R5 | **栖架暂存 6 格，FIFO 只作占用统计** | `shelf_rect` 是 `#1 F7` 的**左下 2×3 格**（不是横排 6 格，也不是池子上方）；拖到栖架松手 → `Staged`，占一格。满 6 格后再放 → 拒绝并回池（`02 §5.4` 的“先挑后挂”是给玩家留思考时间，不是无限仓库）。“FIFO”只统计**放入时间**（用于 HUD 与动画排队），**不是淘汰顺序**——`02 §5.4` 明说手牌可随时换。 |
| R6 | **辨识线索必须来自身体，不来自 UI** | 池内每只猴只有：轮廓（kind）、呼吸/晃动（`sick` 的飘、`decoy` 的“过于正常”）、拖起瞬间的手感（`#4 R5` 的 `sick` 拖起发飘）。**禁止**在池位上叠加数值标签、星标、颜色分类。 |
| R7 | **诱饵在拾取阶段暴露，不在悬浮阶段** | 诱饵的破绽 = 拖起后手上“发飘/轻得不对”（`02 §5.7`、`#5` Edge）。松手回池后仍不回明显答案——玩家只能记住“这只手感不对”。`decoy` 不影响数值（`#2` Q6）。 |
| R8 | **池内配比由关卡数据决定，本系统不随机** | 运行期**不抽卡**：`pool[]` 是什么就是什么。抽取权重表（`F3`）只服务 `#19 每日挑战` 的“从合格关卡池挑关”，不进单关。 |

### 状态机

位置状态沿用 `#2` 的五态，本系统只说“池子”这一侧发生了什么；挂载语义（`PRE_PLACED/SEATED/LOCKED/BROKEN`）归 `#5`：

```
Available ──#4 进入 DRAGGING──▶ Dragging ──放回池区/栖架──▶ Available / Staged
                              └─提交（#5）──▶ Mounted（#5 的 PRE_PLACED → SEATED → LOCKED）
Staged ──拖起（#4 进入 DRAGGING）──▶ Dragging
Mounted ──断链（#5 的 BROKEN）──▶ Restoring ──归位结束──▶ Available（回池，按断前堆叠还原）
```

- `Dragging` 是**唯一**能提交的位置状态；`Staged` 必须先被拖起（避免“栖架上双击自动挂”的捷径）。
- **常规拆除（`#8`）不改池**：拆下的猴回池顶（`02 §5.3`），但不是从 `Mounted` 直接跳 `Available`——它先经 `#5` 的断链/拆卸语义回到手里或池顶。诱饵锁定后拆不掉（`#5 R11` 的 `PROTECTED`），永远留在 `Mounted`。
- `Mounted → Available` 的**唯一**路径是断链归位（`#5` 的 `BROKEN → 归位 → UNPLACED`），不是“常规拆除”。


### 池子布局（与 `#1` 的契约）

- `pile_rect`：**一律读 `#1 F6` 的 `pile_rect`**（`#1 scene-and-level-structure.md` 的 §Detailed Design；9:16 基准下是屏幕右下 `x ∈ [2.2, 5.0]`、`y ∈ [-5.2, -2.2]` 格，视宽变化时由 `#1 F6` 给出新值）。本系统**不硬编码**这两个数，也不做“整体上移”兜底。
- 池内布点：按 `pool[]` 序自下而上堆叠，相邻猴的**绘制矩形不相交**（R2 的 `blocked_by` 判定依赖它），水平抖动 ≤ 0.15 格；**不缩猴子**（缩放会毁掉“看轮廓认种类”的线索，R6）。9 只的上限由 `pile_rect` 面积（8.4 格²）与单猴绘制半径（0.45 格）决定，平均每只 ≈0.93 格²。
- `shelf_rect`：`#1 F7` 的**左下 2×3 格**（与地上的猴山**不同层**，`#1` 的 `Shelf` 落在 world 层、非跟随相机），6 格；格子顺序 = 放入时间序（FIFO 只作统计与动画排队）。
- 两矩形都由 `#1` 定义、**不由本系统改**；本系统只读它们做布局与命中。

## Formulas

### F1 池容量与配比合法性

```
pool_size = pool.size()                         # ≤ 9（R1 / #6 D4）
# 互斥三划分，每只猴恰好落进一个桶：
healthy_count = count(pool, sick=false ∧ decoy=false)
sick_count    = count(pool, sick=true)          # 含 sick∧decoy（#6 D5/D6 用它）
decoy_count   = count(pool, decoy=true)         # 含 sick∧decoy（#6 D7 用它）
assert healthy_count + sick_count + decoy_count - count(pool, sick=true ∧ decoy=true) == pool_size
# 等价写法（避免重复计 sick∧decoy）：decoy_healthy = count(pool, decoy=true ∧ sick=false)
```

- 变量：`pool[]` 来自关卡 JSON（`#6 R1`）；`sick`/`decoy` 可同件（`#2` Q6）。
- 示例：`A1-05`：`pool = [normal, normal, normal, normal]`，`pool_size=4`、`sick_count=0`、`decoy_count=0`、`healthy_count=4`——与前 10 关的节奏一致（`#6 D5`）。含病猴诱饵的示例：`pool = [normal, normal, sick∧decoy]` → `healthy_count=2`、`sick_count=1`、`decoy_count=1`、`pool_size=3`。
- 约束来源：`#6 D4`（≤9）、`#6 D5/D6`（病猴节奏）、`#6 D7`（每只猴要么入解要么诱饵）。

### F2 栖架容量与溢出

```
shelf_slots = 6
overflow(attempt) = staged_count ≥ shelf_slots    # → 拒绝，回池（R5）
```

- 示例：栖架已有 6 只，玩家拖第 7 只过去 → 松手回池，无提示音（“放不进去”由空间本身表达，不弹窗）。

### F3 抽取权重（只服务 `#19`，不进单关）

```
w_kind(kind) = weight[kind] / Σ weight
# 初始表（示例值，待 Q1 裁决后由 #19 定稿）：normal 4 · longtail 3 · fat 2 · baby 2 · twintail 1 · spring 1
```

- 示例：`#19` 从合格关卡池里抽 10 关时按 `w_kind` 加权；**“每 10 关至少 1 只 baby/twintail”不是本公式的推论**，若需要这类保证，必须走 Q1 的约束求解（本表只给权重，不给保证）。
- **作用域**：单关的 `pool[]` 是设计师手填的，**不受**本表影响；本表只用于程序化生成（`#19`）与未来的关卡生成器。

### F4 HUD 计数

```
remaining = pool_size - used                      # used 只读 #5 / #11 的唯一计数器
```

- **HUD 只显示“还剩几只”**（`remaining`，`02 §5.9.3`）；不显示 `used/limit`，也不显示 `mounted_count`。示例：`pool_size=4`、已挂 3 只 → HUD 显示 `1`（不是 `3/4`，也不是 `4/4`）。
- 口径来源：`used` 只从 `#5`（`mounting-state-machine.md` AC14/Q3）读，**本系统不重算、不缓存第二份**。普通猴卸下会退款（`used−1`，`02 §6.3.1`），所以 `remaining` 会回升；诱饵锁定不退款（`PROTECTED`）。`#7 Q5` 已由 `02 §6.3.1` 裁定：`used` **含诱饵**。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 池子被拖空 | 猴山空、HUD `pool_size/pool_size`，无报错；玩家仍可拆回（`#8`）。 |
| 栖架满还要放 | 回池原位（`F2`），无提示音、无红闪——拒绝由“放不进去”表达。 |
| 同一帧两只猴被拖起（多指） | 只认**最先落下的那一指**；第二指忽略（`#4` 的 `Dragging` 单例守卫）。 |
| 拖起时恰好断链 | 先走 `#5` 的断链（`BROKEN`），`#4` 取消当前拖拽（`#4 R9`），该猴回 `Restoring`；本系统不与断链抢状态。 |
| 诱饵锁定后再次按下 | **不可拾取**（`#5` 的 `LOCKED` 不可拖动，`#4` 的 `can_pick` 直接拒绝）；`PROTECTED` 只在拆除路径引用。 |
| 池内两只猴重叠（摆位过密） | 命中取**最近点**，同距时取更靠上层（绘制序）；`#4 PICK_RADIUS` 内无候选 → 不拾取。 |
| 池区被 HUD/安全区压到 | `#1 LVL_MOON_UI` 已保证判定圆不与 `pile_rect` 相交；视宽变化时 `pile_rect` 由 `#1 F6` 重算，本系统只读，**不做整体上移兜底**（与 SL5“内容带不变”一致）。 |
| `pool` 空（异常数据） | `#6 D3` 已 FAIL，运行期兜底：池区空、HUD `0/0`，不崩。 |
| 暂停/切后台后回来 | 池位不变、`Dragging` 取消回 `Available`（不让“半拖”跨暂停存活）。 |
| 失败归位（`#5` 的 `BROKEN → 归位`） | 池按**断前堆叠**还原（含塌落后的位置），栖架**保留**断前挑选，`used` 清零（`#5 R8`、`02 §5.8`）。 |
| 关卡重开 | 全部回 `Available`，`used=0`，栖架清空，池按 JSON 的 `pool[]` 序重摆（R2）。 |
| 玩家把猴挂到栖架又马上拆掉 | 不消耗、不计 `used`（`#5` 的 `Staged` 不参与星级）。 |

## Dependencies

**本系统依赖**（硬）：

- `#2 猴子数据模型与图鉴`：`kind`、`sick`/`decoy` 标记、身体尺寸（决定池位摆放与命中半径）。
- `#4 拖拽与吸附`：`_pick_anchor()` 的选中与拖起/放回语义；本系统不自己写射线/命中。
- `#5 挂载状态机`：`Dragging/Staged/Mounted/Restoring` 的状态归属、`used` 计数、`PROTECTED` 的拒绝、失败归位。
- `#1 场景与关卡结构`：`pile_rect`/`shelf_rect` 与 `LAYER_MONKEY`（`#1` 的接口契约）。

**依赖本系统**（硬）：

- `#6 关卡数据与校验`：读 `pool[]` 的配比与 `decoy` 标记做 D7 校验；本系统是它唯一的“池”语义来源。
- `#9 够月判定`：池内猴的 `L` 参与“最长链”上界；本系统不参与几何。
- `#11 星级与结算`：`used` 的显示与“诱饵惩罚”口径。
- `#19 每日挑战`：`F3` 的抽取权重。

**软依赖**：`#13 UI` 的池区视觉、`#8 拆除` 的回池动画。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `PILE_MAX` | 9 | `7–9` | 池容量上限（`#6 D4` 同源）；**下限 7**：`02 §8.4` 的 A1-16 就是 `pool=7`，调到 6 会把已设计关卡判死 |
| `SHELF_SLOTS` | 6 | `6`（未验证前不动） | 暂存深度；6 有权威出处（`02 §5.3`、`§9`），4–8 没有 |
| `POOL_FORMATION` | 堆叠（自下而上） | 堆叠 / 网格 | 池子排布；改动会影响 `blocked_by` 与“那只被压住”的空间记忆 |
| `DECOY_TELL_MULT` | `×0.6`（相对 `#4 FOLLOW_TAU`） | `0.4–0.8` | 诱饵拖起发飘的相对强度；**归属 `#4` 的手感参数**，本系统只声明倍数，不另立绝对值 |

## Acceptance Criteria

- **GIVEN** 一关 `pool[]` 有 4 只猴，**WHEN** 关卡开局，**THEN** 池区按数组序自下而上堆 4 只、每只绘制矩形 ⊆ `pile_rect` 且与 HUD 带不相交（基准 9:16），HUD 显示剩余 `4`。
- **GIVEN** 玩家拖起池内一只猴，**WHEN** 拖到池区任意位置松手，**THEN** 它回**原位**（不是最近空位），状态回 `Available`，`used` 不变。
- **GIVEN** 栖架已满 6 格，**WHEN** 玩家拖第 7 只到栖架松手，**THEN** 它回池原位，无提示音、无报错。
- **GIVEN** 一只 `decoy: true` 的猴，**WHEN** 玩家拖起它，**THEN** 跟随延迟按 `#4 FOLLOW_TAU × DECOY_TELL_MULT` 变化（表现层，可测）；`#2` 的 `w/C_eff` 与 `#3` 的 `L_eff` **逐字段不变**；松手回池后池内不显示任何标记（R7）。
- **GIVEN** 池内两只猴在 `#4 PICK_RADIUS` 内重叠，**WHEN** 玩家点击重叠处，**THEN** 选中更近的那只；同距时取绘制序更上层。
- **GIVEN** 玩家把猴放到栖架后再拖起提交，**WHEN** 提交成功，**THEN** `used + 1`（以 `#5` 的计数器为准）、池区按堆叠塌落（R2）、栖架空出该格。
- **GIVEN** 关卡重开，**WHEN** 重新加载，**THEN** 所有猴回 `Available`、栖架清空、`used=0`。
- **GIVEN** 一次失败归位，**WHEN** 归位动画结束，**THEN** 池内猴按断前堆叠还原、栖架保留断前挑选、`used=0`（与“重开”区分开）。
- **GIVEN** 池内存在被压住的猴，**WHEN** 玩家点击它，**THEN** 不进入 `Dragging`（`blocked_by` 非空），且给出与“抽不动”一致的表现，不弹窗。
- **GIVEN** `pool[]` 含 10 只（超限），**WHEN** 运行关卡校验，**THEN** `#6 D4` FAIL（本系统不做运行期截断）。
- **GIVEN** 暂停后切回，**WHEN** 恢复，**THEN** 没有 `Dragging` 残留，池位与 `used` 与暂停前一致。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 池内配比是否要在“关卡生成器”阶段用 `F3` 的权重做约束求解（保证每关至少 1 只 baby 之类的可解性） | 待定 | 主设计师 | 写 #19 前 |
| Q2 | 栖架的 6 格组件是否由 `#13 UI` 与 `#1` 的 `Shelf` 节点共用（FIFO 只作统计，不绑空间方向） | 待定 | UI | UI 立项时 |
| Q3 | 视宽变化时 `#1 F6` 的 `pile_rect` 重算策略（本系统只读，不再自己上移） | 待定 | 技术 | `#1` 定稿后 |
| Q4 | 诱饵的“拖起发飘”是否还需要一次性的“手感回弹”延迟来加强记忆（`#4` 的 `follow_lag` 是否要差异化） | 待定 | 主设计师 | 原型验证后 |
| Q5 | `used` 是否含诱饵 | **已裁**：含（`02 §6.3.1` R-DECOY-1）；诱饵锁定不退款 | 主设计师 | 已闭合 |

## 相关文档

- `docs/game-design/02-设计方案.md` §5.2 猴山、§5.4 栖架、§6.3.1 诱饵口径、§8.4 关卡详表
- `design/gdd/monkey-data-model.md`（`#2` 的 `pool[]` 字段、`decoy`/`sick`）
- `design/gdd/drag-and-snap.md`（`#4` 的拾取与放回）
- `design/gdd/mounting-state-machine.md`（`#5` 的 `Dragging/Staged/Mounted/Restoring` 与 `PROTECTED`）
- `design/gdd/level-data-and-validation.md`（`#6` 的 `pool_size ≤ 9`、病猴/诱饵节奏）
- `design/gdd/scene-and-level-structure.md`（`#1` 的 `pile_rect`/`shelf_rect`）

## Review Log

| 日期 | 事件 | 结论 / 动作 |
|---|---|---|
| 2026-12-10 v1.0 | 首版落盘 | 9 条 AC、F1–F4、五条 Q |
| 2026-12-10 v1.1 | 独立复评（game-designer + qa-lead） | FAIL：堆叠/塌落缺 blocked_by、shelf_rect 方向错、状态机与 #5 不对齐、F4 used 双计、HUD 口径冲突、PILE_TAP_SLOP 越权；**已按 18 条修正，未再复评** |
