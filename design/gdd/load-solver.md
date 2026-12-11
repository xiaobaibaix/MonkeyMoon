# 承重求解器 (Load Solver) — System GDD

> **Status**: Draft (v1)
> **Author**: game-designer（主代理执笔，待评审）
> **Last Updated**: 2026-12-10
> **Implements Pillar**: 每只猴子都重要 / 外化你的推理
> **Systems Index**: System **#3（承重求解器）**，设计顺序**第 4 位**（Core，MVP，M）
> **Depends on**: `monkey-data-model.md`（#2，w/C/shear/sick 数值）、`scene-and-level-structure.md`（#1，锚点与风）
> **Feeds**: `#5`（窗口与断链判定）、`#4`（R6 预告）、`#6`（离线校验器）、`#8`（断链演出）、`#9`（够月判定）

---

## Summary

**纯计算，无状态**。给定一条已挂好的链，算出每个连接点的 `L_eff / C_eff`；给一个“如果挂在这里”的假设，算出假设后的比值。

它**不**计时、**不**置 BROKEN、**不**播动画：窗口归 #5，演出归 #8。这样“谁把 `window_left` 改了”这类多写者问题从根上不存在（#5 Q5 的收口）。

---

## Overview

**玩家幻想**：我不用看数字，猴子的表情告诉我哪根枝已经在硬撑——然后我把它托住，链子松了。

**负责**：`evaluate(joint)`、`evaluate_all()`、`preview_ratio(parent, ghost)`、档位映射。

**不负责**：窗口计时（#5）、BROKEN 判定（#5）、表情与抖动（#14）、断链演出（#8）、离线校验脚本本身（#6 调用本公式）。

---

## Detailed Design

### Core Rules

**R1 — 数据结构（单父树）**
```gdscript
class ChainNode:
    id: StringName
    kind: MonkeyKind
    sick: bool
    parent_joint: Joint            # 唯一父关节；根为 null
    child_joints: Array[Joint]     # 下家（双尾猴 = 3 个）

class Joint:
    id: StringName
    parent_node: ChainNode         # 承重方（上家）
    child_node: ChainNode          # 挂在上面的那只（下家）
    parent_anchor: Vector2         # 世界坐标
    child_anchor: Vector2
    supporter: ChainNode = null    # 托举者（侧向，不形成父边）
```
- 单父：`#2 Q1` 已裁“尾 = 下家分叉”；`03 §5.1/§5.2` 已于 2026-12-10 回改为单父树 + 后缀和 + `C` 归承重方（G8 已收口）。
- `supporter` 不参与 `parent_joint`，只做负载折半。

**R2 — 主公式（唯一权威实现）**
```
w_eff(n)  = n.kind.weight × (0.6 if n.sick else 1.0)          # #2 病态 w×0.6
C_eff(j)  = j.parent_node.kind.capacity × (0.67 if j.parent_node.sick else 1.0)
β_eff(j)  = 0.25 × j.child_node.kind.shear_factor × (1.5 if wind_active else 1.0)
W_sub(j)  = Σ_{n ∈ 子树的全部下家猴} w_eff(n)                  # 含 child 及其下家
x_sub(j)  = Σ w_eff(n)·n.pos.x / max(W_sub, 0.001)             # 水平重心
Δx(j)     = |x_sub(j) − j.parent_anchor.x|                     # 只取水平，垂直叠放不产生剪切
L_eff(j)  = W_sub(j) + β_eff(j) × Δx(j)
if j.supporter ≠ null: L_eff(j) ×= 0.5                         # 托举分担
ratio(j)  = L_eff(j) / C_eff(j)
```
- **C 属于承重方（parent_node）**。`03 §5.2` 写成 `joint.child.kind.capacity` 是错的，须改（G8 第 2 条）。
- **枝根关节**（承重方是枝条本身）取 `C_eff = parent_branch.grip`；`grip ≤ 0` 解释为**不限**，`C_eff = INF`、该关节永不超载（`#1` 的 grip 语义）。
- **`C_eff` 算出后立即 `round1`**（与 `#2` F2/F8 一致）；比较与判档一律用十分位整数 `tenths(C_eff)` vs `tenths(L_eff)`，避免 `2.01 > 2.0` 这类伪超载。
- **`shear_factor` 取 child（下方那只）**——弹簧在下家身上，摆动先由它吸收再传到该关节。`#2` F1 写"承重方"是笔误，已改为 child 口径（m00764 评审裁决）。
- 单位：w/C 用格，Δx 用格（1 格 = 100 px，`#1`）。

