# 猴池与翻找（Monkey Pool & Foraging）

> **Status**: Approved
> **Approved**: 2026-12-21 — 用户明确批准当前版本（回答“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”）；lean 自查，未经专家代理复核。
> **Author**: 主设计师（AI 起草）+ 用户批准
> **Last Updated**: 2026-12-21
> **Revision**: 2026-12-21 — v2.7 #7 续审修订（未经专家代理复核）：补 `record_detach_to_pool`；`shelf_drop` 对 `drag_origin=Mounted` 先调 `#5 R6b detach_tip`，成功才写 `Staged`，失败取消；`#4 R14` 拖到堆区只走 `detach_tip` → 本系统 `record_detach_to_pool` 压顶；EMPTY_SUBTREE 归位也冻结快照。v2.5 回调契约与 BROKEN 取消例外保留。**v2.9**：状态图补齐取下成功的 `Dragging→Available` 与 `Dragging→Staged` 两条边（非阻断澄清）。**v2.8**：修正复审 warning：EMPTY_SUBTREE 冻结触发句去掉“不要等到 RestoreState 离开 IDLE”的自相矛盾，改为同帧触发、不得等 RestoreFinished；detach 失败取消时补上 BROKEN（含祖先关节断）→ `Restoring` 的例外，不写回 `Mounted`。
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）、Pillar 3（30 秒一局的节奏）
> **Systems Index**: #7 · MVP: Yes · MVP Block: 3（铺量：池配比与翻找手感）
> **Category**: Gameplay

## Overview

猴池与翻找负责“这一关你手里有什么猴、它们怎么被拿到”：池内配比与摆放（猴山 `pile_rect`）、拾取交互（拖起 / 放回）、栖架暂存（`shelf`，6 格）、以及**辨识成本**——玩家必须靠身体线索（轮廓、呼吸、拖起后的表现）判断哪只值得用，而不是靠菜单筛选或概率抽卡。

它**不**拥有：数值（`#2` 的 `w/C/L`）、吸附与提交（`#4`/`#5`）、关卡合法性（`#6` 的 `pool_size ≤ 9`、病猴/诱饵节奏）、星级（`#11` 的 `used` 计数）。本系统拥有的只有：**河内猴的堆叠顺序（`pile_stack`）、由它导出的 `blocked_by`、栖架 6 格占位、`shelf_drop(...)` 的收/拒，以及辨识查询 `decoy_tell(node)`**。本系统只回答三件事：**池里有谁、玩家怎么拿到它、拿错/拿对了怎么反馈**。

## Player Fantasy

“我扫一眼就知道先拿哪只。”池子不是仓库，是一堆**身体**：胖的沉、病的飘、诱饵看着最像能用的那只。翻找的乐趣在于**用眼睛和手感做判断**，而不是点开列表比数字——所以本系统故意不给排序、不给筛选、不给数值预览。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **池容量 ≤ 9** | 与 `#6 D4` 同一上限（`02 §5.2`：超过 9 只，翻找从“找”退化为“数”）。超出由 `#6 D4` 判 FAIL，本系统不做运行期截断。 |
| R2 | **单堆：只有堆顶可拾取** | `pool[]` 的数组序是初始堆序（索引 0 为底、末位为顶，自下而上）。运行期由本系统维护唯一有序表 `pile_stack`，初值 = `pool[]` 的节点序。`blocked_by(m) = { pile_stack[j] : j > index_of(m) }`；不在 `pile_stack` 里的猴返回 `[]`。`#5.can_pick(node)` 已要求 `blocked_by` 为空；在池内这只剩 `pile_stack.back()` 一只，所以**只有池顶**能经 `#4 R2` 被拾取（栖架或链上的猴 `blocked_by` 也为 `[]`，是否可拾取由 `#5.can_pick` 的 state/locked 判定）。池内**堆叠序是唯一判据，坐标相交不是**；取走堆顶后余堆保持相对顺序、由布局重排（视觉塌落），**不保留空坑位、不寻找最近空位**。 |
| R3 | **位置态与机制态分轴** | 玩家可见位置只使用 `#2` 的五态 `Available / Staged / Dragging / Mounted / Restoring`；`#5` 的 `UNPLACED / PRE_PLACED / MOUNTED / BROKEN` 是节点机制态，不能当作位置态，且**不由本系统写**。`#7` 是这五个位置态的唯一写者：读 `#4.record_drag_started` 同帧记 `Dragging`，读 `#4.record_drag_canceled` 恢复到拖前原态（`Available/Staged/Mounted`），读 `#5.record_mount_success` 记 `Mounted`，本系统 `shelf_drop` 接受后记 `Staged`（`drag_origin==Mounted` 时先经 `#5 R6b detach_tip` 成功），读 `#4.record_detach_to_pool` 记 `Available`；`#10.RestoreState` 由 `IDLE` 变为非 `IDLE` 时把当前 `Mounted` 节点记为 `Restoring`，收到 `RestoreFinished` 后按 R3b 写回快照位置。没有锁定/解锁按钮。唯一例外：`drag_origin == Mounted` 且该节点同帧被 `#5 R8` 标 `BROKEN`（直接父关节或任一祖先关节断开、随整棵子树坠落）时，取消不得写回 `Mounted`，改记 `Restoring` 等归位（见下方 BROKEN 取消例外）。详见下方状态机与回调接口。 |
| R3b | **归位补齐（按 #5 R14）** | 收到 `#10 RestoreFinished` 后，先恢复 `pile_snapshot` / `shelf_snapshot` 的原成员与槽号；再把**既不在 `pile_snapshot` 也不在 `shelf_snapshot`** 的节点（断链帧时已上链或已取出未挂）按 `String(id)` 升序追加 `pile_stack` 尾，位置态 `Available`。每只猴此后恰在 `pile_stack` / 6 槽 / 链之一。 |
| R4 | **取消回起点；回池只压栈顶** | `#4 R8/R14` 的取消一律“回起点”：从池顶拖起回当前堆顶（`Available`），从栖架拖起回原槽位（`Staged`），从链尖拖起回原关节（`Mounted`，只要该节点机制态仍不是 `BROKEN`；若同帧该节点被 `#5 R8` 标 `BROKEN`（原父关节或任一祖先关节断开、随整棵子树坠落），则不回 `Mounted`，按下方 BROKEN 取消例外记 `Restoring`）；取消本身不改 `pile_stack` / 槽位 / 关节，`drag_origin` 精确保存拖前位置态，因此无需补位或回滚算法。非拖拽的取下链尖回池（`#5 R5/R6`）统一 **push 到 `pile_stack` 尾（栈顶）**，不保留原坑位。**从栖架拖回猴山**按 `#4 R14` 已裁定为取消并回原栖架槽（`02 §5.3` 旧句由该条覆盖，2026-12-21），不自动入池，本系统不提供 `pile_drop`。**非拖拽取下**只走 `#5 R6b detach_tip`：拖到堆区（`drag_origin==Mounted`）由 `#4` 调 `detach_tip`，成功后才调本系统 `record_detach_to_pool` 并压到 `pile_stack` 尾；放上栖架空槽由 `shelf_drop` 内部先调 `detach_tip`，成功后才写槽。`detach_tip` 失败不退款，取消恢复 `Mounted`（或 BROKEN 例外走 `Restoring`），不得写 `Available/Staged`。 |
| R5 | **栖架 6 格；`shelf_drop` 是唯一入口** | `shelf_rect` 内 6 个槽位 `0..5`，占位与容量由本系统唯一所有。`#4 R14` 在松手到栖架区时发 `shelf_drop(node, slot)`，本系统返回 `{accepted, reason}`；**满了不淘汰、不替换、不挪位**。细节与判据见 `F2` 与“栖架接口”。 |
| R6 | **辨识线索来自身体，不来自 UI** | 池/栖架禁止叠加数值、星级、分类色块、可拾取高亮等标签。允许的线索是轮廓（`kind`）、病态表现（`#14` 渲染）与拖起后的诱饵辨识；渲染由 `#14` 负责，本系统只提供 `decoy_tell(node) -> float`（`decoy ? DECOY_TELL : 1.0`）。本系统**不**持有 `w/C/L` 副本，也不把任何辨识倍率写进 `w_eff/C_eff/L_eff`。 |
| R7 | **诱饵在拖起后露馅，不改数值** | 池/栖架静止时诱饵与同 `kind` 真猴外观一致（R6）；被拖起后，表现层消费 `decoy_tell(node) < 1.0` 使其“轻得不对”。`decoy` 只影响是否允许入解（`#6 D7`）与这条表现线索，**不改** `#2` 的 `w/C/L/ w_eff/C_eff/L_eff`，**不改** `#4` 的 `FOLLOW_TAU` / `FOLLOW_TAU_SNAP`。松手回池/栖架后恢复静止外观，不显示任何标记。 |
| R8 | **池内配比由关卡数据决定，本系统不随机** | 运行期不抽卡：`pool[]` 是什么就是什么；`F3` 的抽取权重只服务 `#19 每日挑战` 的选关，不进单关。 |

