# Epic: 挂载状态机

> **Layer**: Core
> **GDD**: design/gdd/mounting-state-machine.md
> **Architecture Module**: application/mounting_controller.gd（#5）— 全部尝试状态的唯一写者；core/chain_model.gd（#2/#3/#5 共享的运行时图记录容器，仅 MountingController 可调用写入口）
> **Status**: Ready
> **Stories**: 16 stories (see `## Stories` below)

## Overview

本 epic 交付 #5 挂载状态机：节点与关节的生命周期（`ChainNode.state` 与 `Joint.state` 两套状态不混用）、锁定与链尖可取下规则、提交判据（`commit_check` / `commit`）、托举 `supporter` 的建立与解除及记账、`BreakEvent` 断链上报、`tick_windows` 窗口计时、入口 A/B 判胜与 `reset_attempt`。它落在 `application/mounting_controller.gd`（全部尝试状态的唯一写者），并驱动 `core/chain_model.gd` 的运行时图记录容器（仅 MountingController 可调用写入口）。本 epic 不实现数值（#2）、负载求值（#3）、拖拽手势（#4）、断链演出与归位（#10）、过关判定（#9）。

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0001: Fixed-Tick Attempt Runtime and Ordered Dispatch | 固定 60Hz 尝试时钟、整数子刻累加与同步单线程固定调度顺序 | MEDIUM |
| ADR-0002: Authoritative State Ownership and Immutable Snapshots | 单一写者、拒绝零写入、不可变快照与只读 DTO | LOW/MEDIUM |
| ADR-0003: Coordinate, Port and Geometry Authority | 坐标 / 端口 / 几何唯一实现；`round1` 与十分位整数比较；F9 锚点几何与 `ports_at` | LOW（纯数学）/ HIGH（Canvas 实机） |
| ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation | 严格 JSON、D2 缺键、D10/D11 未知 kind 与 sick 校验、离线搜索不建模托举 | HIGH |
| ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear | 尝试生命周期门控、WinEvent 幂等与同 tick 顺序（入口 A/B、窗口与断链） | LOW（状态）/ HIGH（时序假设） |
| ADR-0007: Scene Composition, Input Routing and Presentation Boundary | 场景组合、单一 ScreenTouch/ScreenDrag 输入通道、图层 z 序与表现只读边界 | HIGH |
| ADR-0015: Attempt Input Ordering and Cross-ADR Interface Reconciliation | 实时指针路径与固定 tick 窗口边界的输入顺序、跨 ADR 接口调和（保留 `_process` 的 PRESSED / 弹簧语义） | HIGH |

