# 挂载状态机 (Mounting State Machine) — System GDD

> **Status**: Draft v2
> **Author**: game-designer（主代理执笔；v2 吸收三方 workflow 评审）
> **Last Updated**: 2026-12-10
> **Implements Pillar**: 外化你的推理 / 每只猴子都重要 / 浪漫在失败里
> **Systems Index**: System **#5（挂载状态机）**，设计顺序**第 2 位**（Core，MVP，S）
> **Depends on**: `scene-and-level-structure.md`（#1，Ports/坐标）、`monkey-data-model.md`（#2，锚点数/重量/`supporter`）
> **Feeds**: `load-solver.md`（#3，负载求解）、`drag-and-snap.md`（#4，吸附）

---

## Summary

挂载状态机把“拖一只猴子过去”变成**一条链条上的结构变更**：它定义节点与关节的生命周期、锁定规则、托举（`supporter`）的建立与解除，以及断链的上报。

一句话：**它决定你什么时候还在摆，什么时候必须开始扛。**

---

## Overview

**玩家幻想**：我在藤蔓上搭一座桥，我知道它撑不住，但我必须亲手搭——然后看着它断，或者看着它成。

**本系统负责**：节点/关节的创建与销毁、锁定、托举、断链事件上报。
**本系统不负责**：数值（#2）、负载计算（#3）、吸附手感与视觉（#4）、断链演出与归位（#10）、过关判定（#9）。

**关键裁决（v2 相对 v1）**：
- 锁定是**节点级**的：`locked(node) = 该节点已有 ≥1 个下家`。**链尖（无下家）永远可取下重摆**——这才是 `02 §5.7` 的 PRE_PLACED 自由。
- 关节（Joint）的状态（PRE/STABLE/STRAINING/BROKEN）与节点状态是**两套**，不混用（v1 混用，评审 H1）。
- 托举的减半负载**必须记回托举者自己的关节**（#2 F6 口径），否则托举是零成本（评审 H3）。

---

## Detailed Design

### Core Rules

**R1 — 结构是树（严格单父）**
每个节点**只有一个父关节**；下层分支来自 `tail_anchors`（#2 F7）。根 = 枝条握点，1~3 根枝同时用 → **森林**。
> `03 §5.1` 的多父 DAG 已于 2026-12-10 **回改为单父树**（`parent_joint: Joint`），`C` 归承重方，`window_left` 不再由 solver 写（见 Open Q5 已收口）。

**R2 — 两套状态，不许混用**
节点（`ChainNode`）：
| 状态 | 含义 | 可拖动 | 可补挂 |
|---|---|---|---|
| `UNPLACED` | 在猴山/栖架/手里 | ✅ | — |
| `PRE_PLACED` | 已连端口，无下家（链尖可在这里） | ✅（可换端口） | ❌ |
| `MOUNTED` | 有 ≥1 个下家 → 锁定 | ❌ | ✅ |
| `BROKEN` | 断链瞬间标记，随子树一起坠落 | ❌ | ❌ |

关节（`Joint`）：`PRE → STABLE ⇄ STRAINING → BROKEN`（#3 求值，#5 只读）。

**R3 — 合法性**（吸附不可提交的首要条件；端口占用/超载/成环另见 R11b `commit_check`）
- 端口 `accepts(kind)` 为假：`hand` 接任意；`tail` 接**任意 kind**（`tail` 是“能不能挂在尾上”，不是“谁有尾”）
- 该节点已有父关节（R1）——**换端口例外**：拖动中从端口 A 换到 B 时 `#4 R5` 的 `replacing_joint` 允许替换旧关节，不触发本条
- 该节点状态不是 `UNPLACED` / `PRE_PLACED`
- **父节点**子数 ≥ `hand_anchors + tail_anchors`（#2 F7）；枝条根的槽位由 `#1` 的 `grip` 判定（见 Open Q6）
- （v1 的“父关节 BROKEN”条款删除——BROKEN 关节立即销毁，不存在可查）

**R4 — 提交时机**：吸附只高亮，**松手才提交**；拖动中不改模型、不建关节（可算投影预览，预览归 #3）。