### 状态机（位置态与机制态）

```
#2 位置态（玩家可见位置，均由 #7 记录）；括号内为触发事件/来源
Available ──#4 record_drag_started──▶ Dragging ──#7.shelf_drop accepted──▶ Staged
Staged    ──#4 record_drag_started──▶ Dragging ──#5.record_mount_success──▶ Mounted
Mounted   ──#4 record_drag_started──▶ Dragging ──#5.record_mount_success──▶ Mounted
Dragging  ──#4 record_drag_canceled──▶ Available / Staged / Mounted（拖前原位置；Mounted 仅当节点未被 #5 BROKEN）
Dragging  ──取消且节点被 #5 BROKEN（drag_origin=Mounted，含祖先关节断开）──▶ Restoring ──#10 RestoreFinished──▶ 快照位置
Dragging  ──#5.detach_tip 成功 + #7.record_detach_to_pool（drag_origin=Mounted 落堆区）──▶ Available
Dragging  ──#7.shelf_drop accepted（先 #5.detach_tip 成功，drag_origin=Mounted）──▶ Staged
Mounted   ──#10 RestoreState: IDLE→非 IDLE（#7 记录）──▶ Restoring ──#10 RestoreFinished（#7）──▶ 快照位置
```

- `Mounted` 在 `#2` 位置态里只表示“已吸附到某个挂点”；它在 `#5` 机制态里可以是 `PRE_PLACED`（链尖）或 `MOUNTED`（有下家、锁定）。`Available / Staged / Dragging` 不能反推成 `#5 UNPLACED`：例如从端口拖起的链尖此时是 `PRE_PLACED`。
- `#7` 拥有自己的 `pile_stack` / 6 槽位，也是 `#2` 五个位置态的唯一写者：只读 `#4.record_drag_started/record_drag_canceled`、`#5.record_mount_success`、`#10.RestoreState` 与 `#10.RestoreFinished`，并处理自己的 `shelf_drop` 回执后同帧记录。`#7` **不写 `#5` 的 `UNPLACED / PRE_PLACED / MOUNTED / BROKEN`**；`#5` 是节点机制态唯一写者，`#10` 是归位流程/`RestoreState` 唯一写者。归位开始时 `#7` 只把当前 `Mounted` 的位置态记为 `Restoring`；`Available`/`Staged` 的池/架节点保持原位，等 `RestoreFinished` 后按快照写回。
- 提交成功由 `#5.commit_check(...).ok == true` 唯一判定（含 `OVERLOAD_WARN`）；`#4` 已判中的端口和提交分派不归本系统重算。
- **移出池的时点**：`shelf_drop` 接受（#7 自有回执）或结构提交成功后由 `#5.record_mount_success(node_id)` 通知时，若节点在 `pile_stack` 中立即移除；`commit_check` 是纯查询，不能凭它增删成员。本系统不重算吸附与提交。

### 位置态回调接口（#7 唯一写者）

```text
record_drag_started(node_id)                 # #4 进入 DRAGGING 同帧调一次
record_drag_canceled(node_id)                # #4 任意取消回起点同帧调一次
record_mount_success(node_id)                # #5 结构提交全部写入成功后同帧调一次
record_detach_to_pool(node_id)               # #4 的 #5 R6b detach_tip 成功后同帧调一次（只用于拖到堆区）
```

- `record_drag_started(node_id)`：只接受已知且位置态为 `Available / Staged / Mounted` 的节点，将原位置态保存到 `drag_origin[node_id]`，同帧把位置态置 `Dragging`。
- `record_drag_canceled(node_id)`：只在 `Dragging` 且存在 `drag_origin` 时生效：默认恢复为 `drag_origin`（`Available/Staged/Mounted` 三选一），清掉该条目；不改 `pile_stack` / 栖架槽位 / 原关节。成功提交后 `#4` 不调用此函数。**BROKEN 取消例外**：若 `drag_origin == Mounted` 且该节点在本帧 `#5 R8` 后机制态为 `BROKEN`（直接父关节被断，或任一祖先关节被断使整棵子树标 `BROKEN` 坠落，都不再有可返回的关节），不得写回 `Mounted`；将位置态置 `Restoring` 并清掉 `drag_origin`，等待 `#10 RestoreFinished` 按 R3b 快照还原（不提前写堆/槽，不写 `#5` 状态）。`#4` 仍只发同一个无参 `record_drag_canceled(node_id)`；例外判定由 `#7` **只读 `#5` 该节点的机制态是否为 `BROKEN`**（不限于直接父关节存活检查）。其它来自链尖的取消且该节点非 `BROKEN`，仍回 `Mounted`。
- `record_mount_success(node_id)`：`#5` 已成功完成结构提交（含正常挂载/重挂）后调用一次；位置态置 `Mounted`，从 `pile_stack` 或栖架槽移除该节点（若在），清掉 `drag_origin[node_id]`；`used/decoy_used` 只由 `#5` 维护，本系统不改。
- `record_detach_to_pool(node_id)`：只在 `#4 R14` 同一松手帧、`#5 R6b detach_tip(node_id)` 已返回 `true` 后调用一次。节点须为当前拖拽节点且 `drag_origin[node_id]==Mounted`；本系统清 `drag_origin`、位置态置 `Available`、立即把节点 append 到 `pile_stack` 尾（栈顶）。本系统不写 `#5` 机制态、不退款、不解/删关节（`#5 detach_tip` 已做），也**不**调用 `record_drag_canceled`。同一松手帧重复调用是接口违约，须拒绝（`drag_origin` 已无此条）且不得重复压栈。
- `shelf_drop(node, slot)`：成功时必须先满足槽/容量校验；若 `drag_origin==Mounted`，本系统在同一调用内先调 `#5 R6b detach_tip(node)`，只有返回 `true` 才把节点写为 `Staged`、放入该槽并清 `drag_origin`（从 `pile_stack` 或原槽移除仍适用于池/架来源）。`detach_tip` 失败返回 `{accepted:false, reason:INVALID_NODE}`，任何状态均不写；#4 按取消调用 `record_drag_canceled`，节点非 BROKEN 才恢复 `Mounted`，若节点已 `BROKEN`（含祖先关节断）则按 R3/R4 记 `Restoring`。拒绝时 `pile_stack`、6 槽、位置态都不变。`#4` 的栖架路径**只**调 `shelf_drop`，不另行调 `detach_tip`，也不调 `record_detach_to_pool`。
- 常规取下链尖回池不是 `Mounted → Available` 的直接跳转：`#5 R6b detach_tip` 先原子完成取下、记账与重算，`#4` 再把成功回执交给本系统压到栈顶（R4）；见 F2。

