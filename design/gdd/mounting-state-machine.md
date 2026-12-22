# 挂载状态机 (Mounting State Machine) — System GDD

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Approval history**: 2026-12-21 用户曾批准 #2–#6 及随后修订的 #2/#4/#5/#6/#7/#8 版本；#9 续审发现托举者子端口禁令无执行点、#9 won latch 无清零调用者，#5 的 R7/R11a/R11b/R14/reset_attempt 等内容须改动，旧批准只覆盖旧哈希并失效；按用户当前 goal 指令完成当前版本 lean 复核 PASS，更新为 Approved。
> **Author**: game-designer（主代理执笔；v2 吸收三方 workflow 评审）
> **Last Updated**: 2026-12-21
> **Revision**: 2026-12-21 — 托举分摊对齐 #2 F6 / #3 F4：`A(S)=L_eff(T)`，`L_in=L_base+A`；被托关节把 `L_in` 折半一次，链式托举时 S 也把含 A 的 `L_in(S)` 整体折半一次；不重算 Δx/β_eff。
> **Revision 2**: 2026-12-21 — lean 自查修订：`Joint.state/window_left` 单写者与迁移；同帧多断总序；托举者丢失清理；`commit_check` 加 `replacing_joint`；补输入锁/只读接口与 `SUPPORT_MIN_DY` 单一 owner。
> **Revision 3**: 2026-12-21 — 补入口 A（普通提交成功同帧判胜）、尝试级 `terminal_won` 冻结与广播；入口 B 只作窗口耗尽裁决；归位钟与加速统一引用 #10，新增 R14 归位后链复位，并把断链帧快照成员交回 #7 还原。
> **Revision 4**: 2026-12-21 — 一致性收尾：`is_legal(port, kind)` 只做 `port.accepts(kind)` 结构预筛，`blocked_by` 仅在 `can_pick(node)`；诱饵挂上即 `PROTECTED`，`decoy_used` 含链尖。
> **Revision 5**: 2026-12-21 — lean 续审收口：`chain_version` 归 #5 且在每次成功结构变更后先 +1 再求值；引入统一 `frozen` 谓词与 id 第三排序键；补超时退出后的 `reset_attempt()` 调用链；`A/L_in/L_eff` 只作 #3 求值读数；BROKEN 保留只读记录到 R14，整棵坠落子树标 BROKEN；持有效 supporter 的托举者受保护。
> **Revision 6**: 2026-12-21 — #7 续审：新增 R6b `detach_tip(node_id) -> bool` 作为链尖取下唯一写者（删旧关节/退款/版本+1/重读 #3），明确 #4 猴山路径与 #7 栖架路径的调用顺序、失败回滚。**正被托举的 T（`supporter != null`）不可取下**：其托举者的上方关节 S 依赖 T 的 LIFT 锚点；detach 返回 false 零写入，不再清 `T.supporter` 留下无父关节的 S。原批准失效，回退 In Review。
> **Revision 7**: 2026-12-21 — #7 续审只读复审的下列 blocker：将“正被托举的 T”与有效托举者 s 一并纳入 `protected(node)` 与 `can_pick`；`commit_check` 对 protected piece（不论是否传 replacing_joint）返回 PROTECTED，堵住绕过 detach_tip 的换端口路径。
> **Revision 8**: 2026-12-21 — R6b 取下后重读 #3 的状态更新：按取下前旧状态区分首次超载与已在窗口。旧 `STABLE` 新超载→`STRAINING` 且给完整 `window_of`；旧 `STRAINING` 仍超载→保持旧 `window_left`；未超载→`STABLE` 窗口0。补 AC32。
> **Revision 10 (2026-12-21)**: 与 #10/#8 同步输入锁写点：`#10 R8/R8b` 置位、`#10 R8 ⑤ / R8b leave / R1b` 清位，仅 `#10` 调；`reset_attempt()` 由 `#10 R1b` 或 `#19 R11` 在解锁/leave 后依次调 `#5`→`#7`，本系统只调 `#9.reset_attempt()`。
> **Revision 9**: 2026-12-21 — #9 续审阻断修复：新增只读 `is_supporter(node)`，R11b 对 parent 为有效托举者的任何子挂载返回 PROTECTED（与 protected(piece) 分开）；R14/reset_attempt 调 `#9.reset_attempt()` 清 won latch。被托举 T 仍禁止取下。
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）、Pillar 2（失败也是演出）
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
- 锁定是**节点级**的：`locked(node) = 该节点已有 ≥1 个下家`。**链尖（无下家）在非 `PROTECTED`、未被托举（`joint_of(node).supporter==null`）且未冻结时可取下重摆**（终局/归位/断链/超时见 R13；有效托举者受保护见 R7）——这才是 `02 §5.7` 的 PRE_PLACED 自由。
- 关节（Joint）的状态（PRE/STABLE/STRAINING/BROKEN）与节点状态是**两套**，不混用（v1 混用，评审 H1）。
- 托举的减半负载**必须记回托举者自己的关节**（#2 F6 口径），否则托举是零成本（评审 H3）。

---

## Player Fantasy

我在藤蔓上搭一座桥，我知道它撑不住，但我必须亲手搭——然后看着它断，或者看着它成。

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
| `PRE_PLACED` | 已连端口，无下家（链尖可在这里） | ✅（可换端口） | ✅（挑空 hand/tail 端口） |
| `MOUNTED` | 有 ≥1 个下家 → 锁定 | ❌ | ✅ |
| `BROKEN` | 断链瞬间标记，随子树一起坠落 | ❌ | ❌ |

关节（`Joint`）：`PRE → STABLE ⇄ STRAINING → BROKEN`。**状态的唯一写者是 #5**；#3 只提供纯求值结果与 overloaded 标志。

**R3 — 合法性**（吸附不可提交的首要条件；端口占用/超载/成环另见 R11b `commit_check`）
- 端口 `accepts(kind)` 为假：`hand` 接任意；`tail` 接**任意 kind**（`tail` 是“能不能挂在尾上”，不是“谁有尾”）
- 该节点已有父关节（R1）——**换端口例外**：拖动中从端口 A 换到 B 时 `#4 R5` 的 `replacing_joint` 允许替换旧关节，不触发本条
- 该节点状态不是 `UNPLACED` / `PRE_PLACED`
- **父节点**子数 ≥ `hand_anchors + tail_anchors`（#2 F7）；枝条根的槽位由 `#1` 的 `grip` 判定（见 Open Q6）
- BROKEN 不是活动父关节：断链瞬间（R8）从承载/求值树摘除，不再参与结构/求值或成为 `commit_check` 的父结构；只读的 BROKEN 关节记录保留到 R14 才由 #5 删除（可按 `joint_id` 查询）。v1 的“父关节 BROKEN”条款删除，指的就是它不是可复用父结构。

**R4 — 提交时机**：吸附只高亮，**松手才提交**；拖动中不改模型、不建关节（可算投影预览，预览归 #3）。

**R5 — 锁定**
```
locked(node) = child_count(node) ≥ 1
```
**锁定 = `child_count ≥ 1` 的节点（不是独立状态，`#2` 五态之外的谓词）**；锁定节点不可拖动、不可 detach；其**父关节**也不可回退（结构上已成立）。链尖（`child_count == 0`）在非终局、非 PROTECTED、未被托举（`joint_of(node).supporter == null`）时可取下、换端口、放回栖架；`terminal_won` 为 true 时所有拾取/提交都冻结（R13）。**取下并放回栖架/猴山时 `used −= 1`（退款，`02 §6.3.1`）**；换端口重挂不增不减；**退款后再提交同一只 → 重新 +1**（`used` 记当前已挂载节点数，含托举者，不按猴 id 永久去重）；诱饵一旦挂上即 `PROTECTED`、不可拆，不退款（`#7 R7`）。归位清零点见 Q3。**取下只走 R6b `detach_tip`；只有该调用成功才退款。**

**R6 — 重挂**
PRE_PLACED（链尖）可从端口 A 拖到 B：不消耗、不重复计数。

**R6b — 取下链尖（唯一取下写者）**