**R5 — 锁定**
```
locked(node) = child_count(node) ≥ 1
```
**锁定 = `child_count ≥ 1` 的节点（不是独立状态，`#2` 五态之外的谓词）**；锁定节点不可拖动、不可 detach；其**父关节**也不可回退（结构上已成立）。链尖（`child_count == 0`）可随时取下、换端口、放回栖架。**取下并放回栖架/猴山时 `used −= 1`（退款，`02 §6.3.1`）**；换端口重挂不增不减；**退款后再提交同一只 → 重新 +1**（`used` 记“当前提交”，不按猴 id 永久去重）；诱饵一旦挂上即 `PROTECTED`、不可拆，不退款（`#7 R7`）。归位清零点见 Q3。

**R6 — 重挂**
PRE_PLACED（链尖）可从端口 A 拖到 B：不消耗、不重复计数。

**R7 — 托举**
允许条件：
- 目标关节 `state == STRAINING` 且 `window_left > 0`、`supporter == null`
- 托举者来源：**窗口内从栖架/猴山拖来的空余猴**（自动锚到最近更高挂点，`02 §5.6.5` 的“需要一只空余的猴子”）。已挂在链上的猴子**不能**当托举者（它腾不出手，`02 §5.6.5`）。
- “更高”判据：`supporter.y_data ≥ 目标节点.y_data + 0.5` 格
- 被托者 = `joint.child`（承重侧的那只，#2 Rule 9）

托举**不新增树节点**：托举者仍是池/栖架里的一只，是运行期侧向边；它有自己的关节（`#2 F6`），但**不接收 hand/tail 端口**（`#4 R13` 的 `lift_anchor` 例外）。并把**减半后的负载记入托举者自己的关节**：
```
x = round1(target.L_eff × 0.5)      // 目标回稳
supporter.joint.L_eff ← x           // 托举者承接同一个 x，用自己的 C_eff 判定
```
托举者若超载 → 它自己的关节进 STRAINING（可被第三方再托举，但同一关节至多 1 个 supporter，不递归）。

**R8 — 断链**
任一关节 BROKEN：销毁该关节，**整棵子树**脱钩坠落。同帧多个关节超限时，**从根向链尖扫**，第一个超限的关节就是断点：它下方整棵子树会一起坠落，更深的超限关节不再单独判一次（避免“刚掉的又被判掉”）。产出事件
`BreakEvent{joint_id, child_id, cause: OVERLOAD|SUPPORTER_LOST, overload_since}` 交给 #8/#10；
不可撤销，进入归位 1.8s（点击可加速，见 F7）。归位把猴池/栖架/猴山恢复为断前状态，链上节点回 `UNPLACED`，**栖架挑选保留**。

**R9 — 拖拽中被打断**：取消拖拽，猴子回原位，不判失败、不吞输入。

**R10 — 写权单一**
`window_left` **只由本系统**递减（固定 tick，`max_steps = 4` 防补帧）；`L_eff/C_eff` 由 #3 算；`Joint.state` 由 #3 依据本系统的窗口结果落值（v1 的“三写者”矛盾）。焦点丢失时冻结窗口。

**R11 — 过关信号**
“链尖到达月亮”由 #9 判定；#5 只保证结构上存在根→链尖连通路径。

**R12 — 离线校验边界**
#6 校验器只复用**可离线判定**的规则：R1/R3/子数上限/根槽位（`grip`）。**托举不进搜索**（它是状态驱动、时间驱动，离线判不了），因此 `optimal` 口径必须声明“不含托举”。

**R13 — 同帧判胜优先于断链**
同一帧既到窗口耗尽、又满足 `#9` 的进圆条件时：**先**调 `#9` 判定。`WinEvent` 成立 → 不发 `BreakEvent`、`window_left` 停止递减、终局冻结（`#9 R12` 的对应侧）；不成立 → 按 R5/R7 断链。

### States and Transitions

```
UNPLACED ──attach(R3 通过,松手)──► PRE_PLACED
PRE_PLACED ──拖到别的端口(R6)──► PRE_PLACED
PRE_PLACED ──挂上第一个下家──► MOUNTED（锁死）
MOUNTED ──断链──► BROKEN ──归位──► UNPLACED（全场）
```
关节侧：`PRE → STABLE ⇄ STRAINING →(窗口耗尽) BROKEN`（#3 写 `state`，本系统递减 `window_left`）。

