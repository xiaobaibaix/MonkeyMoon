# Epic: 承重求解器

> **Layer**: Core
> **GDD**: design/gdd/load-solver.md
> **Architecture Module**: core/load_solver.gd（#3）— 纯求值与每实例 evaluation cache；core/monkey_constants.gd 的常量；foundation/value_types.gd 的只读 JointEval
> **Status**: Ready
> **Stories**: Not yet created — run `/create-stories load-solver`

## Overview

本 epic 交付 #3 承重求解器：纯求值 `evaluate(joint)`、`evaluate_all()`、预告 `preview_ratio(...)` 与档位映射 `band_of_lc(...)`，覆盖 F1–F4、F6 托举与每实例 evaluation cache（key 含 `chain_version` + `wind_active`）。它落在 `core/load_solver.gd`（GDD 名 `LoadSolver`，正式类名 `LoadEvaluator`）与 `core/monkey_constants.gd` 的常量契约，返回 `foundation/value_types.gd` 的只读 `JointEval`。本 epic 不计时、不置 BROKEN、不播动画，不写 `Joint.state` / `window_left`；窗口计时归 #5，表现归 #14 / #8。

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0002: Authoritative State Ownership and Immutable Snapshots | 单一写者、拒绝零写入、不可变快照与只读 DTO | LOW/MEDIUM |
| ADR-0003: Coordinate, Port and Geometry Authority | 坐标 / 端口 / 几何唯一实现；`round1` 与十分位整数比较；F9 锚点几何与 `ports_at` | LOW（纯数学）/ HIGH（Canvas 实机） |
| ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation | 严格 JSON、D2 缺键、D10/D11 未知 kind 与 sick 校验、离线搜索不建模托举 | HIGH |
| ADR-0008: Godot 4.7.1 Physics/Canvas Capability Verification | 4.7.1 物理 / Canvas 能力探针（拾取 Area、Canvas 公式、视口 / 相机）；仅 headless 探针证据 | 已实测（仅 headless）/ 真机 HIGH、NOT ASSESSED |
| ADR-0015: Attempt Input Ordering and Cross-ADR Interface Reconciliation | 实时指针路径与固定 tick 窗口边界的输入顺序、跨 ADR 接口调和（保留 `_process` 的 PRESSED / 弹簧语义） | HIGH |