`detach_tip(node_id) -> bool`：已挂链尖回到猴山/空栖架时的唯一结构写入口。仅由 `#7.shelf_drop`（目标空槽已通过占用/容量检查且 `drag_origin==Mounted`）或 `#4 R14`（`drag_origin==Mounted` 松手在 `#1 F6 pile_rect` 内）调用；调用方（#4 R14 或 #7.shelf_drop）必须保证 node 正是当前活动拖拽节点；#5 不读 Godot 手势/`_active_index`，不能独立查询此条，它是调用契约。可验证前置条件：`state == PRE_PLACED`、`child_count(node)==0`、非 `PROTECTED`（含有效 supporter）、`frozen==false`、`joint_of(node)` 存在且非 `BROKEN`，并且 `joint_of(node).supporter == null`（该链尖自身正被托举时不可取下）。

- 任一条件不满足：返回 false，**零写入/零事件**；调用方按 #4 取消语义调用 #7 `record_drag_canceled`：节点非 `BROKEN` 才恢复 `Mounted`；若已 `BROKEN`（含祖先关节断），由 #7 R3/R4 记 `Restoring`，绝不写回 `Mounted`。`used` 与旧关节不变。
- 成功时（同帧原子完成）：记 `T=joint_of(node)`；前置已保证 `T.supporter == null`。**不能**在本次取下里清 `T.supporter` 而留下托举者：其上方关节 S 正以 T 的 LIFT 锚点为父，T 被删时无法保持已挂。若 T 正被托举，`detach_tip` 必须返回 `false` 零写入；托举关系只能由断链/R14/reset_attempt 清理（有效托举者 PROTECTED，不能先取下它）。从 T 的父节点 `child_joints` 移除 T 并删除 T、清 node.parent_joint；`node.state=UNPLACED`、移除其关节窗口；父节点 child_count 减 1，若它仍有父关节且 child_count 变为 0，则父节点 state 由 MOUNTED 回 PRE_PLACED（位置态仍 Mounted）；`used -= 1`（诱饵已受 PROTECTED 保护，不能取下，`decoy_used` 不变）；`chain_version += 1` 后调用 `#3.evaluate_all(chain)` 读取新 `JointEval`。剩余关节按新读数写 STABLE/STRAINING，**以本次取下前的旧 `Joint.state/window_left` 快照判定首次超载**：新读数未超载（含旧 STRAINING 恢复）→`STABLE` 且 `window_left=0`；旧 `STABLE` 而新读数超载（首次进入）→`STRAINING` 且 `window_left=window_of(joint)`；旧 `STRAINING` 且新读数仍超载→保持旧 `window_left`（不重置、不新开窗，也不写成 STRAINING+0）。绝不产生“STRAINING 且 window_left==0”的窗口。#5 不因取下调用 `#9.check`、不造 BreakEvent、不判胜；`#5` 不写位置态。
- 成功返回后，调用方同帧交接：`#7.shelf_drop` 收尾写 `Staged`/槽并清 `drag_origin`；猴山路径由 #4 调 `#7.record_detach_to_pool(node_id)` 写 `Available` 并追加到 `pile_stack` 尾。取下成功不是取消，#4 不得再调 `record_drag_canceled`。这两条路径之外不得取下链尖。

**R7 — 托举**
允许条件：
- 目标关节 `state == STRAINING` 且 `window_left > 0`、`supporter == null`
- 托举者来源：**窗口内只能从猴山池顶或栖架空槽拖来的空余猴**（自动吸附到更高可连接点，`02 §5.6.5` 的“需要一只空余的猴子”）。`#4` 只在 `#7` 拖起前位于 `Available`（池）或 `Staged`（栖架）时进入 `DragMode.SUPPORT`；不得复用目标链上或别的枝上已经挂着的节点（包括 `PRE_PLACED` 空闲叶、未接 child 的链尖）：不给这些节点提供 `LIFT` 候选，也无法凭已挂身份当托举者。托举提交时它会被挂到该更高锚点，**新增它自己的上方关节 S**；成功后从池/栖架移出，不再是空余猴。旧稿允许“另一条独立枝上的空闲叶”的路径删除（会留下旧父关节/重复 used/单父树冲突）。
- “更高”判据：候选 `lift_anchor.y ≥ T.child_node.position.y + SUPPORT_MIN_DY`（格坐标，+y 向上；`SUPPORT_MIN_DY=0.5`，唯一 owner 本系统）。`lift_anchor` 的坐标公式唯一 owner 是 #4 R13：`lift_anchor(T) = T.child_node.position + Vector2(0, SUPPORT_MIN_DY) + dir_to_parent*SUPPORT_MIN_DY`，其中 `dir_to_parent=(T.parent_anchor−T.child_node.position).normalized()`（零向量时取 ZERO）。它为每个可托举目标关节生成 1 个 `PortType.LIFT` 端口（#1 all_ports），不占用 hand/tail 端口。
- 被托者 = `joint.child`（承重侧的那只，#2 Rule 9）

托举**不改变目标关节 T 的父子边**，但**不是免费锚**：成功提交时托举者新增为森林中的一个已挂叶节点，用自己的上方关节 `S = joint_of(supporter)` 挂到更高锚点（枝或上方猴，`02 §5.6.5` 的“更高连接点”）；它的自重 `w_eff`、容量和 `used` 都按正常挂载节点记账（#2 F6）。它不接 hand/tail 子端口（**执行点**：R11b `is_supporter(parent)==true` 时任何子挂载一律 `PROTECTED`；`#9 R8` 也用 `#5.is_supporter(port.owner)` 排除其端口）；`#4 R13` 的 `lift_anchor` 是它被抓取/吸附的**上方挂点**，不是给下家的接口。被托者 T 仍没有多一个父。托举分摊的公式唯一 owner 是 #2 F6 / #3 R2，求值唯一 owner 是 #3；#5 不保存或自己计算 `A/L_in/L_eff`。成功托举时 #5 只写结构事实与版本，再调 #3 读取结果：
```
T.supporter ← s
S ← joint_of(s)             # 已新建的上方关节；S.child_node == s
chain_version += 1          # #5 为唯一写者；evaluate 前先递增
E = #3.evaluate_all(chain)  # 只读 JointEval；取对应 T/S 的 l_eff,c_eff,ratio,overloaded
# #3 按 #2 F6/#3 R2 折算（#5 不写这些字段）：
#   L_eff(T)=round1(L_in(T)×0.5)
#   A(S)=L_eff(T)（S.child_node==s；否则 0）
#   L_in(S)=L_base(S)+A(S)；L_eff(S)=round1(L_in(S)×0.5) if S.supporter != null else round1(L_in(S))
```
两者各自与自己的 `C_eff` 比较（均取此次 `JointEval`）。托举提交后：若 T 的 `l_eff <= c_eff` → T 状态变 `STABLE` 且 `window_left=0`；仍超载则保持 `STRAINING`，窗口不清零。托举者若超载 → 它自己的上方关节 S 进 `STRAINING`（可被第三方再托举：S 的 `L_in` 整体折半一次，T 的 `L_eff` 不变）。每个关节至多 1 个 supporter，一只空余托举者同一时刻只服务一条目标关节；不能把同一只猴同时挂给多个关节。**托举者保护**：有效 supporter 关系存续时，该托举者视为 `PROTECTED`（`can_pick` 一律 false，不能拖走或作为换位对象）；仅当 T 或它的 S 失效使 `T.supporter` 被清除/替换后解除。**被托举链尖也受保护**：若 `joint_of(T).supporter != null`，T 同样视为 `PROTECTED`（`can_pick(T)==false`，`commit_check` 返回 `PROTECTED`），不可借普通挂载/换端口拖走；只有 supporter 被清/替换后解除。

