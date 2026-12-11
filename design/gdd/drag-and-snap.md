# 拖拽与吸附 (Drag & Snap) — System GDD

> **Status**: Draft (v2)
> **Author**: game-designer（主代理执笔）
> **Last Updated**: 2026-12-10
> **Implements Pillar**: 外化你的推理 / 每只猴子都重要
> **Systems Index**: System **#4（拖拽与吸附）**，设计顺序**第 3 位**（Core，MVP，S）
> **Depends on**: `scene-and-level-structure.md`（#1，Ports）、`monkey-data-model.md`（#2，体型/病态）、`mounting-state-machine.md`（#5，可拾取/可提交/拒绝原因）、`load-solver.md`（#3，**仅 R6 需要**）
> **Feeds**: `#5`（提交与拒绝）、`#7`（栖架暂存）、`#14`（表情表现）

---

## Summary

拖拽与吸附是玩家**唯一的手**：按住、拎起、靠近、看到能不能挂、松手。它不判断对错，只负责让“能不能挂”在一帧内被读懂。

**v2 的关键修正**（v1 被三方评审判 FAIL）：Port 与谓词归 #1/#5 所有、拾取改用 `intersect_shape`、迟滞状态显式归属本系统、补托举拖拽与栖架暂存、预告改为“档位变化才播表情”。

---

## Overview

**玩家幻想**：手指一碰，猴子挂上来，沉甸甸垂下去；我凑近那根枝，它先抖了一下——不用数字，我就知道这里撑不住。

**负责**：命中与拾取、拖动跟随与吸附、非法反馈、预挂预告触发（D9）、提交/取消、中断处理、托举拖拽、栖架暂存落点。

**不负责**：合法性裁决（#5）、负载计算（#3）、表情渲染（#14）、栖架容量规则（#7）、断链演出（#8/#10）、HUD 布局（#9）。

---

## Detailed Design

### Core Rules

**R1 — 单一输入通道与主指锁定**
- 开 `emulate_touch_from_mouse`，**只处理 `InputEventScreenTouch / ScreenDrag`**；`03 §7.1` 示例中的 MouseButton/MouseMotion 分支必须删除（鼠标事件仍会原样派发，双触发会拾取两次）。
- 按下时记录 `_active_index = event.index`；之后所有 `ScreenDrag`/`released`/`canceled` 先判 `event.index == _active_index`，否则直接 return。
- `_process` 中推进 PRESSED 计时（玩家按住不动时没有任何后续事件，事件驱动无法完成判定）。

**R2 — 拾取**
- 可拾取对象 = `#5.can_pick(node)` 为真的猴；#4 不自己判 `child_count`。
- **命中查询用 `intersect_shape` + `CircleShape2D`**，半径 `PICK_RADIUS = 0.45 格`；参数必须显式：`collide_with_areas = true`（默认 false，不设就永远查不到 Area2D）、`collide_with_bodies = false`、`collision_mask = 1 << LAYER_MONKEY`、`exclude = [dragged_area.get_rid()]`；`intersect_point` 无半径参数，做不出容差。
- 猴子必须有碰撞体：`#1` 在“每只可拾取猴子 = Area2D + CircleShape2D，`collision_layer = LAYER_MONKEY`，可被 space state 查询”上落契约（见 G1）；`monitorable` 只影响 Area2D 互检，**不是**可查询的开关。
- `intersect_shape` 只回 RID，#1 提供 `RID → ChainNode` 映射表；`LAYER_MONKEY` 的层号必须写进 #1 的物理层表（`project.yaml` 目前只有 `Godot Physics 2D`，没有层号定义）。
- 查询放在物理步内（或 `await get_tree().physics_frame` 之后），避免首帧读到上一物理步状态。
- 被压住的猴子（`blocked_by`）不可拾取（`03 §6.4`）。
- 拖拽中把该猴挂到 `DragLayer`（`CanvasLayer(layer=2)` 内），见 R13 与 G4。