### Interactions with Other Systems

| 系统 | 交互 |
|---|---|
| #1 场景与关卡结构 | 读 Ports 与世界坐标；吸附距离用世界单位 |
| #2 猴子数据模型 | 读锚点数/重量；写 `supporter`；**不改**任何 Resource |
| #3 承重求解器 | 结构变更 → 重算请求；读回 `state` |
| #4 拖拽与吸附 | 本系统给“可否提交”判据与 `RejectReason`，#4 出视觉（灰点+摇头） |
| #6 关卡数据与校验 | 只复用 R1/R3/子数/grip；**不含托举** |
| #8 断链与坠落 / #10 失败与归位 | 消费 `BreakEvent`，播归位 |
| #9 够月判定 | 用本系统的连通性结果 |

---

## Formulas

### F1 锁定判据
```
locked(node)  = child_count(node) ≥ 1
detachable(n) = child_count(n) == 0      // 链尖可取下
```
- 示例：A←B←C（A 在上）→ B、C 都有下家？C 无下家 → C 可取下；B 有下家 → B 锁死；把 C 取下不影响 B 的锁定。

### F2 子数上限（引用 #2 F7）
```
max_children(kind) = hand_anchors + tail_anchors
   normal 1 / longtail 2 / fat 1 / baby 1 / twintail 3 / spring 1
```

### F3 吸附距离（只给谓词，半径与迟滞归 #4）
```
in_range(port, pos) = |pos − port.anchor_pos| ≤ 0.6 格（= 60 px）
legal(port, kind)   = accepts(kind) ∧ 结构可提交（见 R3）
```
- 半径/迟滞/吸附表现全部由 `#4` 拥有（`SNAP_ENTER=0.6 / SNAP_EXIT=0.8`）；本系统只用 `in_range` 做结构判定，不得自定义迟滞或“61 px 普通态”这类示例。

### F4 拖拽阈值与跟随
```
hold = 0.15 s；follow_lag = 0.06 s
```

### F5 托举效果与记账
```
can_support(j) = (j.state == STRAINING) ∧ (j.window_left > 0) ∧ (j.supporter == null)
support(j, s):  x ← round1(j.L_eff × 0.5)
                j.L_eff ← x
                joint_of(s).L_eff += 0.5 × L_eff_target   // 托举者承接目标的一半负载，叠加在自己原有 L_eff 之上（含自重，`#3 F5`）
```
- 示例：`L_eff = 3.6, C_eff = 2.0` → 目标 1.8 ≤ 2.0 回 STABLE；托举者关节按 1.8 对它自己的 `C_eff` 判，不足则它进窗口。

### F6 断链时序（消费 #2 F5）
```
T = round1(clamp(3.5 − 2.0 × (L_eff / C_eff − 1), 1.2, 3.5)) 秒
window_left -= tick（固定 1/60，单帧最多 4 步）
```

### F7 归位时长
```
t_restore = min(1.8, elapsed + 0.5)   // 点击发生在 elapsed 时
```
- 示例：0.6s 点击 → 实际 1.1s（不是 0.6+0.5=1.1 之外再加 1.8；v1 表述与 `02 §5.8.1` 冲突）。

### R11b — 提交判据接口（唯一判定源）

`#4` 的吸附候选、`#6` 的搜索、HUD 的灰点提示都必须调这一个函数，**不得各自复写**：

```
commit_check(parent, piece, port) -> CommitResult {
  ok: bool,
  reason: RejectReason,          // 仅 ok=false 时有意义
  allowed_load: float,           // 该关节的 C_eff（十分位整数，已 round1）
  load_after: float              // 挂上之后的 L_eff（十分位整数）
}
```