**R8 — 断链**
任一关节 BROKEN：把该关节标 `BROKEN`，并同帧把该断点下方整棵子树的所有 `ChainNode.state` 标 `BROKEN`；**整棵子树**脱钩坠落。BROKEN 关节从承载/求值树摘除，只读记录保留到 R14 由 #5 物理删除。同帧多个关节超限时，先收集全部候选，按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 排成一个全序（同窗同深按 id 字典序）；**只断第一个**，其余保持 `STRAINING`、窗口不重置（唯一例外：本次已选断链使某个仍有效 T 失去 supporter 时，R8 末段的一次性清理按重读 #3 的结果写 T 的 state/window；即使 T 本 tick 也曾在候选集中且 `window_left=0`，清理也优先于“其余不重置”，超载时给它新的完整 `window_of(T)`，但不成为第二次断链）。该断点下方仍超限的关节不再单独判一次。产出事件
`BreakEvent{joint_id, child_id, cause: OVERLOAD, overload_since}` **只交给 #8**（唯一消费者；#10 不从 `BreakEvent` 起算归位）。同帧在入口 B 返回 `null` 后立即置尝试级 `break_pending=true`（R13）；本帧已选定的 BROKEN/坠落子树 `ChainNode.state` 标记、`BreakEvent`、下述 `BROKEN` 通知，以及该次断链直接导致的**一次性托举者失效清理**（见下）仍须在同帧完成；除此之外的玩法写入从该帧起冻结，直到归位完成。**同帧**另发一个独立的只读 `BROKEN` 通知 `{joint_id, frame}` 给 `#4` 与 `#7`：对 `#4` 是取消活动拖拽的唯一通道，对 `#7` 是冻结池/架快照的同帧信号；它不交给 #8/#10，也不替代 `BreakEvent`。#4 收到即同帧取消当时仍处于 PRESSED/DRAGGING 的手势并回起点，不等视觉脱手帧；没有活动手势则无动作，且不加输入锁。
断链不可撤销，但 **#5 不启动归位钟**：归位由 #8 在落水/空子树交接后，从 `#10 R1` 的 `FallFinishedEvent` 起算（总长/加速归 #10 F1/F3）。归位完成时 #5 按 R14 复位链；池/栖架由 #7 按断链帧快照还原，**栖架挑选保留**。
- **托举者失去（本次已选断链的同帧一次性清理）**：当 T 仍有效（不在本次坠落子树中）而 `T.supporter` 的 S 被本次断链断开/失效时，#5 仅清除 `T.supporter`（不再保存或赋值 `A(S)/L_eff`），`chain_version += 1` 后重新调用 #3 `evaluate_all/evaluate` 读取 T 的新 `JointEval`；不再二次折半，不重算 Δx/β_eff。若读回 `l_eff > c_eff`，写 `T.state=STRAINING` 并给一次新的完整窗口 `window_left=window_of(T)`，否则写 `T.state=STABLE; window_left=0`。`T.supporter` 被清除后该托举者解除保护。此清理属于本次选定断链的同帧例外：仅做一次，不产生第二条 `BreakEvent`，也不再发 `SUPPORTER_LOST`；**即使 T 本 tick 也在零窗候选集中但未被选中，清理仍优先于上段“其余候选窗口不重置”**，按这次重读结果刷新 T 的窗口（仍超载即新的完整 `window_of(T)`）。清理后的 `break_pending=true` 仍禁止计时/再判胜/再断链，因此 T 的新窗口只记录不递减、本轮不会再断第二个关节。

**R9 — 拖拽中被打断**：取消拖拽，不判失败、不吞输入；位置恢复完全交 `#7 R3/R4`：拖前原态不是 `Mounted` 或节点非 `BROKEN` 时回拖前原位，节点随断链标 `BROKEN`（含祖先关节断开）时 #7 记 `Restoring`，绝不写回 `Mounted`。

**R10 — 写权单一**
`window_left` **只由本系统**递减（固定 tick，`max_steps = 4` 防补帧），`Joint.state` 也只由本系统写；`L_eff/C_eff` 是 #3 的纯求值输出（#3 不写 `Joint.state`）。状态规则：超载进入/保持 `STRAINING`（首次进入时 `window_left=window_of(joint)`）；未超载从 STRAINING 回 `STABLE` 并清窗口；`window_left` 降到 0 且仍超载 → `BROKEN`。焦点丢失时冻结窗口。

**R11 — 过关信号**
“链尖到达月亮”由 #9 判定；#5 只保证结构上存在根→链尖连通路径。

**R12 — 离线校验边界**
#6 校验器只复用**可离线判定**的规则：R1/R3/子数上限/根槽位（`grip`）。**托举不进搜索**（它是状态驱动、时间驱动，离线判不了），因此 `optimal` 口径必须声明“不含托举”。运行时 `commit_check` 依赖当前 ChainNode/持久标志，**离线搜索不得调用它**；#5 另外提供纯函数：
`offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck { ok: bool, reason: RejectReason }`：只读 `level`、已选边集 `edges`（#6 R5 的 MountEdge）、父键 `"br:"+branch.id` / `"mn:"+pool_id`、待挂件键/kind 与 #1 ports_at 的 PortSpec。调用方保证 piece_key 是 #6 State 中未用的池成员（不在 edges 的任何 child 中）；若违反则返回 ok=false、CYCLE（同一只猴不可有第二条父边），不得改写 edges。仅当父为 level 枝条根或已是 edges 的 child（已挂载）才可作父，否则 NOT_MOUNTED；port_spec 必须按当前 layout 属于 parent_key 且 accepts(piece_kind)，否则 NO_PORT；同 (parent_key, port.id) 已有边 → PORT_TAKEN；假设新边后沿 edges 上溯会成环 → CYCLE；否则 ok=true、reason=NONE。它从零重建森林，无 Node、无运行时 used/window_left/state，不读 terminal_won/break_pending/timeout_closed/input_locked，不返回 PROTECTED/TERMINAL/OVERLOAD_WARN，不写任何状态；**不判超载/容量**（#6 接到 ok 后按 R5 构造 chain 并调 #3.evaluate_all 剪枝）。#6 只调用本离线入口，运行时 #4 仍只调用 commit_check。

**R13 — 判胜入口与终局冻结（#5 是唯一调用者）**

`frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked`（四个尝试级/输入状态任一为 true 即冻结；这是唯一冻结谓词，#5 的判胜门、拾取、提交共用）。#5 仅在 `frozen == false` 时，在以下两处调用 `#9.check(now_frame)`：
- **入口 A（提交成功）**：任何成功提交（普通挂接、换端口重挂、托举）写完全部状态，`chain_version += 1`（R13 版本段）且同帧 `#3.evaluate_all(chain)` 完成后立即调用一次；被拒提交、拖拽预览/悬停不算。若本 tick 另有窗口会到 0，仍先按本入口判一次。
- **入口 B（窗口耗尽）**：任一窗口的 `window_left` 在本 tick 会降到 0 时，在写 `BROKEN`/发 `BreakEvent` 前调用一次；返回 `null` 才按 R8 断链。

**`chain_version: int`（#5 为唯一写者；#3 只读作缓存键）**：成功结构变更（普通挂接、换端口重挂、托举，以及 R8 断链、R14/reset_attempt 复位）后，先 `chain_version += 1`，再调用 `#3.evaluate_all/evaluate`；入口 A 的求值必须使用递增后的版本，禁止命中挂载前缓存。被拒提交、预览、窗口/状态迁移不改版本。

#5 在尝试级保存 `terminal_won: bool` 与 `last_win: WinEvent or null`（初值 `false/null`，其他系统只读）。任一入口返回 `WinEvent` 时，在同一帧、再做任何状态写入之前：置 `terminal_won=true; last_win=e`；不再发 `BreakEvent`，不再递减或改写任何 `window_left`、`Joint.state`、`used`/`decoy_used`、`supporter`，不再接受提交，并在该帧把同一事件对象**原样转发一次**给 #4/#11/#13（#8 永不接收）。**#5 不调用 `set_input_locked`**：该 API 的置位/清位只归 #10 R8/R8b/R1b；胜后冻结由这里的 `terminal_won` 负责，`can_pick` 在 terminal 时为 false，`#4 R9` 收到 `WinEvent` 即取消当前拖拽，`commit_check` 在 terminal 时返回 `{ok:false, reason:TERMINAL}`。普通判胜时 `#5` 不调用 `#10.start_restore`、不写输入锁，`#10.RestoreState` 保持 `IDLE`；唯一合法的同帧 `#10` 调用是 `#11 R13` 的 `clear_fail_record`，它只清记录、不改 `RestoreState`、不锁。