**R3 — 拖动跟随**
- 临界阻尼弹簧，`FOLLOW_TAU = 0.06s`，可视体滞后目标点。
- **进入吸附后**（R4）可视体改以 `FOLLOW_TAU_SNAP = 0.04s` 贴向 `port.anchor_pos`，手指可继续移动，两者允许分离——这是“吸住”的手感来源。
- **提交判定用可视体位置**，不用手指位置；且 `max_lag ≤ 0.2 格`（滞后超限时弹簧快进）。
- 手指抬起即结束，无惯性。

**R4 — 双查询与迟滞（唯一 owner：本系统）**
- 每帧一趟端口扫描 `all_ports()`（含非法/已满/锁定），逐端口算距离与 `is_legal(port, kind)`——**不是**两次独立查询，而是同一趟里算两个谓词。
- `PORT_SCAN_R = 0.8 格`：只对半径内端口比较。
- 迟滞状态：`_active_port` + 其 `SNAP_EXIT`。进入 `SNAP_ENTER = 0.6 格`，退出 `SNAP_EXIT = 0.8 格`；切换目标时**沿用旧目标的退出半径**判断是否解除。
- 灰反馈逐端口：`gray(port) = d ≤ SNAP_ENTER ∧ ¬is_legal(port)`（不是全局 bool）。
- **选取顺序**（R4 是唯一裁定处）：① 旧 `_active_port` 若 `d ≤ 其 SNAP_EXIT`，保持（粘滞，不再比 score）；② 否则在 `d ≤ SNAP_ENTER` 且 `is_legal` 的候选里取 `score` 最小者（`score = d + ANGLE_BIAS·|Δθ|/90°`，见 F2）；③ 无候选 → `NO_PORT`。
- `#5 F3` 只保留纯谓词 `is_legal(port, kind)`；它不得再自算半径或“61px 普通态”示例（G5）。

**R5 — 合法性只问 #5**
- 接口：`can_commit(dragged: ChainNode, port: Port) -> {ok: bool, reason: RejectReason}`、`commit(dragged, port)`。
- `#5` 必须补 `replacing_joint` 例外：重挂时被拖节点正持有旧关节，`can_commit` 须排除它，否则 #5 AC4 永远不可达（G2）。
- `can_commit` 必须 O(1) 纯状态查询，**禁止**内部触发 `solve()`。

**R6 — 预挂预告（D9）**
- 接口：`preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`，返回 `{target, parent, worst, joint_id}`（由 #3 提供，见 G3）；`ghost_pos` 必须是**吸附解算后的位姿**（#3 R4）。
- **投影对象 = 新关节（被挂节点 + 幽灵位置）**，不是父节点的父关节；**表情主体 = 承重那只（`parent_node` 的猴）**——不是被拖的猴。
- **只在档位变化时播表情**：基线用**与投影同分母**的 `base = W_sub(parent 现有子树) / C_eff(parent)`，比较 `band_of(base)` 与 `band_of(worst)`（`worst` 取 target/parent 两个 ratio 的较大者——祖先关节可能先断）；“得意”不参与比较、“惊恐”期抑制新表情；投影档位更高 → 播“预期档位”表情（吃力/咬牙/冷汗）；相同或更低 → 只给微反馈（枝条轻颤/猴子松一口气），不切表情。**这解决 v1 的“安全连接假警报”**。
- 触发：悬停合法端口 ≥ `HOVER_DELAY = 0.12s`；每次悬停**只算一次**（展示期不重算）；同端口冷却 `PREVIEW_CD = 0.3s`，冷却期内不重复闪。
- **枝根端口**（`owner` 是枝，不是猴）：无表情主体 → 枝条轻颤 + 叶抖 0.4s（D9 的“每连接点”落地为视觉反应）。
- 不改模型：不建关节、不锁、不计数。
- 表情渲染归 #14；#4 只发 `preview_request(parent, band)` 事件。

**R7 — 提交 / 拒绝 / 取消（按原因分流，一个手势一个结果）**

