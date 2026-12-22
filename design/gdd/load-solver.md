# 承重求解器 (Load Solver) — System GDD

> **Status**: Approved
> **Approved**: 2026-12-21 — 用户明确选择“批准 #2–#6 当前版本，并继续 #7”，按当前内容批准。
> **Author**: game-designer（主代理执笔，待评审）
> **Last Updated**: 2026-12-21
> **Revision**: 2026-12-21 — 按 #2 复审同步：`ChainNode.position`；链式托举 `A/L_in/L_eff`；`evaluate_all(chain) -> Array[JointEval]`；十分位整数档位；修正 `03` 引用。续审补：`Joint.parent_anchor/child_anchor` 与 `ChainNode.position` 同为数据格，`#1` 世界 px 经 `#4 F7` 换算后才进入本系统。2026-12-21 续审二：接触点 `parent_anchor==child_anchor==anchor_grid(port)`；孩子中心 `position==snap_pose(port,child_kind)==anchor_grid(port)−Vector2(0,child_kind.length/2)`，二者不可混同。2026-12-21 续审三（#6 离线校验）：缓存与 `chain_version` 改为按 `ChainModel` 实例隔离；运行时实例仍只由 #5 写，离线候选由 #6 在自有实例上初始化/递增，不共享全局缓存。
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）、Pillar 3（30 秒一局的节奏）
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

**负责**：`evaluate(joint)`、`evaluate_all()`、`preview_ratio(parent_node, ghost_pos, child_kind, child_sick)`、档位映射。

**不负责**：窗口计时（#5）、BROKEN 判定（#5）、表情与抖动（#14）、断链演出（#8）、离线校验脚本本身（#6 调用本公式）。

---

## Player Fantasy

我不用看数字：猴子的表情告诉我哪一根枝已经在硬撑——然后我把它托住，链子松了。

## Detailed Design

### Core Rules

**R1 — 数据结构（单父树）**
```gdscript
class ChainNode:
    id: StringName
    kind: MonkeyKind
    sick: bool
    position: Vector2 = Vector2.ZERO  # 猴体中心的逻辑坐标（格），供 F1 的 Δx 使用
    parent_joint: Joint            # 唯一父关节；根为 null
    child_joints: Array[Joint]     # 下家（双尾猴 = 1 手 + 2 尾，共 3 个；LIFT 不在此）

class Joint:
    id: StringName
    parent_node: ChainNode         # 承重方（上家）
    child_node: ChainNode          # 挂在上面的那只（下家）
    parent_anchor: Vector2         # 承重方挂点（端口接触点 P，数据格，非 px，不是猴体中心）
    child_anchor: Vector2          # 下家上端接触点（=P；#4 F7；不是下家自己的 HAND 出端口、不是 ChainNode.position）
    supporter: ChainNode = null    # 托举者（侧向，不形成父边）
```
- 单父：`#2 Q1` 已裁“尾 = 下家分叉”；`03 §5.1/§5.2` 已于 2026-12-10 回改为单父树 + 后缀和 + `C` 归承重方（G8 已收口）。
- `supporter` 不成为目标关节的子节点，但成功托举后它是森林中的真实已挂叶节点（2026-12-21，见 #2 Rule 9 / #5 R7）：有自己的 `parent_joint = S`、`w_eff`、`C_eff`，`S.child_node == supporter`，并计入 S 的子树和。托举只使目标 `L_eff` 折半，同时 `S` 经 `A(S)` 承接该值；链式托举按同一式递推（#2 F6）。