`terminal_won` 在下一次尝试开始（关卡载入/重开）或处理 `RestoreFinished` 时由 `reset_attempt()` 清回 `false/null`；每次尝试最多转发一个 `WinEvent`。`won` latch 仍归 #9。

**断链挂起 `break_pending: bool`（初值 false，其他系统只读）**：入口 B 返回 `null` 后，在同一帧写 `BROKEN` / 发 `BreakEvent` 之前置 `true`。**本帧例外**：已选定的断链关节写成 `BROKEN`、同帧把断点下方整棵子树的所有 `ChainNode.state` 标成 `BROKEN`、写/发 `BreakEvent`、只读 `BROKEN` 通知（R8），以及该次断链直接导致的 R8 一次性托举者失效清理（清 T.supporter、版本 +1、重新求值并写 T 的 state/window）照常完成。除这一帧的上述断链写入与一次性清理外，直到 R14 的 `RestoreFinished`（或重开/新尝试的 `reset_attempt()`），#5 不再调用 `#9.check`，不再递减 `window_left`、不再改写 `Joint.state` / `used` / `decoy_used` / `supporter`、不再接受提交或发 `BreakEvent`/`WinEvent`；`can_pick` 为 false，`commit_check` 返回 `{ok:false, reason:TERMINAL}`（本尝试已终局）。#5 仍执行坠落演出读取所必需的只读查询，不改任何机制字段。`break_pending` **不是输入锁**：不调 `set_input_locked`；#10 R8 的归位锁仍按自己的时序置位，`#4 R9` 则已在 BROKEN 同帧取消活动拖拽。断链后到落水前 `RestoreState` 仍是 `IDLE`，但 `break_pending` 已挡住任何后续判胜，不能靠坠落期间再挂一只猴赢掉这一局。

**每日超时冻结（读 `#10.timeout_closed`）**：每日超时不是胜利，`terminal_won` 保持 false；`#10 R8b` 调 `enter_timeout_closeout()` 后 `timeout_closed=true`。此时 #5 不再递减窗口、不发 `BreakEvent`/`WinEvent`、不接受提交或改写 `used`/`decoy_used`/`supporter`/`window_left`（只读查询保持最后一帧）。`can_pick` false，`commit_check` 返回 `{ok:false, reason:TERMINAL}`。该冻结由 `#10.leave_timeout_closeout()` 清 `timeout_closed` 并解锁；**然后 #19 R11 必须在离场流程调用 `#5.reset_attempt()` 与 `#7.reset_attempt()`** 才可回主菜单/开始下一局（仅 leave 不够）。定义见 R14 下。`#5` 不自行清 `timeout_closed`。

**R14 — 归位完成时复位链（#5 不写池/架）**
仅当 `#10.RestoreFinished` 到达（`RestoreState` 已回 `IDLE`）时：#5 把 `used`/`decoy_used` 清 0；删除所有活动 Joint（含 BROKEN）及 `supporter`/`parent_joint` 引用；所有 `ChainNode.state = UNPLACED`；`window_left = 0`；`terminal_won=false, last_win=null`；`break_pending=false`。清完这些 #5 字段后，在同一个 RestoreFinished 处理内调用 `#9.reset_attempt()` 一次，清空 #9 的 `won` latch（#9 只由 #5 调用这个 reset）。**#5 不写 `pile_stack`、`shelf` 或 #2 的位置态。**

#7 的还原顺序以本 R14 为准：`RestoreFinished` 后先恢复自己的 `pile_snapshot`/`shelf_snapshot` 原有的池/架成员与槽号，再把**既不在 `pile_snapshot` 也不在 `shelf_snapshot` 的节点**（断链帧时已上链，或已从池/架取出但尚未挂上的节点）按 `String(id)` 升序 append 到 `pile_stack` 尾，位置态 `Available`。此补回不写 `#5` 的任何状态。恢复后每个节点恰在 `pile_stack`、`shelf` 或链上之一；`#10` ⑤ 完成后不允许残留挂链节点。

**`reset_attempt()`（新尝试/重开/每日超时离场的复位入口）**：#10 R1b 的关卡重载与 #19 R11 的超时离场流程调用它；#19 须在 `#10.leave_timeout_closeout()` 后依次调用 `#5.reset_attempt()`、`#7.reset_attempt()`。#5 在这里执行与 R14 相同的自带字段清理：`used=decoy_used=0`，删除全部 Joint 及 BROKEN 只读记录、`supporter/parent_joint` 引用，全部 `ChainNode.state=UNPLACED`，`window_left=0`，`terminal_won=false,last_win=null,break_pending=false`，`chain_version += 1`。它不清 `timeout_closed`（#10 leave 已清），不调用 `set_input_locked`（#10 R8 ⑤ / R8b leave / R1b 重载已清），不写池/架/#2 位置态。#5 在同帧自身清理完成后调用 `#9.reset_attempt()` 一次，清空 #9 的 `won` latch（所以 #10 R1b 重载与 #19 超时离场调 `#5.reset_attempt()` 时都会清到 #9；#10/#19 不直接调 #9）。#7 的同名 `reset_attempt()` 清自己的 `drag_origin` 并置 `snapshots_frozen=false`；下一局重载再按 JSON 重建猴池。

### States and Transitions

```
UNPLACED ──attach(R3 通过,松手)──► PRE_PLACED
PRE_PLACED ──拖到别的端口(R6)──► PRE_PLACED
PRE_PLACED ──R6b detach_tip 成功（取下到猴山/空栖架）──► UNPLACED
PRE_PLACED ──挂上第一个下家──► MOUNTED（锁死）
MOUNTED ──断链──► BROKEN ──归位──► UNPLACED（全场）
```
关节侧（#5 为唯一写者）：`PRE → STABLE`（初挂且未超载）；`STABLE → STRAINING`（首次超载，`window_left=window_of(joint)`）；`STRAINING → STABLE`（求值恢复未超载，窗口清 0）；`STRAINING → BROKEN`（`window_left=0` 且仍超载）。#3 不写 state。

### Interactions with Other Systems

| 系统 | 交互 |
|---|---|
| #1 场景与关卡结构 | 读 Ports 与世界坐标；吸附距离用世界单位 |
| #2 猴子数据模型 | 读锚点数/重量；写 `supporter`；**不改**任何 Resource |
| #3 承重求解器 | 结构变更 → 重算请求；读回 `state` |
| #4 拖拽与吸附 | 本系统给“可否提交”判据与 `RejectReason`，#4 出视觉（灰点+摇头） |
| #6 关卡数据与校验 | 只复用 R1/R3/子数/grip；**不含托举** |
| #8 断链与坠落 | 唯一消费者：消费 `BreakEvent`，播坠落并向 #10 交接 `FallFinishedEvent` |
| #10 失败与归位 | 从 `FallFinishedEvent`/`RestoreFinished` 起算；读/写 `set_input_locked`（#10 R8/R8b/R1b 唯一置位/清位通道）；⑤ 后 #5 按 R14 复位链 |
| #9 够月判定 | #5 在入口 A/B 调 `check(now_frame)`；收到 `WinEvent` 后按 R13 冻结并原样转发一次 |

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

### F3 结构准入（距离/半径/迟滞唯一 owner 是 #4）
```
is_legal(port, kind) = port.accepts(kind)    # 纯结构预筛；状态/子数/占用/blocked_by 由 can_pick 或 commit_check 判
```
- 本系统不再定义 `in_range` 或 60px 常量；`#4` 用 `d ≤ SNAP_ENTER`（0.6 格）与迟滞，`commit_check` 是最终提交判据。

### F4 拖拽阈值与跟随
```
hold = 0.15 s；follow_lag = 0.06 s
```