| `RejectReason` | 含义 |
|---|---|
| `NONE` | 可提交 |
| `NO_PORT` | 端口不存在（`Port.LIFT` 不接链） |
| `PORT_TAKEN` | 端口已被占用 |
| `OVERLOAD_WARN` | **可提交**：`load_after > allowed_load`（`#3` 的 `<` 契约）。不再作为拒绝原因——挂上后由 `#8` 窗口结算断链，表现层按 `#6 F6` 播“手滑”下坠；`ok = true` |
| `CYCLE` | 会成环（单父树约束，`#3 R1`） |
| `NOT_MOUNTED` | 父节点尚未挂载（开局空手放猴，`02 §5.5`） |
| `PROTECTED` | 诱饵锁定后的拆除尝试（`R5` 的链尖取下禁止，`02 §5.7`） |

- `allowed_load` 与 `load_after` 必须与 `#3.preview_ratio()` 收到的**同一组整数**（`#3 R4`：吸附位姿 + 临时子节点），不允许各自再算一遍。
- 机器可读部分：`ok`、`reason`、两个数值；表现层只翻译 `reason`，不重算。
- **超重不是拒绝**：`OVERLOAD` 已更名为 `OVERLOAD_WARN`，`ok` 仍为真；提交后窗口内整链立即显示新负载（`#4` 预览口径一致），窗口耗尽由 `#8` 断链。

### 常量表（本系统拥有）

| 常量 | 值 | 说明 |
|---|---:|---|
| ~~`SNAP_DIST`~~ / ~~`DRAG_HOLD`~~ | — | **不归本系统**：半径/迟滞/拖动阈值由 `#4` 拥有（`SNAP_ENTER=0.6 / SNAP_EXIT=0.8 / DRAG_HOLD=0.15s`）；本表删去这两行，避免双主 |
| `FOLLOW_LAG` | 0.06 s | 弹簧跟随 |
| `SHAKE` | 0.3 s | 非法吸附的摇头 |
| `MAX_SUPPORTER_DEPTH` | 1 | 托举不递归 |
| `SUPPORT_MIN_DY` | 0.5 格 | “更高”判据 |
| `RESTORE` / `RESTORE_SKIP` | 1.8 s / 0.5 s | 归位演出 |
| `TICK_MAX_STEPS` | 4 | 单帧补帧上限（防切后台爆窗口） |

---

## Edge Cases

- **两点同帧超载**：先收集候选，按 `(window_left, 更高层优先)` 排序，**只断一个**，其余强制留 STRAINING（v1 的“同时自断”不可实现）。
- **拖拽中目标关节 BROKEN**：取消拖拽，猴子回原位（R9）。
- **托举者自己超载**：它自己的关节进 STRAINING，可被再托举；`MAX_SUPPORTER_DEPTH` 只禁“同一关节两层托举”。
- **双尾猴 3 子**：合法；但横向可能压到 pile/shelf —— `#1 LVL_CHAIN_BAND` 只限高，需补链宽断言（Open Q6）。
- **栖架 6 格已满**：拖第 7 只到栖架被拒（回猴山，不提示）。
- **猴池取空**：猴山空、HUD 0，无报错。
- **链条过长**：可玩带 13.5 格（#1 F8）；v1 的“10.6 格硬顶”无出处，**删除**，运行期不拦，关卡侧 warning。
- **诱饵受力即暴露**：诱饵的破绽在**拾取阶段**（拖起来发飘）就可见（`02 §7.1`），不依赖锁定；锁定后不可拆，代价 = `used + 1`，见 Q3。
- **断链瞬间玩家正按住另一只**：取消拖拽，回 IDLE。
- **归位期间点击**：输入锁定，点击只加速。
- **单根枝空着另一根**：合法（森林）。

---

## Dependencies

| 系统 | 方向 | 接口 | 硬/软 |
|---|---|---|---|
| #1 场景与关卡结构 | 双向 | Ports / 世界坐标 | 硬 |
| #2 猴子数据模型 | 双向 | 锚点数、`supporter` | 硬 |
| #3 承重求解器 | 我读它 | `L_eff/C_eff/state` | 硬 |
| #4 拖拽与吸附 | 我读它 | 输入与吸附表现 | 软 |
| #6 关卡数据与校验 | 它读我 | R1/R3/F2（离线可判部分） | 硬 |
| #8 断链与坠落 | 它读我 | `BreakEvent` | 硬 |
| #10 失败与归位 | 它读我 | `set_input_locked(bool)`（R8 唯一置位点）、`used` 冻结/清零、锁定期拒绝转移 | 硬 |
| #16 音频系统 | 我提供 | `window_left` 与状态（预警音/绷紧层） | 硬 |