**R2 — 主公式（唯一权威实现）**
```
w_eff(n)  = n.kind.weight × (0.6 if n.sick else 1.0)          # #2 病态 w×0.6
C_eff(j)  = j.parent_node.kind.capacity × (0.67 if j.parent_node.sick else 1.0)
β_eff(j)  = 0.25 × j.child_node.kind.shear_factor × (1.5 if wind_active else 1.0)
W_sub(j)  = Σ_{n ∈ 子树的全部下家猴} w_eff(n)                  # 含 child 及其下家
x_sub(j)  = Σ w_eff(n)·n.position.x / max(W_sub, 0.001)       # 水平重心；position=猴体中心
Δx(j)     = |x_sub(j) − j.parent_anchor.x|                     # 只取水平，垂直叠放不产生剪切
L_base(j) = W_sub(j) + β_eff(j) × Δx(j)                        # 未取整
A(j)      = L_eff(T) if ∃T: T.supporter == j.child_node else 0.0  # 托举者上方关节承接的标量附加项
L_in(j)   = L_base(j) + A(j)                                   # 不重算 Δx/β_eff
L_eff(j)  = round1(L_in(j) × 0.5) if j.supporter ≠ null else round1(L_in(j))
ratio(j)  = L_eff(j) / C_eff(j)
```
- **C 属于承重方（parent_node）**。`03 §5.2` 已改为 `joint.capacity()`（取 parent 的容量，枝根取 grip；G8 第 2 条已收口）。
- **枝根关节**（承重方是枝条本身）取 `C_eff = parent_branch.grip`；`grip ≤ 0` 解释为**不限**，`C_eff = INF`、该关节永不超载（`#1` 的 grip 语义）。
- **`C_eff` 算出后立即 `round1`**（与 `#2` F2/F8 一致）；比较与判档一律用十分位整数 `tenths(C_eff)` vs `tenths(L_eff)`，避免 `2.01 > 2.0` 这类伪超载。
- **`shear_factor` 取 child（下方那只）**——弹簧在下家身上，摆动先由它吸收再传到该关节。`#2` F1 写"承重方"是笔误，已改为 child 口径（m00764 评审裁决）。
- 单位：w/C 用格，Δx 用格（1 格 = 100 px，`#1`）。Δx 的输入：`x_i = ChainNode.position.x`（猴体中心，数据格），`x(joint) = j.parent_anchor.x`（#2 F1，2026-12-21 已关闭 Q2）。
- **坐标口径**：`ChainNode.position` 是**猴体中心**；`Joint.parent_anchor` / `child_anchor` 是两端点相接的**端口接触点 P**（两者同值），不是猴体中心，也不是 `#1 Port.anchor_pos` 的世界 px。四者同为数据格（1 格 = 100 px，`+y` 向上）。运行时 `P = #4 F7 anchor_grid(port) = Vector2(port.anchor_pos.x, −port.anchor_pos.y)/100`；孩子上端贴在 P，故其中心 `position = snap_pose(port, child_kind) = P − Vector2(0, child_kind.length/2)`（#2 F9、#4 F7）；两锚都写 P。下家的 `HAND` 是朝下的出端口，其静态锚点在自身中心下方 `L/2`，不是这里的 `child_anchor`。离线 `#4 R16 layout_chain` 返回同一对值（`nodes[child]` 中心，`joints[child]` 两锚 P）。`#3` 不再除 100 或翻转 y；`evaluate_all` 只在同一坐标空间的链上调用。

**R3 — 全树求解**
```
evaluate_all(chain) -> Array[JointEval]
  1. 从根做前序，得到拓扑序（父先于子）
  2. 逆序累加子树的 W_sub 与 x_sub（后缀和，O(n)）
  3. 算 L_base；再按托举依赖 T → S 从低到高解析 L_eff（S 的 y 更高，#5 保证无环）；最后算 ratio
```
- 复杂度 O(n)，n = 关内已挂猴子数（≤ 9，与 `#6 D4` 的池上限同源；`#2` 的 12 是「图鉴条目数」，不是同关上限）。
- 结果按 `joint.id` 排序返回，保证确定性。

**R4 — 预挂预告（给 #4 R6）**
```
preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary
  # ghost_pos 是临时子节点的猴体中心（数据格），必须取 #4 F7 snap_pose(port, child_kind)，不是接触点/手指位
  target   = 临时关节（parent_node → 幽灵子节点）的 JointEval
  parent_j = parent_node 的现有父关节纳入幽灵子节点后的 JointEval（根无父关节时不存在）
  worst    = target / parent_j 中档位更差的一个；仅这两个关节，不声称整链最坏
  return {
    target_tenths, target_c_tenths, target_band,
    parent_tenths,  parent_c_tenths,  parent_band,
    worst_band, worst_joint_id
  }
```
- **只算目标关节与其直接承重方关节（parent_node 的现有父关节）**，不建真关节、不改链、不动 `used`；其余祖先不在预告承诺内，提交后用 `evaluate_all` 看全链。不要把这个局部 worst 说成整链最坏。
- **与提交共用同一个负载核**：`evaluate_all` 是因为同一 `_joint_load(joint, extra_child)` 算出来的；预告用同一核算临时子节点，禁止各写一份公式。
- **预告不做托举折算**：新关节尚不存在，托举是提交后的动作；已有 `supporter` 对该关节的影响照常保留。
- **字段名以代码块为准，均为 `tenths()` 整数或由 R5 映射的 enum 档**；没有 float 的 `target/parent/worst`。`worst_band = max(target_band, parent_band)`，`worst_joint_id` 指向其中更差的一侧的关节 id（同档取 target）。`#5 R11b` 的 `commit_check` 直接复用这两个关节的整数结果，不重算。
- 调用前提：调用方 `#4 R4` 已用 `#1.can_attach(parent, piece, port)` 做 kind 结构预筛（仅 `port.accepts(piece.kind)`），并用 `#5.commit_check.ok` 选出可提交端口；本函数不检查占用/容量/成环/锁定，也不返回拒绝原因。已满或不合法的端口根本不会走到这里。

