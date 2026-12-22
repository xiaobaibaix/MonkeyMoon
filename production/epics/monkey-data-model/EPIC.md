# Epic: 猴子数据模型与图鉴

> **Layer**: Foundation
> **GDD**: design/gdd/monkey-data-model.md
> **Architecture Module**: core/monkey_catalog.gd + core/monkey_kind.gd + resources/ 的 .tres（#2）；共享 foundation/units.gd 的 round1/十分位实现
> **Status**: Complete
> **Stories**: 11 stories (see `## Stories` below)

## Overview

本 epic 交付 #2 猴子数据模型与图鉴：六种基础猴（normal / longtail / fat / baby / twintail / spring）的只读 `MonkeyKind` 资源（`.tres`）与 `MonkeyCatalog`，`sick` / `decoy` 修饰口径、F1–F9 数值与静态锚点几何的唯一权威定义，以及取整 / 十分位比较纪律。按架构，它落在 `core/monkey_catalog.gd` + `core/monkey_kind.gd` + `resources/` 的 `.tres`，并与 `foundation/units.gd` 共享同一套 `round1` / tenths 实现；下游（#3 承重求解器、#4 拖拽与吸附、#5 挂载状态机、#6 关卡数据与校验、#7 猴池与翻找）只读本模块，不得在代码里写死数值。本 epic 不实现承重求值器、状态机或关卡校验器本身，只提供它们依赖的数据与公式契约。

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0002: Authoritative State Ownership and Immutable Snapshots | 单一写者、拒绝零写入、不可变快照与只读 DTO（`MonkeyKind` 运行期只读） | LOW/MEDIUM |
| ADR-0003: Coordinate, Port and Geometry Authority | 坐标 / 端口 / 几何唯一实现；`round1` 与十分位整数比较；F9 锚点几何与 `ports_at` | LOW（纯数学）/ HIGH（Canvas 实机） |
| ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation | 严格 JSON、D2 缺键、D10/D11 未知 kind 与 sick 校验、离线搜索不建模托举 | HIGH |
| ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear | 尝试生命周期门控与同 tick 顺序（负载档位与窗口边界相关） | LOW（状态）/ HIGH（时序假设） |