| 松手时状态 | 结果 | 反馈 |
|---|---|---|
| 合法端口（`can_commit` 真，**松手时强制重查**，绕过帧缓存） | 提交 | 吸附落位，无回弹 |
| 非法端口，`reason ∈ {KIND_MISMATCH, PORT_FULL}` | 拒绝 | 灰点 + 摇头 `SHAKE=0.3s`，回起点 |
| 非法端口，`reason ∈ {LOCKED, OCCUPIED, WINDOW_EXPIRED}` | 取消 | 无摇头（避免误判责怪），回起点 |
| 已激活端口在松手重查时变假 / 松手时 `d > SNAP_ENTER` | 取消 | 无摇头 |
| 合法端口但挂上后超重（`OVERLOAD_WARN`） | 提交 | **照常吸附**：整链立即显示新负载、连接点加速下移，窗口耗尽后由 `#8` 播“手滑”下坠（不拒绝、不摇头、不回起点） |
| 无端口 | 取消 | 回起点 |

**松手必须用同一帧的可视体位置重跑一次 R4 选取**（不许读帧缓存）：若最近候选或 `_active_port` 的 `d > SNAP_ENTER`，按“无端口 → 取消”处理——否则快速甩手会提交到视觉上已脱开的端口。
| 栖架区域 | 交给 #7 暂存（满则取消，不摇头） | 见 R14 |

**R8 — 取消**
拖回猴山 / 空白 / 出界（钳制后）松手 → 取消，回起点；不判失败。

**R9 — 中断**
- `#5` 通知 BROKEN / 目标锁定 / 关卡结束 / **视觉脱手那一帧** → 取消拖拽（`detached` 事件为准，与 `02 §7.4`→`03 §6.2` 的对齐见 G6）。
- `InputEventScreenTouch.canceled`、`NOTIFICATION_APPLICATION_FOCUS_OUT`、`WM_WINDOW_FOCUS_OUT` → 取消（系统手势/来电会吞掉 `released`）。
- 看门狗只用来怀疑 **release 事件被系统吞掉**，不是“手指静止超时”：`DRAG_IDLE_TIMEOUT = 5s`，且仅在已收到 `focus_out` 却未收到 `canceled/released`、或 `DisplayServer` 报告前台切换后启用。**静止本身不得取消拖拽**——玩家停在端口上权衡是核心行为（R6 的 0.12s 只是下限）。

**R10 — UI 事件**
- HUD 根 `Control` **常驻** `MOUSE_FILTER_IGNORE`，只有真正可交互的控件单独设 `STOP`；否则按下那一刻 GUI 会先消费 `ScreenTouch`，猴子永远拾取不到（`_unhandled_input` 收不到被 GUI 处理过的事件）。拖拽期间的“恢复原值”只作用于那些可交互子控件。
- 拾取放在 `_input` 里做，并用 `get_viewport().is_input_handled()` 让位给已消费的 UI 事件。
- 任务面板类弹窗在拖拽中**不允许弹出**；若被外部弹出 → 先取消拖拽。
- 不引用 `#1 E7` 的 HUD 矩形（那只排除月亮判定圆），拖拽路径与 HUD 的冲突见 G4。

**R11 — 多点触摸**
主指由 `_active_index` 锁定；第二指的 press/drag/release 全部丢弃；仅主指抬起结束本次拖拽；不支持双指同时拖两只。

**R12 — 每帧预算**
- 按下：1 次 shape 查询
- 拖拽中每帧：1 趟端口扫描（N≈20，纯距离 + O(1) 谓词）
- 每次悬停：1 次 `preview_ratio`
- 松手：1 次 `can_commit` 重查
- `can_commit`/`is_legal` 不得触发 `solve()`（禁止逐关节 `subtree()` 分配）

**R13 — 托举拖拽**
- 这是一个独立的拖拽模式（`DragMode.SUPPORT`），不是普通挂载。
- 目标谓词：`#5.can_support(target_joint)`；目标 = `STRAINING` 的目标关节。
- 吸附：自动锚到 `target_joint` 上方的腰背/侧向托举点（`#5 SUPPORT_MIN_DY = 0.5 格` 为最小高差）；不参与 hand/tail 端口吸附，单独高亮。
- 失败反馈与普通拒绝区分（无灰点，只有“够不着”的枝条轻颤）。
- **托举点坐标与朝向由本系统定死**（`#5 Q2` 要求）：`lift_anchor = joint 上方 0.5 格、朝 parent 一侧`；枝根槽位仍归 #1（见 G7）。