### 归位基准（#7 自持；按 #5 R14）

本系统持有断链帧的冻结副本（回答 `#10 Q4`）：

```
var pile_snapshot: Array[StringName]   # pile_stack 底→顶的副本
var shelf_snapshot: Array[StringName]  # 6 槽，空槽 = &""
```

- 关卡载入时把当前 `pile_stack` / `shelf` 复制进两个快照。**断链帧冻结**：`#5 R8` 首发 `BROKEN` 的同一帧同时把它发给本系统（只读信号，只用于冻结），本系统立即 `pile_snapshot = pile_stack.duplicate(); shelf_snapshot = shelf.duplicate(); snapshots_frozen = true`。**EMPTY_SUBTREE 分支**：若没有先发生 `#5 R8 BROKEN`，但 `#10 RestoreState` 从 `IDLE` 变为非 `IDLE` 且 `#8` 发的是 `RestoreTrigger(EMPTY_SUBTREE)`（或观察不到 trigger 类型时，只要此时 `snapshots_frozen==false`），本系统在同一帧、任何池/槽写入前冻结当前 `pile_stack`/`shelf` 并置 `snapshots_frozen=true`；随后按 R3b 还原。该 EMPTY_SUBTREE 触发时点就是 `RestoreState` 离开 `IDLE` 的同帧；不能等到 `RestoreFinished` 或后续任何池/槽写入才冻结，也不能用滑落期间后来成功的写入覆盖基准。`snapshots_frozen==true` 时任何 `pile_stack`/6 槽写入都不得刷新快照（正常也不会有写入：#5 同帧置 `break_pending` 冻结并取消拖拽；若仍收到视为非法顺序并丢弃该写入）。`RestoreFinished` 还原成功后由 R3b 末尾重新以还原结果刷新快照并置 `snapshots_frozen=false`；`#4` 取消不改快照。
- `#10` 拥有 `RestoreState`，只在归位结束时广播 `RestoreFinished`，**不写**堆/槽，不提供、也不定义快照字段；`#5 R14` 负责清链、`used/decoy_used`、`window_left`、`terminal_won` 并置节点 `UNPLACED`，**不写** `pile_stack`、`shelf` 或 `#2` 位置态。#7 在 `#10.RestoreState` 离开 `IDLE` 的那帧把当前 `Mounted` 节点记为 `Restoring`（不写 `RestoreState`），对同一 `RestoreFinished` 信号独立完成本段成员还原；不依赖 `#5` 回调先后。
- **`reset_attempt() -> void`（新尝试清场）**：仅由 `#10 R1b` 重载与 `#19 R11` 超时离场流程在 `#10.leave_timeout_closeout()` 之后调用（#5 先清链/关节，然后调用本函数）。本函数清空 `drag_origin`、置 `snapshots_frozen=false`，不自行还原快照，也不直接写池/架/位置态；下一局重载按 JSON `pool[]` 重建 `pile_stack`、清空 6 槽并把全部节点置 `Available`。它不清 `#10.RestoreState`/锁（#10 自己已清），不改 `used/decoy_used`（#5 清）。
- **归位算法（按 `#5 R14` 的补回顺序）**：

```text
on RestoreFinished:
    pile_stack = pile_snapshot.duplicate()
    shelf      = shelf_snapshot.duplicate()     # 含槽号，空槽 = &""
    # 位置态：pile 成员 Available；shelf 成员 Staged
    for id in all_level_chain_node_ids sorted by String(id) ascending:
        if id not in pile_snapshot and id not in shelf_snapshot:
            pile_stack.append(id)
            position_state[id] = Available     # 写 #2 位置态，不写 #5 机制态
    pile_snapshot = pile_stack.duplicate()       # 本次还原结果成为下一断链帧基准
    shelf_snapshot = shelf.duplicate()
```

  `all_level_chain_node_ids` = 本关全部 `ChainNode.id`（关卡 JSON 的 `pool[]` 完整节点集，不随拖拽增减，不能只枚举当前池/架）。`String(id)` 是 GDScript 字符串键的升序；同批补回按它排序，追加到 `pile_stack` 尾后该节点是栈顶。`RestoreFinished` 前已挂在链上的节点及其它不在两个快照中的节点，一律 `Available` 并只补一次；任何节点都不可能同时在 pile 与 shelf 中（快照和后续写入都维持此不变量）。
- 归位是“回到断链帧的池/架成员，并补回不在断链帧两处的成员”，不是“回到关卡初始”；真正重开由 `#10 R1b` 走 JSON 重摆，不发 `RestoreFinished`。旧“快照不存 mounted 节点”的缺口由 `#5 R14` 的补回规则关闭。

### 栖架接口与槽位几何（`shelf_slot_at` / `shelf_drop`）

槽位几何由本系统唯一所有；只从 `#1 F7` 的 `shelf_rect` 等分，不另造矩形。坐标为数据格、`+y` 向上：

```text
shelf_slots = 6
# r = #1 F7 shelf_rect = Rect2(-halfW+0.4, water_y-3.6, 2.8, 3.0)
slot_rect(slot) = Rect2(r.position.x + (slot % 3) * r.size.x / 3.0,
                        r.position.y + (slot / 3) * r.size.y / 2.0,
                        r.size.x / 3.0, r.size.y / 2.0)
# slot = row*3 + col；row 0=下排、1=上排；col 0..2=从左到右
shelf_slot_at(p: Vector2) -> int:        # p 为数据格坐标（先经 #1 F1 逆变换）
    if p.x < r.position.x or p.x >= r.end.x or p.y < r.position.y or p.y >= r.end.y: return -1
    col = floori((p.x - r.position.x) / (r.size.x / 3.0))   # 内边界归右格
    row = floori((p.y - r.position.y) / (r.size.y / 2.0))   # 内边界归上格
    return row * 3 + col
```

