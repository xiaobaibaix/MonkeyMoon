# src/game — Monkey Moon 方块原型（正式工程位置）

## 场景
`board.tscn` 是当前默认启动场景（`project.godot: run/main_scene`）。
根节点 `ShapesBoard`（`board.gd`）。Ground、7 个枝上挂点、5 个猴块、UI 都在场景里摆好；挂接时的 PinJoint2D 运行时创建。
方块外形与内部杆网由 `piece.gd` 的 PBD 节点求解并绘制，碰撞多边形同一帧取这些节点；铰点连线在 `board.gd::_draw()`。

## 文件
| 文件 | 作用 |
|---|---|
| `board.tscn` / `board.gd` | 主场景：吸附、连接、承重、胜负 |
| `piece.gd` | 猴块：格子、锚点、真软体节点/PBD 约束、随形变碰撞多边形与受力着色；`显示杆网` 只是叠加绘制 |
| `lattice.gd` | 桁架网格生成 + 线弹性静力旧解（拓扑与初始应力参考；运行时形变由 `piece.gd` 的 PBD 每 1/60 秒推进） |
| `tuning_panel.tscn` / `tuning_panel.gd` | 运行时物理调参面板：19 条滑杆、`对象`下拉（全部 / 单块）；只做绑定，静态控件在场景里 |
| `tuning_row.tscn` / `tuning_row.gd` | 一行滑杆（参数名 + HSlider + 数值标签）；`value_changed` 把新值写回 Board/Piece |
| `test_board.gd` / `test_settle.gd` / `test_stress.gd` / `test_attach_perf.gd` / `test_joint.gd` / `test_hang.gd` / `test_contact_wake.gd` / `test_sleep_state.gd` / `test_tuning_ui.gd` / `test_soft_body.gd` | headless 断言（`test_joint` 覆盖铰接唤醒、睡后再挂块唤醒整链、锚点索引、旋转重叠、软度与弹簧轴间隙；`test_settle` 要求先真的摆、后自然入睡；`test_hang` 要求单块 L 会垂落到 8.1° 平衡角；`test_contact_wake` 要求入睡的 L 被落下的 X 撞到后唤醒、摆动、再入睡；`test_sleep_state` 直接断言“窗口内漂移 1° 就清零、按 delta 秒累计才睡”，防止退回固定帧数；`test_tuning_ui` 覆盖 19 个滑杆的真实写回、目标只改单块/全部、取整、显示和 F1/按钮开关；`test_soft_body` 要求挂载后节点位移 >4 px、主节点与夹具节点漂移 <0.01 px、碰撞多边形和格子绘制逐点跟随同一批变形节点） |

> 从仓库根运行时，Godot 的 `--path` 要指向 `godot/`；用编辑器打开也选 `godot/` 目录。

## 运行
```bash
Godot --path . res://src/game/board.tscn
```

## 测试
```bash
for t in test_board test_settle test_stress test_attach_perf test_joint test_hang test_contact_wake test_sleep_state test_tuning_ui test_soft_body; do
  Godot --headless --path . --script res://src/game/$t.gd
done
```

## 可调参数（运行时面板 + Inspector）
- 运行时调参：F1 或右上角“调参 (F1)”按钮展开/收起 `TuningPanel`。19 条滑杆覆盖下面的物理参数；`对象` 下拉可选“全部 5 只”或单只块（块专属：重力倍数、摩擦、网格细度、抗拉刚度、迭代次数、屈服轴力），其余是 Board 全局项。滑杆即时写回并 `wake_all()` 让睡着的链重新观察；抗拉刚度标签以“百万”显示、写回仍是原值。控件全部静态放在 `tuning_panel.tscn` / `tuning_row.tscn`，脚本只绑定。
- 根节点 `board.gd`：`吸附半径`、`树枝吸附半径`、`猴子吸附半径`、`铰点软度`（默认 2.0，块间 PinJoint 的弹簧轴软度；0=硬铰会被碰撞顶死，越大越软；树枝挂点始终 0）、`显示受力框架`
- 猴块 `piece.gd`：`重力倍数`、`线性阻尼`、`角阻尼`、`摩擦`；受力框架 `显示杆网`（只是叠加绘制）、`网格细度`（默认 2，下限 2 让挂点落在真实节点上）、`抗拉刚度`（默认 12e6，每轮修正比例 `0.3×EA/4e6`，上限 1）、`迭代次数`（默认 6）、`屈服轴力`（默认 4，应力比用 `SOFT_STRESS_SCALE=200000` 换算）
- 真软体框架：`lattice.gd` 生成三角杆网；`piece.gd` 在刚体局部系里以固定 60Hz 的 PBD 推进节点（重力随刚体旋转，速度乘线性阻尼），每步用当前位置重算杆应变与应力色泽。写入的 `CollisionPolygon2D.polygon` 和 `_draw()` 的格子角逐点都取 `lattice_nodes`，所以受载时画出来的格子与碰撞轮廓一起变形。used 挂点焊到最近的真实节点（挂接时钉住其本地坐标），并钉住一个 >12px 的邻居当夹具（单点钉住是机构，框体会整体绕挂点转）。取挂点请用 `anchor_world()`，不要拿 `off` 自己旋转。
- 质心：`piece.gd` `_ready()` 里按格心平均设 `center_of_mass_mode = CUSTOM`、`center_of_mass`（Godot 4.7 的 AUTO 质心对 CollisionPolygon2D 恒为 (0,0)，不对称的 L/W 会没有重力力矩、一直竖挂）；
- 静置休眠是状态判据，不是固定倒计时：`board.gd` 顶部 `静置线速度 12`、`静置角速度 0.5` 只是入口（两者都低才进入候选）；`静置时长 1.0` 秒按 `delta` 累计（和物理帧率无关）。窗口内的起点到当前若原点位移 > `静置位移 1.5` px 或转角 > `静置转角 0.5°`，或任何一帧速度超标，都会清零重计（`quiet_time/quiet_pos/quiet_rot`）。软体自身的最大节点速度（`soft_motion`）也作为入口条件。相互连接的醒块只有整条链都连续达标，才由 `_component_all_ready` 一起睡眠（否则先睡的会被仍醒着的 PinJoint 伙伴拽醒）；等待伙伴时 `quiet_time` 停在门槛不清零，所以不要恢复“到点就每帧清零”或单块先睡。挂接/碰撞经 `_wake_component` 唤醒整条链并重新起算；睡着后跳过其物理循环，直到被唤醒。不要把候选窗口缩到 0.5s 或改回按帧数。
- 碰撞唤醒：带 PinJoint 的 sleeping 块被撞时 Godot 不会自动唤醒；`board.gd` `_ready()` 给每块开 `contact_monitor`/`max_contacts_reported=4` 并连 `body_entered` → `_on_piece_body_entered`，醒着的一方进接触就 `_wake_component(睡着的被撞块)`（`test_contact_wake` 回归）