**R14 — 栖架暂存（落点归 #7）**
- `drop_zone` 分三类：端口（#5 提交）/ 栖架（#7 暂存）/ 猴山或空白（取消）。
- #4 只负责判定“落在哪个 zone”，容量、`blocked`、占位归 #7；#4 向 #7 发 `shelf_drop(node, slot)` 事件，收 `accepted/rejected`。
- 栖架满 → 取消（回起点），不摇头。

**R15 — 触摸取消与失焦**
见 R9；恢复前台后 `_active_index = -1`，不恢复拖拽。

### States and Transitions

```
IDLE ─press(可拾取)──► PRESSED(_active_index 锁定, 计时)
PRESSED, _process 中:
  位移 ≤ DEADZONE → 保持 PRESSED
  位移 > DEADZONE ∧ hold ≥ PICK_HOLD → DRAGGING
  release ∧ 位移 ≤ DEADZONE → TAP_VIEW（不论 hold）
  release ∧ 位移 > DEADZONE ∧ hold < PICK_HOLD → CANCEL（快速划动）
DRAGGING ──► HOVER_LEGAL / HOVER_ILLEGAL / NO_PORT（每帧更新，迟滞 R4）
DRAGGING ─release→ COMMIT / REJECT / CANCEL（按 R7 表）
PRESSED/DRAGGING ─canceled/失焦/看门狗→ CANCEL
LOCKED（全局态，由 #5/#10 下发）→ 输入直通 #10，本系统 return
TAP_VIEW ──► IDLE（放大 1.08 + 回望 0.4s）
```

**F1 三分支穷尽**（不再有落在缝隙的输入）：
```
位移 ≤ 8px                          → TAP_VIEW（点按查看）
位移 > 8px ∧ 按下时长 ≥ 0.15s       → DRAGGING
位移 > 8px ∧ 按下时长 < 0.15s 松手  → CANCEL（快速划动，不算点按）
```

### Interactions with Other Systems

| 系统 | 方向 | 接口 |
|---|---|---|
| #1 | 读 | `all_ports(): Array[Port]`（含非法）、`Port{id,type∈{hand,tail,lift},owner,anchor_pos,accepts(kind)}`、Zone 区域 |
| #2 | 读 | `kind`、四档边界 `0.7/1.0/1.2`、病态标记 |
| #3 | 读 | `preview_ratio(parent, ghost_pos)`（R6 唯一依赖，缺失则该功能不交付） |
| #5 | 双向 | `can_pick / can_commit(dragged,port) / commit / can_support / RejectReason`、`set_input_locked` |
| #7 | 发 | `shelf_drop(node, slot)` |
| #9 | 写 | HUD 根 Control 的 `mouse_filter` |
| #14 | 发 | `preview_request(parent, band)` |

---

## Formulas

### F1 拾取（三分支）
```
tap   = (位移 ≤ 8px)
drag  = (位移 > 8px) ∧ (hold ≥ 0.15s)
abort = (位移 > 8px) ∧ (hold < 0.15s) ∧ release
```
- 示例：按 0.2s 不动再抬手 → tap；按 0.2s 后移 20px → drag；按 0.1s 划 30px → abort（不弹点按）。

### F2 吸附与迟滞
```
d = |port.anchor_pos − visual_pos|
enter: d ≤ 0.6 格；exit: d > 0.8 格（对 _active_port 使用其退出半径）
gray(port) = d ≤ 0.6 格 ∧ ¬is_legal(port, kind)
score(port) = d + ANGLE_BIAS × |Δθ| / 90°      // d 与 ANGLE_BIAS 同为「格」
```
- `ANGLE_BIAS = 0.10 格`；`Δθ` = 端口朝向与“parent→child”方向夹角；**仅 `type == tail` 参与**。
- 示例：tail 端口 A(d=0.55, Δθ=20°)、B(d=0.60, Δθ=0°)——A 0.572 < B 0.600，A 胜出。