**Engine Risk（最高）**: HIGH — 来自 ADR-0004 的 4.7.1 严格 JSON 假设与 ADR-0006 的时序假设；纯数据 / 几何部分为 LOW。

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-monkey-data-001 | 六种基础猴数值唯一权威：normal(w1.0,C3.0,L2.0,手1/尾0)、longtail(0.8,2.0,3.5,1/1)、fat(2.0,4.0,2.2,1/0)、baby(0.4,1.0,1.2,1/0)、twintail(1.2,3.5,2.4,1/2)、spring(1.0,2.5,2.0,1/0)；`hand_anchors`/`tail_anchors` 是下家接口数；`max_children=hand+tail` 派生（1/2/1/1/3/1）；spring `shear_factor=0.6`，其余 1.0。 | ADR-0003, ADR-0004 ⚠️ partial |
| TR-monkey-data-002 | `MonkeyKind` 为 Godot `Resource`/`.tres`，字段：id:StringName、display_name:String、weight:float、capacity:float、length:float、hand_anchors:int、tail_anchors:int、shear_factor:float，可选 color/scene（不参与数值）；`max_children` 不落字段；`w_eff/C_eff` 等派生值现算不写回资源；id 取值仅六种；display_name 不用 `name` 以免与 Node.name 混淆。 | ❌ No ADR |
| TR-monkey-data-003 | 数值单一来源：所有下游只读 `MonkeyKind` Resource 与 F1–F8、常量表，不得在代码写死 1.0/3.0 等；白名单 lint 只允许 `res://data/monkeys/*.tres` 与常量表脚本（如 `res://scripts/model/monkey_constants.gd`）命中 0.67/0.6/0.25/各 C 值；资源运行期只读，下游改写视为契约违规；手感/数值参数不得写死在场景脚本。 | ADR-0002, ADR-0003 ⚠️ partial |
| TR-monkey-data-004 | `sick` 是布尔修饰（非新种类、不可叠加）：`C_eff=round1(C×0.67)`、`w_eff=w×0.6`（不取整）、L 不变；首版只允许 `normal` 病态——数据层不禁，由关卡校验 D11 拒绝非 normal 的 sick；`sick ∧ decoy` 合法，病猴诱饵仍是本关 sick 件；SICK_C=0.67、SICK_W=0.6。 | ADR-0003, ADR-0004 ⚠️ partial |
| TR-monkey-data-005 | `decoy` 布尔标记：胖猴诱饵=`kind:fat`+`decoy:true`，病猴诱饵=`normal`+`sick:true`+`decoy:true`；诱饵只占猴池一个池位，**不得出现在标准解/最优解内**（#6 R3 校验强制）；投放从第 9 关起、每 3–4 关一次；不与「非诱饵病猴」同关（sick∧decoy 是其所在关唯一允许 sick 件）；`optimal` 是整数计数，件集合只在夹具 solution 声明。 | ADR-0002, ADR-0004 ⚠️ partial |
| TR-monkey-data-006 | 取整纪律：资源 w/C/L 一位小数；`w_eff` 不取整；`C_eff` 算完立即 round1；`L_eff` 用未取整 Σw_eff 与 β_eff·abs(Δx) 求和后只取整一次；β_eff/shear_factor/0.67/0.6 为系数不按一位取整（β_eff 取值 0.15/0.225/0.25/0.375）；比较/判档/计时一律用取整后值并以十分位整数比较；`round1(x)=floori(x×10+0.5+1e-6)/10`、`tenths(x)=floori(x×10+0.5+1e-6)`；四舍五入非银行家（1.15→1.2）。 | ADR-0003 ✅ |
| TR-monkey-data-007 | 挂载结构是单父森林（硬不变量）：每个关节恰 1 父、0..max_children 子；双枝关是多根（`LevelDef.branches` 每枝一根）；不允许一个节点有两个父（DAG 已作废）；双尾猴的三角靠托举不靠双父；遍历须拓扑安全（可按后序求子树和）。 | ADR-0003, ADR-0004 ✅ |
| TR-monkey-data-008 | 托举是运行期关系 `Joint.supporter: ChainNode`（不新增 lift_only 字段）：被托关节 L_eff 折半一次（公式见 F6 行），A= L_eff(T) 以标量加到托举者上方关节 S，不重算 Δx/β_eff；每关节至多 1 个 supporter、不得二次折半，一只空余托举者同一时刻只服务一条目标关节；托举者自己必须是真实已挂叶节点（有 S、有 parent_joint、有 w_eff/C_eff、used+1）并照常用自身 C_eff 判超载；链式救援可把含 A 的 `L_in(S)` 整体再折半一次；无 supporter 时 `L_eff=round1(L_in)`。 | ADR-0002, ADR-0003, ADR-0004 ⚠️ partial |
| TR-monkey-data-009 | 静态锚点几何（F9）：`HAND offset=(0,−L/2), normal=(0,−1)`（朝下出端口）；`TAIL_A=(+L/2,0),(+1,0)`；`TAIL_B=(−L/2,0),(−1,0)`；无该尾锚的 kind 不生成端口；`anchor_pos_px=Vector2(center.x+offset.x, −(center.y+offset.y))×100`（center 为数据格猴体中心，世界 px +y 下）；normal 用数据格 +y 上；`ports_at` 用规范姿态，软体实时形变不改静态几何；不另存坐标数组；HAND 的 normal 不可当作 snap_pose 位移方向（孩子中心在 P 下方 L/2）。 | ADR-0003 ✅ |
| TR-monkey-data-010 | F1 有效负载：`L_eff(joint)=Σ_below w_eff + β_eff×abs(Δx)`；`Δx=abs(CoM_x(下方整段) − x(joint))`；`CoM_x=Σ(x_i·w_eff_i)/Σw_eff_i`；`x_i=ChainNode.position.x`（猴体中心，数据格 +x 右），`x(joint)=joint.parent_anchor.x`（承重方挂点）；L 不参与 Δx；分叉按下方整段算一次，不按子关节各算；Δx ≤10 格只是暂定上限不是公式项；无下家即无关节、无 L_eff。 | ADR-0002, ADR-0003 ⚠️ partial |
| TR-monkey-data-011 | `β_eff = 0.25 × (wind ? 1.5 : 1.0) × 下家.kind.shear_factor`；风加成是关卡属性（`LevelDef.wind>0`）只乘一次、不随链长叠加；`shear_factor` 只取该关节下方那只（child），不递归继承（spring 只缓冲自己所在一个关节）；系数不取整。 | ADR-0004 ⚠️ partial |
| TR-monkey-data-012 | `overloaded(joint) = (L_eff > C_eff)` 严格大于，相等安全；实现换十分位整数比较，禁止直接比较 float；`L_eff==C_eff` 不超载、不进临界窗口。 | ADR-0003 ✅ |
| TR-monkey-data-013 | `T = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5))` 秒；仅超载时求值，未超载不进窗口；比值 1.0→3.5 s、1.2→3.1 s、≥2.15→1.2 s；T 是窗口不是断裂延迟，表现层提前 0.3–0.5 s 的演出由表现层定、不进公式。 | ❌ No ADR |
| TR-monkey-data-014 | F6 公式唯一口径：`L_base` 同 F1 未取整；`A(j)=L_eff(T)` 当 j.child_node 是某被托关节 T 的 supporter，否则 0；`L_in(j)=L_base(j)+A(j)`；`L_eff(j)=round1(L_in(j)×0.5)` 当 `j.supporter≠null`，否则 `round1(L_in(j))`；A 只加标量、不重算 Δx/β_eff，质心仍只由原下方子树决定；每关节至多 1 个 supporter，被托关节只折半一次；托举者自己超载→其上方关节 S 进窗口、可再被第三只托举（把含 A 的 L_in(S) 整体折半）。 | ❌ No ADR |
| TR-monkey-data-015 | `max_children(kind)=hand_anchors+tail_anchors`，不得落为重复字段；normal1/longtail2/fat1/baby1/twintail3/spring1；第 max+1 个下家必须被拒（由 #5 执行）。 | ❌ No ADR |
| TR-monkey-data-016 | 位置态（唯一写者 #7，与 #5 的 ChainNode.state 是两套字段，#5 R14 不写）：Available（在猴山/池）→ Staged（入栖架）→ Dragging（拖起）→ Mounted（#5 提交成功后）；Mounted 可被拖起→Dragging，或 #10 归位→Restoring；Restoring 也由“Mounted 拖起期间该节点被 #5 R8 标 BROKEN（原父关节或任一祖先断）且 #4 取消时无有效原关节”进入；Restoring 只在 #10 RestoreFinished 后按 #7 归位快照写回 Available/Staged。 | ADR-0002 ✅ |
| TR-monkey-data-017 | 负载档位（只读展示、不反写数据；R=L_eff/C_eff，两者均取整后值）：正常 R≤0.7（刚挂上的短瞬态「得意」且 R≤0.7，时长表现层定）；吃力 0.7<R≤1.0；咬牙 1.0<R≤1.2；冷汗 R>1.2；惊恐=临界窗口最后 0.8 s（时间驱动，覆盖以上全部档位）；阈值 0.7/1.0/1.2 与 0.8 s 属本系统，由 #3 广播、表现层消费；#14 用 ratio+迟滞、不查 band；禁止用汗表示病态/显示数值条。 | ADR-0003, ADR-0006 ⚠️ partial |
| TR-monkey-data-018 | 缺键边界：关卡 JSON 缺键在源 JSON 上由 #6 D2 判（报 `LVL_MISSING` 并停在该关、不加载）；`MonkeyKind.tres` 缺键由 **CI 文本 lint** 逐键校验 `res://data/monkeys/*.tres`（FAIL 并报文件+键）；运行期不判空（`@export` 默认值无法区分缺键与显式默认），关卡 JSON 不携带 w/C/L/shear_factor。 | ADR-0004 ⚠️ partial |
| TR-monkey-data-019 | 未知 `kind`：校验 FAIL（报 level.index+piece.id+该 id）；运行期直接拒绝加载该关，**不用默认值兜底**（未知 kind 由 D10、sick 非 normal 由 D11）。 | ADR-0004 ✅ |
| TR-monkey-data-020 | 接口冻结：F1–F8 与常量表是对外公开契约，下游不得自行扩字段、不得在代码写死数值；`MonkeyKind` 运行期只读；下游需新参数先在本文加公式；`max_children` 派生、w_eff/C_eff 不写回资源；数据驱动重测须走指定夹具断点断言。 | ADR-0002, ADR-0003 ⚠️ partial |