**Engine Risk（最高）**: HIGH — ADR-0006 的 4.7.1 timing/pause 假设、ADR-0007 的真实窗口 / 输入假设、ADR-0004 的严格解析假设、ADR-0015 的真实窗口输入顺序；ADR-0002 的 GDScript 状态部分为 LOW/MEDIUM，ADR-0001 的时钟假设为 MEDIUM。

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-mounting-fsm-001 | 两套状态不可混用：ChainNode 机制态 `UNPLACED\|PRE_PLACED\|MOUNTED\|BROKEN`；Joint 态 `PRE→STABLE⇄STRAINING→BROKEN`；`Joint.state`/`window_left` 唯一写者 #5；#3 只读纯求值 `JointEval` 不写 state；#7 是 #2 五位置态唯一写者。 | ADR-0002 ✅ |
| TR-mounting-fsm-002 | 严格单父树/森林：每节点恰一个 `parent_joint`；下层分支来自 tail_anchors；根=枝条握点，1~3 枝同时用→森林（非 DAG）；`child_joints` 容器；`max_children(kind)=hand_anchors+tail_anchors`（normal 1 / longtail 2 / fat 1 / baby 1 / twintail 3 / spring 1）；BROKEN 关节摘出承载/求值树、不作父结构，只读记录保留至 R14。 | ADR-0003, ADR-0004 ⚠️ partial |
| TR-mounting-fsm-003 | `locked(node)=child_count(node)≥1`；`detachable(n)=child_count(n)==0`；锁定是谓词而非 #2 之外的独立状态；锁节点不可拖动/不可 detach；链尖在非终局、非 PROTECTED、未被托举（`joint_of(node).supporter==null`）时可取下/换端口/放栖架；`used` 记当前已挂节点数（含托举者），不按 id 永久去重。 | ❌ No ADR |
| TR-mounting-fsm-004 | `can_pick(node) -> bool := state∈{UNPLACED,PRE_PLACED} ∧ locked(node)==false ∧ protected(node)==false ∧ blocked_by 为空 ∧ frozen==false`；#4 只读此函数，不自行读子数。 | ADR-0006, ADR-0007 ✅ |
| TR-mounting-fsm-005 | `frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked`（唯一冻结谓词，#5 判胜门/拾取/提交共用）；`input_locked` 初值 false，`set_input_locked` 是唯一写入口。 | ADR-0006 ✅ |
| TR-mounting-fsm-006 | `protected(node) := 已挂载诱饵 ∨ (∃活动 Joint j: j.supporter==node，有效托举者 s) ∨ (joint_of(node)!=null ∧ joint_of(node).supporter!=null，正被托举链尖 T)`；`is_supporter(node): bool := ∃活动 Joint j: j.supporter==node`；两者是读当前 Joint 关系的派生谓词（非持久位置态），关系清除后下一帧自动解除；#9 也读。 | ❌ No ADR |
| TR-mounting-fsm-007 | `set_input_locked(locked: bool)`：唯一置/清通道 #10（R8 置、R8 ⑤ 清；R8b 置、leave 清；R1b 清 false）；#5 永不调用，也不自设第二套计时；锁时 `can_pick=false`，#4 停止新拾取；#5 只读 `timeout_closed`。 | ADR-0006, ADR-0007 ✅ |
| TR-mounting-fsm-008 | `is_legal(port, kind) -> bool := port.accepts(kind)` 纯结构预筛，可对运行时 `Port` 或离线 `PortSpec`；不读距离/迟滞/可视缓存；hand 接任意、tail 接任意 kind；`PortType.LIFT` 不接链；单独不能决定合法（改父检查只 commit_check）。 | ADR-0004, ADR-0003, ADR-0007, ADR-0015 ✅ |
| TR-mounting-fsm-009 | `commit_check(parent, piece, port, replacing_joint: Joint = null) -> CommitResult{ok:bool, reason:RejectReason, allowed_load:int, load_after:int}`：纯检查、O(1)、零写入、禁止调 `solve()`；#4 候选/灰/提交、#6 搜索、HUD 灰点都只调这一个接口；`RejectReason∈{NONE,NO_PORT,PORT_TAKEN,OVERLOAD_WARN,CYCLE,NOT_MOUNTED,PROTECTED,TERMINAL}`；ok=false 才为失败原因；`OVERLOAD_WARN.ok==true`、`TERMINAL.ok==false`。 | ADR-0006, ADR-0002, ADR-0003 ✅ |
| TR-mounting-fsm-010 | `allowed_load`/`load_after` 必须直接复用 `#3.preview_ratio()` 的 `target_c_tenths`/`target_tenths`，不得各算一遍；`load_after > allowed_load` 用整数（十分位）比较；超重只是 OVERLOAD_WARN 不拒绝提交，提交后由 #5 窗口/断链结算。 | ADR-0003 ⚠️ partial |
| TR-mounting-fsm-011 | `replacing_joint` 默认 null，非空时必须等于 `joint_of(piece)`；占用/成环/容量检查排除旧关节；换端口不增不减 `used`、不触发第二次提交；旧关节销毁+新关节建立。 | ADR-0006, ADR-0015 ⚠️ partial |
| TR-mounting-fsm-012 | `commit_check` 判序：先 `frozen→TERMINAL`，再 `protected(piece)→PROTECTED`（普通挂载与带 replacing_joint 的换端口一律成立），再 `is_supporter(parent)==true→PROTECTED`（不论 port.type / 是否换端口，成功分支前，零写入）；`is_legal` 单独只是 accepts 预筛。 | ADR-0006 ⚠️ partial |
| TR-mounting-fsm-013 | `detach_tip(node_id) -> bool`（链尖取下唯一写者）：前置 `state==PRE_PLACED ∧ child_count==0 ∧ protected==false ∧ frozen==false ∧ joint_of(node) 存在且非 BROKEN ∧ joint_of(node).supporter==null`；任一不满足→false 零写入零事件；成功同帧原子：从父 `child_joints` 移除并删 T、清 `parent_joint`、`node.state=UNPLACED`、父 child_count−1（有父且归 0→MOUNTED 回 PRE_PLACED）、`used−=1`、`chain_version+=1`→`#3.evaluate_all(chain)` 重读；不调 #9.check、不造 BreakEvent、不写位置态；调用方（#7.shelf_drop 或 #4 R14）保证 node 是当前活动拖拽节点。 | ADR-0002, ADR-0006 ⚠️ partial |
| TR-mounting-fsm-014 | `chain_version:int` 唯一写者 #5；每次成功结构变更（普通挂载/换端口/托举，以及 R8 断链、R14/reset_attempt 复位）后**先** `+=1` 再 `#3.evaluate_all/evaluate`；入口 A 的求值必须用递增后版本（禁止命中挂载前缓存）；被拒提交/预览/窗口·状态迁移不改版本；#3 只读作缓存键。 | ADR-0002, ADR-0006 ✅ |
| TR-mounting-fsm-015 | 窗口迁移：STABLE→STRAINING（首次超载 `window_left=window_of(joint)`）、STRAINING→STABLE（未超载→0）、STRAINING→BROKEN（window_left 到 0 且仍超载）；`window_of(joint)=round1(clamp(3.5−2.0×(L_eff/C_eff−1),1.2,3.5))` 秒；固定 tick 1/60，`window_left` 只由 #5 递减，`TICK_MAX_STEPS=4` 防补帧；焦点丢失冻结窗口；不得出现 STRAINING+0。 | ADR-0001, ADR-0006 ✅ |
| TR-mounting-fsm-016 | #5 仅在 `frozen==false` 时于两入口调 `#9.check(now_frame)`：**A**=成功提交写完全部状态、`chain_version+=1` 同帧 `evaluate_all` 完成后立即一次（被拒/预览不计）；**B**=本 tick 有 window_left 将到 0 时、写 BROKEN/发 BreakEvent 前一次，B 返回 null 才按 R8 断链；若同 tick 另有窗口到 0，仍先按 A 判一次。 | ADR-0006 ✅ |
| TR-mounting-fsm-017 | `WinEvent`：任一入口返回 e → 同帧、任何其它状态写入前 `terminal_won=true; last_win=e`；不再发 BreakEvent、不再改 window/state/used/decoy_used/supporter；同帧把同一对象**原样转发一次**给 #4/#11/#13（#8 永不接收）；此后 `can_pick=false`、`commit_check→{ok:false,reason:TERMINAL}`；#5 不调 `set_input_locked`/`#10.start_restore`；`terminal_won` 每次尝试最多一个 WinEvent。 | ADR-0006 ✅ |
| TR-mounting-fsm-018 | 同帧多断全序：收集全部候选，按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)`（三键）排序，只断第一个；其余保持 STRAINING、窗口不重置；只发**一单** `BreakEvent{joint_id, child_id, cause:OVERLOAD, overload_since}`（唯一消费者 #8）；同帧另发只读 `BROKEN{joint_id,frame}` 给 #4 与 #7（不交 #8/#10）。 | ADR-0006 ✅ |
| TR-mounting-fsm-019 | 断链写入：#5 置 `Joint.state=BROKEN` 并把断点下方整棵子树所有 `ChainNode.state=BROKEN`；从承载/求值树摘除；BROKEN 记录在 R14 前保留可查。#5 自身入口 B 返回 null 后同帧置 `break_pending=true`；本帧例外仅：已选断链 + BROKEN 标记 + BreakEvent + BROKEN 通知 + 一次性 supporter 清理；此后至 R14/reset 冻结。 | ADR-0006 ✅ |
| TR-mounting-fsm-020 | 托举提交：`can_support(j) := j.state==STRAINING ∧ j.window_left>0 ∧ j.supporter==null`；来源仅 #7 `Available`/`Staged` 空余猴（#4 SUPPORT 模式）；成功写 `T.supporter←s`（`MAX_SUPPORTERS_PER_JOINT=1`）、托举者新增自己的上方关节 S、`chain_version+=1`→evaluate；T 父子边不变；`is_supporter(parent)` 禁任何子挂载；有效 supporter 与正被托举 T 均 PROTECTED，不可拖/换端口；被托举 T 不能 detach；链式托举允许（S 可再被托举，S 的 L_in 整体折半一次，T 不变）；#5 不存/不算 A/L_in/L_eff。 | ADR-0003, ADR-0002, ADR-0006 ⚠️ partial |
| TR-mounting-fsm-021 | 同帧一次性 supporter 失效清理：本次选中断链使仍有效 T 的 supporter 上方关节 S 失效 → 只清 `T.supporter`、`chain_version+=1` 后重调 `#3.evaluate_all` 读 T 的 JointEval：超载→`STRAINING`+全新完整 `window_of(T)`，否则 `STABLE/0`；不二次折半、不重算 Δx/β_eff、不造第二条 BreakEvent、不发 SUPPORTER_LOST；即使 T 也在未中选零窗候选，也优先于“窗口不重置”，但不成为第二次断链；break_pending 下只记录不递减。 | ADR-0006 ✅ |
| TR-mounting-fsm-022 | R6b 取下后按“取下前旧 Joint.state/window_left 快照”判首次超载：旧 STABLE 新超载→STRAINING+完整 window_of；旧 STRAINING 仍超载→保留旧 window_left（不重置）；新未超载→STABLE+0；不得 STRAINING+0。 | ❌ No ADR |
| TR-mounting-fsm-023 | `break_pending` 冻结：`can_pick=false`、`commit_check→TERMINAL`、不调 #9.check、不改 window/state/used/decoy_used/supporter、不发 BreakEvent/WinEvent，直到 R14 或 reset_attempt；**不是**输入锁，不调 set_input_locked。`timeout_closed`（读 #10）：同冻结 #5 写入但 terminal_won 保持 false；#5 不自行清它；`#10.leave_timeout_closeout()` 清后 #19 必须调 `#5.reset_attempt()`。 | ADR-0006 ✅ |
| TR-mounting-fsm-024 | R14：仅 `#10.RestoreFinished`（RestoreState 已回 IDLE）到达时——`used=decoy_used=0`；删全部活动 Joint（含 BROKEN 记录）及 `supporter`/`parent_joint` 引用；全 `ChainNode.state=UNPLACED`；`window_left=0`；`terminal_won=false,last_win=null,break_pending=false`；随后同处理内调 `#9.reset_attempt()` 恰一次（清 won latch）；#5 不写 pool/shelf/#2 位置态，不调 #7.reset_attempt。#7 先还原 `pile_snapshot`/`shelf_snapshot`，再把不在两快照的节点按 String(id) 升序补 pile_stack 尾（Available）。 | ADR-0006, ADR-0002 ✅ |
| TR-mounting-fsm-025 | `reset_attempt()`（#10 R1b 重载 / #19 R11 超时离场，在 `#10.leave_timeout_closeout()` 之后依次 #5→#7 调用）：与 R14 同字段清理、`chain_version+=1`、同帧调 `#9.reset_attempt()` 一次；不清 timeout_closed、不调 set_input_locked、不写池/架/位置态；#5 不调 #7.reset_attempt；#7 同名清 drag_origin/snapshots_frozen。 | ADR-0006 ✅ |
| TR-mounting-fsm-026 | `offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck{ok:bool, reason:RejectReason}` 纯函数：只读 level/已选边/父键/待挂键与 PortSpec（#1 ports_at）；只离线判 R1/R3/子数/根 grip；假设新边后从零重建森林；返回 NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED；不读运行时 used/window/state/flags，不返 PROTECTED/TERMINAL/OVERLOAD_WARN，不写状态、不判超载（#6 接 ok 后自调 #3.evaluate_all）；调用方保证 piece_key 未用；#6 搜索不得调运行时 commit_check/can_pick/check；不得改写 edges。 | ADR-0004 ✅ |
| TR-mounting-fsm-027 | `used`/`decoy_used` 记账：#5 唯一写者；首次提交 +1 并登记 id（含诱饵；`decoy_used` 含链尖）；换端口不再加；取下链尖 `used−1` 退款；`BreakEvent` 帧读脱钩前快照、整段归位期不变，直到 R14/reset 清零；诱饵挂上即 PROTECTED 不可拆、不退款；托举者按正常节点计 `used`。 | ADR-0002, ADR-0006 ⚠️ partial |
| TR-mounting-fsm-028 | 托举几何所有权：`SUPPORT_MIN_DY=0.5` 格（安全 0.3–0.8）唯一 owner #5；#4 R13 的 `lift_anchor` 公式据此为每个可托举目标生成 1 个 `PortType.LIFT` 端口（#1 all_ports 产出，不占 hand/tail）；“更高”判据 `lift_anchor.y ≥ T.child_node.position.y+SUPPORT_MIN_DY`；`MAX_SUPPORTERS_PER_JOINT=1`；`TICK_MAX_STEPS=4`。 | ADR-0003, ADR-0001 ✅ |
| TR-mounting-fsm-029 | 提交成功的位置记录回调：每次成功结构提交（普通/换端口/托举）在全部状态写入完成后同帧调 `#7.record_mount_success(node_id)` 恰一次；`commit_check` 纯检查不调；#7 只记位置态 Mounted、移出堆/架，不参与判胜、不回写机制态、不改变返回值。 | ADR-0002, ADR-0007 ✅ |

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/mounting-state-machine.md` are verified
- All Logic and Integration stories have passing test files in `godot/tests/`
- All Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` — each screen touched for UI, plus a lead sign-off for Visual/Feel