### F3 跟随与吸附
```
普通：x += (target − x)(1 − e^{−dt/0.06})
吸附：x += (port.anchor_pos − x)(1 − e^{−dt/0.04})，|x − target| ≤ 0.2 格
```

### F4 灰反馈
```
gray = (d ≤ 0.6 格) ∧ ¬is_legal(port, kind)
```

### F5 预挂预告
```
trigger = hover_legal ≥ 0.12s ∧ 本端口不在冷却
solve   = 1 次 preview_ratio(parent, ghost_pos)
band    = band_of(ratio)：ratio ≤ 0.7 正常 / ≤ 1.0 吃力 / ≤ 1.2 咬牙 / > 1.2 冷汗
show    = band 高于 parent 当前档位 → 表情该档 0.5s；否则枝条微颤 0.3s
```

### F6 提交
```
commit = release ∧ can_commit(dragged, port) 重查为真
```

### 常量表（本系统唯一 owner）

| 常量 | 值 | 说明 |
|---|---:|---|
| `PICK_RADIUS` | 0.45 格 | shape 拾取半径 |
| `PICK_HOLD` | 0.15 s | 拖拽阈值时间 |
| `DEADZONE` | 8 px | 点按/拖拽分界 |
| `SNAP_ENTER` / `SNAP_EXIT` | 0.6 / 0.8 格 | 吸附迟滞（#5 不得重定义） |
| `FOLLOW_TAU` / `FOLLOW_TAU_SNAP` | 0.06 / 0.04 s | 跟随 / 吸附弹簧 |
| `MAX_LAG` | 0.2 格 | 允许滞后上限 |
| `HOVER_DELAY` | 0.12 s | 预告前置 |
| `PREVIEW_HOLD` / `PREVIEW_CD` | 0.5 / 0.3 s | 预告时长 / 冷却 |
| `SHAKE` | 0.3 s | 拒绝摇头 |
| `ANGLE_BIAS` | 0.10 格 | tail 端口角度偏好 |
| `DRAG_IDLE_TIMEOUT` | 1.5 s | 无事件看门狗 |
| `PICK_RADIUS`/`SUPPORT` | 见 R13 | 托举锚 0.5 格高差 |

---

## Edge Cases

- **点按猴子**：放大 1.08 + 回望 0.4s，不给文字（Q1 保留）。
- **按 0.2s 不动**：tap，不进入拖拽。
- **按 0.1s 划 30px**：abort，不提交、不弹点按。
- **双指**：第二指全事件丢弃；主指抬起结束。
- **拖到屏幕外**：位置钳制在可视矩形内（留 0.5 格边距），查询位置 = 钳制后的可视体位置。
- **拖拽中目标被锁**：高亮消失，松手 = 取消（不摇头）。
- **拖拽中 BROKEN**：按视觉脱手帧取消（R9）。
- **悬停目标猴 BROKEN**：预告立即停止，端口退出合法集合。
- **快速划过多端口**：只对停留 ≥0.12s 的端口预告；不预告的端口仍可吸附。
- **枝根端口**：枝条轻颤 + 叶抖，不切表情。
- **栖架满**：取消（回起点），不摇头。
- **安卓返回手势 / 来电 / 切后台**：取消，回收 `_active_index`。
- **触摸抖动 <3px**：保持 PRESSED，不预告。
- **按住不动 1.5s 且无 move 事件**：不算 watchdog（watchdog 只在 drag 事件缺失时计时，PRESSED 态不适用）。
- **锁定态（归位/断链演出）**：本系统 return，点击由 #10 消费（加速）。

---

## Dependencies

| 系统 | 方向 | 需对方提供 | 硬/软 |
|---|---|---|---|
| #1 | 读 | `all_ports()` + `Port` 契约（G1）+ 可拾取猴子的碰撞体 | 硬 |
| #2 | 读 | 四档边界数值、体型 | 硬 |
| #3 | 读 | `preview_ratio(parent, ghost)` | **仅 R6**（缺失 = R6 不交付） |
| #5 | 双向 | `can_pick / can_commit / commit / can_support / RejectReason / set_input_locked` | 硬 |
| #7 | 发 | `shelf_drop` 事件契约 | 硬（R14） |
| #9 | 写 | HUD 根 Control 节点名 | 硬 |
| #14 | 发 | 表情事件契约 | 软 |
| #16 | 发 | 抓取/放下/吸附成败事件时点（音效） | 硬 |