- 基准 9:16、`water_y=-8.8`（`#1 F7`）：`shelf_rect=Rect2(-5.0,-12.4,2.8,3.0)`；槽宽 `2.8/3` 格、槽高 `1.5` 格。六格中心：slot 0 `(-4.5333,-11.65)`、1 `(-3.6,-11.65)`、2 `(-2.6667,-11.65)`（下排）；3 `(-4.5333,-10.15)`、4 `(-3.6,-10.15)`、5 `(-2.6667,-10.15)`（上排）。槽号与放入时间/取出顺序无关（**没有 FIFO 淘汰**）。
- `#4 R14` 松手到栖架 zone 时用 `slot = shelf_slot_at(drop_pos_grid)` 调 `shelf_drop(node, slot)`；`drop_pos_grid` 来自指针的 `#1 F1` 逆变换（`Vector2(world.x, -world.y)/100`），不是像素。`shelf_slot_at` 返回 `-1` 不属于栖架区，`#4` 应按取消处理，不得自行取整/猜槽号；`#4` 的 zone 判定须以 `shelf_slot_at(p) >= 0` 为唯一判据。
- 接口与返回：`shelf_drop(node: ChainNode, slot: int) -> { accepted: bool, reason: StringName }`。**总是返回这两个字段**，`accepted == (reason == &"NONE")`；`reason` 全集 `NONE | SHELF_FULL | SLOT_TAKEN | INVALID_SLOT | INVALID_NODE`。`#4` 读 `accepted`；不是 `accepted/rejected` 二选一的另一个结构。未知 `reason` 或缺失字段是接口违约，不是有效返回。
- 判定顺序：`INVALID_NODE`（非当前拖拽节点或没有 `drag_origin`）→ `INVALID_SLOT`（`slot < 0` 或 `slot > 5`，含 `-1`）→ 同一节点回同一槽无操作，`accepted: true, reason: NONE` → 不在栖架且 6 格已满，`SHELF_FULL` → 目标槽被另一只占，`SLOT_TAKEN` → 所有**纯校验已通过**后，若 `drag_origin==Mounted`，同帧调用 `#5 R6b detach_tip(node_id)`：返回 `false` 则 `{accepted:false, reason:INVALID_NODE}` 且零写入；返回 `true` 才继续写槽并接受（`NONE`）。非 `Mounted` 来源不调 `detach_tip`。**不替换**目标槽原主，也不从槽里找“最老的一只”淘汰；任何失败都**不**先取出关节或扣 `used`。
- 接受：从 `pile_stack` 移除（若来自池）、清空原槽（若来自另一槽），或已由 `#5 detach_tip` 成功取下（`drag_origin==Mounted`，此时 `used` 由 `#5` 在 detach 内减 1、节点机制态 `UNPLACED`）；写 `shelf[slot] = node`，`#2` 位置态 = `Staged`，清 `drag_origin`。`#4` 的同次释放只调用本函数，不再调 `detach_tip` 或 `record_drag_canceled`/`record_detach_to_pool`；成功不是取消。拒绝：不写 `pile_stack` / 槽，`#4` 按取消语义回起点，不摇头、无提示音、无弹窗；若 `drag_origin==Mounted` 且 detach 失败：#4 发取消，节点非 BROKEN 回 `Mounted`；已 BROKEN（含祖先关节断）按 R3/R4 的取消例外记 `Restoring`。旧关节与 `used` 未动。

### 池子布局（与 `#1` 的契约）

- `pile_rect` 一律读 `#1 F6` 的 `pile_rect = Rect2(halfW − 3.2, water_y − 3.6, 2.8, 3.0)`（基准 9:16、`water_y=-8.8` 时是 `x∈[2.2,5.0]`、`y∈[-12.4,-9.4]`）；`shelf_rect` 读 `#1 F7` 的 `Rect2(−halfW + 0.4, water_y − 3.6, 2.8, 3.0)`。本系统不硬编码这些数，也不做整体上移兜底。
- 初始摆放按 `pile_stack` 自下而上（`pool[]` 序），运行期只由本系统更新堆序；所有猴的**完整绘制矩形**必须包含于 `pile_rect` 且两两不相交，**不缩放猴子**（缩放会毁掉 R6 的轮廓线索）。`#4 PICK_RADIUS = 0.45 格` 只是命中容差，**不是**身体尺寸，不能拿来证明 9 只装得下。
- **9 只是 `#6 D4` 的数据上限，不是已证的几何结论**。充分条件：6 种 kind 的最终完整绘制矩形最大宽 ≤ `2.8/3 = 0.9333` 格、最大高 ≤ `3.0/3 = 1.0` 格，则按 3×3 轴对齐等分槽位可放 9 只互不相交且不缩放；这只是几何上界，不定义堆序（堆序仍由 `pile_stack` 唯一决定），且尚未对六种 kind 的最终美术实测。若超过该条件，必须由美术/原型的实测暴露并交 lead 改布局/rect/`#6 D4`，**不得静默缩小猴或允许互相遮盖**；详见 Gaps 的 RISK 行。
- 栖架 6 槽 `0..5` 的几何与落点映射由本稿“栖架接口与槽位几何”定义（`#1 F7 shelf_rect` 等分 3 列×2 行）；槽序是占位索引，与放入时间/取出顺序无关（**没有 FIFO 淘汰**）。

## Formulas

### F1 池容量与配比合法性

```
pool_size = pool.size()                         # ≤ 9（R1 / #6 D4）
# 三类计数独立统计、可重叠（病猴诱饵同时计入 sick_count 与 decoy_count）：
healthy_count = count(pool, sick=false ∧ decoy=false)
sick_count    = count(pool, sick=true)          # 含 sick∧decoy（#6 D5/D6 用它）
decoy_count   = count(pool, decoy=true)         # 含 sick∧decoy
assert healthy_count + sick_count + decoy_count - count(pool, sick=true ∧ decoy=true) == pool_size
```

- 变量：`pool[]` 来自 `#6 R1` 的关卡 JSON；`sick`/`decoy` 可同件（`#2` 投放契约）；`healthy_count` 不是“可入解集合”，只是计数谓词。
- 示例：`pool = [normal, normal, normal, normal]` → `pool_size=4`、`sick_count=0`、`decoy_count=0`、`healthy_count=4`。`pool = [normal, normal, sick∧decoy]` → `healthy_count=2`、`sick_count=1`、`decoy_count=1`、`pool_size=3`。
- 约束来源：`#6 D4`（≤9）、`#6 D5/D6`（病猴节奏）、`#6 D7`（**只查** `sick==false && decoy==false` 的猴；它们须出现在最小层合法终态的 `used` 并集里。`sick` 不入解、不进证据集）。本系统不重写 D7 搜索。

### F2 栖架容量与 `shelf_drop`

```
shelf_slots = 6
shelf_accept(node, slot) =
    0 ≤ slot < shelf_slots
    ∧ (shelf[slot] == null ∨ shelf[slot] == node)
    ∧ (node ∈ shelf ∨ staged_count < shelf_slots)
# 空槽才接；不接受替换。满 6 且 node 不在栖架 → accepted=false, reason=SHELF_FULL。
```

- 接受：`staged_count` 不变（同架换槽）或 `+1`（池 → 架）；拒绝：6 槽一律不动。
- `drag_origin==Mounted` 的链尖：`accepted = shelf_accept ∧ detach_tip(node_id)`。槽/容量校验在 detach 前，成功后无需再校验（同帧无并发写）；detach 失败以 `INVALID_NODE` 拒绝，所有状态保持 `Mounted`。`used` 的 −1 退款只由 `#5 detach_tip` 在成功后写，本系统不改 `used`。
- 示例：栖架已有 6 只、玩家拖第 7 只到栖架 → `SHELF_FULL`，`#4` 取消回起点，不摇头、不弹窗、**不淘汰任何一只**。

### F3 抽取权重（只服务 `#19`，不进单关）

```
w_kind(kind) = weight[kind] / Σ weight
# 初始表（示例值，待 Q1 裁决后由 #19 定稿）：normal 4 · longtail 3 · fat 2 · baby 2 · twintail 1 · spring 1
```

- 示例：`#19` 从合格关卡池里抽 10 关时按 `w_kind` 加权；“每 10 关至少 1 只 baby/twintail”不是本公式的推论；若需要，走 Q1 的约束求解。
- **作用域**：单关的 `pool[]` 由设计师手填，不受本表影响；本表只用于 `#19` 的每日抽关与未来程序化生成器。

### F4 余量只读派生（不另存计数）

```
remaining = pool_size - used                      # used 只读 #5 的唯一计数器
```