---

## Tuning Knobs

| 参数 | 安全范围 | 影响 |
|---|---|---|
| `FOLLOW_LAG` | 0.04–0.10 s | 拎起的重量感 |
| `SHAKE` | 0.2–0.4 s | 拒绝可读性 |
| `SUPPORT_MIN_DY` | 0.3–0.8 格 | 托举可达性 |

---

## Visual/Audio Requirements

- 锁定必须有可见标记（手腕“抓紧”高光 + 扣紧音），否则玩家不知道回不去
- 托举关系一眼可辨（上方探身搂腰）
- 拒绝只有灰点 + 摇头，无文字无告警音

---

## Game Feel

- 提交反馈 ≤100ms
- 断链观感：求解完成即演，**不额外提前**（`03 §6.2` 已裁决；v1 的 0.1s 无出处，删）
- 托举接入必须在一帧内可见（否则玩家以为没救）

---

## UI Requirements

- HUD 归 `#13`（局内零数字，`#13 R1/R2`）；本系统只提供 `used`/`remaining` 数据，不在 HUD 画数字
- 不显示负载数值

---

## Cross-References

- 上游：`02 §5.5–5.8`、`03 §5.1–5.4`、`#1` F5/F8、`#2` F6/F7
- 已回改（2026-12-10）：`03 §5.1/§5.2/§5.3` 单父树 + 后缀和 + `update_state` 归本系统；`02 §5.6.4/§5.7` 补挂 → 托举

---

## Acceptance Criteria

1. **GIVEN** 一只 UNPLACED 的普通猴、空 `hand` 锚点，**WHEN** 拖到 55 px 处松手，**THEN** 建关节、节点 `PRE_PLACED`、`child_count == 0`、可再次拖动。
2. **GIVEN** 同上，**WHEN** 松手时 65 px，**THEN** 不建关节，猴子回原位，吸附点不变灰。
3. **GIVEN** `tail` 锚点 + `fat` 猴，**WHEN** 松手，**THEN** 接受（tail 接任意 kind）；**GIVEN** `hand` 锚点 + 已达 `max_children` 的父节点，**THEN** 拒绝。
4. **GIVEN** PRE_PLACED（链尖），**WHEN** 从 A 拖到 B，**THEN** 旧关节销毁、新关节建立、状态不变。
5. **GIVEN** 节点 J 已挂 1 个下家（`child_count == 1`），**WHEN** 尝试拖动 J，**THEN** 拒绝；**GIVEN** J 的下家是链尖，**THEN** 链尖可被取下（J 仍锁死）。
6. **GIVEN** 双尾猴已挂 3 子，**WHEN** 第 4 次吸附，**THEN** 拒绝。
7. **GIVEN** 关节 J 处于 STRAINING 且窗口未耗尽，**WHEN** 从栖架/猴山拖来空余猴接入托举，**THEN** `supporter` 写入、目标 `L_eff` 减半、**托举者关节 `L_eff` 增加目标的一半（叠加原有值与自重）**，两者各自按 `C_eff` 判；**GIVEN** 托举者 `C_eff` 不足，**THEN** 托举者进窗口。
8. **GIVEN** 关节 J 已有 supporter，**WHEN** 第二个接入，**THEN** 拒绝。
9. **GIVEN** `window_left` 从 0.05 归零，**WHEN** 下一 tick，**THEN** J → BROKEN，子树脱钩，`BreakEvent` 在 1 帧内发出。
10. **GIVEN** 同 tick 3 个关节同时到 0，**WHEN** 求解，**THEN** 只断 `(window_left, 更高层)` 最优的一个，其余保持 STRAINING。
11. **GIVEN** 拖拽途中别处 BROKEN，**THEN** 取消拖拽、回原位、不产生第二次断链。
12. **GIVEN** 一帧 `delta = 300ms`（切后台切回），**WHEN** 补 tick，**THEN** 最多推进 4 tick，`window_left` 不被瞬间清零；焦点丢失期间不递减。
13. **GIVEN** `R10` 契约，**WHEN** 扫描代码，**THEN** 除 #5 外无第二处写 `window_left`。
14. **GIVEN** 同一帧窗口到 0 且 `#9` 判胜成立，**WHEN** 处理该帧，**THEN** 不发 `BreakEvent`、窗口停止、`used` 取判胜帧快照（`R13`）。
15. **GIVEN** 本关首次提交（任意来源：猴山→链、栖架→链），**THEN** `used += 1` 并登记该猴 id；**WHEN** 同一只猴被换端口重挂，**THEN** `used` 不再增加；**WHEN** 断链归位完成，**THEN** `used` 清零重计；**GIVEN** 诱饵提交，**THEN** 同样 `used += 1`，并同时维护 `decoy_used`（已锁定诱饵数）供 `#9` 在判胜帧一并快照（`#9 R5/R6`、`#11 F2`）。
16. **GIVEN** `BreakEvent` 发出的那一帧，**WHEN** 任意系统读 `used`，**THEN** 读到**脱钩前**的快照值且整段归位期不变，直到 `#10` 的 ⑤ 完成才清零（冻结/清零时点唯一）。