---

## 跨文档缺口（需要上游改的 7 条，按优先级）

| # | 缺口 | 归属 | 修法 |
|---|---|---|---|
| G1 | `Port` 未定义；`all_ports()` 不存在；`accepts(kind)` 无主 | #1 | #1 增 `Port` 类型 + `all_ports()/get_available_ports()`；`accepts` 归 Port |
| G2 | `can_commit` 无签名、无 `replacing_joint` 例外；`RejectReason` 未定义 | #5 | 补签名与枚举 `{PORT_FULL, OCCUPIED, KIND_MISMATCH, LOCKED, WINDOW_EXPIRED}` |
| G3 | `preview_load` 不存在且 03 §6.3 同名函数语义不同 | #3 | 定 `preview_ratio(parent, ghost_pos) -> float` |
| G4 | `DragLayer` 是 Node2D，z_index 压不过 CanvasLayer HUD；HUD 带与拖拽路径重叠 | #1 / 03 | `DragLayer` 改 `CanvasLayer(layer=2)`（内放 Node2D）；HUD 加 `LVL_DRAG_CLEAR` 或明确接受遮挡 |
| G5 | 吸附半径/迟滞在 #4 与 #5 双主；#5 示例“61px 普通态”与迟滞矛盾 | #5 | #5 F3 降为纯谓词，删示例 |
| G6 | `02 §7.4`（提前 0.3–0.5s）与 `03 §6.2`（不需要提前）冲突 | #8/#10 | 定“视觉脱手帧”为唯一取消时刻，回改 02 §7.4 |
| G7 | 枝根槽位/链宽断言归属；托举点坐标 | #1 / #6 | 槽位归 #1 Ports、断言归 #6；托举锚本 GDD 已定（R13） |

---

## Tuning Knobs

| 参数 | 安全范围 | 影响 |
|---|---|---|
| `PICK_RADIUS` | 0.35–0.55 格 | 抓取容差 vs 误抓 |
| `PICK_HOLD` | 0.10–0.25 s | 误触 vs 响应 |
| `DEADZONE` | 6–12 px | 点按/拖拽/划动区分 |
| `SNAP_ENTER` | 0.45–0.75 格 | 挂上容易度 |
| `SNAP_EXIT` | enter + 0.15–0.3 格 | 边界抖动 |
| `FOLLOW_TAU` | 0.04–0.10 s | 拎起的重量感 |
| `HOVER_DELAY` | 0.08–0.20 s | 预告的“瞬间感” |
| `ANGLE_BIAS` | 0.05–0.20 格 | tail 端口偏斜向程度（现生效） |
| `SUPPORT_MIN_DY` | 0.4–0.8 格 | 托举够得着的范围 |

---

## Visual/Audio Requirements

- 高亮：端口光圈脉动 + 目标猴手部描边
- 灰点：**该端口**去饱和（逐端口），无文字
- 摇头：0.3s，左右各 1 次，幅度 8px
- 预告：目标猴切档位表情 0.5s；枝根为枝条轻颤 + 叶抖
- 拾取/放下音各一，拒绝音**无**（只摇头）

---

## Game Feel

- 按下即有 0ms 描边；拖拽启动 ≤ 0.15s
- 跟随延迟 60ms 是“拎起来”的关键；吸附后 40ms 贴端口
- 提交判定必须用可视体位置：松手后不出现视觉与提交分叉（AC 有断言）

---

## UI Requirements

- 拖拽路径上不允许弹窗；HUD 根 Control 拖拽期 `MOUSE_FILTER_IGNORE`
- 弹窗-拖拽互斥：弹窗先取消拖拽

---

## Cross-References