**R3 — 全树求解**
```
evaluate_all(chain) -> Array[JointEval]
  1. 从根做前序，得到拓扑序（父先于子）
  2. 逆序累加子树的 W_sub 与 x_sub（后缀和，O(n)）
  3. 顺序逐关节算 L_eff / ratio
```
- 复杂度 O(n)，n = 关内已挂猴子数（≤ 9，与 `#6 D4` 的池上限同源；`#2` 的 12 是「图鉴条目数」，不是同关上限）。
- 结果按 `joint.id` 排序返回，保证确定性。

**R4 — 预挂预告（给 #4 R6）**
```
preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary
  # 入参 ghost_pos 必须是「吸附解算后的位姿」（不是手指位置），与提交同一坐标空间
  target   = ratio(phantom, parent_node, child_kind, child_sick)
  parent_j = ratio(已存在的 parent 关节，含 phantom 加入后的子树)
  worst    = max(target, parent_j)  # 祖先关节可能先断，只预告一个会漏报
  return { "target": target, "parent": parent_j, "worst": worst, "joint_id": ... }
```
- **只算目标关节与其承重方关节，不建关节、不改链、不动 `used`**。
- **与提交共用同一个负载核**：`_joint_load(joint, extra_child)` 是唯一实现，`evaluate_all` 与 `preview_ratio` 都调它，不许各写一份。
- **预告不做托举折算**：新关节尚不存在，托举是提交后的动作；`supporter` 只影响已存在的关节。
- **返回必须带整数判据**：`{ target_tenths, parent_tenths, target_c_tenths, parent_c_tenths, worst, joint_id }`，其中 `*_tenths = tenths(L_eff)`；`#5 R11` 的 `commit_check` 与本函数必须读同一组整数，禁止再各算一次 float。
- 调用前提：`can_attach(parent_node)` 为真（接口未满）；已满直接返回拒绝，不给 ratio。

**R5 — 档位（只做映射，不做判断）**
```
band_of(ratio) = NORMAL      if ratio ≤ 0.7
               = TIRED       if 0.7 < ratio ≤ 1.0
               = GRIT        if 1.0 < ratio ≤ 1.2
               = COLD_SWEAT  if ratio > 1.2
```
- “惊恐”档由 #5（窗口最后 0.8s）派生，不入本系统。
- 档位判定只用 **十分位整数**：`r_t = tenths(L_eff) / tenths(C_eff)` 按 `≤0.7 / ≤1.0 / ≤1.2 / >1.2` 比较，禁止混用 float 容差（与 R6 的 `overloaded` 判据同一套整数）。

**R6 — 精度与确定性**
- 内部用 `float`（64-bit），**`C_eff` 与 `L_eff` 在算出后立即 `round1`**（与 `#2` F2/F8 同一套），`ratio = tenths(L_eff)/tenths(C_eff)` 用十分位整数相除。
- 判定超载只看 `tenths(L_eff) > tenths(C_eff)`，禁止 `ratio > 1.0 + eps` 这类浮点容差（`03 §5.3` 的 `+1e-9` 与 `+1e-4` 两套容差统一为十分位整数比较）。
- 同一输入必得同一输出；不含随机、不含时间。

**R7 — 版本与缓存**
- `chain_version: int` 在每次挂载/卸载/换位/托举成功后 +1。
- `evaluate_all` 缓存键 = `(chain_version, wind_active)`；同键重查直接返回缓存（`wind_active` 变了但 `chain_version` 不变时不得命中旧缓存）。
- `preview_ratio` 不进缓存（ghost_pos 每帧变）。