### F5 托举效果与记账（只记结构，负载归 #3）
```
can_support(j) = (j.state == STRAINING) ∧ (j.window_left > 0) ∧ (j.supporter == null)
support(j, s) 的结构副作用（#5 唯一写者）:
  j.supporter ← s
  chain_version += 1
E ← #3.evaluate_all(chain)   # #3 按 #2 F6 重算 A/L_in/L_eff（纯求值，不写 Joint.state）
读 E[j].l_eff 与 E[j].c_eff；E[S].l_eff 与 E[S].c_eff（S = joint_of(s)）判断窗口/状态
```
- **#5 不写、不缓存 `A/L_in/L_eff`**：它们是 #2 F6 / #3 R2 的公式与 #3 的 `JointEval` 输出；本系统只写 `T.supporter` 并把 `chain_version` +1，再读取同帧求值结果。
- 示例：T 的 `L_base=3.6`（`A(T)=0`）、`C_eff=2.0` → #3 返回 `l_eff(T)=1.8` ≤ 2.0 → R7 回 STABLE；若 `S.L_base=2.8`，`L_in(S)=4.6`，#3 返回的 `l_eff(S)=4.6`（无 supporter）或 2.3（有第三只托 S），再与 S 的 `c_eff` 判。

### F6 断链时序（消费 #2 F5）
```
window_of(joint) = round1(clamp(3.5 − 2.0 × (L_eff / C_eff − 1), 1.2, 3.5)) 秒  # 首次超载进入 STRAINING 时的窗口初值
window_left -= tick（固定 1/60，单帧最多 4 步）
```

### F7 归位时长（已移交 #10）
本节不定义 `#5` 的归位钟或点击加速。`#10` 从接受 `FallFinishedEvent` 的帧起算，`#10 F1` 给出 0.4/0.5/0.6/0.3 五段合计 1.8s，`#10 F3` 将点击后的剩余压到 `min(剩余, 0.5s)`；`#5` 不递减、不重复这组常量。

### R11a — 拾取与输入锁（#4 只读）

- `frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked`（唯一冻结谓词；四个尝试级/输入状态任一 true）。`input_locked` 初值 false，只经 `set_input_locked` 写。
- `protected(node) := （已挂载诱饵）∨（∃j: j.supporter == node，有效托举者 s）∨（joint_of(node) != null ∧ joint_of(node).supporter != null，正被托举的链尖 T）`。保护是 `#5` 读当前 Joint 关系得到的谓词，不是 #2 的持久位置态；关系清除/替换后下一帧自动解除。
- `is_supporter(node) -> bool := ∃ 活动 Joint j: j.supporter == node`（只读谓词；#5 提供给 #9，也用于 R11b 的父角色检查）。它和 `protected(piece)` 是两件事：前者拦截别人把孩子挂到托举者上，后者拦截把托举者自己拖走。
- `can_pick(node) -> bool`：`state ∈ {UNPLACED, PRE_PLACED}` 且 `locked(node)==false`、`protected(node)==false`、`blocked_by` 为空、`frozen == false`；`#4` 只用此判断，不自行读子数。
- `set_input_locked(locked: bool)`：唯一置位/清位通道是 `#10`：`R8` 归位开始置 true / ⑤ 清 false，`R8b` 超时置 true / leave 清 false，`R1b` 关卡重载清 false；`#5` 不调用此 API，也不自设第二套计时。锁定时 `can_pick` 返回 false，`#4` 停止新拾取。

**提交成功的位置记录回调**：每次成功结构提交在全部状态写入完成后，同帧调 `#7.record_mount_success(node_id)` 一次（`#7` 仅记录位置态 `Mounted`、移出自己的堆/架；不参与判胜、不回写机制态，也不改变返回值）。`commit_check` 本身是纯检查、不调此回调；只有实际写入成功的提交才调。
- `is_legal(port, kind) -> bool`：纯结构预筛，等于 `port.accepts(kind)`；可对运行时 `Port` 或离线 `PortSpec` 调用，不读距离、迟滞、可视化缓存。被拖节点的 `blocked_by` 由 `can_pick(node)` 在拖动开始前检查；父节点状态/槽位/子数、占用/成环/超载由 `commit_check` 判定。

### R11b — 提交判据接口（唯一判定源）

`#4` 的吸附候选、`#6` 的搜索、HUD 的灰点提示都必须调这一个函数，**不得各自复写**：

```
commit_check(parent, piece, port, replacing_joint: Joint = null) -> CommitResult {
  ok: bool,
  reason: RejectReason,          // 可提交时 NONE 或 OVERLOAD_WARN；仅 ok=false 时为失败原因
  allowed_load: int,             // 新关节的 tenths(C_eff)；= preview.target_c_tenths
  load_after: int                // 挂上后的新关节 tenths(L_eff)；= preview.target_tenths
}
```

| `RejectReason` | 含义 |
|---|---|
| `NONE` | 可提交 |
| `NO_PORT` | 端口不存在或类型不接链（`PortType.LIFT` 不接链） |
| `PORT_TAKEN` | 端口已被占用 |
| `OVERLOAD_WARN` | **可提交**：`load_after > allowed_load`（`#3` 整数十分位比较）。不再作为拒绝原因——挂上后由 `#8` 窗口结算断链，表现层按 `#6 F6` 播“手滑”下坠；`ok = true` |
| `CYCLE` | 会成环（单父树约束，`#3 R1`） |
| `NOT_MOUNTED` | 父节点尚未挂载（开局空手放猴，`02 §5.5`） |
| `PROTECTED` | 尝试移动/换端口/取下 `protected(piece)` 节点：已挂载诱饵、有效托举者 s、正被托举的链尖 T（见 R7/R11a）；也用于尝试把子节点挂到 `is_supporter(parent)` 的托举者上（R7 子端口禁令）；`#4` 不灰不摇头并取消 |
| `TERMINAL` | `frozen == true`：任一 `terminal_won`（普通判胜）、`break_pending`（入口 B 断链挂起）、`timeout_closed`（每日超时关闭）或 `input_locked`（归位/超时锁）成立；`#4` 已在相应 `WinEvent`/`BROKEN`/`input_locked↑` 同帧取消拖拽，不灰点、不摇头 |

- `allowed_load` 与 `load_after` 必须直接复用 `#3.preview_ratio()` 的 `target_c_tenths` / `target_tenths`（`#3 R4`：吸附位姿 + 临时子节点），不允许各自再算一遍。若父节点已有父关节，`parent_tenths` / `parent_c_tenths` 同样来自本次预告；其余祖先不在预告承诺内。
- 判断 `load_after > allowed_load` 用整数比较；超重只是 `OVERLOAD_WARN`，不拒绝提交。
- **重挂**：`replacing_joint` 默认 `null`；非空时必须等于 `joint_of(piece)`，判占用/成环/容量时排除旧关节，换端口不增不减 `used`，不触发第二次提交。
- **保护先于成功分支**：`commit_check` 先判 `frozen → TERMINAL`、`protected(piece) → PROTECTED`；后者对普通挂载及换端口（`replacing_joint` 非空）一律成立。即使目标端口合法、未占用且本帧未冻结，被托举的 T 也不能通过换端口绕过 `detach_tip` 的 `supporter==null` 前置；有效托举者 s 同样不能作 piece 重挂/拖走。
- **托举者不能作父**：`is_supporter(parent)==true` 时（`parent` 或其 `port.owner` 为有效托举者），无论 `port.type` 是 HAND/TAIL、无论普通挂载或带 `replacing_joint`，`commit_check` 在成功分支前返回 `{ok:false, reason:PROTECTED}`，零写入。`is_legal` 仍只是 `port.accepts(kind)` 预筛，不能独自决定合法；改父检查只此一处（#4 的 `PROTECTED` 映射：取消，不灰不摇头）。托举者上方自己的关节 S 不受影响。
- 机器可读部分：`ok`、`reason`、两个数值；表现层只翻译 `reason`，不重算。
- **超重不是拒绝**：`OVERLOAD` 已更名为 `OVERLOAD_WARN`，`ok` 仍为真；提交后 `#5` 递增 `chain_version` 并调用 `#3` 求值，按返回的 `JointEval` 启动窗口计时（内部数值与 `#4` 预览一致）；玩家可见的负载表现归 `#14/#16`（Vertical Slice、非 MVP），窗口耗尽由 `#8` 断链。

### 常量表（本系统拥有）