- **本系统不保存第二份 `remaining`**；它只是测试/核对用的派生式。`#13` 的显示与结算口径以 `#11` 的 `WinSettlement.remaining` 为准（`#13 R3/R13`），不把本式当作独立数据源。
- `used` 含当前已挂载的猴（含诱饵、含托举者），取下链尖退款后 `remaining` 回升；结算/退款口径归 `#5` 与 `#11`。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 池子被拖空 | 猴山空，无报错；玩家仍可拆回（`#5 R5/R6`）。 |
| 栖架满还要放 | `shelf_drop` 返回 `SHELF_FULL`；`#4` 取消回起点，不摇头、无提示音/弹窗；6 槽不动，不淘汰（R5/F2）。 |
| 同一帧两只猴被拖起（多指） | `#4` 的 `_active_index` 单活动指针守卫拒绝第二指；`#7` 不写 `#4` 状态，也不接受第二个拖拽源。 |
| 拖起时恰好断链 | `#5 R8` 同帧发 `BROKEN` 并置 `break_pending`，本系统冻结池/架快照，`#4 R9` 取消拖拽；其后直到 `RestoreFinished` 不能改写池/架，最终按该断链帧快照还原（`#10` 只发信号）。 |
| 已挂载诱饵再次按下（含链尖） | 诱饵一旦挂上即 `PROTECTED`；`#5.can_pick(node) == false`（`#5 R11a`），`#4` 不进入 `DRAGGING`；本系统不单独加倍判锁。 |
| 池内两只猴在 `#4 PICK_RADIUS` 内重叠 | `#4` 只对 `#5.can_pick` 为真的猴发查询；被压住的猴 `blocked_by` 非空，本来就不是候选。本系统不另立“最近点/同距上层”的拾取排序。 |
| 池区被 HUD/安全区压到 | `#1 F6` 给 `pile_rect`，本系统只读；不整体上移。宽于 9:16 的视口由 `#13 R12` 设备遮罩，`#1 E6` 不收窄玩法。 |
| `pool` 空（异常数据） | 空池在建模/运行期都不会形成可拾取对象；数据本身由 `#6 D3`（`optimal ≤ pool.size()`）等规则在加载前拒绝，本系统不崩（`#13` 局内零数字）。 |
| 暂停/切后台后回来 | `#4 R9` 取消拖拽并回起点；`#7` 的 `pile_stack` 与 6 槽保持不变，不残留 `Dragging`/半拖状态。 |
| 归位（`RestoreFinished`） | 收到 `#10` 的 `RestoreFinished` 后，按 `#5 R14` 先恢复 `pile_snapshot` / `shelf_snapshot`（含槽号），再把不在任一快照的全部节点按 `String(id)` 升序追加 `pile_stack` 尾并置 `Available`；随后两个快照覆盖为还原结果。`#7` 不写 `used`，不写 `#5` 机制态。 |
| 关卡重开 | 真正重载：`pile_stack` 按 JSON `pool[]` 序重建，6 槽全空，全部 `Available`，`used=0`（`#10 R1b`）。 |
| 玩家把猴挂到栖架又马上拆掉 | 栖架暂存与取下不计 `used`（`#5` 的 `Staged` 不参与星级）；槽位按 R5 写入/清空。 |
| 栖架拖回猴山 | 按 `#4 R14`（2026-12-21）为取消并回原栖架槽（原槽）；`02 §5.3` 旧句已由该条覆盖；本系统不提供 `pile_drop`，不入池。 |
| `shelf_drop` 带非法槽号 | 返回 `INVALID_SLOT`，不写槽。 |
| 把 `Mounted` 链尖拖到空栖架槽 | 先做槽/容量校验；`#7.shelf_drop` 内部调 `#5 R6b detach_tip`，成功才写 `Staged`/槽/清 `drag_origin`（`used` 已由 #5 −1）；失败返回 `INVALID_NODE`，零写入，`#4` 取消回原 `Mounted`。`#4` 不另调 detach 或 cancel。 |
| 把 `Mounted` 链尖拖进 `pile_rect` | 仅此情况下 `#4 R14` 同帧调 `#5.detach_tip(node_id)`；成功才调 `#7.record_detach_to_pool(node_id)`，节点 `Available` 并 append `pile_stack` 尾。失败取消回 `Mounted`，不退款；`Available`/`Staged` 拖进堆区不调 detach，直接取消。 |
| 无 `BROKEN` 的 `EMPTY_SUBTREE` 归位 | 若 `RestoreState` 从 `IDLE` 变为非 `IDLE` 时 `snapshots_frozen==false`（无先前断链），本系统同帧在任何池/槽写入前复制当前堆/槽并冻结，随后按 R3b 还原。 |

## Dependencies

**本系统依赖**：

- `#1 场景与关卡结构`（强）：`F6/F7` 的 `pile_rect`/`shelf_rect`、`LAYER_MONKEY`、`MonkeyPickArea` 与 `RID → ChainNode` 映射；`#1` 依赖表列 `#7` 为强。
- `#2 猴子数据模型与图鉴`（软）：读 `kind`、`sick`/`decoy`、身体尺寸；`w/C/L` 只读其有效值，不建档、不重算。`#2` 把 `#7` 列为软依赖（可先写死抽取表）；本系统不把 `#2` 计为硬依赖。
- `#4 拖拽与吸附`（硬）：`R2` 拾取（只查 `#5.can_pick`）、`R4` 端口选择、`R8` 取消、`R14 shelf_drop(node, slot)`；同帧回调 `record_drag_started(node_id)` / `record_drag_canceled(node_id)` 是位置态变化的唯一入口。`#4 R14` 的堆区取下路径在松手帧先调 `#5.detach_tip(node_id)`，只有返回 `true` 才调用本系统 `record_detach_to_pool(node_id)` 一次；栖架路径**只**调 `shelf_drop`，由本系统内部调 `detach_tip`。`#4` 依赖表列 `#7` 为硬（R14、R9 位置态通知）。本系统不另立 `PICK_RADIUS` 或拖拽状态。
- `#5 挂载状态机`（硬）：`can_pick(node)`（读本系统 `blocked_by`）、`is_legal(port, kind)`（仅 accepts 预筛）、`commit_check(...)`、`PROTECTED`、`locked`、`used`；每次结构提交成功后 `#5` 同帧回调本系统 `record_mount_success(node_id)`。`#5 R14` 的 `RestoreFinished` 归位与缺失节点补回是本稿 R3b/归位基准的直接依据（#7 不写它的机制态）；`#5 R8` 同帧给本系统只读 `BROKEN{joint_id, frame}`，本系统只用它冻结断链帧的 `pile_snapshot`/`shelf_snapshot`（R3b），不取消拖拽或写机制态。`#5 R6b detach_tip(node_id)->bool` 只由 `#4 R14` 堆区路径或本系统 `shelf_drop` 内部调用：成功时 `#5` 原子删旧关节、节点机制态 `UNPLACED`、`used −= 1` 并重算其余关节；本系统随后才写 `Available`（压顶）或 `Staged`（入槽），不重复退款。
- `#6 关卡数据与校验`（硬）：`#6 D4` 的 `pool ≤ 9`、`#6 D7` 的 `pool[]` 语义、`#6 D2/D3` 的 `pool/optimal`；本系统不在运行期重跑校验。
- `#10 失败与归位`（硬）：读 `RestoreState`（`IDLE`→非 `IDLE` 时把当前 `Mounted` 记 `Restoring`）与 `RestoreFinished`（按 R3b 写回）；`#10 R1b` 重载与 `#19 R11` 超时离场在清完锁后调用本系统 `reset_attempt()`；`pile_snapshot` / `shelf_snapshot` 是本系统自有的断链帧基准，不由 `#10` 提供（`#10` 不写池、栖架、位置态）。

