# ADR-0003: Coordinate, Port and Geometry Authority

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的局部勘误：** `is_legal(port, kind)` 只是 `port.accepts(kind)` 的纯预筛，不检查占用/环/容量；占用、单父与容量由 `commit_check(parent,piece,port,replacing_joint=null)` 决定，离线才用 `offline_structural_check`。正确 transform API 归属为 `Viewport.get_canvas_transform()`、`CanvasLayer.get_final_transform()`、`CanvasItem.get_global_transform_with_canvas()`；ADR-0008 的 4.7.1 探针已完成并验证本 ADR 的坐标公式。其余几何权威不变。

## Date

2026-12-21

## Last Verified

2026-12-21 — 用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adrs-0001-0002-0003-0008`，选择“接受这 4 份 ADR 为 Accepted”）；lean 自查，未经专家代理复核。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode

## Summary

几何只有一个换算链：GDD 的 data grid 以格为单位、`+y` 向上；屏幕/PX 世界以 `to_world_px(p)=Vector2(p.x,−p.y)×100` 映射。关卡的枝端点、猴子的锚点偏移和端口 id 都在 #1 的纯几何层产生；#4 的接触点 `anchor_grid(port)` 是 #2 定义的锚点，实体中心由 `snap_pose(port,kind)=anchor_grid(port)−Vector2(0,kind.length/2)` 决定（HAND 的杆向下延伸）。#9 的 `p_reach` 从同一个 `anchor_grid` 出发；#7 的 `shelf_slot_at` 用 #1 的 `shelf_rect` 和半开区间。运行时的 `all_ports` 与纯 `ports_at(level, placements)` 必须由同一个 port/geometry helper 生成；任何系统不得再抄一份角度/长度/端口偏移公式。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1；GDScript 4；Compatibility |
| Domain | Grid↔world units, branch/port geometry, Camera2D/CanvasItem transforms, drag coordinate conversion |
| Knowledge Risk | **LOW** for pure grid/port math；**HIGH** for Canvas/real-device composition（ADR-0008 的 4.7.1 headless 探针已验证公式；真实窗口/输入节奏未验） |
| References Consulted | #1 F5/F7/SL12、#2 F9、#3 formulas、#4 R16、#7 R7、#9 F2；`docs/engine-reference/godot/VERSION.md`；architecture.md Engine Gap |
| Post-Cutoff APIs Used | 无新的数学 API；`Viewport.get_canvas_transform()`、`CanvasLayer.get_final_transform()`、`CanvasItem.get_global_transform_with_canvas()` 已由 ADR-0008 的 4.7.1 Canvas 探针确认；不要归到 CanvasItem.get_final_transform |
| Verification Required | ADR-0008 的 Canvas/变换探针已过，仍待真实窗口/设备；纯核心 port 坐标与圆心的 golden；负角度/负 x 分支 bbox；半开边界；运行时与纯 ports_at 一致性 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | 无（#1/#2/#4/#7/#9 已有的已批准规则，可直接决定；不依赖 0001/0002 的运行时实现） |
| **Enables** | ADR-0004（关卡管线）、ADR-0006（胜负/还原则读同一坐标）、ADR-0007（场景/输入）；以及 #1/#3/#4/#9 的纯实现 |
| **Blocks** | 把 px 当成 data grid 再乘 100 的重复换算；运行端与离线搜索各有一套端口位置；在 UI 里写第二套吸附/胜负判据 |
| **Ordering Note** | 可与 0004 同批；Canvas 变换探针已过，纯核心可先实现并测试。 |

## Context

### Problem Statement

GDD 统一了 1 grid = 100 px，但旧原型仍用 80 px、旧技术方案有 60 Hz 与 1.8 s 等过时说明。若一个地方把端点当圆心，另一个地方又按另一个方向放孩子，滑杆方向、吸附预览和月亮可达性会彼此矛盾。项目曾出现的真实错误：HAND 端口法向写成向上，使孩子块与父块重叠；用 `abs(direction)·length` 做 bbox 漏掉负角端点；`shelf_slot_at` 边界取闭区间造成双归属。本 ADR 把这些已批准规则钉成一个 #1 几何权威与三个消费者（#4/#7/#9），不让每个模块各算自己的版本。

### Constraints

- 1 grid = 100 px；data grid `+y` 向上，world px `Vector2(x,−y)×100`。固定设计视口 `VIEWPORT_GRID=Vector2(10.8,19.2)`；9:16–9:20 支持，宽于 9:16 用 #13 DeviceMask 阻断。相机/设备尺寸不改变 data grid、不改变物理/求值。
- 关卡分支：`anchor_pos = pos + Vector2(cos(deg_to_rad(angle)), sin(deg_to_rad(angle))) × length`。真实 bbox 端点取 `pos` 与 `anchor_pos` 的逐轴 min/max 再外扩 0.1；`LVL_BRANCH_PILE` 已撤回（无误报规则）。
- 枝系只允许根挂 HAND，或当 `anchor=="tail"` 时挂 TAIL_A；挂点几何仍走同一个 min/max 与端口生成器，不能另写方向。
- #2：中心位置为 data grid；HAND 偏移 `(0,−L/2)`、法向 `(0,−1)`；TAIL_A `(+L/2,0)` / `(+1,0)`；TAIL_B `(−L/2,0)` / `(−1,0)`；按 kind 的 `hand_anchors`/`tail_anchors` 数出现。`anchor_pos_px = Vector2(center.x+offset.x, −(center.y+offset.y))×100`。孩子的 HAND 杆从自己的中心向下，所以当它的 HAND 对齐父端口 P 时，中心是 P−(0,L/2)。
- Port 身份永不复用；`PortType` 为 HAND/TAIL_A/TAIL_B/LIFT；`Port.id = StringName(owner_id + ":" + PortType名字)`，owner_id 形如 `"br:"+branch.id` 或 `"mn:"+pool_id`。列表/搜索中只用 JSON 允许的 ID 形式。
- 一切放/挂的判定都用 data grid（中心与锚点都是 grid），px 只在渲染/输入边界。相同 placements 下纯函数与运行态的 port 列表必须一致（LIFT 例外见下）。

### Requirements

- 同一个 port 的 owner/anchor/normal 在 `ports_at`（离线、纯、不给 LIFT）与运行时 `all_ports` 中一致；包括被占/非法端口。
- 吸附/幽灵跟手与提交判定共享同一位姿函数：`snap_pose` 返回的是被拖猴子的**中心**，不是端口；所有距离/灰度/命名都用这个中心。
- 幂等/确定性：相同输入顺序、相同 `chain_version` 与 `wind_active` 的求值一致；排序用明确键与 String(id)。
- 整型十分位比较只由 units 模块的官方舍入实现；浮点不会直接决定阈值边界。

## Decision

### Architecture Diagram

```
  data grid (1 cell = 100 px; +y up)                  world px (Godot; y down)
  ┌────────────────────────────────────────┐         ┌───────────────────────────────┐
  │ LevelDef: branches/pos/angle/length    │         │ to_world_px(p) = (p.x,−p.y)*100│
  │ MonkeyKind: center + anchor offsets    │◄───────►│ world_to_grid(q)= (q.x/100,−q.y/100)│
  └──────────────┬─────────────────────────┘  1:100  └──────────────┬────────────────┘
                 │ pure geometry: port_specs / layout_chain           │ presentation only
                 ▼                                                  ▼
   Anchor/Port authority (#1 geometry + #2 kind offsets)      Canvas transform (ADR-0008)
       │                 │                    │                    (DragLayer/DragBody)
       │                 │                    │
       ▼                 ▼                    ▼
 #4 anchor_grid      #9 anchor_grid      #7 shelf rect → slot
    snap_pose(center)   p_reach/d≤R          half-open grid test
       │                 │
       └── exact same Port.id / P / contact point ──► #5 consistency & #3 evaluate
```

### Key Interfaces

| 名称（建议模块/签名） | 约定 |
|---|---|
| `units.gd: to_world_px(p:Vector2)->Vector2 / world_to_grid(q)->Vector2` | 仅边界换算；核心不调用 px。 |
| `units.gd: round1(x:float)->float / to_tenths(x:float)->int` | `to_tenths=floori(x*10.0+0.5+1e-6)`；`round1=to_tenths/10.0`（负值按 #2 已批准的 floor/epsilon 定义）。只有 GDD 明说 round 的量调用；#2 的 `w_eff=w*.6` 不整。 |
| `PortType` enum / `PortSpec{id,owner_id,owner,type,anchor_pos_px,normal}` / `Port{...}` | owner_id 用上述前缀；normal 是 data grid 单位向量。运行时 `Port.owner` 为 Object，`PortSpec.owner` 为 StringName；其余几何同值。HAND/TAIL 只按 kind 可用性出现。 |
| `port_id(owner_id,type)->StringName` | 例：`br:tw_branch:HAND`、`mn:pool_004:TAIL_A`。端口在关卡装载后生成一次；换位置不改 id。 |
| `ports_at(level:LevelDef, placements)->Array[PortSpec]` | 纯函数；产所有已置节点的 HAND/TAIL 端口（含占/非法）；不产 LIFT，不建 Node。围栏/动态端口不在该离线列表中。 |
| `all_ports()`（LevelView/GeometryAdapter） | 运行时列表由同一 port spec helper 生成；#5 在对当前 chain 做合法性判断时刷新/读取，但 ID/几何不得与其纯对照不同。LIFT 只在此动态 available 时产生。 |
| `anchor_grid(port)->Vector2` (#4) | `Vector2(port.anchor_pos.x,−port.anchor_pos.y) / 100.0`（若存的是 px）；即 port 的 P，contact point。 |
| `snap_pose(port, child_kind)->Vector2` (#4) | `anchor_grid(port) − Vector2(0, child_kind.length/2.0)`；返回**实体中心**；拖拽 ghost/距离/当前吸附 hash 都用它。 |
| `layout_chain(level, edges)->ChainLayout` (#4 R16 pure) | 不读节点/树/物理/RNG；输出 nodes(center per child) 与 joints(每 child 的 P/两边 anchor) 的网格值。纯函数，不写 #5 状态；error: OK/BAD_EDGE/UNKNOWN_PARENT/UNKNOWN_PORT/CYCLE。 |
| `shelf_slot_at(point_grid)->int` (#7) | 由 #1 shelf_rect：`col=floor((x−r.x)/(r.w/3))`、`row=floor((y−r.y)/(r.h/2))`，slot=row*3+col；逐轴半开 `[r.min, r.max)`；row0 底、col 左到右；出界/贴右边/上边界=−1。 |
| LIFT 端口（#5 只读可支持性） | 不属于 `ports_at`。T 的 child_node 在dy=SUPPORT_MIN_DY(默认0.5)的 child 上方：anchor_grid(T)=T.child.position+(0,dy)+dir_to_parent*0.5；dir 是 child.position→T.parent_anchor 的归一化方向（|diff|<0.01→(0,1)；仍按 #5 的可支持谓词）。 |
| #9 p_reach | v=anchor_grid−node.position；dir=(|v|<0.01)?(0,1):v.normalized()；`p_reach=anchor_grid+REACH_HALF_BODY(默认0.5,范围.3–.8)×dir`。d=|p_reach−moon_pos|；胜 iff d≤moon_radius+REACH_EPS(默认.02,范围0–.05)。不 round；候选排序 `(−p_reach.y, p_reach.x, String(port.id))`。 |

### Implementation Guidelines

1. **#1 几何层是唯一公式宿主。** #1 输出 `PortSpec` 和纯布局；#2 的 `MonkeyKind` 只提供数据（长度与锚点表），#4/#9 都调用 #1 的同一 `anchor_grid/snap_pose/layout_chain`，不能在自己的控制器复制角度/偏移。输入层 (px) 取到 Point 后只做 `world_to_grid`，后续匹配全为 grid。渲染层把 grid 中心送 `to_world_px`，并独立替换为 Godot 的 transform；ADR-0008 若测出等价公式不同，只改适配层的实现，不改这里的数据约定。
2. **圆心与接触点不混。** 存放的 `ChainNode.position`/#4 的 `snap_pose` 是中心；`Joint.parent_anchor/child_anchor` 是两边的 P；#2 的 offset 是 center→anchor。写测试时从 twintail center(1,2)、L=2.4 开始：P 应为 HAND=(1,0.8)、TAIL_A=(2.2,2)、TAIL_B=(−0.2,2)（data grid）；世界 px 为 (100,−80)/(220,−200)/(−20,−200)。用这个夹具捕捉 y 翻转和 L/2 错位。
3. **真实 bbox。** `lo=Vector2(min(pos.x,anchor.x),min(pos.y,anchor.y))−Vector2(.1,.1)`，`hi=max(...)+(.1,.1)`，`Rect2(lo,hi−lo)`。正角/负角、向左/向上都成立；不用 `abs(dir)*length`。几何给 QA/摆放参考，不新增“枝在堆正上方”验证错误（已撤回）。
4. **端口一致性与所有权（按 ADR-0015 修订）。** `#5.is_legal(port,kind)` 只是 `port.accepts(kind)` 的纯预筛，不查占用/环/容量；由 `commit_check(parent,piece,port,replacing_joint=null)` 作最终判定（O(1) 不跑 search），离线才用 `offline_structural_check`。在测试给一批 placements，分别计算纯 `ports_at` 与运行时 `all_ports`（忽略 LIFT），逐项比 id/anchor/normal/owner/type 的精确值。可用位掩码/整数排序避免浮点哈希，但不得改变 String(id) 的字典序 tie-break。内部实现对调用者不可见；搜索模型的纯几何必须 import 同一个 helper 而不是再写公式。
5. **舍入边界。** 所有 `ratio/C/L` 到十分位后，用整数 `tenths`/`c_tenths` 比较；`overloaded=(l_tenths>c_tenths)`，相等安全。`band_of_lc` 用已批准的整数阈值。`c_tenths` 不可达时用 `0x7fffffff` 的 INF。`round1` 只在 GDD 标明的量用，例如 #2 的 sick C_eff/长度处理；不要对所有坐标无差别 round。tie/sort 仍按 GDD 的原键。
6. **不制造新规则。** 数值默认都来自已批准 GDD/配置 owner（ADR-0010）；本 ADR 不修改伤害、WIND、SICK 或胜负常量，仅给公式一个实现位置。若探针发现某 Godot API 不能完成屏幕→逻辑，返回 0008 的阻塞/替代，不在 UI 里绕过核心 authority。
7. **半开和边界测试。** 对 shelf rect 的四个边界、两条内竖线、一条内横线、右下/右上 corner 给 golden：内线属右/上单元，right/top 外沿 −1。负数坐标用 floor，不用截断；测试同时验证反变换往返（在合理误差内）且不用于权威比较。

## Alternatives Considered

1. **各 owner 自己放几个 angle/offset 常量。** Pros：看上去局部。Cons：旧原型已证明会出现方向相反、80/100 px 混用与可达性错判。Rejected；#1 单一实现。
2. **在屏幕 px 层级做吸附/胜负判断。** Pros：直接跟鼠标。Cons：坐标 y 翻转、缩放/CanvasLayer 变化导致数值对所有设备不一致，也破坏 headless 纯函数。Rejected；输入边界换算为 grid 后再判断。
3. **让孩子块的中心直接等于端口，不再加 L/2。** Pros：代码短。Cons：HAND 的杆从中心向下，中心=P 会把孩子与父重叠，实际已导致把整条猴变短。Rejected；中心=P−(0,L/2) 是已批准定义，锚点 P 是接触点。
4. **用浮点直接比 ratio，不引入整型十分位。** Pros：少写 helpers。Cons：0.1+0.2 边界可能翻转是否超载/星级或分带，结果跨平台不稳定。Rejected；整型比较是 GDD 验收的一部分。
5. **旧 `LVL_BRANCH_PILE` 找最相近的几何再放宽。** Pros：保留旧错误码。Cons：已撤回了那个错误规则；改几何来迎合旧错误码会改玩法空间。Rejected；只保留真实 bbox 的 QA 参考。

## Consequences

### Positive

- 吸附、拖拽预览、可达、离线搜索、托举端口使用同一组坐标；负角分支不会丢失。
- 每个 golden 能用 grid 数直接重现，headless 不需要像素/渲染环境即可验证。
- 输入适配/手机分辨率问题被限制在边界，不在核心数值中引入平台差异。

### Negative

- 每次端口查询需要稳定的 owner_id 生成、顺序与 ID 一致性成本；数量小（当前限定 kind/夹持≤9）但需测试。
- 浮点角度数学仅在 #1 解析边时用，必须保留已批准公式；不能把角度预圆到可读值。
- Canvas transform 仍需 ADR-0008 实证；在该探针前此部分风险保持 HIGH。

## Risks

| 风险 | 等级 | 缓解/验证 |
|---|---|---|
| data grid y↑ 与世界 px y↓ 混用 | 高 | 只在 to_world_px/world_to_grid/anchor_grid 出口转换；负 y/px 夹具 |
| 将 P 当中心（HAND 孩子向上） | 高 | 通用 snap_pose 公式与 twintail golden；UI ghost 只用 snap_pose 中心 |
| 运行时与纯 ports_at 各自的 owner_id/端点不一致 | 高 | 共用 helper；逐项 exact equality；端口 id 不再拼别的前缀 |
| 负角度 bbox 或边界差一 | 高 | true min/max bbox；floor 与半开区间测试 |
| 浮点比较破坏十分位阈值 | 高 | to_tenths/整数 compare；只在 GDD 指定位置 round |
| 真实窗口/设备上的输入与 Canvas 合成节奏未录证（4.7.1 headless Canvas 探针已过） | 高 | 用真实窗口与目标平台复验；探针公式见 ADR-0008 |

## GDD Requirements Addressed

| GDD / TR 族 | 本 ADR 覆盖的条款 |
|---|---|
| #1 scene-and-level-structure / TR-scene-level-NNN | F5 anchor/bbox、1 grid=100px、UI/布局坐标、SL12 字段、Port 生成 |
| #2 monkey-data-model / TR-monkey-data-NNN | F9 HAND 向下/锚点偏移/法向、长度与能力数据、LIFT几何 |
| #3 load-solver / TR-load-solver-NNN | 十分位比较、round1、band 边界、方向/负载的几何输入 |
| #4 drag-and-snap / TR-drag-snap-NNN | R16 pure layout_chain、anchor_grid、snap_pose、PICK/SNAP几何、world_visual |
| #7 monkey-pool / TR-monkey-pool-NNN | shelf_slot_at、六槽 half-open、shelf/pile rect 几何 |
| #9 moon-reach / TR-moon-reach-NNN | p_reach、dir fallback、REACH_HALF_BODY/REACH_EPS、候选排序 |

## Performance Implications

- #1 端口/布局纯函数在装载/placement 后计算；端口数受 pool≤9 与夹持数限制，内存小。吸附每次只调用 `anchor_grid/snap_pose` 的 O(1) 数学，不能重新解析关卡或角度派生缓存全局表。
- 严格验证留在离线 #6；运行时 `commit_check` O(1) 不做 reachability search。整数比较避免高精度中间开销。
- 渲染适配可缓存 validator 的变换结果，但只限当帧；权威计算不准用 cache 作为结果。

## Migration Plan

- 旧 `godot/src/game/lattice.gd/board.gd` 的 80 px 与旧 prototype 的旧坐标仅作实验参考，不进入正式模块。新建 `godot/scripts/core/units.gd` 和 `level_geometry.gd` 后，先跑纯 golden 与 ports_at fixture，再把它接入 #4/#7/#9。
- 旧的 `LVL_BRANCH_PILE` 不出现在新代码或 #6 校验 map；UI 不把真实 bbox 当验证错误。
- 若 Canvas 探针结果和架构适配公式不同，改适配层并记录到 ADR-0008；不改 #1 的 data→px 约定或已批准 GDD 公式。

## Validation Criteria

1. **AC-3.1** data→px→grid 往返（非边界值）恢复同一 grid；px y 符号对；1 grid=100 px。旧 80 px 不出现在正式代码。
2. **AC-3.2** twintail center(1,2),L=2.4 的 HAND/TAIL_A/TAIL_B data anchors 与世界 px 等于本 ADR 值；法向 HAND=(0,−1), TAIL_A=(1,0), TAIL_B=(−1,0)。HAND 孩子中心 = 父 P−(0,L/2)。
3. **AC-3.3** 负角分支（如 pos=(-1.8,3.2), angle=-8°, length=2）的 bbox 含真实 anchor 与 pos；lo=min−0.1，hi=max+0.1；极高最低合法分支不与 pile/shelf 顶相交的旧错误规则不执行。
4. **AC-3.4** port id 格式对所有 type 合法：`owner_id+":"+PortType`；同 level 的 `ports_at` 与运行时 `all_ports` 逐项 exact equal (除 runtime-only LIFT)，排序确定。
5. **AC-3.5** shelf_slot_at 在四条外边与内线按半开规则；右下角；负坐标；validslot 0..5；row0 bottom。输入 grid 非 px。
6. **AC-3.6** round1/to_tenths 边界：x.05 向上、平衡阈值 equality safe；band_of_lc 用 int 比较；evaluate 与 search 结果一致；INF 哨兵不参与普通加法溢出（按 GDD 规则处理）。
7. **AC-3.7** #9 的 p_reach 在 v 近零/法向 swap 时用 (0,1)，d 不 round，按阈值与 tie-break 选择唯一 WinEvent candidate；LIFT port 不进入 φ 或胜负候选。
8. **AC-3.8** ADR-0008 探针记录 CanvasItem/Camera2D/zoom 与输入 px→grid 的实测；未完成时此风险的测试标 BLOCKED（不能标 PASS）。

## Related

`docs/architecture/architecture.md` §Module Ownership、§API Boundaries；`design/gdd/scene-and-level-structure.md` F5/F7/SL12、`design/gdd/monkey-data-model.md` F9、`design/gdd/load-solver.md`、`design/gdd/drag-and-snap.md` R16、`design/gdd/monkey-pool.md` R7、`design/gdd/moon-reach.md` F2；ADR-0004、ADR-0006、ADR-0007、ADR-0008。