- 上游：`02 §5.5/§5.6/§5.6.5/§5.7/§7.3/§7.4`、`03 §7.1–7.3`、`#1`、`#5`
- 归属修正：枝根槽位 → #1；链宽断言 → #6；托举锚 → 本 GDD R13

---

## Acceptance Criteria

1. **GIVEN** 一只可拾取猴，**WHEN** 按住 0.2s 并移动 20px，**THEN** 进入拖拽，可视体挂到 `DragLayer`(CanvasLayer layer=2) 内。
2. **GIVEN** 按住 0.2s 不动再松手，**THEN** 判 TAP_VIEW（放大 1.08），不进入拖拽。
3. **GIVEN** 按 0.1s 划动 30px 松手，**THEN** 判 CANCEL（不提交、不弹点按）。
4. **GIVEN** 拖动中距合法端口 58px，**WHEN** 拖到 61px，**THEN** 保持高亮（迟滞）；**WHEN** 拖到 82px，**THEN** 解除。
5. **GIVEN** 某端口 `is_legal==false` 且距离 50px，**THEN** 仅该端口变灰，其他合法端口保持高亮。
6. **GIVEN** 悬停合法端口 0.13s，**WHEN** 投影档位高于当前档位，**THEN** 目标猴切该档表情 0.5s 后复原；同端口 0.3s 内不重复。
7. **GIVEN** 悬停 0.05s 即划走，**THEN** 不触发预告。
8. **GIVEN** 正常父猴 + 正常子猴（投影 R≈0.4），**THEN** 不切表情，只给枝条微颤（**不假警报**）。
9. **GIVEN** 在合法端口松手且 `can_commit` 重查为真，**THEN** 提交一次、`#5` 关节数 +1；提交帧可视位移跳变 ≤8px。
10. **GIVEN** 在非法端口松手，`reason=PORT_FULL`，**THEN** 摇头 0.3s、回起点、不产生关节。
11. **GIVEN** 同样松手但 `reason=LOCKED`，**THEN** 取消且不摇头。
12. **GIVEN** 拖到空白处松手，**THEN** 取消。
13. **GIVEN** 拖拽中发生断链（视觉脱手帧），**THEN** 取消并回原位。
14. **GIVEN** 同时双指按下，**THEN** 第二指 drag 事件不改变可视体位置（位置不变断言）。
15. **GIVEN** 拖拽中 `#5` 下发 `set_input_locked(true)`，**THEN** 本系统 return，点击被 #10 消费。
16. **GIVEN** 第一次悬停，**THEN** 该次悬停内 `preview_ratio` 调用次数 = 1（展示期不重算）。
17. **GIVEN** 拖拽期间 HUD 可见，**THEN** HUD 根 Control 的 `mouse_filter == MOUSE_FILTER_IGNORE`。
18. **GIVEN** 拖到满栖架松手，**THEN** 取消，不摇头，不写 #7 槽位。
19. **GIVEN** 拖 `STRAINING` 关节附近的托举点，**THEN** 进入 SUPPORT 模式高亮；松手成功则 `#5` supporter 写入。

---

## Open Questions

| # | 问题 | 暂定 | 谁来定 |
|---|---|---|---|
| Q1 | 点按是否给最小信息（竖屏空间） | 只放大 + 回望 | 用户 |
| Q2 | 第二指：忽略 vs 切换主指 | 忽略 | 用户 |
| Q3 | 托举是否进 MVP（#5 已裁 MVP 保留） | 保留，L6 教 | 已定 |
| Q4 | `preview_ratio` 缺失时 R6 是否降级为“无预告” | 不交付 R6（G3 未修前） | 技术评审 |

---

## Review Log

| 轮次 | 评审 | 结论 | 反馈 |
|---|---|---|---|
| v1 | 主代理自查 | Draft | 手感参数齐 |
| v1 | workflow 三方评审（godot/game-designer/qa-lead） | **FAIL ×2 / CONCERNS ×1** | 端口无主、拾取不可实现、迟滞双主、预告假警报、无托举、AC 不可判定 |
| v2 | 主代理按评审修正 | Draft | 见 G1–G7；托举/栖架/预告/输入/index 全部落到规则与 AC |