---

## Open Questions

| # | 问题 | 状态 / 结论 |
|---|---|---|
| Q1 | 锁定语义 | ✅ **裁决 2026-12-10（用户）**：锁定 = 该节点已有 ≥1 个下家；链尖永远可取下重摆（v2 已实现，`02 §5.7` 无需改写） |
| Q2 | 托举 MVP / 后置 | ✅ **裁决**：MVP 保留，L6 教；枝根槽位与托举点坐标必须在 #4 GDD 一次定死 |
| Q3 | `used` 计数时点 | ✅ **裁决**：首次吸附提交即计数，换挂不计，诱饵也计；**每次归位后清零重计**（归位 = 新一次尝试） |
| Q4 | `02 §5.6.4` 补挂措辞 | ✅ **裁决**：改成“只有托举能让窗口回 STABLE”；配重路线删除 |
| Q5 | `03 §5.1` 单父树回退 | ⏳ 技术评审确认（`#2 Q1` 已裁决单父，方向明确） |
| Q6 | 枝条根槽位 / 链宽断言 | ⏳ 转 `#4 拖拽与吸附` 与关卡评审 |

---

## Review Log

| 轮次 | 评审 | 结论 | 反馈 |
|---|---|---|---|
| v1 | game-designer 视角自查 | Draft | 结构完整 |
| v2 | `game-designer`（workflow 代理） | **FAIL** | F1“一挂即锁”杀 PRE_PLACED；托举零成本且减半值无落点；补挂数学不成立；编号自相矛盾 |
| v2 | `godot-gdscript-specialist`（workflow 代理） | **CONCERNS** | 节点/关节状态混用；`window_left` 三写者；同帧多断不可实现；Joint 引用环；tick 无补帧上限 |
| v2 | `level-designer`（workflow 代理） | **FAIL** | 锁定判据让 L1–L4 无法试摆；托举者来源与 02 冲突（L6 教不了）；`used` 记账缺失；诱饵拆不掉 |
| v2 | 主代理修订 | Draft v2 | 上述 HIGH 全数落地：F1/F5/F6/F7 重写、R2 两套状态、R10 单写者、编号改回 #5、删除 10.6 与 0.1s 无出处常量；剩余 Q1–Q6 待裁决 |
| v2 | 用户裁决 Q1–Q4 | Draft v2.1 | 锁定=有下家才锁（链尖可取下）；托举保留 MVP；`used` 首次提交计数、换挂不计、归位清零；`02 §5.6.4` 改为“只有托举能回稳” |
| R12 | **对外接口：输入锁与只读计数** | `set_input_locked(bool)` 供 `#10 R8` 置位/复位；`used`/`remaining` 只读，供 `#11`/`#13` 消费。本系统不画 HUD 数字（`#13 R1`），也不自持结算口径。 |