## Next Step

Run `/story-readiness production/epics/mounting-state-machine/story-001-state-model-and-core-predicates.md` to check the first story.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | 状态模型、单父树与核心谓词 | Logic | Complete | ADR-0002 |
| 002 | is_legal 纯结构预筛 | Logic | Complete | ADR-0003 |
| 003 | commit_check 判序、PROTECTED 与 TERMINAL | Logic | Complete | ADR-0006 |
| 004 | commit_check 的容量、占用、成环与 replacing_joint | Logic | Complete | ADR-0006 |
| 005 | commit 提交、chain_version 与成功回调 | Integration | Complete | ADR-0002 |
| 006 | 窗口迁移、固定 tick 递减与补帧上限 | Logic | Complete | ADR-0001 |
| 007 | 断链写入、BreakEvent 与同帧多断全序 | Integration | Ready | ADR-0006 |
| 008 | 托举提交、can_support 与 SUPPORT_MIN_DY 常量 | Logic | Ready | ADR-0006 |
| 009 | 断链导致的托举者失效一次性清理 | Logic | Ready | ADR-0006 |
| 010 | detach_tip 链尖取下与 R6b 窗口重读 | Logic | Ready | ADR-0002 |
| 011 | used / decoy_used 记账与断链帧快照 | Logic | Ready | ADR-0002 |
| 012 | 判胜入口 A、terminal_won 冻结与单次转发 | Integration | Ready | ADR-0006 |
| 013 | 入口 B 判胜、break_pending 与 timeout_closed 冻结 | Integration | Ready | ADR-0006 |
| 014 | R14 RestoreFinished 复位与 #9.reset_attempt | Integration | Ready | ADR-0006 |
| 015 | reset_attempt：重载 / 超时离场复位 | Integration | Ready | ADR-0006 |
| 016 | offline_structural_check 离线结构检查 | Logic | Ready | ADR-0004 |