**R5 — 档位（只做映射，不做判断）**
```gdscript
func band_of_lc(l_t: int, c_t: int) -> int:
    if l_t * 10 <= c_t * 7: return NORMAL
    if l_t <= c_t: return TIRED
    if l_t * 10 <= c_t * 12: return GRIT
    return COLD_SWEAT
```
- 唯一实现是 `band_of_lc(tenths(L_eff), tenths(C_eff))`；`ratio` 数值只给调试/日志显示，不能参与判档。
- “惊恐”档由 #5（窗口最后 0.8s）派生，不入本系统。

**R6 — 精度与确定性**
- 内部用 `float`（64-bit），**`C_eff` 与 `L_eff` 在算出后立即 `round1`**（与 `#2` F2/F8 同一套），`ratio = tenths(L_eff)/tenths(C_eff)` 用十分位整数相除。
- 判定超载只看 `tenths(L_eff) > tenths(C_eff)`，禁止 `ratio > 1.0 + eps` 这类浮点容差；`03 §5.3` 已改用 `e.l_tenths > e.c_tenths`。
- 同一输入必得同一输出；不含随机、不含时间。

**R7 — 版本与缓存**
- `chain_version: int` 是**每个 `ChainModel` 实例的字段**。**运行时实例唯一写者是 #5**：每次成功挂载/换位重挂/托举、R8 断链、R14 或 `reset_attempt()` 复位后，由 #5 先 +1；#3 对运行时实例只读该整数作为缓存键，绝不写它。被拒提交/预览/只有窗口或状态迁移时不改版本。**离线候选例外**：#6 R5 为每个候选构造其独有的 `ChainModel`，由 #6 初始化本地 `chain_version=0` 并按候选边数递增；它不接触运行时 #5 实例或版本。
- **缓存属于 `ChainModel` 实例**：缓存键 = `(chain_version, wind_active)`，只在同一个传入实例内命中；#3 不设跨实例/全局/静态缓存，不把实例身份省略成全局键。同键重查直接返回该实例缓存（`wind_active` 变了但 `chain_version` 不变时不得命中旧缓存）；两个候选实例即使都 `chain_version=0` 且同一风开关，也各有空缓存、互不命中。
- `preview_ratio` 不进缓存（ghost_pos 每帧变），也不写 `chain_version`/不改变候选实例状态。

**R8 — 与 #5 的契约**
- #5 在成功结构写入后先 `chain_version += 1`，再调 `evaluate_all(chain) -> Array[JointEval]`，用返回数组读 `l_eff/c_eff`（十分位整数比较），自己决定 STRAINING/窗口/BROKEN。`evaluate(joint) -> JointEval` 只是同一求值的单关节视图，走同一负载核与版本缓存；不得自行按旧版本缓存做判定。
- #5 **不得**自己算或写 `A/L_in/L_eff`；它只写 `supporter` 结构事实与 `chain_version`，`#3` 是公式求值的唯一 owner。`#3` **不得**读写 `window_left/Joint.state`。
- 托举生效后由 #5 写 `T.supporter=s`、递增版本并调 `evaluate_all(chain)`；#3 已把 supporter 的链式折半算进去。R8 清 `T.supporter` 后同样走版本递增+重求值，不再手工清 `A(S)` 或算 `L_eff`。