**R8 — 与 #5 的契约**
- #5 调 `evaluate(joint) -> JointEval`（`evaluate_all` 的单关节视图，走同一负载核；未缓存时内部先算整树再取该关节）得到 `ratio`，自己决定是否进入 STRAINING、窗口多长、何时 BROKEN。
- #5 **不得**自己算 `L_eff`；#3 **不得**读写 `window_left`。
- 托举生效后 #5 需要重算：调 `evaluate(joint)`（#3 已把 supporter 折半算进去）。

**R9 — 与 #6 校验器的关系**
- `#6` 的离线校验必须调用同一函数（`evaluate_all`），禁止复写公式。
- **搜索必须调 `evaluate_all` 做超载剪枝**（`#6 R5`）；`declared optimal` 只用于结果比对，不用于搜索。
- `#6` 的搜索态**不建模 `supporter`**（托举只发生在玩家手里），但**托举后的负载必须算**（`#5 F5` 的记账规则）；因此 `optimal` 不得依赖托举——某关若只有靠托举才成立，`#6 R1` FAIL，由设计师改几何，而不是放宽搜索。
- 唯一签名：`evaluate_all(chain) -> ChainLoadResult`（与 `#6`、`03 §9.3` 统一；`wind_active` 走 `chain` 上的开关，不进签名）。

**R10 — 性能红线**
- `evaluate_all` ≤ 50 µs（12 只猴，GDScript）。
- `preview_ratio` ≤ 5 µs。
- 禁止在 `_process` 里对全树逐关节调用 `subtree()` 分配数组（`03 §5.2` 现有写法就犯这条，G8 第 3 条）。

### 数据结构（返回值）

```gdscript
class JointEval:
    joint_id: StringName
    w_sub: float
    beta_eff: float
    dx: float
    l_eff: float          # 已 round1
    c_eff: float          # 已 round1（枝根 grip≤0 时为 INF）
    ratio: float
    band: int             # 标称档（数值/音频用）；#14 用 ratio + 迟滞判定表情，不查 band
    l_tenths: int         # tenths(L_eff)，#5 R11 的 load_after 用它
    c_tenths: int         # tenths(C_eff)，#5 R11 的 allowed_load 用它（INF 时为 0x7fffffff）
    overloaded: bool      # l_tenths > c_tenths，#5 只读它
    supported: bool
```

---

## Formulas

### F1 单关节负载
```
L_eff = Σw_eff + 0.25 × shear_mult(child) × wind_mult × |Δx|
```
- 示例：下家子树 W=2.0、child.shear=1.0、Δx=2 格、无风 → L=2.0+0.5=2.5 格。

### F2 容量
```
C_eff = round1(C(parent) × (0.67 if parent.sick))
```
- 示例：normal 父（C=3.0）生病 → 3.0×0.67 = 2.01 → **2.0 格**（不是 2.01）。
- 枝根：`C_eff = grip`；`grip ≤ 0` → `INF`（不限）。

### F3 比值与档位
```
ratio = L_eff / C_eff
band  = NORMAL(≤0.7) / TIRED(≤1.0) / GRIT(≤1.2) / COLD_SWEAT(>1.2)
```
- 示例：L=2.5、C=3.0 → ratio 0.833 → TIRED。

### F4 托举
```
L_eff' = L_eff × 0.5
supporter 自身 L_eff += 0.5 × L_eff_target      # 由 #5 写入 supporter 关系后重算
```
- 示例：目标 L=4.0 → 托举后 2.0（回 STABLE，若 C=3.0）；托举者 +2.0。

### F5 预告
```
ratio_preview = (Σw_eff(现有) + w_eff(ghost) + β_eff(ghost)·Δx') / C_eff
```
- 示例：normal 父（C=3.0）已有 W=1.0，挂 fat（w=2.0，Δx=0.3）→ (1.0+2.0+0.075)/3.0 = 1.025 → GRIT。

### 常量表（本系统 owner）

| 常量 | 值 | 说明 |
|---|---:|---|
| `BETA` | 0.25 格/格 | 剪切系数 |
| `SICK_W` | 0.6 | 病态重量系数 |
| `SICK_C` | 0.67 | 病态容量系数 |
| `WIND_MULT` | 1.5 | 风对 β 的放大 |
| `SUPPORT_HALF` | 0.5 | 托举分担 |
| `EPS` | 1e-9 | 浮点比较容差 |