| 常量 | 值 | 说明 |
|---|---:|---|
| ~~`SNAP_DIST`~~ / ~~`DRAG_HOLD`~~ | — | **不归本系统**：半径/迟滞/拖动阈值由 `#4` 拥有（`SNAP_ENTER=0.6 / SNAP_EXIT=0.8 / DRAG_HOLD=0.15s`）；本表删去这两行，避免双主 |
| ~~`FOLLOW_LAG`~~ / ~~`SHAKE`~~ | — | 归 `#4` 所有：`FOLLOW_TAU=0.06`、`SHAKE=0.3`；本系统不另加跟随或摇头常量 |
| `MAX_SUPPORTERS_PER_JOINT` | 1 | 同一关节至多一个 supporter；允许链式救 S，见 #2 F6 |
| `SUPPORT_MIN_DY` | 0.5 格 | “更高”判据 |
| ~~`RESTORE` / `RESTORE_SKIP`~~ | — | **不归本系统**：由 `#10 F1/F3` 拥有；#5 不定义归位钟/加速（见 F7 与 R14） |
| `TICK_MAX_STEPS` | 4 | 单帧补帧上限（防切后台爆窗口） |

---

## Edge Cases

- **两点同帧超载**：先收集候选，按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 的**同一全序**排序，**只断第一个**，其余保持 STRAINING（窗口不重置；若本次断链使仍有效 T 失去 supporter，该 T 的唯一一次清理可刷新其窗口并优先于本条，见 R8）。
- **拖拽中目标关节 BROKEN**：取消拖拽；位置恢复交 `#7 R3/R4`（R9；节点已 BROKEN 时记 `Restoring`，不可回 `Mounted`）。
- **托举者自己超载**：它自己的上方关节 S 进 STRAINING，可被第三只猴再托举；S 的 `L_in`（含 A）整体折半一次，T 不变。`MAX_SUPPORTERS_PER_JOINT` 只禁“同一关节两个 supporter”，不禁止链式救 S。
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
| #3 承重求解器 | 双向 | 我写 `chain_version`（结构变更先 +1）并调 `evaluate_all(chain) -> Array[JointEval]`；只读 `l_eff/c_eff` 与 `JointEval`（纯求值；不写 state，不算 L_eff） | 硬 |
| #4 拖拽与吸附 | 双向 | 我给它 `can_pick/is_legal/commit_check/can_support`、`frozen`（`input_locked/terminal_won/break_pending/timeout_closed`）只读；`WinEvent` 与 `BROKEN` 通知触发其 R9 取消（`BROKEN` 只发 #4/#7 只读，不交给 #8）；它给我可视体世界位姿；已挂链尖落猴山由 #4 调本系统 `detach_tip` 成功后才可 `record_detach_to_pool`，落空栖架时由 #7 调 `detach_tip` | 硬 |
| #6 关卡数据与校验 | 双向 | 它只读 R1/R3/F2 与我的纯函数 R12 `offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> {ok, reason}`；不得调用运行时 `commit_check`、`can_pick`、`check` 或写任何状态；离线过载由 #6 自己调 `#3.evaluate_all` 剪枝 | 硬 |
| #7 猴池与翻找 | 双向 | 我提供 `used` 与挂载节点状态；提交成功写完后同帧调 `#7.record_mount_success(node_id)`（#7 写位置态）；#7 保存 `pile_snapshot/shelf_snapshot`，并在 `RestoreFinished` 按 R14 汇合未挂节点回猴堆（该写入归 #7，不是本系统写位置）；`reset_attempt()` 的调用归 `#10 R1b` 或 `#19 R11`：它们在解锁/leave 后依次调 `#5.reset_attempt()`、`#7.reset_attempt()`（`#7` 清 `drag_origin/snapshots_frozen`），我不调用 `#7.reset_attempt()`；我只在自己的 reset 内调 `#9.reset_attempt()`；`#7.shelf_drop` 对 `drag_origin==Mounted` 的节点先调我 `detach_tip`，成功后它自行写 Staged；猴山路径 #4 调我 `detach_tip` 成功后调 `#7.record_detach_to_pool(node_id)` | 硬 |
| #8 断链与坠落 | 它读我 | `BreakEvent` | 硬 |
| #9 够月判定 | 双向 | 我在入口 A/B 调 `check(now_frame)`；收到 `WinEvent` 后按 R13 冻结并原样转发一次；它读我的 `is_supporter(node)` / `protected(node)` / `terminal_won/break_pending`，我在 R14/`reset_attempt` 调它的 `reset_attempt()` 清 `won` latch | 硬 |
| #10 失败与归位 | 双向 | 它调 `set_input_locked(bool)`（R8/R8b 置位，#10 R8 ⑤ / R8b leave / R1b 清位，唯一通道）；我读 `timeout_closed` 冻结；⑤ 的 `RestoreFinished` 触发我 R14 清 `used`/节点与关节复位；#10 R1b 关卡重载与 #19 超时离场经 `#10.leave_timeout_closeout()` 后调用我的 `reset_attempt()`；我拒绝锁定期转移 | 硬 |
| #16 音频系统 | 我提供 | `window_left` 与状态（预警音/绷紧层） | 硬 |

---

## Tuning Knobs