**R9 — 与 #6 校验器的关系**
- `#6` 的离线校验必须调用同一函数（`evaluate_all`），禁止复写公式；传给它的必须是候选自己的 `ChainModel` 实例（独立 `chain_version`、本地风开关、空缓存），#3 按实例隔离缓存，候选之间和候选与运行时之间均不得共享缓存条目。
- **搜索必须调 `evaluate_all` 做超载剪枝**（`#6 R5`）；`declared optimal` 只用于结果比对，不用于搜索。
- `#6` 的搜索态**不建模 `supporter`**（托举只发生在玩家手里），但**托举后的负载必须算**（`#2 F6` / 本文件 R2 的 A·L_in·L_eff 规则；`#5 F5` 只记 supporter 结构与版本，不计算负载）；因此 `optimal` 不得依赖托举——某关若只有靠托举才成立，`#6 R1` FAIL，由设计师改几何，而不是放宽搜索。
- 唯一签名：`evaluate_all(chain) -> Array[JointEval]`（与 R3、`#6` 调用、`03 §5.2` 统一；`wind_active` 走 `chain` 上的开关，不进签名）。

**R10 — 性能红线**
- `evaluate_all` ≤ 50 µs（12 只猴，GDScript）。
- `preview_ratio` ≤ 5 µs。
- 禁止在 `_process` 里对全树逐关节调用 `subtree()` 分配数组；`03 §5.2` 已回改为 `_subtree_sums` 后缀和（G8 第 3 条已收口）。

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

### F1 单关节原始负载
```
L_base = Σw_eff + 0.25 × shear_factor(child) × wind_mult × |Δx|   # 未取整
```
- 示例：下家子树 W=2.0、child.shear=1.0、Δx=2 格、无风 → `L_base=2.0+0.5=2.5` 格。最终的 `L_eff` 还要经 R2 的 `A/L_in/round1` 与托举折算，不是这里的 2.5。

### F2 容量
```
C_eff = round1(C(parent) × (0.67 if parent.sick))
```
- 示例：normal 父（C=3.0）生病 → 3.0×0.67 = 2.01 → **2.0 格**（不是 2.01）。
- 枝根：`C_eff = grip`；`grip ≤ 0` → `INF`（不限）。

### F3 比值与档位（整数判据）
```
l_t = tenths(L_eff); c_t = tenths(C_eff)
band = band_of_lc(l_t, c_t)           # 唯一实现：见 R5 的整数分支
```
- 示例：`L_eff=2.5`、`C_eff=3.0` → `l_t=25`、`c_t=30`，`25*10 <= 30*7` 不成立、`25 <= 30` 成立 → TIRED（显示用 ratio=0.833）。

### F4 托举

以 #2 F6 为唯一口径（`L_base` 是 F1 的未取整值）。目标 T 有 `T.supporter = s`，`S = joint_of(s)`：
```
A(S) = L_eff(T)                                # T.supporter == S.child_node；否则 A(S)=0
L_in(S) = L_base(S) + A(S)                     # 只加标量；不重算 Δx(S)/β_eff(S)
L_eff(S) = round1(L_in(S) × 0.5) if S.supporter ≠ null else round1(L_in(S))
```
目标关节本身按 R2 的 `L_eff(T)=round1(L_in(T)×0.5)` 折半一次；T 的 1.8 不会被“第二层”再折半。若第三只猴托举 S，则把含 A 的 `L_in(S)` **整体**折半一次（链式救援，Q2）。同一关节最多一个 supporter，一只空余托举者同一时刻只服务一条目标关节（#5 R7）。
- 示例：`L_base(T)=4.0` → `L_eff(T)=2.0`；`L_base(S)=2.8` → `L_in(S)=4.8`，无 supporter 时 `L_eff(S)=4.8`；若第三只猴托 S，则 `L_eff(S)=2.4`。

### F5 预告（单次临时关节）
```
p = preview_ratio(parent_node, ghost_pos, child_kind, child_sick)
target_tenths = p.target_tenths; target_c_tenths = p.target_c_tenths; target_band = p.target_band
parent_band = p.parent_band        # 仅有父关节时；与 target 同一次函数返回
worst_band = p.worst_band          # 只取 target/parent 两关节中更差档
```
- 预告的负载核与 `evaluate_all` 同一实现（R4）；临时子节点按 `ghost_pos` 的吸附位姿参与 `L_base` 与 `round1`，返回值均为十分位整数/枚举，没有 float 比率。`target_*` 与 `parent_*` 不得被解读为整链最坏。
- 示例：normal parent 的 `C=3.0` → `target_c_tenths=30`；现有 `W_sub=1.0`，挂入 fat（`w=2.0`，`Δx=0.3`，`shear_factor=1.0`）→ `L_base=3.075`、`L_eff=round1(3.075)=3.1` → `target_tenths=31`、`target_band=GRIT`（31>30 且 31×10≤30×12）；`W_sub_before=1.0` 时 `base_band=NORMAL`（10×10≤30×7），若 parent_band 不更差则 `worst_band=GRIT`。