---

## Edge Cases

- **单猴无关节**：`evaluate_all` 返回空数组；`preview_ratio` 仍可算（父=枝根）。
- **空子树**：`W_sub=0`，`ratio=0`，不除零（分母 `C_eff ≥ 0.4`）。
- **supporter 是 STRAINING 关节的下家**：允许；不形成环（`supporter` 不进 `parent_joint`）。
- **同一只猴被托举两次**：`#5` 保证一条关节只有一个 `supporter`；`#3` 按 0.5 只折一次。
- **重挂中**：`#5` 传入 `replacing_joint` 由 #5 排除，`#3` 只管当前树。
- **风开关**：`wind_active` 由 #1 关卡字段给；变化后 `chain_version` 不变，但缓存需带 `wind_key`（R7 补：缓存键 = `(chain_version, wind_active)`）。
- **断链后**：`#5` 从树中移除该节点与子树，`chain_version+1`。
- **双尾分叉**：`child_joints` 有 3 个（两只尾 + 一只托举挂点），`#3` 无特殊处理——子树求和天然支持。但 `03 §5.1` 的多父 DAG **不支持**（已裁单父）。
- **ratio 恰好 1.0**：`ratio ≤ 1.0 + EPS` 归 TIRED，不归 GRIT（边界偏宽容，避免临界点闪断）。
- **NaN/Inf 防护**：`C_eff ≤ 0` 或 `W_sub < 0` → 返回 `ratio = INF` 并断言（调试期崩溃，发布期钳到 99）。

---

## Dependencies

| 系统 | 方向 | 提供 | 硬/软 |
|---|---|---|---|
| #2 | 读 | `weight / capacity / shear_factor / sick` | 硬 |
| #1 | 读 | 锚点世界坐标、`wind_active` | 硬 |
| #5 | 我提供 | `evaluate / evaluate_all / preview_ratio / band_of` | 硬 |
| #4 | 我提供 | `preview_ratio`（R4） | 硬（R6 依赖） |
| #6 | 我提供 | `evaluate_all`（禁复写） | 硬 |
| #8 | 我提供 | `JointEval`（用于演出定位） | 软 |
| #16 | 我提供 | 逐关节 `ratio`（绷紧层取全树 `max`） | 硬 |

**双向要求**：#2 需在 GDD 里承认 `C` 属于承重方（parent）；#5 需删掉自己算 `L_eff` 的任何描述。

---

## 跨文档缺口（本系统要回改上游的 3 条）

| # | 缺口 | 归属 | 修法 |
|---|---|---|---|
| G8 ✅ | `03 §5.1` 多父 DAG / `parent_joints` | 03 | **已回改**：`parent_joint` 单父 + 单根树 |
| G8b ✅ | `03 §5.2` `allowed_load = child.kind.capacity` | 03 | **已回改**：`Joint.capacity() = parent.capacity × sick_mult`，枝根取 `branch.grip` |
| G8c ✅ | `03 §5.2` 逐关节 `subtree()` 分配 + `update_state` 写在 solve 里 | 03 | **已回改**：后缀和 O(n)；`update_state(eval)` 只由 #5 调 |

---

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `BETA` | 0.25 | 0.20–0.30 | 横向展开的惩罚强度 |
| `SICK_W` | 0.60 | 0.50–0.70 | 病猴轻多少 |
| `SICK_C` | 0.67 | 0.60–0.75 | 病猴承重少多少 |
| `WIND_MULT` | 1.50 | 1.3–1.7 | 风关难度 |
| `SUPPORT_HALF` | 0.50 | 0.4–0.6 | 托举救援力度 |

---

## Visual/Audio Requirements

- 无（纯计算）。`band` 只服务数值/音频；`#14` 用 `ratio` + 迟滞判定表情（避免 band 的阶跃在动画上抖动）。

---

## Game Feel