| 参数 | 安全范围 | 影响 |
|---|---|---|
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
7. **GIVEN** 关节 T 处于 STRAINING（`L_base=3.6`、`C_eff=2.0`）且窗口未耗尽，**WHEN** 拖来空余猴 s 接入托举，**THEN** `T.supporter=s`、`L_eff(T)=round1(T.L_in×0.5)=1.8`；`S=joint_of(s)` 的 `A(S)=1.8`、`L_in(S)=S.L_base+1.8`（不重算 Δx/β_eff），各有 supporter 时只把本关节 L_in 折半一次并按 C_eff 判；**GIVEN** S 无 supporter，**THEN** `L_eff(S)=L_in(S)`；**GIVEN** 第三只猴托 S，**THEN** `L_eff(S)=round1(L_in(S)×0.5)` 而 T 仍 1.8。
8. **GIVEN** 关节 J 已有 supporter，**WHEN** 第二个接入，**THEN** 拒绝。
9. **GIVEN** `window_left` 从 0.05 归零，**WHEN** 下一 tick，**THEN** J → BROKEN，子树脱钩，`BreakEvent` 在 1 帧内发出。
10. **GIVEN** 同 tick 3 个关节同时到 0，**WHEN** 求解，**THEN** 按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 取全序第一个断；其余保持 STRAINING 且窗口不重置（与 R8 一致）；例外是本次有仍有效 T 失去 supporter 并执行 R8 一次性清理时，T 的 state/window 以重读 #3 的结果为准（即使 T 也在候选集中且未被选中，也不受“不重置”约束，但不构成第二次断链）。
11. **GIVEN** 拖拽途中别处 BROKEN，**THEN** 取消拖拽、不产生第二次断链；位置态按 `#7 R3/R4`（节点 BROKEN 则记 Restoring，非 BROKEN 回起点）。
12. **GIVEN** 一帧 `delta = 300ms`（切后台切回），**WHEN** 补 tick，**THEN** 最多推进 4 tick，`window_left` 不被瞬间清零；焦点丢失期间不递减。
13. **GIVEN** `R10` 契约，**WHEN** 扫描代码，**THEN** 除 #5 外无第二处写 `window_left`。
14. **GIVEN** 同一帧窗口到 0 且 `#9` 判胜成立，**WHEN** 处理该帧，**THEN** 不发 `BreakEvent`、窗口停止、`used` 取判胜帧快照（`R13`）。
15. **GIVEN** 本关首次提交（任意来源：猴山→链、栖架→链），**THEN** `used += 1` 并登记该猴 id；**WHEN** 同一只猴被换端口重挂，**THEN** `used` 不再增加；**WHEN** 断链归位完成，**THEN** `used` 清零重计；**GIVEN** 诱饵提交，**THEN** 同样 `used += 1`，并同时维护 `decoy_used`（判胜帧已挂载诱饵数，**含链尖**，按 `#11 R3`）供 `#9` 在判胜帧一并快照（`#9 R5/R6`、`#11 F2`）。
16. **GIVEN** `BreakEvent` 发出的那一帧，**WHEN** 任意系统读 `used`，**THEN** 读到**脱钩前**的快照值且整段归位期不变，直到 `#10` 的 ⑤ 完成才清零（冻结/清零时点唯一）。
17. **GIVEN** 一次成功提交（普通挂接、换端口或托举）写入完成后同帧 `#3.evaluate_all` 已完成，**WHEN** 本次调用 `#9.check(frame)` 返回 `WinEvent`，**THEN** 本帧尚余窗口/断链写入都不执行，`terminal_won=true`、`last_win` 是同一对象；不再发 `BreakEvent`、不调用 `#10.start_restore`、不调用 `set_input_locked`。
18. **GIVEN** 已终局冻结，**WHEN** 玩家再次拖拽、预览或提交（含入口 A 命中后的同帧再次提交），**THEN** `can_pick=false`、`commit_check` 返回 `TERMINAL`；`WinEvent` 只转发一次给 `#4/#11/#13`，`#4` 收到即取消拖拽。直到 `RestoreFinished` 或新一次 `reset_attempt()` 前，`used`、`decoy_used`、`window_left`、`Joint.state`、`supporter` 都不再变。
19. **GIVEN** 断链后 `#8` 已发 `FallFinishedEvent`，**WHEN** `#10` 在 ⑤ 将 `RestoreState=IDLE`、解锁并发出 `RestoreFinished`，**THEN** `#7` 先恢复 `pile_snapshot`/`shelf_snapshot`（含栖架槽位），再把既不在二者中的节点按 `String(id)` 升序遍历追加到 `pile_stack` 尾且置 `Available`；`#5` 随后清空 `used/decoy_used`、删除全部关节（含 BROKEN）、清 `supporter/parent_joint`、节点置 `UNPLACED`、窗口清零；事件返回后链上无节点、每个猴只在一个容器内。
20. **GIVEN** 普通挂接提交之后同帧没有窗口归零，**WHEN** 收到 `WinEvent`，**THEN** 不启动 `#10` 归位阶段；`#10.RestoreState` 仍为 `IDLE`，`#5` 独立以 `terminal_won` 冻结，直到新尝试或 `RestoreFinished`。
21. **GIVEN** `chain_version=v`，**WHEN** 普通挂接/换端口/托举成功，**THEN** #5 先写 `chain_version=v+1` 再调 #3 `evaluate_all(chain)`，返回的 `JointEval` 来自本次版本；被拒提交、预览、窗口/状态迁移不改变版本。
22. **GIVEN** 同一 tick 的两个超限关节 `window_left` 与 `depth` 均相同但 `String(joint.id)` 不同，**WHEN** 收集候选排序，**THEN** id 字典序更小者先断，仅断这一个；无 id 第三键的二键排序不算通过。
23. **GIVEN** 每日超时离场，**WHEN** #19 调 `#10.leave_timeout_closeout()`、`#5.reset_attempt()`、`#7.reset_attempt()`，**THEN** `timeout_closed=false`，`used/decoy_used=0`，所有 Joint 含 BROKEN 记录删除，`terminal_won/break_pending=false`，`chain_version` +1，`snapshots_frozen=false`、`drag_origin` 清空；下一局按 JSON 重建池且无旧链节点。
24. **GIVEN** 入口 B 的 `#9.check` 返回 null 且本 tick 有窗口归零，**WHEN** 处理该帧，**THEN** 同帧先置 `break_pending=true`，再标选中关节及整棵 downhill 子树 BROKEN、发 `BreakEvent` 和只读 `BROKEN` 通知给 #4/#7；如本次断链使有效 T 的 supporter 上方关节 S 失效，同帧还执行一次 R8 清理（清 `T.supporter`、版本 +1、重读 #3，写 T 的 STABLE 或 STRAINING+新窗口），然后冻结；从下一 tick 起 #5 不再调 `#9.check`、不改窗口/状态/used/supporter、不发 `BreakEvent/WinEvent`，直到 R14 或 `reset_attempt()`。清理后的新窗口只记录不递减，本轮不再断第二个关节、不判胜。
25. **GIVEN** 一次断链，**WHEN** 查断点和整棵坠落子树，**THEN** 两类的 `ChainNode.state` 均为 `BROKEN`；BROKEN `Joint` 只读记录仍存在直到 R14，但不在承载/求值树、不作为父节点参与吸附/提交。
26. **GIVEN** 托举者 s 是有效 supporter（其 state 可能为 `PRE_PLACED` 链尖），**WHEN** 查 `can_pick(s)`，**THEN** false 且视作 PROTECTED，不可拖走/换位；**WHEN** T 或 S 的断链/复位清除 `T.supporter`，**THEN** 保护解除，链尖可按普通规则取下。
27. **GIVEN** 同一帧入口 B 选中断链的 S 是仍有效 T 的 supporter 上方关节，**WHEN** 该帧处理断链，**THEN** 同帧清 `T.supporter`、`chain_version+1`、重调 `#3.evaluate_all` 并按新 `JointEval` 写 T 的 STABLE 或 STRAINING+完整窗口（仅一次、属破断例外）；随后冻结，T 的窗口不递减、不再发第二条 BreakEvent/WinEvent、不判胜，直到 R14/reset_attempt 清链；T 不在坠落子树中故其 `ChainNode.state` 不被标 BROKEN。
28. **GIVEN** 一只已挂链尖（`PRE_PLACED`、`child_count==0`、非 PROTECTED、未冻结、`used` 含它），**WHEN** 拖到空栖架槽，**THEN** `shelf_drop` 在容量/占槽校验通过后先调 `#5.detach_tip(node)` 返回 true：旧父关节删除，`used -= 1`，`chain_version += 1` 且重读 #3；节点机制态 `UNPLACED`、位置态 `Staged` 并在目标槽，`drag_origin` 清；旧端口不再被占，不调 `record_drag_canceled`、不调 `#9.check`、不发 BreakEvent。原父节点若 child_count 降到 0，其机制态从 MOUNTED 回 PRE_PLACED。
29. **GIVEN** 一只已挂链尖（同上）**WHEN** 拖进 `#1 F6 pile_rect` 松手，**THEN** #4 调 `#5.detach_tip(node)`；成功后同帧调 `#7.record_detach_to_pool(node)`：位置态 `Available`、追加在 `pile_stack` 尾为栈顶，`used -= 1`、旧关节删除、不清空其他池成员；失败则回滚为取消（位置回 Mounted、无写入）。
30. **GIVEN** 空栖架槽但 `drag_origin==Mounted` 的节点是诱饵、有效托举者、自身正被托举（`joint_of(node).supporter != null`）或当前 `frozen==true`，**WHEN** `shelf_drop` 调用 `detach_tip`，**THEN** 返回 false 且零写入、零事件，`shelf_drop` 返回 `INVALID_NODE`，不写槽；#4 调 `record_drag_canceled` 回拖前 `Mounted`，旧关节与 `used` 保持。任一取消路径（空白、满架、占槽、非法槽）均不得退款或移动槽位。
31. **GIVEN** 目标关节 T 正被 s 托举（`T.supporter==s`，T 是 `PRE_PLACED`、child_count 0，非终局非诱饵），**WHEN** 查 `can_pick(T)` 或 `can_pick(s)`，**THEN** 两者均 false，`protected` 为真；**WHEN** 对 T 的旧关节调用 `commit_check(parentB, T, portB, replacing_joint=joint_of(T))`（parentB/portB 合法且不冻结），**THEN** `{ok:false, reason:PROTECTED}` 零写入，`T.supporter`、s 的上方关节 S 与 `used` 不变，不能用换端口绕过 R6b。**WHEN** supporter 被断链/R14/reset_attempt 清掉后重查，**THEN** 保护解除，正常规则生效（已挂节点仍按 position 态/child_count 等规则判断）。
32. **GIVEN** 取下链尖后同帧重读 #3，另有剩余关节 J 旧态为 `STABLE` 且新 `l_eff>c_eff`，**WHEN** 按 R6b 更新，**THEN** J→`STRAINING` 且 `window_left=window_of(J)` 完整初值；**GIVEN** J 旧态为 `STRAINING`、旧 `window_left=0.8s` 且仍超载，**WHEN** 更新，**THEN** 保留 `0.8s` 不重置；**GIVEN** 旧 `STRAINING` 新未超载，**THEN** `STABLE` 且窗口 0。不得出现新进入却 0 窗或 STRAINING+0。
33. **GIVEN** 托举者 s 是有效 supporter（`is_supporter(s)==true`），它有合法 HAND/TAIL 端口、`is_legal` 的 accepts 为真且当前不冻结、未占用，**WHEN** 对 `commit_check(parent=s, piece=x, port=s.HAND)`（普通挂接或带 replacing_joint）求值，**THEN** 返回 `{ok:false, reason:PROTECTED}` 且零写入；`is_supporter(s)` 仍为 true，s 的 S 关节、T.supporter 与 used 不变。`is_legal` 单独仍只是 accepts 预筛；非托举者父节点按原有规则可挂。
34. **GIVEN** #9 已判胜、`won != null`，**WHEN** #5 处理 `RestoreFinished`（R14）或调用 `reset_attempt()`，**THEN** 同帧调用 `#9.reset_attempt()` 一次，#9 的 `won` 回到 null；随后新一次尝试中按相同合法几何提交并到达入口 A，**THEN** 再次返回新 `WinEvent`（不是 null）。#10 R1b 的 reload 与 #19 超时离场经 #5.reset_attempt() 也清到 #9；#10/#19 不直接调 #9。
35. **GIVEN** 主线关卡重载（`#10 R1b`）或每日超时离场（`#19 R11`），**WHEN** 解锁/leave 已完成，**THEN** 由 `#10`/`#19` 依次调 `#5.reset_attempt()`、`#7.reset_attempt()`，`#5` 不调 `#7.reset_attempt()`，只在自己的 reset 中调 `#9.reset_attempt()` 一次；`set_input_locked(false)` 的唯一调用仍归 `#10`（R1b、R8 ⑤ 或 R8b leave），`#5` 不自调。

