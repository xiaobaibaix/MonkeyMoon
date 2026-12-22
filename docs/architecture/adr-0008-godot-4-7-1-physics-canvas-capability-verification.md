# ADR-0008: Godot 4.7.1 Physics/Canvas Capability Verification

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的局部勘误：** Canvas transform 的 API 归属应为 `Viewport.get_canvas_transform()`、`CanvasLayer.get_final_transform()` 与 `CanvasItem.get_global_transform_with_canvas()`；不存在 `CanvasItem.get_final_transform()`。此仅为 API 名称勘误，探针结果与其余证据不变；指针时序、锁观察及入口名以 ADR-0015 为准。

## Date

2026-12-21

## Last Verified

2026-12-21 — 本机 Godot 4.7.1.stable.official.a13da4feb macOS headless 探针；11/11 scene exit0，原始 stdout/stderr 在 `docs/engine-reference/godot/probes/4.7.1/results.txt`。用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adrs-0001-0002-0003-0008`，选择“接受这 4 份 ADR 为 Accepted”）；lean 自查，未经专家代理复核。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode

## Summary

在隔离 HOME 的独立 Godot 4.7.1 工程里实测了固定物理时钟、Area2D 形状查询、PinJoint2D/RigidBody2D、Canvas 变换、JSON、InputEvent.device 和内置 2D 软体。结论：120 Hz `_physics_process` 的 delta 固定为 1/120；Area2D 的 intersect_shape/mask/exclude 工作但有“新增 Area 要等一个物理步”的约束；PinJoint2D 数值上是刚性的但仅是隔离 sanity，不是手感/生产绑定；Canvas 公式得到验证，禁止用 `get_screen_transform()` 来反算世界；Godot 内建 JSON 解析/写串都不满足 GDD D1/R11，必须做严格验证与自行 canonical writer；4.7.1 没有内建 2D 软体。未验证的真实设备、Web/Android、PBD 性能和长期稳定性仍是显式风险，不因探针 PASS 被消除。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1.stable.official.a13da4feb；macOS；headless；probe 工程 1080×1920 / override 540×960 / canvas_items / physics_ticks=120 |
| Domain | Physics clock/pause, Area2D picking, PinJoint2D/RigidBody2D, Canvas transforms, JSON, InputEvent, 2D soft body inventory |
| Knowledge Risk | 探针覆盖项：从 **HIGH(未测)** 降为 **已实测（仅限 probe 范围）**；真实设备、渲染/输入、Web/Android、PBD、碰撞响应仍 **HIGH/NOT ASSESSED** |
| References Consulted | `docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/probes/4.7.1/RESULTS.md`（全文）；`results.txt`；architecture.md Engine Knowledge Gap Summary |
| Post-Cutoff APIs Used | `PhysicsDirectSpaceState2D.intersect_shape`；`PinJoint2D.softness/node_a/node_b/global_position`；`Viewport.get_canvas_transform()`；`CanvasLayer.get_final_transform()`；`CanvasItem.get_global_transform_with_canvas()`；`JSON.new().parse`/`JSON.stringify`；`InputEvent.DEVICE_ID_*`；只用 4.7.1 实测 API |
| Verification Required | 上述仅为 headless macOS；真实窗口/触摸/鼠标事件传播、vsync/帧节奏、Web/Android、碰撞反馈、非零 softness、PBD 性能视觉，均需后续 ADR-0011/0012/0013 或硬件探针；不得把本 ADR 当作这些项已验证 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | 无（可与 0001–0007 并行；GDD/architecture 已授权探针） |
| **Enables** | ADR-0004（JSON D1/R11 严格实现）、ADR-0007（Canvas picking/聚焦）、ADR-0012（PBD 只能自定义表现层）、ADR-0013（平台限制）；实现可引用本证据 |
| **Blocks** | 把 Godot 内建 JSON 当作严格 GDD D1/R11；把内置 SoftBody2D 当作事实；用 get_screen_transform 反算世界；不测试真实平台就宣称跨平台 |
| **Ordering Note** | 建议在写 0004/0007 前读；探针 REST 证据为准，不以本摘要替代原始输出 |

## Context

### Problem Statement

架构的 Engine Knowledge Gap 列出：模型对 4.7.1 材龄有限，无法假定 `PinJoint2D`、`RigidBody2D`、`intersect_shape`、Canvas 变换、严格 JSON 或软体 API 的语义。若直接照旧原型/模型记忆写实现，可能在 120 Hz→60 Hz 逻辑、拾取与新增节点时序、屏幕坐标、关卡 JSON 严格性等方面走错。GDD 已经明确规定 D1（RFC 8259，拒注释/尾逗号）、R11（固定 key 序、2 空格缩进、最短数、单结尾 LF）、#4 的输入与坐标公式，这些都要求以引擎实际行为验证，而不是猜。

### Constraints

- 探针必须独立：不读 `godot/` 项目、不改用户编辑器工程数据、用隔离 HOME/XDG，脚本场景只作能力事实测试；生成物只证明 4.7.1 本机行为。
- 必须验证的是能力边界，不是手感/性能结论；未测项目不能写成 PASS。
- 探针可在隔离目录留在 `docs/engine-reference/godot/probes/4.7.1/`，其源文件、raw output、RESULTS.md 可重复；每次跑都用同一隔离脚本。

### Requirements

- 每条 API 结论都附具体实测数字/条件；失败要有替代/约束，不得“重试到通过”。
- 对于 GDD 所需语义，记录是 支持 / 不支持或需自建。
- 只把实际观察写进实现指南；不把 PBD 或真实设备写成已验证。

## Decision

### Architecture Diagram

```
Godot 4.7.1 probe (isolated project, headless macOS)
  probe_01 clock/pause       -> fixed delta 1/120; ALWAYS vs PAUSABLE frames
  probe_02* shape picking    -> Area layer1, circle45, mask1, exclude RID, 1-step registration
  probe_03 PinJoint2D        -> rigid-ish anchor gap <=0.52 px; release separates
  probe_04 RigidBody2D       -> gravity_scale/mass/sleep; space = GodotPhysics2D
  probe_05 Canvas            -> formula verified; get_screen_transform NOT world inverse
  probe_06/06b JSON          -> built-in accept invalid + stringify non-canonical
  probe_07 InputEvent.device -> 0 is valid; keyboard=16 mouse=32 emulation=-1
  probe_08 softbody inventory -> no 2D built-in
                         |
                         v
  ADR-0008 evidence -> constraints for 0001 clock, 0004 validator/writer, 0007 feedback/input, 0012 presentation only