- `evaluate_all` 必须在挂载当帧内完成（≤50µs），不允许跨帧延迟，否则表情会晚一帧。
- 预告必须与提交后的第一次 `evaluate` 结果一致（AC 有断言）。

---

## UI Requirements

- 无。

---

## Cross-References

- 上游：`02 §5.6/§5.6.4/§5.6.5`、`03 §5.1–5.3`、`#2`
- 下游：#4 R6、#5 R3/R10、#6 校验器

---

## Acceptance Criteria

1. **GIVEN** 单猴挂在枝根，**WHEN** `evaluate_all`，**THEN** 返回 1 个 `JointEval`，`ratio = w/C(parent)`，且 `Δx` 按水平重心算。
2. **GIVEN** 三只 normal 竖挂同一枝，**THEN** 枝根关节 `W_sub=3.0`、`ratio=1.0`，档位 `TIRED`（边界归 TIRED）。
3. **GIVEN** 生病父猴（C=3.0），**THEN** `C_eff = round1(3.0×0.67) = 2.0`（不是 2.01），同一链条 `ratio` 上升 50%（2.0 vs 3.0）。
4. **GIVEN** 风关（`wind_active=true`），**WHEN** 同一链条求解，**THEN** `β_eff` 为无风的 1.5 倍。
5. **GIVEN** 同一链条重复求解两次，**THEN** 两次结果逐字节相同（确定性）。
6. **GIVEN** 9 只猴的链条（`#6 D4` 同关上限），**WHEN** 计时 `evaluate_all`，**THEN** ≤50µs（本机）。
7. **GIVEN** 托举生效，**THEN** 目标关节 `L_eff` 折半、`supported=true`；托举者自身 `L_eff` 增加 0.5×目标值。
8. **GIVEN** `preview_ratio(parent, ghost, fat, false)` 与“先挂后 evaluate”对照，**THEN** 两者差 ≤0.01（同公式）。
9. **GIVEN** 预告与提交，**THEN** `preview_ratio` 的结果档位 == 提交后该关节的档位（无延迟帧）。
10. **GIVEN** `ratio` 恰好构造为 1.0（浮点），**THEN** 归 TIRED，不归 GRIT。
11. **GIVEN** `C_eff ≤ 0` 且 `grip > 0`（调试构造），**THEN** 断言触发（调试构建）、发布期 `ratio` 钳到 99 且不产生 NaN；`grip ≤ 0`（枝根不限）走 `INF` 分支、不触发断言。
12. **GIVEN** `chain_version` 未变，**WHEN** 再次 `evaluate_all`，**THEN** 命中缓存（返回同一对象，调用计数不增）。
13. **GIVEN** 断链移除节点后，**THEN** `chain_version+1` 且缓存失效，后续结果不含该子树。

---

## Open Questions

| # | 问题 | 暂定 | 谁来定 |
|---|---|---|---|
| Q1 | `wind_active` 是开/关二值还是 0–3 级 | 二值（`03` 现状） | 关卡评审 |
| Q2 | 托举者自身是否需要“可被托举”（链式救援） | 允许，但成本高 | 用户 |
| Q3 | `03 §5.2` 的 `sick` 重量 0.6 是否与 #2 的 0.6 同源 | 同源，只留一处 | 技术评审 |
| Q4 | 缓存对象是否共享（返回引用） | 共享只读副本 | 技术评审 |

---

## Review Log

| 轮次 | 评审 | 结论 | 反馈 |
|---|---|---|---|
| v1 | 主代理自查 | Draft | 纯计算无状态、单父树、C 归承重方；待 Q1–Q4 与 G8 回改 |
| v2 | 代理评审 | `CONCERNS` | 多父 DAG 与单父树冲突、`C` 归属写反、逐关节 `subtree()` 分配、预览与提交各算一份；已回改并落 G8/G8b/G8c |
| v2.1 | 本轮对齐（#6 搜索契约 + #5 R11b） | `CONCERNS` | 已补：`evaluate(joint)` 签名、缓存键含 `wind_active`、`preview_ratio` 返回十分位整数、`JointEval.l_tenths/c_tenths`、挡位走整数、AC3/AC6/AC11 修正；待外部复评 |