### 常量表（本系统 owner）

| 常量 | 值 | 说明 |
|---|---:|---|
| `BETA` | 0.25 格/格 | 剪切系数 |
| `SICK_W` | 0.6 | 病态重量系数 |
| `SICK_C` | 0.67 | 病态容量系数 |
| `WIND_MULT` | 1.5 | 风对 β 的放大 |
| `SUPPORT_HALF` | 0.5 | 托举分担 |
| `ROUND_EPS` | 1e-6 | `round1` / `tenths` 的浮点舍入保护（#2 F8）；不是比较容差 |

---

## Edge Cases

- **单猴无关节**：`evaluate_all` 返回空数组；`preview_ratio` 仍可算（父=枝根）。
- **空子树**：`W_sub=0`，`ratio=0`，不除零（分母 `C_eff ≥ 0.4`）。
- **supporter 是 STRAINING 关节的下家**：允许；不形成环（`supporter` 不进 `parent_joint`）。
- **同一关节被托举两次**：`#5` 保证一条关节只有一个 `supporter`，第二只拒绝；`#3` 对同一关节只折一次。**链式救援**：托举者自己的上方关节 S 若超载，可被第三只猴托举；S 的 `L_in` 整体折半（含 A），T 的 `L_eff` 不变。每个托举者成功接入后都有自己的真实 S 节点，不是无关节的池中实体。
- **重挂中**：`#5` 传入 `replacing_joint` 由 #5 排除，`#3` 只管当前树。
- **风开关**：`wind_active` 由 #1 关卡字段给；变化后 `chain_version` 不变，但缓存需带 `wind_key`（R7 补：缓存键 = `(chain_version, wind_active)`）。
- **断链后**：`#5` 从树中移除该节点与子树，`chain_version+1`。
- **双尾分叉**：`child_joints` 有 3 个（1 手 + 2 尾；双尾猴的手挂点仍可接下一个下家），`#3` 无特殊处理——子树求和天然支持。`LIFT` 是托举端口，不成为 `child_joints`，不受该计数影响。
- **ratio 恰好 1.0**：用 R2 的十分位整数比较，`tenths(L_eff) ≤ tenths(C_eff)` 归 TIRED，不归 GRIT（边界偏宽容，避免临界点闪断）。
- **NaN/Inf 防护**：`C_eff ≤ 0` 或 `W_sub < 0` → 返回 `ratio = INF` 并断言（调试期崩溃，发布期钳到 99）。

---

## Dependencies

| 系统 | 方向 | 提供 | 硬/软 |
|---|---|---|---|
| #2 | 读 | `weight / capacity / shear_factor / sick` | 硬 |
| #1 | 读 | 经 `#4 F7` 换算后的锚点数据格坐标、`wind_active` | 硬 |
| #5 | 我提供 | `evaluate / evaluate_all / preview_ratio / band_of_lc` | 硬 |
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
7. **GIVEN** 目标 T 的 `L_base=3.6`、`C_eff(T)=2.0` 且有 supporter，**THEN** `L_eff(T)=1.8` 且稳定；**GIVEN** 托举者上方关节 S 的 `L_base(S)=2.8`，**THEN** `L_in(S)=4.6`；**GIVEN** `C_eff(S)=4.0`，**THEN** S 超载；**GIVEN** 第三只猴托 S，**THEN** `L_eff(S)=2.3` 且 T 仍为 1.8；不重算 S 的 Δx/β_eff（#2 F6）。
8. **GIVEN** 以吸附位姿调用 `preview_ratio(parent_node, ghost_pos, child_kind, child_sick)`，随后执行同样落点的提交并 `evaluate_all`，**THEN** 新关节的 `l_tenths/c_tenths/band` 与 `target_tenths/target_c_tenths/target_band` 整数/枚举完全一致；`parent_node` 有父关节时其 `parent_tenths/parent_c_tenths/parent_band` 也一致；其余祖先不在预告承诺内。
9. **GIVEN** 预告与提交，**THEN** `preview_ratio` 的结果档位 == 提交后该关节的档位（无延迟帧）。
10. **GIVEN** `ratio` 恰好构造为 1.0（浮点），**THEN** 归 TIRED，不归 GRIT。
11. **GIVEN** `C_eff ≤ 0` 且 `grip > 0`（调试构造），**THEN** 断言触发（调试构建）、发布期 `ratio` 钳到 99 且不产生 NaN；`grip ≤ 0`（枝根不限）走 `INF` 分支、不触发断言。
12. **GIVEN** `chain_version` 未变，**WHEN** 再次 `evaluate_all`，**THEN** 命中缓存（返回同一对象，调用计数不增）。
13. **GIVEN** 断链移除节点后，**THEN** `chain_version+1` 且缓存失效，后续结果不含该子树。
14. **GIVEN** `Port.anchor_pos=(200,−400)`（世界 px），挂入 `normal`（L=2.0），**THEN** `#4 F7` 的 `P=anchor_grid(port)=(2.0,4.0)`，`Joint.parent_anchor==Joint.child_anchor==P`；孩子中心 `ChainNode.position==snap_pose(port,normal)=(2.0,3.0)=P−Vector2(0,L/2)`，不是 `(2.0,4.0)`。**WHEN** `evaluate_all`，**THEN** `Δx` 直接用 `parent_anchor.x=2.0` 与 `position.x=2.0` 相减，不再除 100 或翻转 y；混用世界 px 或把中心当接触点视为调用错误（`#3` 不做第二套换算）。