**Engine Risk（最高）**: HIGH — ADR-0003 的 Canvas / 实机假设、ADR-0004 的严格解析假设、ADR-0015 的输入顺序假设；ADR-0008 仅有 headless 探针；纯网格 / 端口数学为 LOW。

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-load-solver-001 | 纯计算、无状态：只做 `evaluate(joint)`、`evaluate_all()`、`preview_ratio(...)`、`band_of_lc`；不计时、不置 BROKEN、不播动画，不读写 `window_left`/`Joint.state`；窗口计时与 BROKEN 归 #5，表情/抖动画归 #14/#8；#5 不得自行计算/写 `A/L_in/L_eff`，公式求值唯一 owner 是 #3。 | ADR-0002 ✅ |
| TR-load-solver-002 | 数据结构：`ChainNode { id:StringName, kind:MonkeyKind, sick:bool, position:Vector2, parent_joint:Joint, child_joints:Array[Joint] }`；`Joint { id:StringName, parent_node, child_node, parent_anchor:Vector2, child_anchor:Vector2, supporter:ChainNode=null }`；supporter 不是目标关节的子节点、不进 child_joints；LIFT 端口不进 child_joints；节点唯一 parent_joint、根为 null。 | ADR-0002, ADR-0003 ⚠️ partial |
| TR-load-solver-003 | R2/F1 主公式唯一实现：`w_eff(n)=n.kind.weight×(0.6 if n.sick else 1.0)`；`C_eff(j)=parent_node.kind.capacity×(0.67 if parent_node.sick else 1.0)`；`β_eff(j)=0.25×child.kind.shear_factor×(1.5 if wind_active else 1.0)`；`W_sub(j)=Σ_{子树全部下家猴} w_eff`；`x_sub(j)=Σ w_eff·position.x / max(W_sub,0.001)`；`Δx(j)=abs(x_sub(j)−j.parent_anchor.x)`；`L_base=W_sub+β_eff×Δx`；`A(j)=L_eff(T) if T.supporter==j.child_node else 0`；`L_in=L_base+A`；`L_eff(j)=round1(L_in×0.5) if j.supporter!=null else round1(L_in)`；`ratio=L_eff/C_eff`。 | ADR-0002, ADR-0003 ⚠️ partial |
| TR-load-solver-004 | C 属于承重方 parent_node（不是 child）；枝根关节 `C_eff=parent_branch.grip`，`grip≤0` 解释为不限→`C_eff=INF`、永不超载；`C_eff` 算出后立即 round1；比较/判档只用十分位整数 `tenths(C_eff)` 对 `tenths(L_eff)`；shear_factor 取 child；#2 F1 的“承重方”措辞按 child 口径（笔误已裁）。 | ADR-0003 ⚠️ partial |
| TR-load-solver-005 | 坐标契约：#3 只接收同一数据格空间的链，不再除 100/翻 y；`ChainNode.position` 是猴体中心；`Joint.parent_anchor==child_anchor==P` 是端口接触点（数据格），不是猴体中心、不是 `Port.anchor_pos` 世界 px；`P=#4 F7 anchor_grid(port)=Vector2(port.anchor_pos.x,−port.anchor_pos.y)/100`；孩子中心 `position=snap_pose(port,child_kind)=P−Vector2(0,child_kind.length/2)`；下家 HAND 是朝下出端口、不是这里的 child_anchor；混用世界 px 或把中心当接触点即调用错误。 | ADR-0003 ✅ |
| TR-load-solver-006 | `evaluate_all(chain) -> Array[JointEval]`：从根前序得拓扑序（父先子）→逆序后缀和累加 W_sub/x_sub（O(n)）→算 L_base 并按托举依赖 T→S 从低到高解析 L_eff（#5 保证无环）→最后 ratio；复杂度 O(n)、n≤9（与 #6 D4 同源；#2 的 12 是图鉴条目数）；结果按 joint.id 排序返回保证确定性；`evaluate(joint)->JointEval` 是同一求值单关节视图，走同一负载核与版本缓存，不得用旧版本缓存。 | ADR-0002, ADR-0004 ⚠️ partial |
| TR-load-solver-007 | `JointEval` 字段：`joint_id:StringName, w_sub:float, beta_eff:float, dx:float, l_eff:float(已 round1), c_eff:float(已 round1；枝根 grip≤0 时 INF), ratio:float, band:int, l_tenths:int, c_tenths:int(INF 时 0x7fffffff), overloaded:bool(l_tenths>c_tenths), supported:bool`；#5 用 l_tenths/c_tenths、读 overloaded；#3 不读写状态。 | ADR-0002, ADR-0003, ADR-0015 ⚠️ partial |
| TR-load-solver-008 | `preview_ratio(parent_node, ghost_pos, child_kind, child_sick) -> Dictionary`：ghost_pos 必须是 #4 F7 `snap_pose(port,child_kind)` 的猴体中心（数据格），不是接触点/手指位；只算 target 临时关节与 parent_node 现有父关节 parent_j，不建真关节、不改链、不动 used、其余祖先不承诺；`worst_band=max(target_band,parent_band)`、同档取 target；返回键 `{target_tenths,target_c_tenths,target_band,parent_tenths,parent_c_tenths,parent_band,worst_band,worst_joint_id}`（全整数/enum，无 float）；与 evaluate_all 共用同一 `_joint_load(joint, extra_child)` 负载核；新关节不做托举折算（已有 supporter 对该关节影响照常）；不检查占用/容量/成环/锁定、不返回拒绝原因（调用前已由 #1.can_attach 与 #5.commit_check 选端口）；不写 chain_version、不进缓存。 | ADR-0002, ADR-0015 ⚠️ partial |
| TR-load-solver-009 | `band_of_lc(l_t:int, c_t:int)->int` 唯一实现：`if l_t*10 <= c_t*7: NORMAL; elif l_t <= c_t: TIRED; elif l_t*10 <= c_t*12: GRIT; else: COLD_SWEAT`；ratio 只给调试/日志、不得参与判档；『惊恐』归 #5（窗口最后 0.8s）派生；ratio 恰 1.0 归 TIRED 不归 GRIT。 | ADR-0003 ✅ |
| TR-load-solver-010 | 精度与确定性：内部 64-bit float；C_eff/L_eff 算出后立即 round1（同 #2 F2/F8，ROUND_EPS=1e-6 仅舍入保护不是比较容差）；超载只看 `tenths(L_eff) > tenths(C_eff)`，禁止 `ratio > 1.0+eps`；ratio 用整数相除；同一输入必得同一输出、不含随机/时间；`C_eff≤0` 或 `W_sub<0` → debug 断言、release ratio 钳 99；grip≤0 走 INF 不触发断言。 | ADR-0003 ⚠️ partial |
| TR-load-solver-011 | `chain_version:int` 是每个 `ChainModel` 实例字段；运行时唯一写者 #5：每次成功挂载/换位重挂/托举、R8 断链、R14 或 reset_attempt 复位后先 +1；#3 只读它、绝不写；被拒提交/预览/只有窗口或状态迁移不改版本；缓存属于 ChainModel 实例，键=`(chain_version, wind_active)`，只可同实例命中；不设跨实例/全局/静态缓存；wind 变了而版本不变不得命中旧缓存；preview_ratio 不进缓存；两个候选实例即使 version=0 同风也各有空缓存。 | ADR-0002 ✅ |
| TR-load-solver-012 | #5 契约：成功结构写入后先 `chain_version+=1`，再调 `evaluate_all(chain)->Array[JointEval]`，用返回数组读 l_eff/c_eff，自己决定 STRAINING/窗口/BROKEN；#5 不得算/写 A/L_in/L_eff；#3 不得读写 window_left/Joint.state；托举生效→#5 写 T.supporter=s、版本递增、重求值；清 supporter 同样递增+重求，不手工清 A(S)；#5 传 replacing_joint 由 #5 排除、#3 只管当前树；wind_active 走 chain 上的开关、不进签名。 | ADR-0002 ✅ |
| TR-load-solver-013 | #6 离线校验：必须调用同一 evaluate_all、禁复写公式；传候选自己的 ChainModel（独立 chain_version、本地 wind 开关、空缓存），候选之间/与运行时均不得共享缓存；搜索必须用 evaluate_all 做超载剪枝（declared optimal 只比对不作搜索）；搜索态不建模 supporter，因此 optimal 不得依赖托举；某关只有靠托举才成立则 R1 FAIL、设计师改几何、不得放宽搜索；唯一签名 `evaluate_all(chain)`。 | ADR-0004 ✅ |
| TR-load-solver-014 | 性能红线：evaluate_all ≤50 µs（12 只猴，GDScript；AC6 用 9 只猴测 ≤50µs，本机）；preview_ratio ≤5 µs；禁止在 `_process` 里逐关节 `subtree()` 分配数组，必须后缀和 O(n)；evaluate_all 必须在挂载当帧内完成、不允许跨帧；预告与提交后首次 evaluate 结果一致（无延迟帧）。 | ADR-0002, ADR-0008 ⚠️ partial |
| TR-load-solver-015 | 边界：单猴无关节→evaluate_all 空数组，preview_ratio 仍可算（父=枝根）；空子树 W_sub=0、ratio=0、不除零（C_eff≥0.4）；supporter 可为 STRAINING 关节的下家、不形成环；同一关节被托两次→#5 拒绝、#3 只折一次；断链后 #5 从树移除该节点与子树并 version+1；风开关变化不 bump 版本但缓存键必带 wind_active；双尾 3 个 child_joints 正常后缀和，LIFT 不计入；ratio 恰 1.0→TIRED；同输入两次 evaluate_all 逐字节相同。 | ADR-0002, ADR-0003 ⚠️ partial |
| TR-load-solver-016 | 常量表 owner：BETA 0.25 格/格、SICK_W 0.6、SICK_C 0.67、WIND_MULT 1.5、SUPPORT_HALF 0.5、ROUND_EPS 1e-6；tuning 安全范围 BETA 0.20–0.30、SICK_W 0.50–0.70、SICK_C 0.60–0.75、WIND_MULT 1.3–1.7、SUPPORT_HALF 0.4–0.6；改常量后须重跑指定夹具断点断言。 | ADR-0003 ⚠️ partial |

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/load-solver.md` are verified
- All Logic and Integration stories have passing test files in `godot/tests/`
- All Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` — each screen touched for UI, plus a lead sign-off for Visual/Feel

## Next Step

Run `/create-stories load-solver` to break this epic into implementable stories.