---

## Open Questions

| # | 问题 | 状态 / 结论 |
|---|---|---|
| Q1 | 锁定语义 | ✅ **裁决 2026-12-10（用户）**：锁定 = 该节点已有 ≥1 个下家；链尖在非终局时可取下重摆（v2 已实现，`02 §5.7` 无需改写）；终局冻结见 R13 |
| Q2 | 托举 MVP / 后置 | ✅ **裁决**：MVP 保留，L6 教；枝根槽位与托举点坐标必须在 #4 GDD 一次定死 |
| Q3 | `used` 计数时点 | ✅ **裁决**：首次吸附提交即计数，换挂不计，诱饵也计；**每次归位后清零重计**（归位 = 新一次尝试） |
| Q4 | `02 §5.6.4` 补挂措辞 | ✅ **裁决**：改成“只有托举能让窗口回 STABLE”；配重路线删除 |
| Q5 | `03 §5.1` 单父树回退 | ✅ 2026-12-21 已回改（单父树、托举者实物节点、#3/#5 唯一写入者） |
| Q6 | 枝条根槽位 / 链宽断言 | ✅ 2026-12-21：枝根双槽与 `Port.LIFT` 归 `#1/#4`，几何由 `#1` 校验 |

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

| lean 复审 | lead（lean 模式主代理自查，未经专家代理复核） | NEEDS REVISION（6 blockers）→ 已修订待复审 | `Joint.state/window_left` 归 #5；统一同帧多断顺序；补托举者丢失清理；`commit_check(parent,piece,port,replacing_joint=null)`；补 `can_pick/is_legal/set_input_locked`；去重常量 owner |
| 2026-12-21 v3 | lead lean 自查（未经专家代理复核） | NEEDS REVISION → 已修订待用户批准 | 补齐唯一判胜入口 A/B 与终局冻结（R13）、`RestoreFinished` 复位/快照所有权（R14）、`F7` 时钟移交 #10、`TERMINAL` 拒绝与 AC17–20；#4/#7/#8/#9/#10 同步中 |
| 2026-12-21 v5 | lead lean 续审 + 只读代理交叉检查（未经专家代理复核） | NEEDS REVISION（8 blockers）→ 已修订待复审 | `chain_version` 归 #5；F5 不再写 `L_eff/A/L_in`；统一 `frozen`；补 id 第三排序键、`reset_attempt()` 链、BROKEN 子树与保留记录、同帧 break_pending 例外、有效 supporter 保护；补 AC21–26 |
| 2026-12-21 v5.1 | lead lean 修订 + 只读复审（未经专家代理复核） | 最后 1 个同帧清理 blocker 已修订，待确认 | R8/R13 将本次已选断链的一次性 supporter 失效清理纳入同帧例外（T 仍有效；清 supporter+版本+重读 #3；STABLE 或 STRAINING+新窗；无二次 BreakEvent，冻结期不递减）；AC24、AC27 |
| 2026-12-21 v5.2 | lead lean 修订 + gdd4-5 只读复核 CONFIRMED 0 BLOCKER（未经专家代理复核） | 修订完成，待用户批准 | 明确一次性清理优先于同 tick 未中选零窗候选“窗口不重置”（T 仍有效且为候选之一，按清理重读 #3 写新窗；不算第二次断链）；R8 主段/托举者 bullet/边缘/AC10、AC24、AC27 同步 |
| 2026-12-21 v5.4 | lead lean（#6 续审交叉同步，未经专家代理复核） | 内容已变，待重新确认 | 新增 R12 `offline_structural_check` 纯边界（不调用运行时 `commit_check`，不判超载）；#6 依赖双向同步。旧批准哈希失效，回退 In Review |
| 2026-12-21 v5.5 | lead lean + 只读复核发现（未经专家代理复核） | NEEDS REVISION → 已修订待复审 | #7 续审发现已挂链尖取下无写者：新增 R6b `detach_tip(node_id)->bool`（校验、删除旧关节、used−1、版本+1、重读 #3）、#4 猴山路径/#7 `shelf_drop` 路径、`record_detach_to_pool`；补 AC28–30；原批准失效回退 In Review |
| 2026-12-21 v5.6 | 续审自检（未经专家代理复核） | 修正 R6b：被托举的 T 的 supporter 上方关节 S 依赖 T 的 LIFT 锚点，不能在使用 T 取下时清 supporter 仍保留 S；detach_tip 增加 `joint_of(node).supporter == null` 前置，否则 false 零写入；同步 R5/R11a/AC30。原批准仍失效待重新确认。 |
| 2026-12-21 v5.7 | lead lean 修订 + gdd4-5 只读复审 blocker（未经专家代理复核） | 已修订待复审 | 正被托举的 T 也可绕过 R6b 被 can_pick/换端口重挂：新增 `protected(node)`（已挂诱饵 ∨ 有效托举者 s ∨ 正被托举链尖 T），can_pick 使用它；commit_check 先对 frozen→TERMINAL、protected(piece)→PROTECTED，replace 非空亦不可绕过；#4 R13 同步，补 AC31。原批准仍失效待重新确认。 |
| 2026-12-21 v5.8 | lead lean 修订（未经专家代理复核） | 已修订待复审 | 按只读 gdd6-7：R6b detach_tip 后重读 #3 的剩余关节须按旧 state 判断首次超载：旧 STABLE→给 `window_of` 完整初值；旧 STRAINING→保留旧窗口；未超载→STABLE+0；补 AC32，消除 STRAINING+0。 |
| 2026-12-21 v5.9 | lead lean 续审（#9 fresh review blockers；未经专家代理复核） | NEEDS REVISION（2 blockers）→ 已修订待复审 | R7 托举者子端口禁令补执行点：只读 `is_supporter(node)`，R11b 对 `is_supporter(parent)` 的任何子挂载返回 PROTECTED（保护是 piece 侧，今补 parent 侧）；R14/`reset_attempt` 调 `#9.reset_attempt()` 清 won latch；依赖表补 #9 行；补 AC33/34。原批准失效回退 In Review。 |