---

## Open Questions

| # | 问题 | 暂定 | 谁来定 |
|---|---|---|---|
| Q1 | `wind_active` 是开/关二值还是 0–3 级 | 二值（`03` 现状） | 关卡评审 |
| Q2 | 托举者自身是否需要“可被托举”（链式救援） | ✅ 2026-12-21 已裁：允许；沿 T→S 解析，每个有 supporter 的关节把自己含 A 的 L_in 折半一次 | 已裁 |
| Q3 | `03 §5.2` 的 `sick` 重量 0.6 是否与 #2 的 0.6 同源 | ✅ 2026-12-21 已收口：同源 #2 `SICK_W=0.6`，03 §5.2 已对齐 | 已定 |
| Q4 | 缓存对象是否共享（返回引用） | 共享只读副本 | 技术评审 |

---

## Review Log

| 轮次 | 评审 | 结论 | 反馈 |
|---|---|---|---|
| v1 | 主代理自查 | Draft | 纯计算无状态、单父树、C 归承重方；待 Q1–Q4 与 G8 回改 |
| v2 | 代理评审 | `CONCERNS` | 多父 DAG 与单父树冲突、`C` 归属写反、逐关节 `subtree()` 分配、预览与提交各算一份；已回改并落 G8/G8b/G8c |
| v2.1 | 本轮对齐（#6 搜索契约 + #5 R11b） | `CONCERNS` | 已补：`evaluate(joint)` 签名、缓存键含 `wind_active`、`preview_ratio` 返回十分位整数、`JointEval.l_tenths/c_tenths`、挡位走整数、AC3/AC6/AC11 修正；待外部复评 |
| v2.2 | 主代理续审（lean，未经专家代理复核） | 发现 1 阻塞→已修 | 明确 `Joint.parent_anchor/child_anchor` 是 `#4 F7` 换算后的数据格，不是 `#1` 世界 px；补 AC14；详见 `reviews/load-solver-review-log.md` 2026-12-21 续审 |
| v2.3 | 主代理续审二（lean，未经专家代理复核） | 发现 1 阻塞→已修 | 分开 `anchor_grid(port)`/两 `Joint` 锚（接触点 P）与 `snap_pose(port,child_kind)`/`ChainNode.position`（猴体中心 P−Vector2(0,L/2)）；R4 `ghost_pos` 明确为孩子中心；AC14 加入 normal(L=2) 的中心 (2,3) 与接触点 (2,4) 不可混同；详见 reviews/load-solver-review-log.md 2026-12-21 续审 |
| lean 复审 3（#6 阻断） | 主代理续审（lean，未经专家代理复核） | NEEDS REVISION（HAND 朝上重叠）→ 已同步待重批 | #6 AC298 证实 HAND 顶置会重叠；#2 F9 改 `HAND offset=(0,−L/2), normal=(0,−1)`，本文件 `child_anchor` 改为下家上端接触点 P（不是其自己的 HAND），坐标口径随之修正；原批准失效回退 In Review；详见 reviews/load-solver-review-log.md |