**依赖本系统**：

- `#1`（强）、`#4`（硬）、`#10`（硬）：`#1` 与 `#4` 依赖表已列 `#7`；`#10` 已列 `#7`（读 `RestoreState` 与 `RestoreFinished`，按断链帧基准还原）。
- `#6`（硬）：`D4/D7` 读 `pool[]` 的池语义与证据集；`#6 Dependencies` 已列本系统。
- `#19 每日挑战`（硬）：读 `F3` 的 `w_kind` 权重；`#19` 已列本系统。
- `#5`（硬，已回填 2026-12-21）：`#5 R11a can_pick` 的 `blocked_by` 与提交成功后的 `record_mount_success(node_id)` 回调读本系统；`#5 Dependencies` 已列 `#7` 为硬。

**软依赖 / 已接入**：`#2` 把本系统列为软依赖（非硬）；`#14` 已接 `decoy_tell`（`#14 R6`：抖动 × `1.0/decoy_tell(node)`，不再另设 1.5×；依赖表已列 `#7`）；其 R5 `SickRevealed(monkey_id)` 广播、R8 只落水已是当前契约，都不是待办。`#13` 的余量显示以 `#11 WinSettlement.remaining` 为准，不把本稿 `F4` 当硬接口。`#9/#11` 已不依赖本系统（旧稿误列，已删）。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `PILE_MAX` | 9 | `7–9` | 池容量上限（`#6 D4` 同源）；**下限 7**：`02 §8.4` 的 A1-16 是 `pool=7`，调到 6 会把已设计关卡判死。改上限须同步 `#6 D4`，且不能绕过 9 只的布局验收。 |
| `SHELF_SLOTS` | 6 | `6`（未验证前不动） | 暂存深度；6 有权威出处（`02 §5.3`、`§9`），4–8 没有。 |
| `DECOY_TELL` | `0.6` | `0.4–0.8` | `decoy_tell(node)` 对诱饵返回的乘数（非诱饵恒 `1.0`）；只影响拖起后的诱饵辨识表现，不影响 `#2` 数值与 `#4` 的 `FOLLOW_TAU`（`.06s`）/ `FOLLOW_TAU_SNAP`（`.04s`）。 |

`POOL_FORMATION` 不再是可调旋钮：只有单一自下而上堆叠，改成网格会破坏 `blocked_by` 的“只取堆顶”语义（R2）。

## Acceptance Criteria