**覆盖统计（ADR 文本覆盖审计，不等于实现或测试通过）**: 6 covered / 10 partial / 4 gap。Untraced（gap）: TR-monkey-data-002、TR-monkey-data-013、TR-monkey-data-014、TR-monkey-data-015。`workflow=standard` 下这些未追踪项按 informational 处理，不阻断 epic 创建；`/create-stories` 会为无 ADR 的条目写 `ADR: N/A`。

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/monkey-data-model.md` are verified
- All Logic and Integration stories have passing test files in `godot/tests/`
- All Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` — each screen touched for UI, plus a lead sign-off for Visual/Feel

## Next Step

All 11 stories complete. Next: `/create-stories scene-and-level-structure` (the other Foundation epic). Do not run `/gate-check production` until the Foundation + Core epics are complete.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | MonkeyKind 资源与六种只读图鉴 | Logic | Complete | ADR-0002 |
| 002 | 病态有效值与取整纪律 | Logic | Complete | ADR-0003 |
| 003 | 静态锚点几何 F9 与下家上限 F7 | Logic | Complete | ADR-0003 |
| 004 | F1 有效负载、β_eff 与超载判定 | Logic | Complete | ADR-0003 |
| 005 | F5 临界窗口 | Logic | Complete | ADR-0003 |
| 006 | F6 托举分担 | Logic | Complete | ADR-0003 |
| 007 | 负载档位阈值与位置态值域 | Logic | Complete | ADR-0006 |
| 008 | 关卡 kind 与 sick 白名单校验（D10/D11） | Integration | Complete | ADR-0004 |
| 009 | 诱饵与病猴的关卡规则 | Integration | Complete | ADR-0004 |
| 010 | 缺键边界：D2 与 .tres CI lint | Integration | Complete | ADR-0004 |
| 011 | 数据驱动重测与数值白名单 lint | Integration | Complete | ADR-0002 |