```

### Key Interfaces

| 探针结论 | 对实现的硬约束（具体可测） |
|---|---|
| **时钟/pause** | 120 Hz physics 下 `_physics_process(delta)` delta=0.008333333=1/120；headless 不是实时节流（24 帧 146.5 ms ≈157 Hz）；headless 测试只用 `await physics_frame` 计数，不用挂钟秒。Tree pause：PAUSABLE 节点停、PROCESS_MODE_ALWAYS 仍走。逻辑 60 Hz 显式 accumulator（ADR-0001），不靠 Tree pause 的物理帧数当权威；暂停用显式状态。 |
| **Area2D 拾取** | Area2D/圆形 shape 在 layer1、mask1、圆半径 45；`intersect_shape`（collide_with_areas=true, bodies=false, exclude=[拖拽/自身RID]）baseline 1 hit；exclude→0、mask2→0。新 add_child 的 Area 下一个物理步后才有 1 hit（立即 ready 查询 0）。拾取放 `_physics_process`，在提交前做一次；提交后同帧不要依赖新碰撞体已注册。边界圆 90px 中心距算 hit（inclusive）；实际 #4 radius 按 GDD 的 0.45 格=45px。 |
| **PinJoint2D** | 两 RigidBody2D（mass1, gravity_scale0, damp0, collision0, sleep false）中点 joint，软度 `softness=0.0`，用 `joint.get_path_to(body)` 设 node_a/node_b；A/B 各距 joint 50px，初始 gap0。impulse 后 120 帧最大 gap 0.49–0.52px；release 后分开。仅数值 sanity，不证明碰撞/手感/多体结构。可用作后续表现适配的候选，但首个薄切片的权威下落/可达不依赖刚体或关节。 |
| **RigidBody2D** | 2D 空间状态是 GodotPhysics 2D（`DEFAULT`）；gravity_scale 0/1/2→位移 0/29.375/58.750（30帧），mass1 vs4 对 central impulse 的速度约 4:1，`sleeping/can_sleep` 可在运行时调整。精确接触、摩擦、堆叠、连接体碰撞、平台重演 NOT ASSESSED。不要用物理引擎结果决定 #8 的接触水时间/#3 的负载。 |
| **Canvas/输入** | 验证公式 `world = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position`。probe：world=(-160,-930) 与 `get_global_transform_with_canvas().origin=(180,130)` 一致；窗口 64→540 改后 canvas 变换/公式不变。`get_screen_transform().origin` 保持 visual=(180,130) 不含 0.5 内容缩放，**不能用它反算世界**。DragLayer 用最终变换；拖拽 ghost/命中用 `anchor_grid/snap_pose` 的 grid。 |
| **JSON D1/R11** | 4.7.1 的 `JSON.parse_string` 不严格：接受尾逗号、原始 newline/tab/CR 于字符串、前导零、1.、U+0001；重复键 last-wins；数字都是 float、超 2^53 丢精度、1e400→inf；字符串失败和合法 null 都返回 null。必须用严格 pre-validator/自有 parser；用 `JSON.new().parse(text)` 检查 err，且别靠复用对象残留状态。`JSON.stringify` 默认按字典序、把 3 写成 3.0、默认精度有损、无尾 LF、control 不转义，不能作 R11 canonical writer；R11 需要自写 serializer（固定顶层序，嵌套 sorted，2-space，LF/单尾 newline/BOM-free、最短 round-trip 数）。实现归 ADR-0004。 |
| **InputEvent.device** | device=0 是 ScreenTouch/ScreenDrag/Action/JoypadButton 的合法默认；不能以 0 当“未设置”。Keyboard=16、Mouse=32、Emulation=−1；project `emulate_touch_from_mouse=true`，若接受模拟检查用 DEVICE_ID_EMULATION。LT #4 只处理 ScreenTouch/ScreenDrag，不建鼠标双路径。真实触摸/鼠标传播、键盘焦点、焦点转移 NOT ASSESSED（见 ADR-0011）。 |
| **2D 软体** | ClassDB 只有 `SoftBody3D`；`PhysicsServer2D` 无 soft 方法，`SoftBody2D/PBD` 不存在。纯 GDScript PBD 可作自定义表现，但性能/视觉 NOT ASSESSED。首个薄切片不依赖 PBD，也不把柔顺拉伸当授权物理可视化；若 0012 后启用，只能作为观感、不能改写权威 load/fall。 |

### Implementation Guidelines

1. **时钟。** 所有权威倒计时用 `AttemptClock`（ADR-0001）的整数 subtick/tick；当 120 Hz host delta 到达，delta 由引擎固定为 1/120，仍按 600 单位 sub-tick accumulator 转成 60 Hz。测试以 awaited physics frame 数计；不得用 `Time.get_ticks_msec`/sleep 等待物理帧。引擎 pause 不替代 #10 的 RestoreState/#5 的 frozen 等业务规则。
2. **拾取。** #4 的 `on_pointer` 读取 `InputEventScreenTouch`/`InputEventScreenDrag` 的 index/position（首指），在 `_physics_process` 调 `intersect_shape` 或先建自己的层1圆面积。条件：CircleShape2D radius45 px=0.45 grid、collision_layer=1、collision_mask=1、`collide_with_areas=true,& bodies=false`、排除被拖 RID；∪ shape query 的 mask/layer 按 GDD。新增 Area 若存在，要等至少 1 physics step 后才探测；不要立即用且不要因空命中重试错位。副边界 touch（center距=2r）算 hit，所以不要用半开比较替代 GDD 的 distance≤radius。
3. **Canvas 与显示。** 读出视觉坐标时，绝不用 `get_screen_transform` 或鼠标 window 像素直接当 world；按已验证公式和输入到 viewport coordinates。可缓存 `canvas_transform.affine_inverse()` 的每帧值，但以结果为权威拾取/ghost 时每帧按 formula。屏幕显示/probe 的 headless window.size 变化不改变 1080×1920 viewport 逻辑。
4. **物理 node 的作用。** `RigidBody2D/PinJoint2D` 只在展示性角色需要时出现在表现层；设 `softness=0.0` 的硬铰不是物理真实感证明。权威 #8 接触水时间=g/h 公式、#3 负载/窗口纯整数，不得因 RigidBody 的位置/碰撞回调而改写。PBD 只可经 ADR-0012 的适配器，性能预算未测前不进入核心路径。
5. **JSON。** 禁止仅用 `JSON.parse_string` 判 D1，也禁止用 `JSON.stringify` 生成 R11 输出。实现 strict pre-scan（或自研严格 parser）并测试 D1 反例（尾逗号、注释、raw controls、leading zeros、1.、重复键等）与 R11 黄金 bytes。用 `JSON.new().parse`+err 检查；不要用 null 判失败。BOM 在 GDD 中要求剥离，内置解析器会拒，须在入口先处理（ADR-0004）。
6. **探针复用。** 只把 `docs/engine-reference/godot/probes/4.7.1/results.txt`/`RESULTS.md` 中观察到的事实引用为证据；新版本或平台先重跑，不把旧结果跨版本/跨平台外推。probe 目录独立且不改 user project；生成 .uid 保留不手编。
7. **未验证就标不验证。** PBD 性能/视觉、真实输入、窗口节奏、碰撞响应/多体关节、Android/Web 存储或导出，都不在本 ADR 的 PASS 集内；必须进对应 ADR 的 gap/HIGH 或 NOT ASSESSED，不用“顺手”默认已过。

## Alternatives Considered

1. **依赖 Godot JSON.parse_string/stringify 做严格 D1/R11。** Measured FAIL：接受 invalid RFC 8259、stringify 非 canonical。Rejected；必须 strict validator + 自写 canonical writer（ADR-0004）。
2. **用 PinJoint2D/RigidBody2D 当权威负载与下落。** Pros：已有 API、能动。Cons：负载/窗口/触碰水时间是 GDD 互不相同的算术/固定 tick；物理结果未定、不可保证一致，探针也未证明碰撞/手感。Rejected；仅可选表现层。
3. **用 get_screen_transform 或 window/鼠标像素求 anchor_grid。** Measured：不包含内容缩放/不同 headless window 值；会与 1080×1920 viewport 公式不一致。Rejected；按 0003 坐标链和本 formula。
4. **PBD 是 Godot 内建 2D 软体，直接开开关。** 实测没有 SoftBody2D/PhysicsServer2D 软体 API。Rejected；要 PBD 需自定义 GDScript，性能视觉尚未评估（0012）。
5. **用系统时钟让 headless 测试“等 3.5 秒”。** Headless 不实时节流（157–183 Hz），真实设备也不同；会不稳定。Rejected；用显式 clock/tick 与 frame count。
6. **把探针 PASS 当作所有平台已验证。** macOS headless 范围之外都没有测；会掩盖风险。Rejected；平台另立 ADR-0013。

## Consequences

### Positive

- 有原始 stdout/stderr 与可重复脚本；把高风险 API 测成可引用的具体事实。
- 提前排除 JSON 内建直接满足 GDD 的假设，避免 D1/R11 之后返工；同一定时/坐标/拾取约束可变成自动测试。
- 2D 软体没有内建这一事实可避免无意识依赖；首个切片可先用纯数学/表现最小集。

### Negative

- 要自写严格 JSON 验证/canonical writer，ADR-0004 工作量和测试增加。
- PinJoint2D 只是数值小测；若之后要用它做真实软铰观感，仍需独立性能/手感/碰撞验证。
- Headless 实测不等于真实设备；部分输入/平台/渲染风险推迟到后续 ADR，短期有不确定性。

## Risks

| 风险 | 等级 | 缓解/验证 |
|---|---|---|
| 探针只是 macOS headless；真实触摸/渲染不保真 | 高 | ADR-0011/0013 和实际设备测试；explicitly NOT ASSESSED |
| 内置 JSON 被误当 strict / canonical | 高 | ADR-0004 的 strict prevalidator + 自写 writer + 黄金字节/D1 反例测试 |
| 新增 Area 注册延迟导致 first pick 失败 | 高 | 物理步后 pick；headless 测试先用 step；不要在 ready 直接判定 |
| 用错 Canvas 反算导致错位 | 高 | 只按 0003+本 formula；窗口 content-scale 测试；不用 get_screen_transform |
| PinJoint2D 多体/碰撞不可靠（未测） | 高 | 不以物理决定权威；生产物理观感需独立场景验证 |
| 把 PBD 当内建/已验证 | 高 | 记 NOT ASSESSED；0012 前不启用；首个切片不用 |
| input.device=0 被当未设置而误拒 | 中 | 用 event 类型+DEVICE_ID_* 常量；模拟 device=0/-1 边界测 |

## GDD Requirements Addressed

| GDD / TR 族 | 本 ADR 覆盖的条款 |
|---|---|
| #1 scene-and-level-structure / TR-scene-level-NNN | §5 屏幕/相机 transform、viewport/坐标、拾取区域几何 |
| #4 drag-and-snap / TR-drag-snap-NNN | input ScreenTouch/ScreenDrag、pick radius、Canvas/坐标边界、is_legal 早判 |
| #6 level-data-and-validation / TR-level-data-NNN | D1 strict RFC 8259；R11 canonical writer 的引擎事实约束 |
| #3 load-solver / TR-load-solver-NNN | 固定时钟/整数时长与确定性；不依赖物理/rendering |
| #8 chain-break-and-fall / TR-chain-fall-NNN | g/t_fall 纯解析、不交 RigidBody take-over；PBD FX 未评估 |
| #13 hud-and-results / TR-hud-results-NNN | 屏幕空间/显示缩放边界、输入 route 由表现层处理 |

## Performance Implications

- 本探针未给 production 性能预算；仅记录 headless 非实时节流，不能引用作 throughput 证据。
- #3 的 2 ms/50µs 等预算由 ADR-0012 另测；JSON 验证耗时、canonical writer、PBD（若用）同样未测。
- 拾取仅证明了 small shape查询正确性（one Area），没有测量 N 面积查询/多指成本；H5/Android 目标需再测。

## Migration Plan

- 探针文件已在 `docs/engine-reference/godot/probes/4.7.1/` 独立存在，包含 `run.sh`、原始结果、RESULTS.md 与 11 个 scene；保留作为复现证据。它们不是 `godot/` 项目代码，不合并进主场景。
- 生产实现按 ADR-0004 自研 strict parser/writer；薄切片先不用 PBD、不用真实 RigidBody 做权威判据。若以后把 PinJoint2D 作为表现，提取 0007/0012 的适配器并重新跑端到端测试。
- 任何版本升级重跑 `run.sh` 并存新日期目录；旧结果仅适用于 4.7.1。

## Validation Criteria

1. **AC-8.1** 用隔离 HOME/XDG 的 `run.sh` 跑完：4.7.1 版本一致且 11/11 scene exit0；results.txt 保留原始 stdout/stderr；重复运行语义稳定（headless 不按实时节流）。
2. **AC-8.2** 120 Hz physics delta 固定 1/120；headless 不依赖挂钟；tree pause 下 PAUSABLE/ALWAYS 计数如记录；逻辑 60Hz 用已有 accumulator 单测。
3. **AC-8.3** Area 层1/圆45/mask1 查询 baseline1、exclude0、mask2 0；新 add_child Area 要等到 physics step 才1；边界接触按距离≤半径。
4. **AC-8.4** Canvas：按 formula 的 world(-160,-930)/visual(180,130) 成立；设置 window size 后 formula 不变；get_screen_transform 不被使用（grep/测试）。
5. **AC-8.5** D1 反例中至少尾逗号、注释、raw newline/tab/CR、leading zero、1.、raw U+0001、重复键均被 production validator 拒绝；合法 null 可解析；R11 serializer 的固定 top key 序/嵌套 sorted/最短数/2-space/LF 单尾换行逐 bytes golden 一致，幂等。
6. **AC-8.6** InputEvent.device=0 被当合法非 sentinel；ScreenTouch/ScreenDrag only；DEVICE_ID_EMULATION 常量用法有测试；真实设备传播仍未验证时明记 NOT ASSESSED。
7. **AC-8.7** ClassDB/PhysicsServer2D listing 无 2D built-in softbody；薄切片 grep 无依赖；任何 PBD/表现实验会标 NOT ASSESSED 直到 0012 有自己的性能验收。
8. **AC-8.8** 所有 ADR/状态文档都没有把本探针范围写成全平台或手感已 PASS。

## Related

`docs/engine-reference/godot/probes/4.7.1/RESULTS.md`、`docs/engine-reference/godot/probes/4.7.1/results.txt`、`docs/engine-reference/godot/probes/4.7.1/run.sh`；`docs/engine-reference/godot/VERSION.md`；`docs/architecture/architecture.md` §Engine Knowledge Gap Summary；ADR-0001、ADR-0003、ADR-0004、ADR-0007、ADR-0011、ADR-0012、ADR-0013。