- **GIVEN** `pool[] = [a, b, c, d]`，**WHEN** 关卡开局，**THEN** `pile_stack == [a, b, c, d]`（0 底 3 顶），只有 `d` 的 `#5.can_pick` 为真；四只猴完整绘制矩形 ⊆ `pile_rect` 且两两不相交，局内不显示剩余数字（`#13 R1/R2`）。
- **GIVEN** 池中三只 `[a, b, c]`（`c` 在顶），**WHEN** 点 `b`，**THEN** `blocked_by(b) == [c]` 且 `#5.can_pick(b) == false`，不进入 `Dragging`，不弹窗；点 `c` 时 `blocked_by(c) == []`，可拾取。
- **GIVEN** 从池顶拖起一只猴，**WHEN** 在非栖架区松手（`#4 R8` 的取消），**THEN** 它回当前堆顶、位置态 `Available`、`pile_stack` 与取消前相同、`used` 不变。
- **GIVEN** 池顶猴拖到空栖架槽 `s`，**WHEN** `shelf_drop(node, s)` 返回 `accepted=true`，**THEN** `shelf[s] = node`、`Staged`、从 `pile_stack` 移除、`used` 不变；栖架已占 `k` 格时 `staged_count=k+1`。
- **GIVEN** 栖架 6 格占满，**WHEN** 拖第 7 只到栖架，**THEN** `shelf_drop` 返回 `accepted=false, reason=SHELF_FULL`，6 槽与 `pile_stack` 不变，`#4` 取消回起点、不摇头、无音效/弹窗；**不淘汰最老的猴子**。
- **GIVEN** 栖架未满且目标槽被别的猴占据，**WHEN** `shelf_drop(node, slot)`，**THEN** 返回 `{accepted:false, reason:SLOT_TAKEN}`，原主不被替换，本系统不写槽；非法槽号（含 `shelf_slot_at` 的 `-1`）返回 `{accepted:false, reason:INVALID_SLOT}`，拒绝时无任何堆/槽变更。
- **GIVEN** 9:16 基准 `halfW=5.4`、`water_y=-8.8`（`#1 F7` → `shelf_rect=Rect2(-5.0,-12.4,2.8,3.0)`），**WHEN** 对数据格坐标调 `#7.shelf_slot_at`，**THEN** `(-4.5333,-11.65) → 0`、`(-3.6,-10.15) → 4`、`(-2.6667,-10.15) → 5`；`x = r.position.x + 2*r.size.x/3` 的列内边界归右格，`p.x == r.end.x` 或 `p.y == r.end.y` 返回 `-1`；`shelf_drop(node,-1)` 返回 `{accepted:false, reason:INVALID_SLOT}` 且不写槽。
- **GIVEN** 从栖架把一只猴拖起又在无效区松手，**WHEN** `#4` 取消，**THEN** 它回**原槽位**，6 槽占位不变；旧稿“回池找空位”的口径不再适用。
- **GIVEN** `decoy:true` 的猴与非诱饵猴，**WHEN** 调 `decoy_tell(node)`，**THEN** 分别返回 `DECOY_TELL` 与 `1.0`；同一只诱饵的 `w`、`C_eff`、`w_eff`、`L_eff` 逐字段不变，`#4` 的 `FOLLOW_TAU=.06s`、`FOLLOW_TAU_SNAP=.04s` 也不变（`#4` 不得出现诱饵专用延迟规则）。
- **GIVEN** 池顶猴已通过 `#5.commit_check(...).ok == true` 提交到端口，**WHEN** 提交成功，**THEN** 它从 `pile_stack` 移除、`Mounted`、`used + 1`（以 `#5` 计数为准）；若来自栖架则清空原槽。
- **GIVEN** 断链帧 `pile_snapshot=[a]`（底→顶）、`shelf_snapshot` 的 slot 0 = `b`，且本关还有不在任一快照的节点 `c`、`d`（`String(c.id) < String(d.id)`），**WHEN** `#10 RestoreFinished` 到达，**THEN** 先还原 `pile_stack=[a]` 与 b 回 slot 0（b 为 `Staged`）；再把 c、d 按 `String(id)` 升序追加 → `pile_stack=[a,c,d]`、c/d 为 `Available`；`#5 R14` 同时清 `used/decoy_used` 并把链上节点置 `UNPLACED`（#7 不写其机制态）；此后每只猴恰在 `pile_stack` / 6 槽 / 链之一。
- **GIVEN** 关卡重开，**WHEN** 真正重新加载，**THEN** `pile_stack` 按 JSON `pool[]` 重摆、6 槽全空、全部 `Available`、`used=0`（与归位区分，`#10 R1b`）。
- **GIVEN** `#5.can_pick(node)` 因 `PROTECTED`/锁定而为假，**WHEN** 玩家按该猴，**THEN** 不进入 `Dragging`，本系统不改变其槽/堆状态。
- **GIVEN** 暂停再回来，**WHEN** `#4 R9` 取消拖拽，**THEN** 无 `Dragging` 残留，`pile_stack`、6 槽与 `used` 与暂停前一致。
- **GIVEN** `pool[]` 含 10 只，**WHEN** 跑关卡校验，**THEN** `#6 D4` FAIL（本系统不做运行期截断）。
- **GIVEN** 一只 `Available`、`Staged` 或 `Mounted` 节点，**WHEN** `#4` 进入 `DRAGGING` 同帧调用 `record_drag_started(id)`，**THEN** `#7` 记录原态到 `drag_origin[id]` 并置 `Dragging`，不改 `pile_stack`/槽位/关节；任意取消同帧 `record_drag_canceled(id)` 恢复原态（从链尖拖起且该节点未被 `#5 BROKEN` 时恢复 `Mounted`；同帧节点机制态变为 `BROKEN`（原父或祖先关节断开）时例外，置 `Restoring`，不得写回 `Mounted`）；成功提交不调 cancel，由 `#5.record_mount_success(id)` 写 `Mounted` 并移出池/架。
- **GIVEN** 玩家从链尖拖起（`drag_origin=Mounted`）时，该节点同帧被 `#5 R8` 标 `BROKEN`（其直接父关节断开，或其任一祖先关节断开而随整棵子树坠落），#4 调 `record_drag_canceled(id)`；**THEN** #7 只读该节点机制态 `BROKEN`，清 `drag_origin` 并写 `Restoring`，不写 `Mounted`，不提前改堆/槽；之后 `#10.RestoreState` 离开 IDLE 不再重复写，直到 `RestoreFinished` 按 R3b 归位。反例：该节点非 `BROKEN` 时同一回调写回 `Mounted`。
- **GIVEN** 一只正在 `Dragging` 的节点，**WHEN** `#4` 调用 `record_mount_success(id)` 成功，**THEN** 不需先取消：`#7` 清掉 `drag_origin[id]`、写 `Mounted`、从 `pile_stack` 或栖架移除；`used` 仅由 `#5` 写。
- **GIVEN** 每日超时离场或 `#10 R1b` 重载，**WHEN** #19/#10 在 `#10.leave_timeout_closeout()`（重载时 #10 清自身锁）之后调 `#7.reset_attempt()`，**THEN** `drag_origin` 清空、`snapshots_frozen=false`，旧快照不用于新局；下一局重载按 JSON 重摆池、6 槽全空，`#7` 不写旧 `used`（由 #5 复位）。
- **GIVEN** `drag_origin==Mounted` 的链尖被拖到空栖架槽且槽/容量校验通过，**WHEN** `shelf_drop(node,slot)` 运行，**THEN** 同一调用内恰调一次 `#5 R6b detach_tip(node)`；仅 `true` 时写 `Staged`/槽、清 `drag_origin`、`#5 used−1`，`#4` 不再调 `detach_tip/cancel/record_detach_to_pool`。若 `detach_tip` 返回 `false`，返回 `{accepted:false,reason:INVALID_NODE}`，旧关节/槽/位置态/ `used` 不变，`#4` 取消恢复 `Mounted`。`SHELF_FULL/SLOT_TAKEN/INVALID_SLOT` 在 detach 前拒绝。
- **GIVEN** `drag_origin==Mounted` 的链尖在 `pile_rect` 内松手，**WHEN** `#4 R14` 同帧调 `#5.detach_tip(node)` 返回 `true`，**THEN** `#4` 在同帧仅调一次 `record_detach_to_pool(node)`：本系统清 `drag_origin`、置 `Available`、把节点 append 到 `pile_stack` 尾；不调 `record_drag_canceled`，`used` 已由 #5 减 1，本系统不重复退款。若 detach 返回 `false`，不得调 `record_detach_to_pool`，取消恢复 `Mounted`，池不变。`Available/Staged` 拖进堆区不走 detach，直接取消。重复 `record_detach_to_pool` 无有效 `drag_origin` 时拒绝，不重复压栈。
- **GIVEN** 没有先前断链、`snapshots_frozen==false`，**WHEN** `EMPTY_SUBTREE` 使 `RestoreState` 从 `IDLE` 变为非 `IDLE`，**THEN** 本系统同帧在任何池/槽写入前冻结当前堆/槽，随后按 R3b 还原；后续到 `RestoreFinished` 的写入不得覆盖该基准。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 池内配比是否要在“关卡生成器”阶段用 `F3` 的权重做约束求解（保证每关至少 1 只 baby 之类的可解性） | 待定 | 主设计师 | 写 #19 前 |
| Q2 | 栖架 6 槽的几何（槽号 0..5 的位置）与“落点 → slot”映射由谁写；`#4 R14` 只说明传 `slot` | **已裁并已闭合（2026-12-21）**：`#7` 按 `#1 F7 shelf_rect` 等分 3 列×2 行，自有 `shelf_slot_at(p)` 与 `shelf_drop` 完整返回；`#4 R14` 已回填并消费该接口 | `#7`（已回填 `#4`） | 已闭合 |
| Q3 | `#14 R6` 的“抖动 ×1.5”是否消费本稿 `decoy_tell`；如何与 `DECOY_TELL=0.6` 统一（不得叠两套倍率） | **已裁（2026-12-21，已接入）**：`#14 R6` 改为抖动 × `1.0 / decoy_tell(node)`（诱饵 0.6 → 约 1.67×，非诱饵 1×），不再另设 1.5×；`#14 R5` 发 `SickRevealed(monkey_id)`、R8 只落水；#14 依赖表已列 `#7` | `#14` + lead | 已闭合 |
| Q4 | 诱饵的“拖起发飘”是否还需要一次性回弹延迟加强记忆 | 待定 | 主设计师 | 原型验证后 |
| Q5 | `used` 是否含诱饵 | **已裁**：含（`02 §6.3.1` R-DECOY-1）；已挂载诱饵不退款 | 主设计师 | 已闭合 |
| Q6 | 回应 `#6 Q5`：池内同 `kind` 超过 3 只时，翻找/辨识成本是否要有上限（不是 `#6 D4` 的 `pool≤9` 数据问题） | 待定 | 主设计师 | 原型验证后 |

## Gaps（2026-12-21 lean 自查，未经专家代理复核）

本轮按已发布契约收口，旧 BLOCKING 已关闭。剩下的只有待验证风险与非阻塞文档残留。

- **RISK（非跨文档 BLOCKING；待美术/原型实测）— 9 只池的布局可行性**：`PILE_MAX=9` 只是 `#6 D4` 的数据上限：`#1 F6` 的 `pile_rect` 是 2.8×3.0 格²（`#1:145,190`）；`#2` 没有给体半径或绘制矩形，`#1:185` 明说拾取碰撞体不取 `Sprite2D` 边界，`#4 PICK_RADIUS=.45 格` 只是拾取容差，不是身体尺寸。可写的充分条件：6 种 kind 的最终完整绘制矩形最大宽 ≤ `2.8/3 = 0.9333` 格、最大高 ≤ `3.0/3 = 1.0` 格，则可在 `pile_rect` 的 3×3 轴对齐等分槽内放下 9 只、互不相交且不缩放（只是几何构造，不定义 `pile_stack` 堆序）；尚未对六种 kind 的最终美术作实测。现有 `godot/prototypes/monkeymoon-vertical-slice/scenes/monkey.tscn:13-15` 只有 normal 的 128×128 SVG×0.55 → 0.704 格方图，且 `monkey.gd:1-3` 明写 `VERTICAL SLICE - NOT FOR PRODUCTION`，不能当六 kind 契约或“9 只已证”的依据。若最终尺寸超出充分条件，升级 BLOCKING，交 lead 调整绘制矩形/`#1` rect/`#6 D4`/`PILE_MAX`；不得静默缩放或重叠。
- **历史文档（非待办）**：`02 §8.6` 与 `03 §9.2–9.3` 的旧 solver 伪码/旧接口已标记由当前 GDD 与 `superseded` 横幅覆盖，只作历史记录，不作为实现规范；当前 `#6 R5`、`#4 R16`、`#1 ports_at` 与 `#7` 本稿为准。
- **本轮已闭合（2026-12-21 v2.3）**：`#4 R14` 已回填 `shelf_slot_at` / `shelf_drop` 完整返回并裁定栖架→猴山为取消回原槽（`02 §5.3` 旧句被覆盖、无需 `pile_drop`）；`#4 R16/F7` 的 `layout_chain`、`#1:184 ports_at` 已回填（本稿不再把 `#4` 当接口 Gaps）；`#5 Dependencies` 已列本稿为硬；`#14 R6` 已消费 `1.0/decoy_tell(node)`（无第二套 1.5×），R5 发 `SickRevealed(monkey_id)`、R8 只落水且依赖表列 `#7`；`#10:205` 已记旧归位文案删除；`#5 R14` 的补回规则 + 本稿 R3b/归位基准闭合旧快照成员缺口。已删除旧的 `#4 shelf 回填`、`#10 旧归位文案`、`#14 未接`、`#5 回链` 四条过期 Gaps。`#2` 把本系统列为软依赖（非硬）；`#4/#5/#6/#10/#19` 硬；`#9/#11` 不依赖本系统。

## 相关文档

- `docs/game-design/02-设计方案.md` §5.2 猴山、§5.4 栖架、§6.3.1 诱饵口径、§8.4 关卡详表
- `design/gdd/monkey-data-model.md`（`#2` 的 `pool[]` 字段、`decoy`/`sick`）
- `design/gdd/drag-and-snap.md`（`#4` 的拾取、`R8` 取消、`R14 shelf_drop`）
- `design/gdd/mounting-state-machine.md`（`#5` 的 `UNPLACED/PRE_PLACED/MOUNTED/BROKEN`、`can_pick`、`commit_check`、`PROTECTED`）
- `design/gdd/fail-and-restore.md`（`#10` 的 `RestoreFinished` 与断链帧基准）
- `design/gdd/level-data-and-validation.md`（`#6` 的 `pool_size ≤ 9`、D7 证据集）
- `design/gdd/scene-and-level-structure.md`（`#1` 的 `pile_rect`/`shelf_rect`、`LAYER_MONKEY`）

## Review Log

| 日期 | 事件 | 结论 / 动作 |
|---|---|---|
| 2026-12-10 v1.0 | 首版落盘 | 9 条 AC、F1–F4、五条 Q |
| 2026-12-10 v1.1 | 独立复评（game-designer + qa-lead） | FAIL：堆叠/塌落缺 blocked_by、shelf_rect 方向错、状态机与 #5 不对齐、F4 used 双计、HUD 口径冲突、PILE_TAP_SLOP 越权；**已按 18 条修正，未再复评** |
| 2026-12-21 v2.0 | lead lean 自查（未经专家代理复核） | NEEDS REVISION → 已修订待复审：改单堆只取堆顶/blocked_by、#2 位置态与 #5 机制态分轴、`shelf_drop` 拒收语义（不回池、不淘汰）、`decoy_tell` 自持、依赖回链与 AC；**仍开放**：#4 shelf slot 映射与回池 drop_zone、#14 接 decoy_tell、#5 依赖回链、9 只布局几何 |
| 2026-12-21 v2.1 | 契约收口（未经专家代理复核） | 依赖强度对齐（`#2` 软、`#5` 待回填、`#10` 只发信号）；`#7` 自持断链帧快照并在 `RestoreFinished` 还原；回答 `#10 Q4`、新增 Q6 回应 `#6 Q5`；归位快照成员缺口见 Gaps |
| 2026-12-21 v2.2 | 阻塞项收口（未经专家代理复核） | 按 `#5 R14` 补归还缺失节点（先快照、含槽位，再按 `String(id)` 升序压栈尾，`Available`；关闭旧“快照不含链上/mounted 节点”BLOCKING）；新增 `shelf_slot_at`（`#1 F7` `shelf_rect` 等分 3 列×2 行）与 `shelf_drop` 完整返回/边界 AC；关闭旧 shelf slot BLOCKING；**仍开放**：`#4` 栖架回池落点冲突、`#4` 新接口文案回填、`#14 decoy_tell`、`#5` 依赖回链、9 只布局几何 |
| 2026-12-21 v2.3 | lean 自查（未经专家代理复核） | NEEDS REVISION → 已修订待复审：按 `#4 R14/R16`、`#1 ports_at`、`#5` 回链、`#14 decoy_tell/SickRevealed` 收口；栖架→猴山改按 `#4 R14` 取消回原栖架槽；删除过期 Gaps；9 只池几何保留为 RISK 与 3×3 充分条件；**仍开放**：9 只布局最终美术/原型实测、02/03 旧稿残留 |
| 2026-12-21 v2.4 | 跨文档收尾（未经专家代理复核） | `#7` 明确为 `#2` 五个位置态唯一写者：读 `#10.RestoreState` 离开 IDLE 时把当前 `Mounted` 记为 `Restoring`，`RestoreFinished` 后按 R3b 写回；关闭与 `#2 R1` / `#5 R14` 的写者冲突 |
| 2026-12-21 v2.5 | 最终一致性收尾（未经专家代理复核） | 新增 `record_drag_started / record_drag_canceled / record_mount_success` 回调契约（含从 `Mounted` 拖拨取消精确回原态）、补 AC 与 #4/#5/#10 依赖读取说明；诱饵挂上即 PROTECTED（含链尖），不改 `used/decoy_used` |
| 2026-12-21 v2.6 | #5 续审跨文档同步（未经专家代理复核） | 新增 `reset_attempt()`：超时离场/重载清 `drag_origin`、`snapshots_frozen=false`，旧快照失效；下一局按 JSON 重建 |
| 2026-12-21 v2.7 | #7 续审阻断修复（未经专家代理复核） | 链尖取下无交付 API：新增 `record_detach_to_pool`、`shelf_drop` 对 Mounted 原态先调 `#5 R6b detach_tip` 成功才写 `Staged`，失败 `INVALID_NODE` 零写入并取消回 `Mounted`；`#4 R14` 堆区只走 `detach_tip→record_detach_to_pool` 压栈顶，失败取消不退款；无 BROKEN 的 EMPTY_SUBTREE 归位同帧冻结快照。新增依赖与 AC，等待复审。 |
| 2026-12-21 v2.8 | 复审 warning 清理（未经专家代理复核） | EMPTY_SUBTREE 冻结触发时点与 RestoreState 离开 IDLE 同帧，不等到 RestoreFinished；detach 失败取消若节点已 BROKEN（含祖先断开）由 #7 R3/R4 记 Restoring，不写回 Mounted；仍待用户确认当前版本 |
| 2026-12-21 v2.9 | 复审非阻断澄清（未经专家代理复核） | 状态图补 `Dragging→Available`（detach_tip 成功 + record_detach_to_pool）与 `Dragging→Staged`（shelf_drop accepted，内部 detach_tip 成功）两条取下成功边；不改规则或 API。 |
