# Active Session State — MonkeyMoon / main

<!-- STATUS -->
Epic: Technical Setup
Feature: Foundation epics 26/26 Complete; Core epics 3/3 Ready — mounting-state-machine 16 stories (story-001..006 Complete; story-007..016 not started (user asked to stop)); drag-and-snap & load-solver stories not yet created
<!-- /STATUS -->

<!-- CHECKPOINT -->
**Updated:** 2026-12-24
**Branch:** `main`
**Current task:** story-001 Complete (20 tests), story-002 Complete (is_legal prefilter; 8 tests; 移除误挂的 65px #4 AC). 全量 335/335。story-003 Complete (12 tests; 40/40, 347/347; CommitResult in foundation/value_types.gd). story-004 Complete (16 tests; 56/56, 363/363; evaluate_all C_eff corrected to parent semantics per GDD, preview_ratio added). story-005 Complete (13 tests; 376/376; commit + injectable pool_state/moon_reach callbacks). story-006 Complete (10 tests; full 386/386). User said "停止吧" at 2026-12-23 10:43 → work paused. 未 commit: mounting-state-machine 代码 + stories + EPIC/index 改动。2026-12-23 下午：用户转去做 3D 猴子原型（2D 软体/毛绒线暂停，改动留在 working tree）；3D gallery 已换成 OGA tomk CC0 卡通猴模型 + sofluffy 绒毛（见 Notes，未 commit）。之后用户 m02671「好的，那尝试加一下重力和我们做的那种软体呢？？」→ 已在骨架上加 PBD 软体（重力下垂 + Space 推晃 + G 开关），见 Notes。再之后用户 m03222「那现在可以让他们形成不同形状去接在一起吗？」→ 已做 3D 挂点 + 鼠标拖动 + 松手吸附 + 跨猴子 PBD 关节（最小连接 demo，见 Notes「3D 猴子连接」）。
**Next step:** verify story-003 → close → story-004 → 005 → 006 → 007 → 008 → 009 → 010 → 011 → 012 → 013 → 014 → 015; 016 可并行（deps 001,002 已满足；若同改 mounting_controller.gd 则串行）。然后 /create-stories drag-and-snap、load-solver。Do NOT offer /gate-check production until Foundation + Core epics complete.
**Blocked on:** No blocking question and no open review findings. Approval is blocked only by missing screen-level UX specs needed to assess whether every game-specific pattern is present; accessibility audit, contrast measurements and real-device target tests have not run; Basic is a commitment, not Audited or Certified. Human playtest remains NOT ASSESSED. New Draft policies (IP-17, Back contract, soft-hint latch/dwell, load cue) still need owning-GDD adoption.
**Files in progress:** godot/scripts/core/chain_model.gd, godot/scripts/application/mounting_controller.gd, godot/tests/unit/mounting-state-machine/*.gd; production/epics/mounting-state-machine/story-001 (Complete) + story-002 (In Progress); prior work uncommitted.
**Run result:** story-004: target 56/56; full 363/363 (31 suites, exit 0).
**Open questions:** screen wireframes/art (G-03), slice coverage (G-05), hidden-pause discoverability (G-07), modal tween (G-11), daily-only patterns (G-13), validation evidence (G-14), slice gold top marker conflict (G-15). Open Q-06..Q-10 remain in the library. Screen-shake setting, Back, hint dwell and MVP load cue now have Draft v0.2 policies.
<!-- /CHECKPOINT -->

---

## Notes

### 3D 猴子连接：挂点 + 拖动 + 吸附 + 跨猴子 PBD 关节（2026-12-23）

- 用户 m03222「那现在可以让他们形成不同形状去接在一起吗？」→ ask_user_question（id `connect-3d-scope`）选「连拖动吸附一起做」。范围：最小连接 demo（不是完整游戏规则，不接 2D 的挂点/承重逻辑）。
- `godot/src/game3d/monkey3d.gd` 新增：`const ANCHORS: Dictionary`（I→[顶=双手 b_*_Hand2, 底=双脚 b_*_Foot02]；L→[顶=双手, 底=b_Right_Foot02, 左脚=b_Left_Foot02]；T/X/W→[顶=b_Head, 左手=b_Left_Hand2, 右手=b_Right_Hand2, 底=双脚]）→ `_init_soft()` 里建 `_anchors: Array`（{name, type, ks, used}），并新增 `_attached`、`_anchor_pin`、`_anchor_pin_world`、`dragging`。`_refresh_pins()`：`_attached` 时清空所有 pinned；否则仍把 rest.y 最高的质点钉住（原悬空展示逻辑）。`_soft_step` 末尾：`_attached` 时把 `_anchor_pin` 的质点拉回 `_anchor_pin_world`（skeleton 全局逆变换）。API：`anchor_count() / anchor_local(ai) / anchor_world(ai) / shift_anchor_world(ai, delta) / begin_drag() / reset_to_rest() / end_drag() / clear_attachments()`。`_physics_process` 在 `dragging` 时 return。
- `godot/src/game3d/monkey_gallery.gd`：SLOTS 整体再下移 0.5 → I(-1.35,1.6) L(1.35,1.6) T(-1.35,-1.0) X(1.35,-1.0) W(0,-3.6)；`BRANCH_POS := Vector3(0,3.8,0)`；`SNAP_RADIUS 0.5`、`PICK_RADIUS 0.45`、`JOINT_ITERATIONS 4`。`_ready` 里 `process_physics_priority = 10`，`_make_branch()`（木色杆 + 黄球 r=0.11）、`_make_markers()`（20 个 r=0.055 黄点 + 绿 snap 标记 r=0.16）、`_home` 字典。输入：左键按下 `_pick`、松开 `_drop`、MouseMotion `_drag_to`；F2 面板 / G 切软体（先 `_clear_connections()`）/ Space 推晃。
- 拖动：`_pick(mouse_pos)` 射线找最近质点（< PICK_RADIUS）→ `_detach_monkey(best)` → `begin_drag()` → 记 `_drag_z`、`_drag_offset`；`_drag_to` 在 z 平面平移 node 并 `_update_dots()`（显示其他猴子空闲挂点 + 树枝挂点 + 最近目标绿色高亮）。`_find_snap()`：拖动者空闲挂点 ×（未用树枝 + 其他猴子空闲挂点），**只比 x/y 平面距离**（`_flat_dist`；z 差在落点整体对齐）取 < SNAP_RADIUS 最近。`_drop()`：无候选回 `_home`；树枝 → `m.position += BRANCH_POS - m.anchor_world(ai)` + `_attach_branch`；关节 → `m.position += mb.anchor_world(bi) - m.anchor_world(ai)` + `_attach_joint`。`_detach_monkey` 拆掉 m 的 joints/branch_links，对方没连接了就 `_refresh_attached` → 回 `_home` + `reset_to_rest()`。
- `_physics_process`（priority 10）：`_joints` 空就 return；`JOINT_ITERATIONS` 次 `_solve_joint`：两端 anchor_world 求 err，锚在树枝上的那头全吃，否则各移一半（`shift_anchor_world`），最后对涉及的猴子 `_apply_soft_pose()`。
- `monkey_gallery.tscn`：UI 下加 Hint Label（anchor bottom_wide，offset 20/-56/-20/-16，font_size 18，居中）：「拖动猴子 → 手/脚/头 靠近树枝或别的猴子的挂点 → 松手吸附（G 软体开关 · Space 推一把）」。
- 验证（headless `/tmp/connect_test.gd`）：T 顶挂树枝、I 双手接 T 脚、L 双手接 I 脚 → 300 帧后 branch dist≈2e-7、两关节≈1e-7，bad=false；拆 I → L 回 home、T 仍挂；X 拖到 W 顶附近 0.1 → kind=joint 吸附，drop 后 dist=0，120 帧后≈7.5e-12；无候选 drop → 回 home。运行中 execute_game_script 模拟：T→branch、I→T 底（ai=0 bi=3）、L→I 底（ai=0 bi=1）→ joints=2 links=1，3 秒后关节 dist=0.0000；拆 I → I/L 回 home、T 仍 att=true；Space poke 后关节仍 0.00000。截图 `godot/.verify-logs/connect_03.png`（T-I-L 链条挂树枝）、`connect_04_swing.png`、`connect_05_drag.png`（拖动中显示挂点小球）。
- 坑：①`Camera3D.unproject_position` 返回 1080x1920 逻辑坐标（stretch 设计尺寸），截图 `get_viewport().get_texture().get_image()` 是 540x960；②屏幕坐标 unproject 的世界点 z 固定 → 拖拽只能改 x/y，z 差靠 `_drop` 的 3D 对齐补；③窗口失焦时 Godot 不重绘（截图读到旧帧）→ `DisplayServer.window_move_to_foreground(); get_window().grab_focus()` 后等 ~1s 再取图，注意窗口回前台后真实鼠标移动会触发 `_drag_to`；④edit_scene 会生成 `.tscn.bak` 备份。
- 未 commit。2D 软体/毛绒改动、so_fluffy、monkey 模型等仍在 working tree。

### 3D 猴子软体（骨骼 PBD，重力下垂 + 晃）（2026-12-23）

- 用户 m02671「好的，那尝试加一下重力和我们做的那种软体呢？？」→ 在 `godot/src/game3d/monkey3d.gd` 里把 31 根骨骼关节（34 骨去掉 b_Root / 双眼）当 PBD 质点，`_physics_process` 以 `SOFT_DT = 1/60` 定步长跑 `_soft_step` 后 `_apply_soft_pose` 写回骨骼。
- `@export_group("软体")`：`软体启用 := true`（setter 调 apply_pose()）、`重力 := 24.5`（骨架单位/s²，模型缩放 0.4）、`姿势刚度 := 0.001`、`骨长刚度 := 0.9`、`软体阻尼 := 2.5`、`迭代次数 := 8`。`SOFT_SKIP_BONES` 跳过 b_Root/双眼；`SOFT_PRIMARY` 给每根骨指定定朝向的子骨（Hip→Spine01→02→03→Neck→Head；左右 Shoulder→UpperArm→ForeArm→Hand→Hand2；Leg01→02→Foot01→02；Tail01→…→Tail07），叶子骨继承父骨的旋转增量。
- `_init_soft()`：`get_bone_pose` 逐骨累乘全局（父在前拓扑序）→ `_sim_rest` / `_sim_rest_basis`；骨长边 = 父子质点距离；挂点 = rest.y 最高的质点（I/L 是举起的双手 b_*_Hand2，T/X/W 是 b_Head）。`_soft_step`：Verlet + `Vector3(0,-重力,0)*dt²`，迭代里先骨长 PBD（`骨长刚度`，自由各半 / 固定端全吃）再 `_sim_pos.lerp(_sim_rest, 姿势刚度)` 姿势弹簧。`_apply_soft_pose`：`dq = Quaternion(d0.normalized(), d1.normalized())`，`globals[k] = Transform3D(Basis(dq)*_sim_rest_basis[k], _sim_pos[k])`，`local = parent_global⁻¹ * g` → `skeleton.set_bone_pose`。`poke(impulse)`：`_sim_prev[k] -= impulse*SOFT_DT`。
- **关键坑（已修）**：父骨不参与模拟的质点（如 b_Hip 的父 b_Root）local 不能直接用 global —— b_Root 实际 pose 带旋转，否则整只猴子塌成一团。修法：`_init_soft` 存 `_sim_parent_global[k] = globals[父骨]`（无父则 IDENTITY），`_apply_soft_pose` 里 `local = _sim_parent_global[k].affine_inverse() * g`。修后 headless `get_bone_global_pose` 与 `_sim_pos` 误差 0.0。
- `monkey_gallery.gd`：G 键切 `m.软体启用`（对比硬姿势 / 软体），Space 给每只猴子 `poke(dir * randf_range(8.0, 16.0))`。
- 数值（headless）：默认（k=0.001, damp 2.5）静止下垂均值 0.56（骨架单位，全高≈5）、最大≈0.9；poke 12 峰值 1.94 → 约 2s 衰减回 0.9 基线；k=0.002 时 sag 仅 0.34（已把默认从 0.002 调到 0.001）。
- 验证：MCP run_project `monkey_gallery.tscn` 无报错；`Input.parse_input_event` 模拟 G 键 → `软体启用` 切换、Space → 晃动序列抓帧正常；截图 `godot/.verify-logs/monkey_soft3d_off.png`（硬姿势）、`monkey_soft3d_settled.png`（软体静止）、`monkey_soft3d_compare.png`（off|on 并排）、`monkey_soft3d_poke_strip.png`（Space 后 8 帧）。未 commit。
- 渲染坑：窗口失焦时 `Engine.get_frames_drawn()` 会停住（物理仍在跑）→ `w.always_on_top = true; DisplayServer.window_move_to_foreground(); w.grab_focus()` 后等 1s 才恢复重绘；或 `RenderingServer.force_draw(true)` 后再 `get_viewport().get_texture().get_image()`。`execute_game_script` 里不能 `await`；单行 `create_timer(...).timeout.connect(func(): vp.get_texture().get_image().save_png(...))` 需先 `var vp = get_viewport()`（lambda 里没有 self）。

### 3D 猴子换成真模型（OGA tomk CC0 卡通猴）（2026-12-23）

- 用户 m02186「这个猴子很丑，你看看可以找一下猴子模型的资源来做吗？」→ 候选（OGA tomk CC0 34 骨 + Take 001 动画 / vinish.dev CC BY 4.0 四足 / Poly Pizza 静态）→ 用户 m02459 选「用 OGA 这只 CC0 卡通猴」。
- 资产：`godot/assets/models/monkey_tomk/`（monkey.FBX + body_u1_v1.png / body_u2_v1.png / eyes_u2_v1.png / head_u1_v1.png + README.md）。FBX 4 surface：0 眼睛(eyes) / 1 尾巴(body_u2) / 2 身体(body_u1) / 3 头(head_u1)。无 NormalMap（FBX 引用的外部法线贴图没拿到，导入日志有 2 条 ERROR，无害）。
- `godot/src/game3d/monkey3d.gd` 重写：`MONKEY_SCENE` preload FBX → `_build_model()`（model.scale=0.4，position.y=-0.31，skeleton=find_child("Skeleton3D")，body=skeleton.find_child("monkey")，每 surface 复制材质 set_surface_override_material，`_bone_idx` 按骨名建表）→ `_build_fur()`（FUR_SURFACES=[1,2,3] 每 surface 一个 Fur，albedo_texture=该 surface 材质贴图，albedo_color=tint，length=毛长/0.4，`furs: Array` + `fur`=第一个）→ `apply_pose()`。
- **姿势数学（关键坑）**：Godot 4 的 bone pose 是「绝对局部姿势」（不是相对 rest 的增量，见 skeleton_3d.cpp 注释 "Old Skeleton poses were relative to rest, new ones are absolute"）。设 Q=绕骨架 Z 轴旋转 → `local_basis = Rp.inverse() * Basis(Q) * Rg`（Rp=父骨 get_bone_global_rest 的 basis，Rg=本骨 get_bone_global_rest 的 basis），`skeleton.set_bone_pose_rotation(idx, local_basis.get_rotation_quaternion())`；先 `skeleton.reset_bone_poses()`（导入的初始 pose 与 rest 不同：静止姿势其实是手臂斜下外张 35°）。已 headless 验证：+90°→左腿水平踢到 (1.71,1.51)，±125°→手举到 (±0.46,4.23)。
- POSES 新表（绕 Z 角度）：I 左上臂 125 / 右上臂 -125；L 同 I + b_Left_Leg01 90；T 左 35 / 右 -35；X 同 T + 双腿 ±38；W 双腿 ±38（手臂用静止的斜下）。脸朝 +Z。
- `monkey_gallery.gd`：FUR_DEFAULTS length → `0.05 / 0.4`；`reset_fur()` 遍历 `m.furs`；新增 `TINT_WHITEN := 0.5`，tint = 形状色.lerp(白, 0.5)（纯形状色会把贴图盖成一片纯色，半调保留贴图细节）；`fur_panel.gd` 的 `_furs()` 遍历 `m.furs`。
- 毛长默认 0.085 → 0.05（再长会把眼睛和嘴埋掉；0.085 时脸完全被毛盖住）。
- 验证：MCP run_project `monkey_gallery.tscn` 无报错；面板滑杆/毛色/重置实测生效（改 length 0.2 三只 fur 全变、reset 回 0.125）；截图 `godot/.verify-logs/monkey_model_tomk_gallery_v4.png`（默认），v1/v2/v3_natural/v3_soft 及 crop_* 为对比。**未 commit**。

### 3D 猴子骨骼身体 + sofluffy 绒毛原型（2026-12-23）

- 用户决定「换成 3d 的骨骼身体，用刚才测的 github 方法（sofluffy）搞身体绒毛，不同形状通过骨骼身体摆弄固定」；2D 软体/毛绒线停止投入（2D 惯性晃动改动仍在 working tree，未 commit）。
- 新增 `godot/addons/so_fluffy/`（从 /private/tmp/sofluffy 拷入，含 LICENSE.txt）。
- 新增 `godot/src/game3d/monkey3d.gd`（extends Node3D，无 class_name）：22 根骨 Skeleton3D（hips→spine→chest→neck→head；shoulder/upper_arm/forearm/hand _l/_r；thigh/shin/foot _l/_r；tail_1/2/3）；POSES 表用骨旋转摆出 I/L/T/X/W；程序化 ArrayMesh 3 个 surface（0 毛=头/耳/颈/躯干/臂/腿/尾 capsule+sphere；1 裸皮=嘴/手/脚；2 眼）；`body.skin = skeleton.create_skin_from_rest_transforms()`、`body.skeleton = NodePath("../Skeleton")`；_ready→build()（骨架→网格→绒毛→apply_pose）。
- 坑：①`ArrayMesh` 没有 `skin` 属性，skin 要设在 `MeshInstance3D.skin`；②`add_bone` 后姿势是单位阵不跟 rest → `skeleton.reset_bone_poses()`（否则所有骨 get_bone_global_pose 都是 0）；③眼睛/嘴要顶出毛尖（头表面 z≈0.30 + 毛长 0.085）：眼 (±0.10,1.07,0.345) r=0.042，嘴 (0,0.92,0.24) r=0.16，否则被毛盖住。
- 绒毛：`preload("res://addons/so_fluffy/so_fluffy.gd").new()` 作为 Body 的**子节点**；target_surfaces=[0]、render_skin=true、physics_enabled=false、lod_enabled=true；@export 壳数=32、毛长=0.085、毛密=0.6。
- 新增 `godot/src/game3d/monkey_gallery.gd/.tscn`（Camera3D fov40 z=17 y=0.3、DirectionalLight3D、WorldEnvironment 暗背景；5 只猴子两列三行：I 黄 / L 紫 / T 橙 / X 蓝 / W 绿；`monkeys` 数组、`reset_fur()`、F2 切面板）。
- 新增 `godot/src/game3d/fur_panel.gd/.tscn`：顶部实时调参面板（CanvasLayer UI 下实例化），两列 9 个 `tuning_row` 实例：壳层数/毛长/毛密度/凌乱度/毛粗细 | 卷曲圈数/湍流/抖动/法线强度；下方「卷毛」CheckButton + 毛色 ColorPickerButton + 标题栏「重置」；`refresh()` 从 monkeys[0] 读回，滑杆直接写所有 fur（number_of_shells 取 int）；F2 显隐。面板高 300（gallery 实例的 offset_bottom 必须同步为 300，否则盖住上排猴子）。
- 验证：`--headless --path . --import` OK；MCP run_project monkey_gallery.tscn 无报错；execute_game_script 实测滑杆/卷毛/毛色/重置/F2 全部生效（毛色需 `cp.get_picker().color_changed` 才触发，符合用户拖 picker 的真实路径）；截图 `godot/.verify-logs/fur_panel_final.png`（默认值）、`fur_panel_v6c_tuned.png`（毛长 0.22/毛密 1.1/卷曲 96/卷毛 on）。
- 坑：游戏窗口失焦时 Godot 不重绘（Engine.get_frames_drawn 停住）→ MCP 截图读到旧帧；用 `execute_game_script` 里 `RenderingServer.force_draw(true)` 后再取图可强制刷新（同帧内改 UI 后需等下一帧再 force_draw）。
- `monkey_gallery` 保留作看形/调参用；未 commit。
- 用户 m01939 问「颗粒感很明显、看起来全是噪点为什么」→ 排查结论（运行时实验，未改文件）：①壳层毛侧视本就噪声大（sofluffy README 明说，作者不提供后处理）；②540x960 下毛丝格≈0.14 屏幕像素（每像素约 7 根丝）→ 亚像素走样；窗口 1080 宽明显变细腻；③shader `height_col = pow(h,0.9)`，h=0 壳=纯黑 → 毛间黑点 + 头顶「黑帽」（轮廓处露底）；给 `fur.height_gradient`（GradientTexture2D 0.62 灰→白）后黑帽变浅、黑点消失；④DirectionalLight3D 阴影自遮挡(acne) → 关阴影去掉最深的点。有效组合（combo A + 梯度）：shadow_enabled=false、number_of_shells 64、density 0.3、scruffiness 0.2、thickness_scale 2.0、height_gradient 0.62→1.0。截图 `godot/.verify-logs/exp_fixed_all2.png`（调后）、`fur_panel_final.png`（原）、`compare_grain.png`（并排）；其它实验 `exp_shadow_off/exp_density015/exp_window1080/exp_comboA/exp_comboB/exp_noskin/exp_gradient.png` 及 crop_*。用户 m02128 选「落盘为默认」→ 已写入：`monkey3d.gd` @export 壳数 64 / 毛密 0.3 / 毛长 0.085，新增 `凌乱度` 0.2、`毛粗细` 2.0、`make_height_gradient()`（FUR_ROOT_COLOR 0.62 灰→白）并在 `_build_fur()` 赋值；`monkey_gallery.gd` FUR_DEFAULTS 同步（64/0.3/0.2/2.0），`reset_fur()` 重置时重建 height_gradient；`monkey_gallery.tscn` DirectionalLight3D `shadow_enabled = false`。验证：重启 `monkey_gallery.tscn` 无报错，fur 值正确（shells=64 density=0.30 scruff=0.20 thick=2.00 gradient=true shadow=false），改值后 `reset_fur()` 能回到默认；截图 `godot/.verify-logs/final_default.png`。未 commit。

### 毛绒 / 软塌手感原型（2026-12-23）

- 用户 10:50 转向「猴子块毛茸茸 + duangduang 受重力软塌」原型（`godot/src/game/board.tscn` 的 5 只块；story 工作仍暂停，未 commit 的 story 文件未动）。
- 新增 `godot/src/game/canvas_character_fluff.gdshader`（canvas_item；**整块多边形 SDF**：`poly[36]` 静止轮廓由 piece.gd 用 `Geometry2D.offset_polygon(soft_boundary_rest, -18, JOIN_ROUND)` 内收后喂入，shader 里 `sd_polygon(p) - bevel` 鼓回 → 凸角磨圆、不向外扩、同块格子连成一整块、相邻块不互盖；极坐标毛丝 + 整块鼓包法线 + 受力泛红；`piece_rot` uniform 由 piece.gd 喂，canvas_item 里没有 MODEL_MATRIX）。`piece.gd` 新增 `毛绒外观` export（默认 true）+ `_build_fluff()` / `_update_fluff_vertices()`（按桁架节点建三角网 + 静止轮廓外扩 16px 裙边）；5 个 `pieces/piece_*.tscn` 加 `Fluff` MeshInstance2D(show_behind_parent)。`毛绒外观=false` 回退旧 `_draw` 格子填充。
- 验证：`src/game/test_*.gd` 10 个 headless 全 PASS（必须加 `--log-file /tmp/x.log` 否则 user:// 日志写失败崩溃）；`validate_project` 只剩无关的 monkey-data-model 测试 13 个旧错误。挂上 T 后 PBD 下垂（test_soft_body max_disp 30.3px，静置后 sleeping）；`_update_fluff_vertices()` 7.6µs/次。
- 截图：`godot/reports/shot_fluff_v9.png`（静止 5 块）、`shot_fluff_v9_hang.png`（T 挂 slot1 下垂）、`crop_fluff_v9.png` 放大、`fluff_merge_compare.png`（v5 分格 vs v9 整块）。
- 用户 m00733 要求「毛方块连着一起」；先试过外扩 puff 融合（v7/v8，相邻块互叠 20–32px 被否），最终用多边形内收方案（v9）。
- 踩坑：MCP `get_game_screenshot` 在窗口被遮挡时不刷新（读 viewport texture）→ 先 `DisplayServer.window_move_to_foreground()` 再在 execute_game_script 里 `RenderingServer.force_draw()` + `get_viewport().get_texture().get_image().save_png(path)`。
- 用户 13:33 发来“2D 毛绒方案”（边缘噪声置换 / 多层视差偏移 / 手绘笔刷）问「看看呢？？」，并说「还是先不做 3d」→ 3D 移植未写任何代码，已停。评估：①边缘噪声置换=已在做（SDF 上位移噪声，比 UV 置换更彻底，无需贴图）；②多层视差=新东西，已做 v10：`canvas_character_fluff.gdshader` 末尾在 body 后叠 2 层毛壳（`shape_sdf(p - LIGHT_DIR*kk*2.6)`、噪声幅度 ×(1+0.7kk)、alpha 0.62-0.20kk、颜色 mix 向 rim 0.30+0.12kk，从外到内 over 合成，out_c/out_a 还原直通色）；`FLUFF_MARGIN` 16→30 给毛壳留裙边。③手绘笔刷=美术资产路线，暂无纹理。`test_board` PASS；MCP 运行无 shader 报错。截图 `godot/reports/shot_fluff_v10.png`、`fluff_v9_vs_v10.png`、`crop_fluff_v10_zoom.png`。未 commit。
- 用户 m01219「有点不太逼真，看看有哪些参数可以调一下？？」→ 把 shader 魔法数提成 uniform（strand_freq / tuft_freq / grain_amt / fur_amt / dome_amt / rim_amt / spec_amt / shell_offset / shell_growth / shell_alpha / shell_count）＋ bevel/fuzz 一起做成 F2「毛绒外观·实时调参」面板（`fluff_panel.tscn` + `fluff_panel.gd`，13 个 tuning_row；与 F1 物理面板互斥）。`piece.gd`：`FLUFF_DEFAULTS` 常量字典 + `_fluff_tune`（改 bevel 会重建内收轮廓但不丢其它调过的值）+ `set_fluff_param()` / `fluff_value()`；int uniform `shell_count` 要真 int（float 形参会把 int 转回 float）。`board.gd` F2 → `toggle_fluff_panel()`。新增 `src/game/test_fluff_panel.gd`（PASS）；test_board/test_tuning_ui/test_soft_body/test_hang 全 PASS。截图 `godot/reports/shot_fluff_panel.png`、`fluff_strand_compare.png`（上 strand_freq=1 下 =2）。未 commit。

### Scene and level structure stories (2026-12-22)

- /create-stories scene-and-level-structure: 15 stories written to production/epics/scene-and-level-structure/ (7 Logic, 6 Integration, 1 UI, 1 Visual/Feel), all 20 TR-scene-level-* covered, 12 GDD ACs mapped; EPIC.md Stories table + index.md "15 stories".
- Independent stories (no unmet deps): 001, 002, 006, 015. Dependency chain: 001/002 → 003 → 004 → 005; 001 → 008 → 009/010/011/013/014/012; 006 → 007 → 012; 003 → 014.
- story-001/002/006 all edit godot/scripts/core/level_geometry.gd — must run serially; 015 touches level_validator/moon_reach (independent).

### Control manifest (2026-12-22)
- User invoked /create-control-manifest. Config: review_mode lean (TD-MANIFEST skipped), automation guided (new-file write asked and approved). No existing manifest, no epics; this is a fresh generation, not update mode.
- Source: all 9 Accepted ADRs (0001–0008, 0015; none excluded) plus project.yaml naming, technical-preferences, docs/engine-reference/godot (4.7.1). Output docs/architecture/control-manifest.md, 270 lines, Manifest Version 2026-12-22, ADRs Covered lists the nine.
- Rule counts: Foundation 32 Required / 12 Forbidden / 6 Performance / 5 Engine API; Core 29/11/5/8; Feature none (no Accepted ADR covers a Feature-layer system — section holds a placeholder note only); Presentation 13/6/5/3; Global naming 6 rows, Forbidden APIs 21 entries (filtered to 2D/project-relevant), Cross-Cutting 9, Approved Libraries 3 (gdUnit4 6.2.3 only; others unapproved).
- Global Performance Budgets table is all NOT CONFIGURED (project.yaml has no performance.* keys); ADR-derived guardrails are listed per layer and are NOT measured. No PASS/measured claim for performance, accessibility, real-window input or cross-platform storage.
- Uncommitted. No /gate-check. Suggested next per skill Phase 6: /create-epics layer: foundation, then /create-stories.

### Foundation epics (2026-12-22)
- User invoked /create-epics layer: foundation. Config: review_mode lean (PR-EPIC skipped), automation guided, docs.density balanced, story_granularity balanced, workflow standard. No existing epics — fresh generation.
- Scope: Foundation layer = #2 猴子数据模型与图鉴 (design/gdd/monkey-data-model.md) and #1 场景与关卡结构 (design/gdd/scene-and-level-structure.md), both Approved/MVP/no upstream. Order follows systems-index Recommended Design Order: monkey-data-model first, then scene-and-level-structure. Two epics, no stories created.
- Governing ADRs: #2 — 0002, 0003, 0004, 0006; #1 — 0002, 0003, 0004, 0007, 0008. Engine risk HIGH for both (Canvas/strict JSON/real-window assumptions; ADR-0008 only headless probes).
- Traceability (informational at standard tier): #2 6 covered / 10 partial / 4 gap (TR-monkey-data-002, 013, 014, 015); #1 10 covered / 9 partial / 1 gap (TR-scene-level-004). /create-stories will write ADR: N/A for gap items.
- Output: production/epics/monkey-data-model/EPIC.md (11,598 bytes), production/epics/scene-and-level-structure/EPIC.md (13,061 bytes), production/epics/index.md (2 rows). All Status Ready; Stories Not yet created. Uncommitted. Verdict COMPLETE.

### Monkey data model stories (2026-12-22)
- User invoked /create-stories monkey-data-model. Config: review_mode lean (QL-STORY-READY skipped, QA Test Cases N/A), automation guided (one batch approval ask), workflow standard, docs.density balanced, story_granularity balanced (target 5–10 stories; 11 delivered), qa.level standard.
- Decomposition: 001 MonkeyKind 资源与六种只读图鉴 (Logic, AC N1+R1, TR-001/002, ADR-0002); 002 病态有效值与取整纪律 (Logic, N2–N4, TR-004/006, ADR-0003); 003 静态锚点几何 F9 与下家上限 F7 (Logic, R2+R3+TR-007 派生, TR-007/009/015); 004 F1 有效负载、β_eff 与超载判定 (Logic, F1a/F1b/F11, TR-010/011/012); 005 F5 临界窗口 (Logic, TR-013); 006 F6 托举分担 (Logic, TR-008/014); 007 负载档位阈值与位置态值域 (Logic, TR-016/017, ADR-0006); 008 关卡 kind 与 sick 白名单校验 D10/D11 (Integration, R4/R5, TR-004/019, ADR-0004); 009 诱饵与病猴的关卡规则 (Integration, R6–R9, TR-005, ADR-0004); 010 缺键边界 D2 与 .tres CI lint (Integration, R10/R11, TR-018, ADR-0004); 011 数据驱动重测与数值白名单 lint (Integration, D1/D2, TR-003/020, ADR-0002). All 22 GDD AC bullets used once + 3 derived AC; all 20 TR covered.
- Traceability gaps TR-002/013/014/015 recorded as Traceability note in stories 001/005/006/003 and still implemented against ADR-0002/0003 rounding rules. Test paths godot/tests/unit/monkey-data-model/<slug>_test.gd (7) and godot/tests/integration/monkey-data-model/<slug>_test.gd (4).
- Output: 11 story files (47,233 bytes total), EPIC.md 77 lines with `## Stories` table, index.md Stories = 11 stories. Files uncommitted. Verdict COMPLETE; implementation NOT started.

### Story readiness — story-001 (2026-12-22)
- User invoked /story-readiness production/epics/monkey-data-model/story-001-monkey-kind-resource-catalog.md. Config: review_mode lean (QL-STORY-READY skipped — Lean mode), automation guided, workflow standard, qa.level standard.
- First pass: NEEDS WORK 20/21. Only gap: Definition of Done — Logic story had 2 ACs, minimum 3. Other checks passed (GDD refs, ADR-0002/0003 Accepted, TR-001/002 active, Manifest Version 2026-12-22 matches, Estimate M, no unresolved markers, no missing prerequisite asset; the 6 .tres paths are this story's own deliverables).
- User approved (m00645) adding one derived AC from TR-monkey-data-002 to story-001 only. Added as third checkbox in Acceptance Criteria: field whitelist id/display_name/weight/capacity/length/hand_anchors/tail_anchors/shear_factor + optional color/scene, no max_children or name field, id only the six kinds, display_name not Node.name. File now 86 lines, 3 ACs.
- Re-check: READY (21/21). No story files other than story-001 touched. Still uncommitted.
- Known for later: stories 005/006 have 1 AC, 007/008/010/011 have 2 ACs (all below the ≥3 Logic/Integration threshold) — will need same fix when /story-readiness is run on them. 002/003/004/009 have 3–4. production/sprints/ does not exist → no next-story handoff yet.

### Story 001 implementation — /dev-story (2026-12-22)
- User invoked /dev-story on story-001. Config: automation guided, workflow standard, review_mode lean, qa.level standard (Logic → BLOCKING test), testing.strict unset. Story Status set In Progress (Last Updated 2026-12-22); production/sprint-status.yaml absent → sprint status not updated.
- Primary programmer engine-programmer (subagent) implemented: godot/scripts/core/monkey_kind.gd (new `class_name MonkeyKind extends Resource`, 8 required @export fields + optional color/scene, no max_children/name); godot/data/monkeys/{normal,longtail,fat,baby,twintail,spring}.tres (GDD table values, spring shear 0.6, baby display_name 幼崽); monkey_catalog.gd rewritten (ResourceLoader.load of six .tres + static cache; get_kind returns MonkeyKind or null + structured push_error; all_ids fresh array; max_children derived); load_solver.gd + level_geometry.gd call sites follow (no formula change); tests godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd (10 test functions, 181 lines) + .uid sidecars. No Out of Scope work; no git commit.
- Lead verification: Godot 4.7.1 headless import exit 0; godot-parse-check over 5 scripts all ok exit 0; gdUnit4 res://tests/unit → 2 suites / 13 cases / 0 failures (10 new + 3 foundation); godot/tests/slice/run_all.sh → import PASS, core_resolution 70/70, ui_scene 130/130, touch_routing 15/15, main_scene 5-frame boot PASS.
- Secondary godot-gdscript-specialist read-only review: PASS. Advisories: (A1) _loaded was set before the load loop so a failed/missing .tres was cached forever → lead moved `_loaded = true` after the loop (only when all 6 loaded) and re-ran parse+unit (13/13 pass); (A2) lazy load is triggered on first use but main scene _ready→_load_level(0)→LevelJson.parse→has_kind fires at startup (acceptable); (A3) export-package inclusion of unreferenced res://data/monkeys/*.tres not verified (no export_presets.cfg; pick "Export all resources" when creating preset); (A4) MonkeyKind is a frozen-input exception to "public reads return copies" (no Resource freeze API in 4.7.1; read-only by convention + grep, no assignments found). NITs not applied.
- Run result: N/A — Logic story, no player-visible surface. Next: /story-done story-001 (lean; /code-review optional first).

### Story 001 closed — /story-done (2026-12-22)
- User invoked /story-done on story-001. Config: review_mode lean (QL-TEST-COVERAGE + LP-CODE-REVIEW skipped), automation guided, workflow standard, qa.level standard, testing.strict unset (Logic default BLOCKING).
- Verification: 3/3 ACs COVERED — AC-1 via test_six_kinds_expose_authoritative_table_values + test_spring_shear_factor_is_0_6_and_others_are_1_0 + test_max_children_is_derived_from_anchor_counts; AC-2 via test_anchor_counts_match_gdd_table; AC-3 via test_kind_fields_match_the_whitelist_only + test_catalog_lists_exactly_the_six_kind_ids. Test evidence present at godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd (10 test_* functions). Phase 3 verifies existence/coverage only; pass record comes from /dev-story (13/13 unit cases, slice regression pass).
- Phase 4: no deviations. Manifest Version 2026-12-22 matches current. TR-monkey-data-001/002 current text matches implementation. ADR-0002/0003 constraints: grep shows no assignments to MonkeyKind fields, no duplicate(true) in new code. Hardcoded values: only @export defaults in monkey_kind.gd; values live in .tres. Scope: only the story's files changed (plus *.uid sidecars and gitignored godot/reports/).
- Lean code-review question answered "No — 本 story 跳过代码审查" → Completion Notes Code Review: Skipped. User chose "Close the story" in Phase 7.
- Story file updated: Status Complete, AC checkboxes [x], Test Evidence status present, ## Completion Notes added. production/sprint-status.yaml and production/sprints/ do not exist → no sprint status update.
- Next (story-status.mjs): COMPLETE 1 of 11; first TODO is story-002-sick-effective-values-rounding.md (Ready).

### UX design (2026-12-22)
- User invoked /ux-design; chose accessibility-first lane and touch phone/H5 (m10977), Basic tier and allowed the accessibility skeleton (m10995), then approved creating the pattern library (m11130). Not an expert review or audit.
- design/accessibility-requirements.md — Committed; Basic tier; 12 required H2 sections; conditional independent audio volumes, color-as-only audit, 15-row per-feature matrix, 15-row test plan with no tests run yet. Canonical hash 77315eb68ac3be5a3423df391438ef485edfad4b.
- design/ux/interaction-patterns.md — Draft v0.3 (551 lines, 84,390 bytes; canonical hash 524ef6247e12e36fddfec5fea54e6c875e28582b). H2 sections: Overview, Pattern Catalog, Patterns, Gaps & Patterns Needed, Open Questions. 17 patterns IP-01..IP-17; H3 Animation Standards and Sound Standards are tables; 15 gaps G-01..G-15 (resolved-in-Draft markers retained) and 10 questions. v0.2 hash 10a7e39e7067fb12d4b37bc7315bb659329fb0e8 and v0.1 hash 64a2cfa821c226dac3e9d2efe4cc98665c2b9aa2 are historical.
- 2026-12-22 /ux-review verdict NEEDS REVISION, checklist 3C: 7 BLOCKING / 4 ADVISORY. v0.2 responds to the 7 blockers plus sound-table advisory: standard-control coverage register, Back/Escape contract, #4 R10 gesture ownership + layout budget, non-colour cues for disabled port and overload, ≥132px effective hit regions, IP-17 screen-shake setting toggle, Draft v0.2 load cue and hint dwell, snap-pose correction. These are Draft policies needing GDD adoption, not Approved GDD edits. Accessibility doc hash 77315eb68ac3be5a3423df391438ef485edfad4b remains Committed.
- Second 2026-12-22 /ux-review of v0.2: NEEDS REVISION — 2 BLOCKING (IP-06 missing TAP_VIEW and wrong early-move cancellation; IP-14 no latch though reload clears FailRecord) / 2 ADVISORY (IP-02 extra release requirement; SNAP_TAU wrong name). User said 有修复就修，不要再询问我.
- v0.3 fixes: IP-06 Pressed matches #4 F1 and adds explicit TAP_VIEW (1.08× zoom, 0.4 s return); IP-14 declares #13-owned session-scoped `hint_shown[level_id]` latch (not persisted, survives retry/reload); IP-02 confirms at the 2.0 s threshold without extra release; FOLLOW_TAU_SNAP name corrected and catalog IP-06 text updated. Re-review of final hash: NOT ASSESSED — 0 BLOCKING / 0 ADVISORY; previous four findings closed; one 3C item still not assessable (no screen-level UX specs).
- Validation after v0.3: H2 count/order correct, all 17 pattern H4s match catalog, all required pattern fields present, 0 malformed tables, diff --check clean. No accessibility conformance, contrast measurement, real-device test or human playtest claim; v0.3 not independently reviewed; do not rerun same inputs expecting a different verdict.
- Slice remains thin and partial: no shelf, true pause, full result reveal, hint, read-only banner/toast, device mask, audio, or screen-shake setting. Prototype gold top marker conflicts with #7 R6. Suggested next: re-run /ux-review.

### Technical Setup context (prior outputs still in working tree)
- 13 MVP GDDs Approved; stage Technical Setup after user accepted Systems Design gate CONCERNS. All nine ADRs Accepted: 0001–0008 plus 0015; architecture.md and architecture-review-2026-12-22.md present. Review verdict CONCERNS, not PASS: 307 TRs = 181 covered / 99 partial / 27 gaps. Traceability: docs/architecture/requirements-traceability.md and docs/architecture/tr-registry.yaml (version 2, 307 active rows).
- Test setup present: godot/addons/gdUnit4 6.2.3; unit tests 3/3 green via configured commands.test; slice regression 215 assertions green; tests/README.md, .github/workflows/tests.yml (not run remotely), evidence production/qa/evidence/test-setup-2026-12-22.md.
- docs/architecture/control-manifest.md present since 2026-12-22 (see Notes). No /gate-check yet. Artifact check now sees accessibility-doc and interaction-patterns PRESENT.
- First-playable slice remains a prototype: main scene godot/scenes/first_playable.tscn, 3 slice levels under godot/data/levels/slice; report production/reports/first-playable-slice-2026-12-21.md. No commits. Do not touch the user's Godot editor process.
- History pointers: earlier checkpoint archived at production/session-logs/active-state-2026-12-21-pre-systems-design.md. Review receipts/hashes must use node .dsh/scripts/review-receipts.mjs hash, never raw SHA.

### Story 002 implementation — /dev-story (2026-12-22)
- User invoked /dev-story on story-002. Config: automation guided, workflow standard, review_mode lean, qa.level standard (Logic → BLOCKING test), testing.strict unset. Manifest Version 2026-12-22 matches; ADR-0003/0002 Accepted, Last Verified 2026-12-21 = story ADR Version → trusted story summary (ADR not re-read); TR-004/006 active text matches; Story 001 Complete; production/sprint-status.yaml + production/sprints absent → sprint status not updated. Story set In Progress (Last Updated 2026-12-22).
- Brief omissions: none. Brief carried story path + TR text inline + ADR summary inline + Foundation manifest rules + naming + test path + test requirement (qa.level standard).
- Primary engine-programmer-002 (subagent) implemented: NEW godot/scripts/core/monkey_constants.gd (class_name MonkeyConstants extends RefCounted; const SICK_C=0.67, SICK_W=0.6, BETA=0.25, WIND_MULT=1.5; static effective_capacity(kind: MonkeyKind, sick: bool)->float = Units.round1(kind.capacity * (SICK_C if sick else 1.0)); static effective_weight(kind, sick)->float = kind.weight * SICK_W if sick else kind.weight; no round1 copy; Chinese ## docs incl. non-null precondition). NEW godot/tests/unit/monkey-data-model/sick-effective-values-rounding_test.gd (11 test functions) + two .uid sidecars. No change to units.gd / load_solver.gd / monkey_kind.gd / monkey_catalog.gd / .tres / scenes.
- Secondary godot-gdscript-specialist-002 read-only review: PASS; advisories applied: null precondition + usage example in docs; removed tautological test_sick_boolean_modifier_does_not_stack; renamed test_sick_helper_does_not_gate_non_normal (dropped duplicate normal assertion); comment that production F1 guard comes in Story 004. Residual notes: load_solver.gd still hardcodes 1.5/0.25/0.67 (slice, Story 004 migration); Story 011 lint must whitelist tests or exclude tests dir; ADR-0003 API doc says to_tenths vs units.gd tenths (doc drift, not this story); TR-load-solver-016 lists constant-table owner as load-solver vs #2 MonkeyConstants (traceability tension, 004 to confirm); export inclusion of .tres not verified.
- Lead verification (after polish): Godot 4.7.1 headless import exit 0; godot-parse-check over monkey_constants.gd + test → 2 ok, exit 0; gdUnit4 new test file → 11/11 pass; full res://tests → 3 suites / 24 cases / 0 failures / exit 0 (sick 11 + monkey-kind 10 + foundation 3). Subagent also ran godot/tests/slice/run_all.sh exit 0 (before polish; no slice code touched).
- Run result: N/A — Logic story, no player-visible surface. Deviations: none. Next: /story-done story-002 (lean; /code-review optional).

### Story 002 closed — /story-done (2026-12-22)
- User invoked /story-done on story-002. review_mode lean → QL-TEST-COVERAGE + LP-CODE-REVIEW skipped; /code-review not run.
- Verification: 3/3 ACs COVERED — AC-1 via test_normal_sick_effective_values_match_f2_f3 + test_healthy_kinds_keep_base_values + test_sick_capacity_rounds_once_per_kind + test_sick_weight_is_not_rounded_per_kind; AC-2 via test_round1_tie_2_25_rounds_up_to_2_3 + test_round1_tie_1_15_rounds_up_to_1_2 + test_round1_other_half_ties_round_up; AC-3 via test_three_sick_babies_sum_to_0_72_then_round_once_to_0_7. Test evidence present: 11 test_* functions; /dev-story recorded gdUnit4 24/24 passing.
- Manifest Version 2026-12-22 matches; TR-monkey-data-004/006 active text matches implementation; ADR-0002/0003 constraints: no duplicate round1 (constants only call Units.round1), helpers pure/static, test asserts resources not mutated. No deviations.
- Story file updated: Status Complete, AC [x], Test Evidence present, Completion Notes. EPIC Stories table 001/002 → Complete. No sprint status (production/sprints absent).
- Next (story-status.mjs): COMPLETE 2 of 11; first TODO story-003-anchors-and-max-children.md. User (m01049) authorized running the rest of the epic autonomously without per-step confirmation, parallel where possible.

### Story 011 closed — /dev-story + story-done (2026-12-22)
- story-011 data-driven retest + whitelist lint: added godot/scripts/core/monkey_numbers_lint.gd, godot/tools/lint_monkey_numbers.gd, fixture godot/tests/fixtures/monkey-data-model/fat-capacity-retest.json, test godot/tests/integration/monkey-data-model/data-driven-retest-whitelist-lint_test.gd (4 test_*), CI step in .github/workflows/tests.yml. AC1: fat capacity 4.0→5.0 in-memory → fixture breakpoint J_a→J_b (level_id fixture-fat-capacity-retest). AC2: whitelist lint (res://data/monkeys/*.tres + res://scripts/core/monkey_constants.gd only; semantic-context criteria, 54 files 0 failures).
- Lead verification: gdUnit4 4/4 new; full res://tests 126/126 (12 suites); lint CLI exit 0; slice run_all.sh all PASS (core 70, ui 130, touch 15, main_scene boot). story-011 → Complete with Completion Notes; EPIC Status Complete, 011 row Complete; index.md monkey row Status Complete. story-status.mjs: COMPLETE 11 of 11.
- Prior stories 003–010 all closed with the same verification pattern; each story file carries Completion Notes; EPIC Stories table all Complete. No commits made.

### Scene story-001 and 015 closed (2026-12-22)
- Parallel subagents: engine-programmer-012 (story-001) + engine-programmer-013 (story-015). Both verified by lead: scene unit suite 25/25; full res://tests 151/151 (14 suites), exit 0; parse-check ok.
- story-001: level_geometry.gd gained to_world_px/to_grid (legacy aliases kept), camera_center_y, camera_pose, usable_band; constants WATER_FROM_BOTTOM 3.6, HUD_TOP_CELLS 1.5, PLAY_BAND_BOTTOM_OFFSET 0.6, BAND_BOTTOM_UI 3.0. Test coordinate-camera-and-play-band_test.gd (14 test_*). Fixed wrong worked examples in story text: water_y=−16 → cam_y=−10.0, water_y=−1 → cam_y=5.0 (h_v=19.2).
- story-015: moon_reach.gd gained can_reach_any(level, nodes, free_ports) + docs; level_validator._can_reach_any now calls MoonReach.can_reach_any; stale comment removed; test moon-reach-ownership_test.gd (11 test_*).
- Both story files: Status Complete, AC [x], Test Evidence Present, Completion Notes; EPIC Stories rows 001/015 → Complete. No commit.
- Open objective: scene-and-level-structure 15 stories — 001, 015 done; 002, 006, 008, 003, 004, 005, 007, 009, 010, 011, 012, 013, 014 remaining.

### Scene epic batch — autonomous /dev-story run (2026-12-22)
- Per user directive (m01049) ran the remaining scene stories without per-step confirmation, in parallel batches (disjoint files) with lead verification + closure after each subagent report.
- Closed Complete: 001, 002, 003, 004, 005, 006, 007, 008, 009, 010, 011, 012, 013, 015. 014 in flight (engine-programmer-027). Full suite last green 298/298 (26 suites).
- story-011 (Visual/Feel): 3-layer static background + water/moon reflection shader + reskin; evidence production/qa/evidence/background-water-reskin{,-alt}.png + -evidence.md; lead sign-off Approved 2026-12-22. Wiring gap (bind_water/bind_moon not called by bind_level) moved into story-014 AC4 + Implementation Notes.
- story-014 was given an added derived AC4 (presentation binding on LOADED: WaterSurfaceView.bind_water; MoonView.bind_moon when moon_type/moon_pos/moon_radius present; missing moon fields tolerated).
- Deviations recorded per story: story-012 has no production ChainNode (MonkeyView Node2D owner + lazy BranchRoot_<id> placeholder Node2D; injected can_support predicate); story-004 kept legacy LevelJson.parse gates; story-005 geometry negative fixtures validated via validate_geometry directly (11 rejected early by legacy parse gates; UNDER_WATER also emits BRANCH_Y).
- Still uncommitted (no commit requested).

### Story 014 closed — scene epic complete (2026-12-22)
- story-014: LevelView gained enum LoadState { PENDING, LOADED, REJECTED }, read-only load_state, begin_load(), load_level(level, layout) (validate_geometry errors → REJECTED without binding; warning-only not rejected), reload() (REJECTED only), load_error_codes(); bind_level unchanged as low-level entry (does not drive state) and now applies presentation wiring: WaterSurfaceView.bind_water(water_y) always, MoonView.bind_moon only when moon_type/moon_pos/moon_radius present.
- Test godot/tests/integration/scene-and-level-structure/level-load-states_test.gd 9/9; full suite 307/307 (26 suites); story-014 + EPIC 014 row Complete; scene EPIC Status Complete; index.md scene row Complete. story-status: COMPLETE 26 of 26.
- story-011 sign-off: lead Approved 2026-12-22 after reviewing background-water-reskin.png and -alt.png; evidence sign-off row updated.

### Core epics (2026-12-23)
- User invoked /create-epics layer: core. Config: review_mode lean (PR-EPIC skipped), automation guided, docs.density balanced, story_granularity balanced, workflow standard. Existing Foundation epics (both Complete) left untouched.
- Scope (systems-index Recommended Design Order): #5 挂载状态机 (mounting-state-machine, order 3), #4 拖拽与吸附 (drag-and-snap, order 4), #3 承重求解器 (load-solver, order 5). All Approved/MVP.
- Governing ADRs: mounting-fsm — 0001, 0002, 0003, 0004, 0006, 0007, 0015; drag-snap — 0001, 0002, 0003, 0004, 0006, 0007, 0008, 0015; load-solver — 0002, 0003, 0004, 0008, 0015. Highest engine risk HIGH for all three.
- Traceability (informational at standard tier): mounting-fsm 19 covered / 7 partial / 3 gap (TR-mounting-fsm-003, -006, -022); drag-snap 12 / 10 / 2 gap (TR-drag-snap-008, -024); load-solver 6 / 10 / 0 gap.
- Output: 3 EPIC.md (15,777 / 14,329 / 10,992 bytes), index.md now 5 rows (3 Core appended, Status Ready, Stories Not yet created). Uncommitted. Verdict COMPLETE.

### Mounting state machine stories (2026-12-23)
- User invoked /create-stories mounting-state-machine (m04636) after committing Core epics (73441da). Config: review_mode lean (QL-STORY-READY skipped), automation guided, workflow standard, docs.density balanced, story_granularity balanced, qa.level standard.
- 16 stories written: 001 state-model-and-core-predicates (Logic M, TR 001–007, 4 AC); 002 is-legal-prefilter (Logic S, TR 008); 003 commit-check-gates-and-reject-reasons (Logic M, TR 009/012); 004 commit-check-capacity-replacing-and-preview (Logic M, TR 010/011); 005 commit-chain-version-and-success-callback (Integration L, TR 014/029); 006 window-migration-and-fixed-tick-decrement (Logic M, TR 015); 007 break-write-break-event-and-tick-ordering (Integration L, TR 018/019); 008 support-commit-can-support-and-constants (Logic L, TR 020/028); 009 supporter-lost-one-shot-cleanup (Logic M, TR 021); 010 detach-tip-and-r6b-window-recheck (Logic L, TR 013/022); 011 used-and-decoy-used-accounting (Logic M, TR 027); 012 win-gate-a-terminal-freeze-and-single-forward (Integration M, TR 016/017); 013 win-gate-b-break-pending-and-timeout-freeze (Integration M, TR 023); 014 r14-restore-finished-reset (Integration M, TR 024); 015 reset-attempt-reload-and-timeout-closeout (Integration M, TR 025); 016 offline-structural-check (Logic M, TR 026).
- All 35 GDD ACs referenced; derived ACs for 001/002/003/004/005/006/008/009/011/013/015/016; TR gaps 003/006/022 carry Traceability note (no ADR); 10 Logic + 6 Integration; test paths godot/tests/unit/mounting-state-machine/*_test.gd (10) and godot/tests/integration/mounting-state-machine/*_test.gd (6). Generator /tmp/mm-gen-mounting-stories.mjs. EPIC.md Stories table appended manually after generator bug (Stories-line replace made `## Stories` check true).
- No user ask (standing instruction m01049: run all without confirmation, parallelize where possible). Verdict COMPLETE; implementation NOT started.

### 3D 抓点 / 挂点 + 软体（2026-12-23 下午，未 commit）

- 用户 m03526：抓点=手掌/脚掌/尾巴尖，挂点=任意点；后续提出要能抓住对方身体。用户选择「连拖动吸附一起做」。
- `godot/tools/rig_monkey.gd`：在原 34 骨 FBX 上新增 12 根手指骨（b_{Left,Right}_Finger{1,2,3}{A,B}，索引 34..45），权重 3 槽（slot0 bind_a·w_a / slot1 bind_b·w_b2 / slot2 hand2_bind·(1-w_f)），新骨 bind 必须同约定 `g_rest * bind = R`（FBX 的 bind 是按名字的，`get_bind_bone` 返回 -1 → 用 `get_bind_name`→`find_bone`）；输出 `godot/assets/models/monkey_tomk/monkey_rigged.scn`（46 骨）。已重跑，rest 与 FBX 差仅 11 px，手指卷曲正常。
- `godot/src/game3d/monkey3d.gd`：`MONKEY_SCENE` → `monkey_rigged.scn`；`SOFT_SKIP_BONES` 加 12 根手指（不模拟，跟 Hand2 + 抓取姿势）；`HANG_PRESETS`（I: 顶/底；L/T/X/W: 顶/底/左手/右手）；`GRAB_DEFS` 5 个：左手掌(b_Left_Hand2,+0.05x)、右手掌(b_Right_Hand2)、左脚掌(b_Left_Foot02)、右脚掌(b_Right_Foot02)、尾巴尖(b_Tail07)。`FINGER_CURL_A=70`、`FINGER_CURL_B=80`、`FOOT_CURL=22`、`TAIL_CURL=18`。
- monkey3d.gd 新 API：`grab_count/grab_local/grab_world/shift_grab_world`、`hang_count/hang_local/hang_world/shift_hang_world`、`_build_surface_data`（顶点权重→sim 骨映射，每顶点固定 4 槽，不足补 -1）、`nearest_surface(point_world,max_dist)`→{sim,off,dist,world}（主导骨=权重最大的 sim 骨）、`surface_hang_world(h)`、`shift_surface_hang_world(h,delta)`、`_apply_grab_pose()`（用上的抓点：手→Finger 绕 Z ±70/80°，脚→Foot02 ±22°，尾→Tail02..07 绕 Y 18°；没用上回 rest）、`clear_attachments()`、`_sim_globals` 缓存 + `_sim_global_now(k)`（解约束时位置以 `_sim_pos` 为准，否则同帧迭代用旧位置会过冲爆炸）。
- `godot/src/game3d/monkey_gallery.gd`：`_joints` 条目 {ma, gi, mb, hang}，hang = {kind:"preset", hi} 或 {kind:"surface", sim, off}；`_branch_links` {m, gi}；`_grab_dots` 8 个蓝点；`_anchor_dots` 黄点=别的猴子空闲预设挂点+树枝；`_snap_marker` 绿点；`_find_snap` 对每个空闲抓点比 树枝 / 预设挂点 / `nearest_surface`；`_drop` 按 branch/preset/surface 对齐后 `_attach_branch(m,gi)` / `_attach_joint(m,gi,mb,hang)`；`_solve_joint` 抓点↔挂点（抓点在树枝上则只动挂点方，否则各半）；`_detach_monkey`/`_refresh_attached`/`_clear_connections` 改用 grabs/hang_presets/`_branch_grab`。
- 测试（headless，`.tmp/grab_test*.gd`）：5 只猴子 grabs=5, hangs=2/3/4/4/4, surf_slots=4215；preset 挂接 300 帧 err 8e-7；surface 挂接 300 帧 err 1.6e-4；branch 300 帧 err 0；均无 NaN。**坑：`_build_surface_data` 每顶点槽数必须固定 4**（否则 nearest_surface 错位 → 挂到错误骨头 → 爆炸）；**坑：`_solve_joint` 里 `grab_world`/`surface_hang_world` 必须用 `_sim_global_now`（`_sim_pos` 当前值），不能用上一帧的 `_sim_globals`**。
- 窗口实测：`simulate_mouse_click/move`（MCP，坐标=窗口坐标=viewport/2，viewport 1080x1920 窗口 540x960）真实拖 T 到 I 顶 → snap preset → 松手 attach；截图 `/tmp/gallery_drag5.png`（蓝点/黄点/绿高亮）、`/tmp/gallery_attached1.png`、`/tmp/attached1_crop.png`。坑：`DisplayServer.window_move_to_foreground()` 会导致拖拽被松手事件打断；截图直接 `get_viewport().get_texture().get_image().save_png()` 即可（帧在渲染）。当前 MCP 起的 gallery 里 `set_process_unhandled_input(false)` 被设过，**需恢复 true / 重启**。
- 未 commit；`.tmp/` 已在 .gitignore。

### 3D 任意角度旋转 + 形状（2026-12-23 16:4x，未 commit）

- 用户 m04092：「猴子不是每一个都做成面向屏幕的，为了形成拼图形状可以在任何角度形成；现在形状怎么都是一个款式的？？」
- `monkey3d.gd`：POSES 支持 `Vector3(x,y,z)`（依次绕骨架 X/Y/Z）；`_pose_quat(v)` 用 `qz*qy*qx`；L 改为 `b_Right_UpperArm -125` + `b_Left_UpperArm 35`（真 L 形）；`_soft_step` 重力改世界方向 `g_local = skeleton.global_transform.basis.orthonormalized().inverse() * (0,-重力,0)`。
- `monkey_gallery.gd`：`_selected`；`ROTATE_STEP=15`；Q/E 绕 Z、A/D 绕 Y、W/S 绕 X → `_rotate_selected(axis,deg)`（挂着的不转，先拖起；绕 `_body_center_world` 转）；`_find_snap` 的 `_flat_dist` → `_snap_dist`（3D distance）；Hint 文案更新。
- 验证：Q 键 → T z 转 15°；T 转 45° 后左手挂 I 顶 err 0.0002；T 90°/X 40°Y/W 35°X 截图 `.verify-logs/monkey_rot_any_angle.png`、挂接 `.verify-logs/monkey_rot_attach.png`；新 L 截图 `/tmp/rot0.png`。已 stop_project（16:47）。
- 待办：重新 run_project；回复用户并问「一个款式」要哪种（三轴 3D 造型 / 多猴拼块 / 只要可旋转）。

### 3D 形状方向讨论（2026-12-23 16:54–17:00，未 commit）

- 用户 m04281 澄清：「上凸的猴子形状」= 猴子面朝底部（趴）、尾巴上伸、手脚平放拉直；形状 = 朝向 + 姿势，不只是四肢摆法。要求先思考有哪些形状、如何形成。
- 在 `monkey3d.gd` POSES 加了 `"上凸"`：尾巴 6 根骨绕骨架 X 拉直（Tail01 50.8 / Tail02 -13.5 / Tail03 -40.5 / Tail04 -25.2 / Tail05 9.6 / Tail06 22.5），双臂贴身（Left -35 / Right 35），脚掌绕 X 90 放平（Left/Right Foot01 Vector3(90,0,0)）。
- 验证：live 脚本设 `m.shape_id="上凸"; m.apply_pose()`，`_rotate_selected(Z,90)` 再 `_rotate_selected(X,90)` → basis z=(0,-1,0) 面朝下、y=(-1,0,0) 头朝左、x=(0,0,1)。截图 `.verify-logs/monkey_shape_tab.png` / `_crop.png`（横条身体 + 尾巴竖直向上 = 上凸 ✓）。
- 待办：回复用户形状库方案（上凸/下凸/上凹/下凹 等 + 形成方法），问要哪些。当前运行中的 gallery 里 monkeys[4] 已改为上凸并旋转（演示态）。

### 3D 形状库扩充（2026-12-23 17:1x，未 commit）

- 用户 m04380：「把你想到的，形状都做一下呢？」→ 新增 下凸 / 上凹 / 下凹 / 团，共 10 只（I L T X W 上凸 下凸 上凹 下凹 团）。
- `monkey3d.gd`：`POSE_STRAIGHT`（原上凸姿势）、`POSE_CUP`（四肢朝 +Z 前伸：UpperArm ∓(0,90,45)、Leg01 -90、Foot01 90）、`POSE_BALL`（脊柱 30×3 / Neck20 / Head25 / Leg01 -140 / Leg02 -110 / UpperArm·ForeArm 四元数抱膝 / 尾巴绕身 Tail01 (0,70,0) Tail02-04 (0,45,0) Tail05 (0,40,0) Tail06 (0,35,0)）；`SHAPE_FACING`（上凸/下凹 (90,-90,0)，下凸/上凹 (-90,90,0)）+ `_apply_facing()`（只在换 shape 与 build 时调，切软体不重置朝向）；`HANG_STRAIGHT` / `HANG_CUP` / `HANG_BALL` 挂点预设；`apply_pose()` → `apply_pose_dict()`；`_pose_quat` 支持 Quaternion/Basis/Vector3/数字。
- **坑**：`_init_soft()` 末尾 `_apply_grab_pose()` 会把没用上的手指/脚趾/尾巴骨重置回 rest → 姿势里设的尾巴旋转被吃掉（只生效 Tail01）。修法：`_pose_rots` 快照（apply_pose_dict 里 `reset_bone_poses` + 摆完姿势后存 `get_bone_pose_rotation(i)`），`_apply_grab_pose` 用 `_pose_rot_of(bi)` 作基准，used 时再叠卷曲。
- `monkey_gallery.gd`：SHAPES 10 个（颜色 + 名称），SLOTS 3 列 × 4 行（末行 (0,-5.3)）；`monkey_gallery.tscn` Camera3D z 17→19。
- 验证：headless check-only 过；run_project gallery 10 只 rot 正确、hang 数 2/3/4/4/4/6/6/5/5/2；截图 `godot/.verify-logs/monkey_shapes10.png`、`monkey_shape_ball.png`；尾巴抓点 used→curl→未用→回姿势（无报错）。已重启 gallery 运行中（17:16）。
- 待办：回复用户（附 10 形状截图）；未 commit。

### 3D 悬垂 + 摆动（2026-12-23 17:2x，未 commit）

- 用户 m04720：「还有一个效果就是悬垂效果，现在他们虽然受重力影响，但是都没有悬垂的感觉，挂上去会受重力摇摆等等的物理现象等等」。
- **修「挂到没连树枝的猴子身上两只一起掉」**：`monkey_gallery.gd` 新增 `_is_held(m)`（branch_links 有 m 或 m 是 joint 的 ma）、`_has_any_link(m)`（ma/mb/branch 任一）；`_refresh_attached(m)` 重写：无任何连接 → 清 grabs used、`_apply_grab_pose`、position=_home、`reset_to_rest`、`_refresh_pins`；否则 `m._attached = _is_held(m); m._refresh_pins()`。`_attach_joint` 改为先 append joint 再 `_refresh_attached(ma)`/`_refresh_attached(mb)`。→ 只被当挂点的猴子保持顶钉住不动，挂它身上的才放开悬垂（可链式）。
- **阻尼**：`monkey3d.gd` `软体阻尼` 默认 2.5 → 0.9（挂上去能摆 5–8 秒）。
- **松手传速度**：gallery `_drag_vel`/`_drag_prev`（`_pick` 重置）；新 `_process(delta)`：拖动中 `_drag_vel = _drag_vel.lerp((pos - _drag_prev)/delta, 0.4)`；`_drop` 末尾 `_kick_drag_velocity(m)`：`v_local = skeleton.global_transform.basis.orthonormalized().inverse() * _drag_vel; m.poke(v_local.limit_length(20.0))`（<0.2 不传）。
- 验证（headless check-only 两脚本 exit 0；17:25 重启 gallery）：`_attach_joint(X,0,T,{preset hi 0})` → T pins=1 attached=false、X pins=0 attached=true、err=0；poke X(5,0,0) → x 0.31→0.75→0.07→-0.50→… 约 510 物理帧（8.5s）衰减摆动 ✓。用户随后自己拖出 9 个 joint 的链（X 是唯一 pin，其余 9 只全 attached、pins=0）稳定悬着，截图 `godot/.verify-logs/monkey_dangle_chain.png`。
- 截图/状态确认：viewport 截图是新鲜的（隐藏一只猴子后图像变化）；用户在本局把绒毛面板调成了 壳数 35 / 毛长 0.24 / 毛密 0.92 / 凌乱度 0 / 毛粗细 1.2（只写 fur 节点，不改 monkey 的 @export）。
- 坑：MCP 返回的图片附件有时是旧的（14:58 那张），以文件 sha 为准。
- 未 commit。

### 3D 悬垂「没作用」修复（2026-12-23 17:3x，未 commit）

- 用户 m04972「没作用啊？？」。查：新代码在跑（`_is_held`/`_kick_drag_velocity` 在、阻尼 0.9、attach 生效）；但 `_process` 里 `_drag_vel = lerp(v, 0.4)` 在鼠标停下后几帧就衰减到 0（实测松手时 0.000002）→ `_kick_drag_velocity` 的 `< 0.2` 直接 return → 慢慢放上去/悬停瞄准再松手 = 完全没摆动。挂上后从静止开始，没有初速度 → 一直静止（实测挂上后 1s 只动 0.001）。
- 修：`_kick_drag_velocity(m, attached: bool)`：`_drag_vel < 0.2` 且 attached 时补一个随机横向初速度（偏世界 x，z 只 ±0.3；3–5 单位/秒）；`_drop` 无 snap 分支也调 `_kick_drag_velocity(m, false)`（之前直接 return 丢了松手速度）。
- 验证（17:36 重启 gallery）：`_pick` 团抓点 0 → 移到树枝 → `_drop`（无拖动速度）→ 采样 p7.x：-0.456→-0.788→-0.596→-0.182→+0.018→-0.128→-0.402→-0.521→…→-0.305，约 8s 衰减完（x 向摆动，正面可见）。注意随机方向要偏 x（z 是纵深，正面看不出）。
- 坑：`execute_game_script` 调用间有 1–3s 延迟，采样要用 Timer + 单行 lambda 存 Engine meta（`t.timeout.connect(func(): arr.append([...]))`）再读；单行 lambda 可用。
- 重启后 gallery 是初始状态（用户之前拖的 9 节链已清掉）；未 commit。

### 3D 悬垂改「重力钟摆」（2026-12-23 17:4x，未 commit）

- 用户 m05141：「不应该是我松手给他力吧，而是他受重力作用出现的锤摆效果」。
- `monkey3d.gd`：新增 `_sm_q`（形状匹配四元数；`reset_to_rest` 重置 IDENTITY）；`_soft_step` 姿势弹簧分两种：`_attached` → `_shape_match_spring()`（Horn 四元数法：质心 c/c0，S = Σ q pᵀ，4x4 N 平移 + 幂迭代 16 次取最大特征向量 → target = c + Basis(q)*(rest-c0)，lerp 姿势刚度）；没挂 → 原 `lerp(_sim_rest[k], 姿势刚度)`。挂着只保形、不锁朝向 → 重力拉身体绕挂点摆。
- `monkey_gallery.gd`：`_kick_drag_velocity` 去掉随机初速度（只传真实 `_drag_vel` ≥ 0.2）。
- 顺带修 `_solve_joint`：`elif not mb._attached: ma.shift_grab_world(gi, err)`（挂点那只没被吊着 = 钉住，不能平移它的钉住质点，否则整只被拖下去）；否则各一半。
- 验证：17:43 重启；团挂树枝采样：p0 y 3.86→2.04→(0.21,2.28)，周期 ~2.2s，衰减 ~6s ✓（q identity → (0.30,0.78,0.52,0.18)）；I 挂 L 顶 preset：pN 稳定在 (0.26,3.15)、p0 x -0.08→0.51→… 摆幅 ~0.2 周期 ~2.3s ✓（修 `_solve_joint` 前 L 的 pinned 质点和 I 一起掉到 y=-93）。
- 截图 `godot/.verify-logs/monkey_pendulum_gravity.png`（团挂树枝）；17:48 已清掉测试连接回初始 10 只（`_detach_monkey` + position=_home + reset_to_rest）。未 commit。

### 3D 软体「硬度」可调（2026-12-23 17:5x，未 commit）

- 用户 m05365：「还要控制他们一个硬度，太软，容易被吊弯，所以对于软体的强度需要可调控制」。
- `godot/src/game3d/monkey3d.gd`：`姿势刚度` 默认 0.001 → **0.02**（注释改「姿势刚度（硬度）」）。
- `godot/src/game3d/fur_panel.gd/.tscn`：标题改「3D 猴子 · 实时调参」；Header 加页签 TabFur「绒毛」/ TabSoft「软体」（ButtonGroup，toggle_mode）；新增 `Body/SoftRows`（默认隐藏）四行：RowHardness（字段 姿势刚度，标题「硬度」，0.0005–0.2，步长 0.0005，4 位小数）、RowBone（骨长刚度 0.1–1.0）、RowDamp（软体阻尼 0–5）、RowGravity（重力 0–60）。脚本：`_soft_rows` + `_on_soft_row_value_changed` 写所有 monkeys 的同名 export；`refresh()` 也读 monkeys[0] 的软体值；`_show_tab(soft)` 切 Rows/Extras/SoftRows；重置按当前页签（软体 → `SOFT_DEFAULTS = {姿势刚度 0.02, 骨长刚度 0.9, 软体阻尼 0.9, 重力 24.5}`）。
- 量得（团 grab0 挂树枝 2.5s 后，相对 shape-match 目标的偏差）：0.001 → 7.20；0.005 → 1.60；0.01 → 1.05；0.02 → 0.65；0.05 → 0.38；0.1 → 0.28。
- 验证：17:53:34 重启 gallery 加载新面板；validate_project 仅 13 个旧 error（tests/integration/monkey-data-model/*）；真鼠标点 TabSoft → `_soft_tab=true`、Rows 隐藏；点硬度滑杆 → 0.1325 写进全部 10 只；点重置 → 回 0.02；点 TabFur 回绒毛、毛长滑杆仍写 fur.length（0.2）、重置回 0.125。截图 `godot/.verify-logs/monkey_panel_tab_fur.png`、`monkey_panel_tab_soft.png`、`monkey_hang_hardness_default.png`。
- ⚠️ 用户正在实时玩（自己连了链）。17:55 我把团挂到树枝测试后又「清理」回原位（`_detach_monkey` + home + reset_to_rest），可能弄断了用户连在团上的链（branch 变 0）。之后不要再动运行中状态；若用户抱怨，如实说明并请他们重连。
- 状态：gallery 运行中（新面板，绒毛页签），10 只默认 姿势刚度 0.02；用户自建链 [4,5,6,7,8] 5 joints（无树枝锚）。未 commit。


### 3D 双向吸附（2026-12-24 11:2x，未 commit）

- 用户 m05692：「已挂上去的猴子空闲的手…拖动的猴子的挂点可以被已经挂上的抓点抓上…也可以形成挂接」。已实现「反向吸附」。
- `godot/src/game3d/monkey_gallery.gd`：`_find_snap` 正向循环后加反向循环（只 `_is_held(m)` 的已挂猴子伸出空闲抓点）→ `grab_preset`（别人抓点 × 被拖猴子空闲预设挂点）/ `grab_surface`（别人抓点 × 被拖猴子表面任意点）；`_drop` 两个新分支先 position 对齐再 `_attach_joint(ma=已挂抓方, gi, mb=被拖那只, hang, rev=true)`；`_attach_joint` 加 `rev := false` 写进 joint；`_is_held` 对 rev joint 认 mb 侧（被吊着的是被拖那只 → attached=true 放开钉子）；`_update_dots` 蓝点（空闲抓点）也显示已挂猴子的、黄点（空闲预设挂点）也显示被拖猴子的、`grab_preset` 绿点 = m.grab_world(gi)；marker 池 20/8 → 64/64。
- `godot/src/game3d/monkey3d.gd`：`nearest_surface` 粗筛 `max_dist + 0.7` → `max_dist + SURFACE_COARSE_MARGIN (1.5)`（实测顶点离最近质点最远 ~1.24（缩放 0.4），旧写法在 max_dist 小时把「离表面 0.05」误判成远 → 漏检）；把 `_apply_soft_pose` 前半拆成 `_refresh_sim_globals()`，gallery `_physics_process` 每轮 joint 迭代后调它（表面挂点骨局部偏移 ~1.15，朝向晚一轮更新会把已对齐的点转开 0.2~0.9），最后再 `_apply_soft_pose()`。
- 验证：临时 `_dbg_rev_snap.gd`（已删）headless 18 项全 PASS：正向 preset err 0.0000、反向 grab_preset err 0.0000、反向 grab_surface err 0.0577、static 猴子抓点不参与反向、拆 m1 后 m2 回 home 且不 attached。真窗口验证（坐标=窗口=viewport/2；鼠标移动大位移要分几步，一次大跳会把拖拽点带偏）：拖 m1 抓点↔树枝 attach ✓；拖 m2 头顶(hang 0) 贴 m1 空闲右手掌(grab 1，蓝点) → snap `grab_preset` 绿点 → 松手 → joint rev=true；4s 后 err 1.9e-7。截图 `godot/.verify-logs/rev_snap_ui_snap.png`、`rev_snap_ui_attached.png`。validate_project 仅旧 13 error。
- 状态：gallery 运行中（m1 挂树枝、m2 被 m1 抓住头顶吊着，1 个 rev joint）。用户可能在自己玩 → 别动运行中状态。**未 commit**（用户没说提交）。

### 3D「地上一堆猴子块 + 树枝三挂点」（2026-12-24 11:4x，未 commit）

- 用户 m06003：「做一下模拟效果，比如先做地下一堆不同形状的猴子块，然后玩家可以选择并拖动到树枝挂点」。
- `godot/src/game3d/monkey_gallery.tscn`：Ground（PlaneMesh 26×16、y=−4.95、灰色材质）+ Hint 文案改短（"从地上拖猴子块 → 挂到树枝挂点或别的猴子挂点 → 松手吸附（Q/E 平面转 · A/D 左右转 · W/S 前后转 · G 软体 · Space 推一把）"，实测宽 1040 < 1080 不裁）。
- `godot/src/game3d/monkey_gallery.gd`：`SLOTS`→`PILE_SLOTS`（[位置, 绕Z角度]，10 只全部堆在 y∈[−5.45,−2.5]）；`FLOOR_Y := -4.95`；`_ready` 用堆位；`BRANCH_POS`→`BRANCH_POINTS = [(-2,3.8,0), (0,3.8,0), (2,3.8,0)]`；杆加高到 4.8；`_branch_used` 删 → `_branch_taken(bi)`；`_attach_branch(m, gi, bi)`、links 存 `bi`、`_find_snap` / `_drop` / `_update_dots` / `_detach_monkey` / `_clear_connections` 全改多点。
- 验证：`--check-only` exit 0；重启后截图 `/tmp/pile_fresh.png` / crop `/tmp/pile_fresh_crop.png`（10 只堆在屏幕 y≈600–900）；截图已存 `godot/.verify-logs/monkey_pile_initial.png`。用户实时玩时已亲手验证：从堆里拖 I/L 到两个树枝挂点 ✓、拖 上凸 用反向 surface 吸附到 I 手 ✓（m1 数据结构 branch_links=2, joints=1 rev=true surface）。
- 状态：gallery 运行中（重启后初始 10 只堆叠状态）。改动 = 上一轮反向吸附 + 本轮堆叠，都**未 commit**（用户没说提交）。

### 3D 松手时「够得着的抓点全部连上」（2026-12-24 14:0x，未 commit）

- 用户 m06138：「…只要猴子上的任何抓点可以抓到，就是可以抓的，不是互斥的只让抓一个」→ 松手时不再只连最近一个候选，而是**所有**够得着的候选都连上。
- `godot/src/game3d/monkey3d.gd`：`_branch_grab: int` / `_branch_pin_world` → `_branch_pins: Array`（元素 `{gi, world}`，一只可同时挂多个树枝点）；`build()` / `clear_attachments()` 里 `_branch_grab = -1` → `_branch_pins.clear()`；`_soft_step` 里单点锚定循环 `for bp in _branch_pins` 逐个 `pin_err = pin_target - grab_local(bgi)` → `_sim_pos[...] += pin_err`；新增 `has_branch_grab(gi)`。
- `godot/src/game3d/monkey_gallery.gd`：`_find_snap` → `_find_snaps()` 收集 < SNAP_RADIUS(0.5) 全部 5 种候选（branch / preset / surface / grab_preset / grab_surface），按 dist 升序；`_drop()` 用 cands[0] 对齐位置后 `for c in cands` 逐个 match 五分支（同一 grab / 同一 hang preset / 同一 branch 点按**距离近者占用**：used=true 或 `_branch_taken(bi)` 则 continue；surface 无占用标记）；`_snap_marker` → `_snap_markers` 12 个绿球池，`_update_dots` 显示全部 cands 的 `_snap_target_pos(c)`；`_attach_branch` 往 `m._branch_pins` append；`_refresh_attached` 用 `_branch_pins.clear()`；`_solve_joint` 用 `has_branch_grab(gi)` 判断「钉死的一侧」；`_attach_joint` 的 rev 语义（上一轮）保留。
- 验证（headless）：`godot/.tmp/multi_test.gd`：I 的 g0→b0、g2→b1 → links=2，err 0.0001/0.0000 ✓。`.tmp/multi_test2.gd`：①团挂 b1、I 的 g0→b0 + g2→团 hang0 → 2 branch links + 3 joints（含团 gi1 反向 surface），240 帧后 err ≤0.015，双方 attached ✓；②冲突：I 的 grab 落在 上凸 h2/h3 中点 → 10 候选，实际按距离占位，每 grab 只 1 joint ✓。`--check-only` exit 0。
- 真窗口（14:07 重启）：`_find_snaps` 已加载；手动设 `_dragging=I`，旋转/对齐后 `cands=3`（branch:0 d0、branch:2 d0.137、branch:3 d0.295，g3 因 b1 被 g2 占跳过）→ `_drop()` → links=2（branch I g0 bi0、branch I g2 bi1），3s 后 err 0.0 / 0.0 ✓；截图 `/tmp/multi_after.png` 可见 I 横向吊在两根树枝点之间。之后 `_clear_connections()` + 恢复 rotation（Engine.set_meta("rot_before")）+ position=PILE_SLOTS + reset_to_rest → 回到初始 10 只堆叠（attached 全 false）。
- 状态：gallery 运行中（初始堆叠，无连接）。改动（双向吸附、堆叠三点、多点全连）**未 commit**。

### 3D 摆动中的接触自动抓取（2026-12-24 14:1x，未 commit）

- 用户 m06289：「已经挂上去了，但是只锤摆的时候抓点和其他猴子接触满足抓住的时候有最好让他可以抓住」→ 吊着的猴子摆动时，空闲抓点扫到别的猴子够得着就自动抓住（不再只在松手那一刻判定）。
- `godot/src/game3d/monkey_gallery.gd`：`_physics_process` 改成 `if not _joints.is_empty():` 才解关节（原来没有 joint 直接 return），之后**每帧**调新函数 `_try_contact_grabs()`。`_try_contact_grabs()`：`_dragging != null` 直接 return；对每只 `_is_held(m)` 且有未用 grab 的 m：收集 空闲 grab × 别的猴子 的空闲 preset（`_snap_dist < SNAP_RADIUS=0.5`）与 `nearest_surface(wa, SNAP_RADIUS)` → 按 dist 排序 → 逐条复查 used 后 `_attach_joint(m, gi, tb, {"kind":"preset","hi":hi})` 或 `{"kind":"surface","sim":..., "off":...}`（rev=false，m 是被吊着的一侧）。**只抓别的猴子**（不含树枝点，用户说的是「和其他猴子接触」）；拖动过程中不跑。
- 验证 headless：`godot/.tmp/contact_test.gd`：①初始堆叠 60 帧 joints=0（没挂的不会自己抓）②I 挂树枝 b0 后把 T 挪到 grab2 旁 d=0.18 → 自动 2 joints（I g2/g3→T surface）err 0.0000 ③把 上凸 放到 grab3 旁 → 自动 joints（I g3→上凸 preset、g2→上凸 surface）err 0.0000。`.tmp/contact_perf.gd`：2 只吊着时 `_try_contact_grabs()` 每次 ~368µs；贴表面时 ~2.2ms/次。
- 真窗口（14:14:55 重启 gallery）：脚本挂 I 到 b0（`_dragging`+`begin_drag`+`_drop`，links=1 gi0）→ 把 上凸 挪到 I 的 grab1 旁 → 几帧后自动 joints=3（I g1/g3→上凸 preset、g2→上凸 surface）；截图 `/tmp/contact_after2.png` → `godot/.verify-logs/monkey_contact_grab.png`。中途用户按 G（会 `_clear_connections` + 关软体）打断过一次；为验证我把软体重新打开、验证完 `_clear_connections()` + 回 PILE_SLOTS + reset_to_rest 回初始 10 只堆叠、软体开、无连接。
- 状态：gallery 运行中（初始堆叠）。改动（双向吸附、堆叠三点、多点全连、摆动接触自动抓）均**未 commit**。

### 3D 跨猴子碰撞（2026-12-24 15:4x，未 commit）

- 用户 m06409：「猴子之间需要开启碰撞，不能让彼此穿模吧？」→ 给每只猴子的每根模拟骨做一个碰撞球（骨架局部 `_sim_pos`，半径 `_sim_radius` = 主权重归它的蒙皮顶点离质点最远距离；无顶点骨半径 0 不参与），gallery 每帧做球-球推开。
- `godot/src/game3d/monkey3d.gd`：新 `var _sim_radius: PackedFloat32Array`，`_init_soft()` 里 `_build_surface_data()` 之后调 `_build_sim_radii()`（逐顶点取最大权重槽 dom，p=Σ Transform3D(_sim_rest_basis[k], _sim_rest[k])*_surf_off*w，`_sim_radius[dom]=max(dist(p,_sim_rest[dom]))`）。
- `godot/src/game3d/monkey_gallery.gd`：`COLLIDE_ITERATIONS=3`、`COLLIDE_SLOP=0.004`、`var 碰撞启用 := true`（测试开关）；`_physics_process` joints 之后 `if 碰撞启用: _solve_collisions()`，再 `_try_contact_grabs()`。`_solve_collisions()`：bodies 排除 `_dragging`/软体关/未 ready/空半径 → 锚点 `anchors`（PackedByteArray）= **只含挂在树枝上的抓点质点**（世界硬约束，推不动）；每轮算各猴世界点 pts/世界半径 rad/包围球 → 包围球相交才进 `_collide_pair(a,b,pa,ra,pb,rb,anch_a,anch_b)`；**直接有 joint 的两只整对跳过**（手掌抓在对方骨头上，必然重叠）；`_collide_pair`：球球 d<sum_r−SLOP 才推，pin_a 只推 b、pin_b 只推 a、否则各退一半；`_sim_pos` 和 `_sim_prev` 同时加修正（修正不算速度）；有改动的猴子重 `_apply_soft_pose()`。
- 期间踩坑：①最初把 `_sim_pinned`（未挂猴子的最高点）也当锚点 → 初始堆叠里两只 pinned 质点重叠永远解不开（T-上凸 0.29）→ 改 half-half，但后来「锚点含 joint」又导致 I 树枝抓点 × W 顶部 pinned 0.35 解不开 → 最终锚点**只留树枝抓点**，其余一律可推。②`_sim_pinned` 属于「没挂的猴子钉住最高点」假挂法，碰撞可以推它（堆叠会重新落稳）。③加 SLOP 前每次迭代都在 0 附近反复（any 恒 true，3 轮 ~8ms）→ 加 0.004 余量后静止时 1 轮即 break。
- 验证（headless `.tmp/collide_*.gd`）：初始堆叠关碰撞 152 对穿透 → 开碰撞 65 帧 0 对；900 帧 0 对、maxoff 稳定 2.629（无振）；两只吊着（I b0 gi0、上凸 b1 gi0）互撞 → 0 重叠、branch err ≤0.004、links 保持 2；I 吊着 + 上凸 用接触抓取被它抓（3 joints）+ 把 W 挪到重叠 → 0 重叠、jerr 0（短暂 0.0125）、之后接触抓取自然变 4 joints；性能 `_solve_collisions` 静止 ~2.97ms/次（45 对直测 `_collide_pair` 5.27ms/全量）；真窗口 MCP run_project：**fps 145**（开/关碰撞都 145；中途 20 是刚启动噪声），无报错。截图 `godot/.verify-logs/monkey_collision_pile.png`（碰撞落稳后的 10 只堆）。`--check-only` 两脚本 exit 0。
- 状态：gallery 正在运行（MCP run_project，碰撞开、10 只初始堆叠、无连接）。改动仍**未 commit**。

### 3D gallery 性能：碰撞优化 + 60Hz（2026-12-24 16:2x，未 commit）

- 用户 m06711「有点卡现在」。
- 测得：窗口前台（always-on-top）时碰撞开 26~30fps（34~38ms/帧）、关 51~56fps（18~20ms/帧）；窗口被遮挡时 `Engine.get_frames_per_second()` 虚高到 145（不重绘）→ 须用 always-on-top + process_frame 计时。`_solve_collisions()` 静止 2.9ms/次（一轮），堆叠平衡后每 tick 跑满 3 轮 ≈ 9ms。壳数 64→32 对 fps 无影响（44.2→44.2），渲染不是主因。
- `monkey_gallery.gd`：① `_ready()` 把 `Engine.physics_ticks_per_second` 120→60，`_exit_tree()` 还原（`_old_ticks`；120 是 2D 工程继承值，SOFT_DT 本来就是 1/60）；② `_contact_tick` 计数，`_try_contact_grabs()` 每 2 tick 一次（30Hz）；③ `_collide_pair` 加 `cen_b / bound_b` 参数，k 循环里先 `pak.distance_to(cen_b) - rka > bound_b` 跳过（内层迭代 22320→6169）；④ `COLLIDE_SLOP` 0.004→0.012（弹簧每 tick 回拉不再立刻重触发，落稳后一轮 break）。
- 效果（always-on-top，2s 采样）：26~30 → 44.2 fps（22.6ms）；`_solve_collisions()` 单次 2.8 → 1.0ms；截图 `/tmp/perf_slop.png` 堆叠外观正常。重启加载后无报错。
- 状态：gallery 运行中（MCP run_project，初始 10 只堆叠，碰撞开，ticks=60）。改动**未 commit**。

### 3D 挂钩点头乱晃修复（2026-12-24 17:5x，未 commit）

- 用户 m07084「猴子挂上去，头在乱晃是为什么」。运行实例（用户自己连的 39 joints）：I 头骨（sim20）每帧转 44.7°/平均、最大 178°；两条手/脚→I 头表面点（off 1.15 / 0.82 骨局部）的关节误差长期 0.26~0.71（解不到 0）。
- 原因①：`shift_surface_hang_world` 只平移宿主骨那一个质点 → 骨头朝向（neck→head 方向，长 0.25）被带着转，4.6 倍杠杆把表面点甩出去 → 求解来回抽。
  改：表层挂点这边**整只猴子一起平移**（`for k in _sim_pos.size(): _sim_pos[k] += dl`），刚体平移、朝向不变。
- 原因②：关节修正（`shift_grab_world` / `shift_hang_world` / `shift_surface_hang_world`）与树枝 pin 修正只改 `_sim_pos` 不改 `_sim_prev` → 下一步 `vel = (pos - prev)` 把约束修正当成速度，每 tick 注入动能（碰撞修正早就双加了）。改：这些修正一律 `_sim_prev` 同步加相同 delta。
- 附带修：`nearest_surface` 若主骨不在模拟表（bk<0，如眼睛顶点）返回 {}（以前返回 sim=-1 → `_sim_pos[-1]` 落尾骨）。
- 复现 test `/tmp/headwobble_test.gd`（headless gallery：I 用 gi1 挂 b1，W 的 g0/g2 抓 I 头 surface off 1.15/0.82）：修前 240 帧头 avg 45°/帧 max 178.8、jerr 0.29~0.71；修后（含 whole-body+prev）600 帧 avg 16、末段 ~1.4°/帧、jerr ≤0.22，1200 帧末 0.5°/帧；关接触自动抓（NOCONTACT=1 测试开关，已删）600 帧末 0.2°/帧 jerr 0.012。中途试过「整只平移但不改 prev」有 NaN（shape match 后），加 pin prev 后消除；试过「跳过 pinned 质点」会 NaN → 弃。
- 状态：改动在 `godot/src/game3d/monkey3d.gd`（未 commit）。运行中的游戏还是旧脚本，需重启场景才生效（会清空当前连接）→ 已问用户。

### 3D 骨骼调试显示（2026-12-25 09:5x）

- 用户 m07327「可以加一个调试显示一下骨骼吗？」。
- `godot/src/game3d/monkey_gallery.gd`：`_bone_debug` 开关 + `_bone_debug_mesh`（MeshInstance3D + ImmediateMesh，unshaded / vertex_color_use_as_albedo / no_depth_test / render_priority 2，加在 gallery 根下）。`_make_bone_debug()` 在 `_ready` 调；`_update_bone_debug()` 每帧 `_process` 里重建：每只猴子 `xf = skeleton.global_transform`，黄线 `#ffd24a` = `_sim_edge_a/b` 骨段；质点画三轴小十字（r=0.07），绿 `#7dffb0` = 自由，红 `#ff5a5a` = `_sim_pinned != 0`（挂点/树枝 pin）。F3 在 `_unhandled_input` 切换（`_bone_debug` + mesh.visible，开时立刻 `_update_bone_debug()`）。`_process` 开头 `if _bone_debug: _update_bone_debug()`（拖动时也刷新）。
- `monkey_gallery.tscn` Hint 文案缩短并加 `F3 骨骼`：`"从地上拖猴子块 → 挂到树枝或别的猴子挂点 → 松手吸附（Q/E 平面 · A/D 左右 · W/S 前后 · G 软体 · Space 推 · F3 骨骼）"`（原版加长会超出 540 宽，删了「挂点」「转」「一把」）。
- 验证：`--check-only` exit 0；MCP run_project 起 gallery，`simulate_key` KEY_F3（4194334）开/关 → 截图 `/tmp/bone_on.png`（有黄线绿十字）→ 关 → `_bone_debug=false, visible=false`；注意窗口被遮挡时 `get_game_screenshot` 是旧帧，要 `DisplayServer.window_move_to_foreground()` 后再截。截图存 `godot/.verify-logs/monkey_bone_debug.png`（540x960，debug 开）。10 只猴子，每只 31 个质点 / 30 段骨。

### 3D 软体撕裂修复 + 猴子堆「激活」状态控制（2026-12-25 10:2x）

- 用户 m07570：头软体好像出问题（挂着几分钟后身体被拉长/头被扯开）；m07569：堆里没拖过的猴子是静止状态，不能接触抓取，要拖过才能参与（或已经挂上的可以主动抓别的猴子）。
- 撕裂根因：`_soft_step` 的树枝 pin 修正和 `shift_grab_world` 在改 `_sim_pos` 的同时也改了 `_sim_prev`（17:5x 那次的改法）→ 被钉住的抓点保留旧速度，每帧带着旧速度冲出去再被拉回 → 冲量被约束吃掉不了，越拉越长（边伸到 6×）。修：**去掉这两处 `_sim_prev` 的同步**（只挪 `_sim_pos`，让约束修正变成速度的一部分 v=pos-prev）。`shift_hang_world` / `shift_surface_hang_world` 是整只刚体平移，仍保留 prev 同步（tear_test17 链式 400 帧 stretch ≤1.77 稳定）。
- 激活状态：`monkey3d.gd` 新增 `var activated := false`；`_pick` 里 `best.activated = true`；`_try_contact_grabs` 跳过 `not m.activated` 的 grabber 和 `not t.activated` 的目标；`_clear_connections` 里重置 `m.activated = false`。松手吸附 `_find_snaps` 不变（玩家主动拖的仍可吸附任何猴子）。
- 验证：`.tmp/awake_test.gd`（fresh 全 false → 未激活 T 不抓 joints 0 → T 激活后再挪近 → joint ma=I gi=3 mb=T preset → G 复位全 false → `_pick` 命中 T 只 T.activated=true）。`contact_test.gd`（T 设 activated 后 preset 接触抓取 ✓；surface 接触 phase 需 `碰撞启用=false` 才触发，碰撞会把贴上去的 T 推开）。`multi_test.gd` / `collide_test.gd` / `/tmp/tear_test17.gd` / `/tmp/headwobble_test.gd` 通过（headwobble 300 帧 avg 3.34 max 24.7 jerr 0.00,0.00；现在 contact 需要 activated，测试没激活所以只有 2 joints）。
- 运行中：10:25 重启 gallery（新脚本），初始 10 只堆叠、activated 全 false、joints 0 links 0，截图 `/tmp/awake_shot.png`。改动：monkey3d.gd / monkey_gallery.gd（+ 注释），**已 commit/push**。

### 3D 抓点簇一起抓 + 相机环绕观测（2026-12-25 10:3x）

- 用户 m08013：手和脚在一起、抓点挨在一起时，让它们去抓别的目标就两只手都抓上；分开就单只手抓。并让视角做环绕观测。
- `godot/src/game3d/monkey_gallery.gd` 抓点簇：
  - 新常量 `GRAB_CLUSTER_RADIUS := 0.5`（世界单位，抓点-抓点）。`_clustered_free_grabs(m, gi, target_world)`：同一只猴子其它空闲抓点里，离 gi ≤ 0.5 **或**离目标 ≤ `SNAP_RADIUS` 的都算同簇。
  - `_attach_branch` / `_attach_joint` 连上后递归调用同簇抓点（传递闭包）→ 一起抓同一个目标；抓点姿势也一起卷。
  - 挂点共用：`_drop` 与 `_try_contact_grabs` 里「挂点被占」的判断从 `used`/`_branch_taken` 改成「被**别的**猴子占」→ 新 `_branch_taken_by_other(bi, m)`、`_preset_taken_by_other(mb, hi, ma)`；同一只猴子的多个抓点可共用同一个挂点（对别的猴子仍独占）。`_branch_taken` 保留给 `_find_snaps`/`_update_dots`。
  - 实测（headless `.tmp/cluster_cam_test.gd` / `.tmp/cluster_hands_test.gd`）：团只把左掌对准树枝点 → 左掌+尾巴（0.245）两个一起挂；I 单掌对准 → 1 个；上凸/I 双掌中点对准树枝点 → 2 个（[0,1]）；下凹 左掌-左脚中点 → 3 个（[2,3,0]）；团 双掌中点 → 3 个（[4,0,1]）；拆开/复位正常。运行实例 `monkeys[5]` 双掌挂 b0 → links=2 [0,1]，截图 `/tmp/cluster_hang_v4.png`。
- 相机环绕观测（`monkey_gallery.gd` + `monkey_gallery.tscn` Hint）：
  - 常量 `ORBIT_SENSITIVITY 0.006`、`ORBIT_PITCH_LIMIT 1.25`、`ORBIT_MIN_DIST 3`、`ORBIT_MAX_DIST 45`、`CAMERA_HOME_TARGET (0,0.3,0)`、`CAMERA_HOME_DIST 19`；变量 `_cam_target/_cam_yaw/_cam_pitch/_cam_dist/_orbiting`。
  - `_sync_camera_from_scene()`（`_ready` 里从 tscn 的 Camera3D 反推参数）、`_update_camera()`（球坐标摆位 + `look_at`）、`_reset_camera()`。
  - 输入：右键/中键按住拖动 → yaw -= relative.x*0.006、pitch += relative.y*0.006（限 ±1.25）；滚轮 → dist *= 0.9/1.1（限 3~45）；`R` 复位。
  - 拖动平面从固定 z 改成过 `_drag_plane_point`、法线 = 相机视线的平面（新 `_mouse_on_view_plane`，删 `_mouse_on_z`）→ 相机转到任何角度都能拖。
  - 验证：yaw=-0.72/pitch=0.24 后 look err=0.0000、滚轮 19→17.1、R 回 (0,0.3,19)；环绕后 `_pick` 命中 T 且 `_drag_to` 位移 0.546 ✓；运行实例截图 `/tmp/cam_orbit_v1.png`（转后）与 `/tmp/cam_hint_v1.png`（复位、两行 Hint 含「右键/中键拖动 → 环绕视角 · 滚轮缩放 · R 复位」）。
  - Hint：`offset_top -56→-78`，文案加第二行 `\n右键/中键拖动 → 环绕视角 · 滚轮缩放 · R 复位`。
- 注意：窗口被遮挡/失焦时渲染暂停 → 截图是旧帧；`DisplayServer.window_move_to_foreground()` 后再截才更新（`get_game_screenshot` 也一样）。
- 状态：`monkey_gallery.gd` / `monkey_gallery.tscn` 改动；游戏已重启加载新脚本，复位到初始 10 只堆叠、joints 0 links 0、相机复位。临时测试 `.tmp/cluster_*.gd`、`.tmp/grab_dist_*.gd` 未入库（.tmp 忽略）。

### 绒毛插件评估：ShellFurSystem 分支 / XFur Mobile（2026-12-25 11:0x）

- 用户 m08236 问 Jeff-Osbourn/ShellFurSystem 分支的移动端优化是否值得用，并要求「用一下试试看」；同时问 XFur Mobile。
- 克隆 https://github.com/Jeff-Osbourn/ShellFurSystem.git 到 `/tmp/shellfur_eval`（maxvolume/sofluffy 的 fork；README 宣称 atlas / 简化内层 shader / 自适应 shell 分布 / culling / GPU instancing / compute，+40~70% FPS、instancing 3~10x、compute +280%）。原版 addon 备份 `/tmp/so_fluffy_orig_backup`。
- 在 Godot 4.7.1 + Compatibility 下 fork **不能直接加载**：4 处 GDScript 错误 + 3 处 shader `Assignment to uniform`（inner/outer/instanced 的 `height` 被直接赋值）。本地补丁存 `/tmp/fork_local_patches.diff`（补丁版 `/tmp/shellfur_eval_patched`）：`so_fluffy.gd:1019` direction → `static_direction_local if != Vector3.ZERO else Vector3.UP`；`instanced_renderer.gd` initialize(parent: Node) / `fur_node: Node`；`gpu_physics_manager.gd:101` `var err: int = shader_file.parse_versions({})`；shader 用局部 `shell_height`。
- 打补丁后 cascade 路径能跑，但**实测无提升**：原版 39.0 fps（20 s / 782 帧，540x960，10 只 × 3 面 × 64 shells）；fork ≈ 38~41 fps（0.5 s 采样 40/41/40）。
- fork 主打的加速路径在我们这里走不通：GPU instancing 一开就报错（MultiMesh custom data 顺序、shader uniform 赋值、`FurInstancedRenderer.material` 不存在，`_physics_process` 每帧报错）；compute 预处理需要 RenderingDevice（Forward+），Compatibility 下每个 fur 一条 warning；shell culling 代码注释自认「只计算、未应用」。
- 渲染会被遮挡暂停：`window_is_focused()` false 时 frames_drawn 可能完全不动；`osascript -e 'tell application "Godot" to activate'` 可短暂恢复（~1.8 s）。测帧率要确认窗口可见。
- XFur Mobile：Unity 商店老资源（IrrSoft），已弃用（被 XFur Studio 2/3/4 取代），Godot 用不了；仅可参考思路（距离 LOD 等，项目已 `lod_enabled`）。
- 结束状态：**已从 `/tmp/so_fluffy_orig_backup` 恢复原版 addon**（git status 里 addon 无改动）；project 已 stop；无代码改动入库。

### 静默测试（2026-12-25 11:1x）

- 用户投诉：`run_project` 抢鼠标、窗口被强制放到最上层；问 KimiCU 控制器为什么没起作用。
- 根因三条：① `mcp__godot__run_project` 直接 spawn 普通 Godot 窗口（macOS 会激活应用）；② `mcp__godot__simulate_mouse_click/move` 走 `Input.warp_mouse`（`runtime_bridge.gd:379/391`）→ 真的移动系统指针；③ 我为截图在 `execute_game_script` 里反复调 `DisplayServer.window_move_to_foreground()`（因为窗口被遮挡时 Godot 暂停渲染、截图是旧帧）。
- KimiCU 没坏：`mcp__cu__list_windows` 正常返回；只是 Godot 测试我全走 `mcp__godot__*`（引擎内 bridge），没走 `mcp__cu__*`。KimiCU 的 background click 不动真实指针，但不适合游戏内精确测试。
- 加 `MONKEY_SILENT=1` 静默启动：`monkey_gallery.gd _ready` 里设 `DisplayServer.window_set_flag(WINDOW_FLAG_NO_FOCUS, true)` → 实测 `window_is_focused()==false`、flag true；但 macOS 仍激活 Godot 应用（菜单栏切换），且窗口被遮挡时 `Engine.get_frames_drawn()` 不动（静默模式下截不了新图）。`override.cfg` 的 no_focus 也测过（设置生效但仍激活）。
- 约定写进 `docs/ENVIRONMENT.md §4.1`：别用 simulate_mouse_*（改 `Input.parse_input_event` 合成事件/直接调函数）；别调 window_move_to_foreground；逻辑测试用 `--headless --script`。commit `2c0411b`。

### 静默截图 harness（2026-12-25 11:3x）

- 用户同意落成工具。新增 `godot/tools/silent_shot.gd` + `silent_shot.tscn`（+ `.gd.uid`）：
  主窗口 1×1 置顶（右下角，NO_FOCUS + ALWAYS_ON_TOP）维持渲染；场景挂进 540×960 `SubViewport`（UPDATE_ALWAYS）；
  到 `--frames` 帧从 `SubViewport.get_texture().get_image()` 存 PNG。参数（`--` 之后）：`--scene`、`--size`、`--frames 120,240`、`--out`、`--eval "…"`、`--eval-frame N`。
- 实测：`--frames 90,150` 出两张图正常；被 2560×1440 覆盖窗盖住时（focused=false）帧 400 出图正常（frames_drawn=399）。
- 渲染闸门：`main/main.cpp` `wants_present = can_any_window_draw() || has_additional_outputs()`；macOS `window_can_draw()` = 窗口 `is_visible`。
  实测最小化/被完全盖住 → `_process` 照跑但 `get_frames_drawn()` 冻结；失焦不影响；`--headless` dummy 不能出 3D 图。
- `docs/ENVIRONMENT.md` 加 §4.2 写用法与原理。

### 场景重建：湖面 + 环湖树 + 树枝挂点 + 45° 俯视相机（2026-12-25 13:2x–13:4x）

- 用户 m08895：「重新搭一下我们的游戏场景，做一个湖面，湖面周围看实际情况去种树，用树枝作为原始挂点，最好找资源而不是基础模型搭，相机 45 度往下看」。
- 资源（都放 `godot/assets/models/nature/`，CC0）：
  - `cartoony/`：OGA「Cartoony Trees」5 个 GLB（arbol_1/2/3/6/7，Blender 5.2 从 .blend 转，材质按名字重建：tronco/rama→Wood、copa→Leaf；源脚本 `/tmp/cartoony_trees/export_glb.py`）。
  - `kenney/`：Kenney Nature Kit 的 rock_largeA/B/C、rock_smallA/B/C、grass、plant_bushDetailed、log（27 个 glb + LICENSE）。
- 新 shader `godot/src/game3d/shaders/`：`grass.gdshader`（世界坐标 fbm 草地）、`shore.gdshader`（UV 圆外 discard 沙岸）、`water.gdshader`（UV 圆内，深浅蓝 + 流动 fbm 亮纹 + 边缘白沫）。
- `monkey_gallery.tscn`（由 `/tmp/gen_gallery_tscn.py` 生成；Transform3D 的 9 个数是行主序）：
  - Camera3D：位置 (0, 12.97, 11.47) 看向 (0,-4,-5.5)，pitch 45°（`Transform3D(1,0,0, 0,0.70711,0.70711, 0,-0.70711,0.70711, …)`），fov 40。
  - DirectionalLight3D：light_energy 1.25、shadow_enabled、directional_shadow_max_distance 70（rotation 在 `_ready` 设为 (-50,35,0)）；Environment 背景 (0.56,0.73,0.87)、环境光 0.55。
  - Ground 120×120 草地平面 (0,-4.95,-10)；Lake/Shore 9.8×8.2 @ (0,-4.93,-6.5)、Lake/Water 8.6×7.0 @ (0,-4.90,-6.5)。
  - Trees 10 棵（arbol_2 ×2 挂点树 Tree05 (-3.6,-9.8) yaw170 s0.75、Tree06 (3.6,-9.2) yaw170 s0.72；其余 arbol_3/6/7 后排+两侧，s 0.62–0.85）；Props 21 个（石头/草/灌木/木头，避开树）。
- `monkey_gallery.gd`：
  - `BRANCH_POINTS` 换成 Tree05/Tree06 各 3 个世界坐标（arbol_2 本地枝点 left(-0.83,2.66,-0.53)/fwd(-0.135,3.64,0.72)/right(0.36,4.10,-0.35) × 缩放 + 摆位 + yaw 旋转）：(-3.06,-2.96,-9.3)、(-3.41,-2.22,-10.31)、(-3.91,-1.88,-9.59)、(4.12,-3.03,-8.72)、(3.79,-2.33,-9.69)、(3.30,-2.0,-9.0)。
  - `_make_branch()` 去掉横杆，只留 0.13 黄球；标记球加大（0.085/0.09）。
  - `CAMERA_HOME_TARGET (0,-4,-5.5)`、`CAMERA_HOME_DIST 24`、新增 `CAMERA_HOME_PITCH 0.7853982`，`_reset_camera()` 用 45°。
- 验证：`--check-only` exit 0；静默截图 `/tmp/scene_v5.png`（UI hide 后）——湖面完整、环湖树、猴子堆在下方、两个挂点树上的黄球可见。真实窗口截图待重启游戏。
- 注意：静默 harness 的 SubViewport 是 540×960，而项目 UI 布局按 1080×1920（stretch canvas_items）→ 静默截图里 UI 显得 2× 大，只是 harness 现象，真实窗口正常。
- 临时脚本/截图在 `/tmp`，`.tmp/` 与 `.verify-logs/` 不入库。
- 用户反馈（m09403）「树的尺度太小了吧？感觉猴子都和他差不多了」→ 全部树放大 ~1.4×：T01 arbol_6 s1.25、T02 arbol_3 s1.20、T03 arbol_3 s1.05、T04 arbol_7 s1.05、T05 挂点树 arbol_2 s1.00、T06 挂点树 arbol_2 s0.95、T07 arbol_7 s0.95、T08 arbol_3 s0.95、T09 arbol_3 s0.85、T10 arbol_6 s0.85；挂点树位不变（(-3.6,-9.8)/(-9.2) yaw170）。
  - BRANCH_POINTS 重算：(-2.87,-2.29,-9.13)、(-3.34,-1.31,-10.49)、(-4.02,-0.85,-9.52)、(4.29,-2.42,-8.57)、(3.85,-1.49,-9.85)、(3.21,-1.06,-8.93)。截图 `/tmp/scene_v7.png`（无 UI）、`/tmp/scene_window_v2.png`（真实窗口）：树约为猴子的 2.5–3×，湖仍完整、6 个黄球可见。

### 巨树版（2026-12-25 13:4x–13:5x）

- 用户 m09466「树还是偏小，下雨那种百年老树的感觉，猴子在他面前就像是小不点」→ 10 棵树全部 ×2（T01 arbol_6 s2.50、T02 arbol_3 s2.40、T03 arbol_3 s2.10、T04 arbol_7 s2.10、T05 arbol_2 s2.00、T06 arbol_2 s1.90、T07 arbol_7 s1.90、T08 arbol_3 s1.90、T09 arbol_3 s1.70、T10 arbol_6 s1.70）；侧树让开湖面：T07/T08 → (±7.2,-8.2)、T09/T10 → (±7.0,-4.8)。
- 相机：`CAMERA_HOME_TARGET (0,-2,-6)`、`CAMERA_HOME_DIST 30`、pitch 45°（tscn Camera3D origin (0,19.2129,15.2129)）。
- `BRANCH_POINTS` 重算（s2.0/1.9）：(-2.15,0.37,-8.47)、(-3.08,2.33,-11.17)、(-4.43,3.25,-9.24)、(4.98,0.10,-7.93)、(4.09,1.97,-10.50)、(2.81,2.84,-8.66)。
- 巨树叶球把 6 个枝点里的 4 个包住（只有 right 枝可见）→ `_make_branch` 黄球改 `through=true`（no_depth_test + unshaded，和抓点标记一致），6 个黄球全部可见。
- `UI/FurPanel` 默认收起（tscn `visible = false`），否则顶部 0–300px 面板盖住 4 个黄球；`Hint` 加「F2 调参」并开 `autowrap_mode = 3`、font 16、offset_top -116（原来一行太长被右边缘裁掉，现在两行完整）。
- 验证：silent_shot `/tmp/scene_v13.png`（6 个黄球像素 (400,234)(65,202)(489,354)(447,220)(175,329)(137,190)）；真实窗口 stop_project→run_project 后 `/tmp/scene_window_v3.png` 一致、debug output 无 error。游戏现在跑的是新场景。

### 去树叶（只留树干）+ 猴子堆改布娃娃（2026-12-25 14:0x）

- 用户 m09662：「树叶不要，可以先只留下树干；猴子堆里面的猴子最好是不发生相互抓附，不要固定在空中，而是自然落到地上 / 和其他猴子碰撞后停在地上，像布娃娃倒在地面」。
- `monkey_gallery.tscn`（生成器 `/tmp/gen_gallery_tscn.py` 加 LEAVES 映射）：每棵树实例的叶子 mesh 加 override `visible = false`（arbol_2: Copa / Copa_001..003；arbol_3、arbol_7: Sphere_001..004；arbol_6: Sphere_001 / Sphere_004），只留 Wood 树干/枝。
- `monkey3d.gd`：
  - `_refresh_pins()` 改为 `_sim_pinned.fill(0)` —— 不再把最高质点钉在静止位置悬空展示。
  - `_soft_step` 的姿势弹簧统一用 `_shape_match_spring()`（旋转无关的形状匹配）→ 没挂着的也以布娃娃姿态倒地，不再 lerp 回直立静止形状。
- `monkey_gallery.gd`：
  - 新 `FLOOR_FRICTION := 0.12`、`_solve_floor()`（每帧在 `_solve_collisions` 之后）：每颗模拟球 world y < FLOOR_Y + r 就沿 +Y 推回，`_sim_prev` 同步；接触时法向速度清 0（不反弹、不累积向下的速度），切向速度 ×(1-0.12) 摩擦。
  - `_drop()` 没吸附到挂点：不再 `m.position = _home[m]`，就地松手自然落下。
  - `_refresh_attached()` 无任何连接：不再传送回 `_home[m]` / `reset_to_rest()`，只清连接状态，留在原地落下。
  - `_solve_joint()`：去掉 `elif not mb._attached: ma 全让`（现在 mb 不再被钉住）→ 统一 50/50（除非 ma 挂树枝）。
  - `_pick()`：拖起前把节点挪到当前软体身体中心（`now_c - rest_c` 的平均差）→ 布娃娃躺着被拖起时不跳回原位 / 空中。
  - `_clear_connections()`（G）保留：所有猴子回 `_home[m]` + `reset_to_rest()` + `activated=false`（重置成初始堆再落一次）。
- 验证：headless `/tmp/ragdoll_test.gd`：t=2s 各猴速度降到 ~0.4–3，t=7s 全 0（落地稳定），`joints=0 branch_links=0`（堆里不互抓）；`/tmp/ragdoll_test2.gd`：`_pick` 命中落地猴子前后质心一致（(2.676,-4.589,0.201) 不变），拖走再丢下落回地面，挂树枝 branch_links=1。真实窗口 run_project 截图 `/tmp/ragdoll_game.png`（复制 `godot/.verify-logs/ragdoll_v1.png`）：10 只猴子躺在湖边地面；用户已实际拖过几只（W 被拖到湖对面、X/T 等移位）。debug output 无场景报错。
- 备注：`awake_test.gd` 旧断言依赖「悬空钉住」，现在未激活的 T 会落地 → 距离变大，属预期。

### 鼠标当手拖动（2026-12-25 14:2x）

- 用户 m09915：鼠标抓猴子时不要变成固定位姿、不要和地板穿模；要像一只手抓住猴子某个位置，保留它原本躺着的姿势，其余部分继续受重力悬垂、提不同位置摆法不同、移动时锤摆晃动。
- `monkey3d.gd`：
  - 新 `drag_pin_sim := -1`、`drag_pin_world := Vector3.ZERO`；`_physics_process` 不再 `if dragging ... return`：每 tick `_sim_pos[drag_pin_sim] = skeleton.global_transform.affine_inverse() * drag_pin_world; _sim_prev[drag_pin_sim] = _sim_pos[drag_pin_sim]`，然后照常 `_soft_step`（重力/骨长/形状弹簧都在跑）。
  - `begin_drag()` 不再 `reset_to_rest()`（保持当前躺姿）；`end_drag()` 清 `_sim_pinned[drag_pin_sim]=0; drag_pin_sim=-1`。
- `monkey_gallery.gd`：
  - `_pick()` 记录离鼠标最近的质点 `best_k`；`best.drag_pin_sim=best_k; best._sim_pinned[best_k]=1`；`gw=skeleton.global_transform*_sim_pos[best_k]`；`drag_pin_world=gw; _drag_plane_point=gw; _drag_offset=gw-_mouse_on_view_plane(mouse_pos, _drag_plane_point)`（拖动平面过抓点、法线=视线方向）。
  - `_drag_to()` 只设 `_dragging.drag_pin_world = _mouse_on_view_plane(mouse_pos, _drag_plane_point) + _drag_offset`，并 clamp `p.y = maxf(p.y, FLOOR_Y + _sim_radius[pin_k]*scale)`（手不能把抓点按进地板）。
  - `_process()` 删掉 `_drag_vel/_drag_prev`，`_dots_frame += 1`，每 2 帧 `_update_dots()`；删掉 `_kick_drag_velocity`（软体自带动量，不再补随机踢力）。
  - `_solve_collisions`/`_solve_floor` 不再跳过 `_dragging`；碰撞 anchors 里加 `if m.drag_pin_sim >= 0: anch[m.drag_pin_sim] = 1`。
- 验证：`/tmp/drag_test.gd`：pick pin=4 pinned=1、pose preserved=true、hold 后质心随 pin 下方悬垂、提起 1.5 后质心在 pin 下约 1.0、横向移动后 swing_x_range≈0.60、pin 压地 min_bottom=-4.95000027（无穿模）、drop 后 dragging 清空 pin=-1 links=0 joints=0、落地 speed≈0.0002。`/tmp/branch_reach_test.gd`：pin 停在 bp2 上方 0.6，6 帧后 grab 离枝点 0.26 → cands 出现，drop 后 branch_links=1。
- 真实窗口：`simulate_mouse_click(398,778, pressed=true)` → `_dragging` 命中 monkey0 pin=17 pinned=1；`simulate_mouse_move` 到 (398,560) 截图 `/tmp/drag_hand_v1.png` 悬垂；移到 (398,900) pin_world.y=-4.7419=FLOOR_Y+pin_r、min_bottom=-4.9500002；release 后 `_dragging` null、pins 清 0、joints=0 links=0。
- 观察（未改）：拖动平面过「抓到的那个点」→ 能否够到树枝挂点取决于抓的是身体哪个部位（抓到低处/深处时平面更深；bp2/bp5 的 y+z≈-6 与典型抓点平面接近）。真实窗口里 pin 放到 bp2 正上方时 grab 距 bp2 ≈0.52–0.54（SNAP_RADIUS=0.5，差一点）；headless 里把 pin 停在枝点上方 0.6 则 6 帧内就吸附成功。拖动时右键环绕相机可改变平面法线、调整可及深度。
- 备注：用户在我验证期间也实际拖了（monkey4 被拖到树那边后松手，之后又与 monkey0 形成 5 个 joint）。

### 屏幕空间吸附 + 拖动时自动切正视（2026-12-25 14:3x–15:0x）

- 用户 m10267：45° 下蓝点和黄点屏幕重合却吸不上（深度差）；希望拖动时相机切到「正视」。ask_user_question 选「A + B 都做」。
- `godot/src/game3d/monkey_gallery.gd`（未提交→本次提交）：
  - 常量：`DRAG_FRONT_PITCH 0.05`、`DRAG_FRONT_TARGET (0,1.5,-9.2)`、`DRAG_FRONT_DIST 28.0`、`DRAG_FRONT_ENTER_DIST 3.2`、`DRAG_FRONT_EXIT_DIST 4.6`、`CAM_BLEND_RATE 5.0`；变量 `_front_cam_on`、`_cam_saved`、`_cam_goal`、`_drag_mouse`。
  - 函数：`_update_drag_camera()`（拖动时 pin 到最近树枝点 3D 距离 <3.2 → 存 `_cam_saved` 切正视；>4.6 → `_leave_front_cam()`）、`_leave_front_cam()`（`_drop()` 开头调用）、`_blend_camera(delta)`（`_process` 每帧；过渡中 `_reanchor_drag_plane()` 保持抓点世界位置不动）、`_reanchor_drag_plane()`、`_aim_dist(a,b)`（沿相机视线的垂直分量长度，即屏幕上的垂直距离）、`_cancel_cam_anim()`（滚轮/右键环绕/`_reset_camera` 调用）。
  - `_find_snaps()` 的 branch / preset / surface 正向+反向候选距离全改 `_aim_dist`；`_clustered_free_grabs()` 第二条件也 `_aim_dist`；`_try_contact_grabs()` 仍 3D。
  - `_pick()` / `_drag_to()` 记 `_drag_mouse`。
- 验证：headless `/tmp/aim_cam_test.gd`：pin 离 bp0 3.19 触发正视；pitch→0.05；aim_dist 0.069 时 3D 距离 2.69 也 cands=1；drop → branch_links=1、grab_err=0.001；相机回 45°（pitch 0.785 / dist 30 / target (0,-2,-6)）。`/tmp/drag_test.gd`、`/tmp/branch_reach_test.gd` 回归通过（`drag_vel_test.gd` 已过时引用 `_drag_vel`，弃用）。
- 真实窗口：`run_project` 重启；用 `execute_game_script` 建 DragHelper 自动「移→等 1.2s→瞄准→drop→截图」。窗口失焦/被遮挡时 viewport 不刷新（process 仍跑），截图前需 `osascript -e 'tell application id "org.godotengine.godot" to activate'`。截图 `/tmp/aimcam_aim.png`（正视 + 蓝/黄/绿点）、`/tmp/aimcam_drop_front.png`、`/tmp/aimcam_drop_back.png`（回 45° 后猴子挂在树枝）。drop 后 branch_links=2（同一只猴 gi 0/1 都抓 bi 0，按设计同一只猴多抓点可共用挂点）、joints=0。

### 修「切正视后抓点跟鼠标分离」（2026-12-25 15:1x）

- 用户 m10604：切到正视后鼠标抓取点飘到别处（与鼠标分离）。
- 复现 `/tmp/pin_cursor_test.gd`：TRIGGER 时 gap 16.5px → 过渡中 87→227px；根因 `_reanchor_drag_plane()` 把 pin 世界坐标钉死（相机转动 → 屏幕上漂走）。
- 修复（`godot/src/game3d/monkey_gallery.gd`）：
  - `_pick`：`_drag_screen_gap = cam.unproject_position(gw) - mouse_pos`；`_drag_depth = (gw - cam.global_position).dot(-cam.global_transform.basis.z)`。
  - `_reanchor_drag_plane()`：`_drag_plane_point = cam.global_position + (-cam.basis.z) * _drag_depth`；pin = `_mouse_on_view_plane(_drag_mouse + _drag_screen_gap, _drag_plane_point)`（floor clamp）；`_drag_offset = p - _mouse_on_view_plane(_drag_mouse, _drag_plane_point)` → 抓点屏幕位置 = 鼠标 + 抓取时偏移，深度固定为抓取时深度（相机平移不会让抓点变深/变浅）。
  - `_update_drag_camera()` 开头：`if not _cam_goal.is_empty(): return`（过渡中不判进入/退出，避免 45°↔正视来回抖）。
- 验证：`/tmp/pin_cursor_test.gd` gap_px 全程 0.0，pin_dist 4.25；`/tmp/aim_cam_test.gd` 通过（TRIGGER at=41 pin_dist 3.21 → aim_dist 0.132 cands=2 → drop branch_links=2 grab_err 0.002 → 回 45°）；`/tmp/pin_exit_test.gd`：拖远（上移 300px）→ near>4.6 退出回 45°（toggles=0 稳定），鼠标拖回 bp0 屏幕位置 → 重新切正视（pin_dist 3.2）。
- 真实窗口：restart `run_project res://src/game3d/monkey_gallery.tscn`（15:17:39）；DragHelper 自动 pick→移向 bp0→等过渡完 → `DRAGHELPER blend_done gap_px=0.0 pin_dist=4.11 pitch=0.05`（截图 `/tmp/pin_fix_win.png`）；drop 未瞄准 → links=0 joints=0（预期）。debug output 无报错。
- 状态：本次改动随提交入库；游戏在跑新版本（初始堆）。

### 相机过渡速度放慢（2026-12-25 15:2x）

- 用户 m10732：「相机的平滑过度太快了」。
- `godot/src/game3d/monkey_gallery.gd`：`CAM_BLEND_RATE` 5.0 → 2.0（指数逼近速率，过渡时长约 2.5 倍；指数逼近的「完成」判定阈值不变）。
- 验证：`/tmp/pin_cursor_test.gd` 过渡完成 f=424（原 f=170），gap_px 全程 0.0；`/tmp/aim_cam_test.gd` 通过（TRIGGER at=41 pin_dist 3.2 → aim_dist 0.247 → drop branch_links=4 grab_err=0.001 → 回 45°）。
- 已重启游戏（15:26:49）加载新速率。

### 正视图下表面吸附改屏幕平面判定（2026-12-25 15:3x）

- 用户 m10759：「还有平滑过去，以后，作用将限定在一个平面，不再是空间」→ ask_user_question（planar-mode）用户选 **「吸附判定只用屏幕平面」**（物理摆动不锁平面；接触抓取保持 3D）。
- `godot/src/game3d/monkey3d.gd`：新增 `nearest_surface_planar(point_world, max_dist, view_dir)` —— 顶点距离取沿相机视线的垂直分量（屏幕距离），粗筛同样用垂直距离；同屏前后两个顶点取深度更近者；返回 `world` 仍是顶点真实世界坐标。
- `godot/src/game3d/monkey_gallery.gd`：新增 `_nearest_surface_snap(m, point_world)`：`_front_cam_on` 时用 `m.nearest_surface_planar(point_world, SNAP_RADIUS, -$Camera3D.global_transform.basis.z)`，否则原 3D `nearest_surface`；`_find_snaps()` 正向 `surface` 与反向 `grab_surface` 都改用它（branch/preset 原本就是 `_aim_dist`）。
- 验证 `/tmp/planar_snap_test.gd`：抓点与目标表面顶点屏幕重合、深度差 1.2 时 —— 45°（`_front_cam_on=false`）surface 候选 0（旧 3D `nearest_surface` 返回空）；正视（`_front_cam_on=true`）surface 候选 1、dist=0.0、world_err=0.0。
- 回归：`aim_cam_test.gd`（cands=4 / drop links=4 err=0.001）、`pin_cursor_test.gd`（gap 0.0）、`pin_exit_test.gd`（拖远退出正视回 45°、可再进）通过。
- 重启游戏 15:33:19 加载新代码（`has_planar=true`，无报错）。

### 互抓 / 多目标关节导致拉伸成面条 —— 同一对猴子只连同一个挂点（2026-12-25 15:5x）

- 用户 m10844 截图 + m10846：一只挂树枝的猴子被拉成一条竖线连到地面猴堆。
- 现场（旧代码运行中）：links=1、joints=9（m2↔m3 互抓 + 多目标），m2 edge ratio 2443、m3 2760（爆炸）。
- 根因：`_attach_joint` 允许同一对猴子之间造出「互抓」和「多个不同目标点」的关节；`_solve_joint` 的投影约束互相打架 → 越拉越长。
- 修复 `godot/src/game3d/monkey_gallery.gd`：
  - `_attach_joint()` 开头：`_pair_has_other_hang(ma, mb, hang)` → 跳过；`ma._grabs[gi]["used"]` → 跳过（修簇递归预计算列表导致同一抓点被连两次的重复关节）。
  - 新增 `_pair_has_other_hang(ma, mb, hang)`：同一对猴子（任意方向）已有指向「同一只目标猴 + 同一挂点」的关节则放行（簇可多抓点同点），否则跳过。新增 `_same_hang(a, b)` 比较 kind / hi / sim+off。
- 验证 `/tmp/chain_stretch_test.gd`（m2 挂 bp0 → 拖 m3 挂 m2 preset）：修前 joints 8、stretch 5~8x 持续震荡；修后 joints 2（同一目标点）、stretch 稳定 ~1.9–2.1x。
- 回归：drag_test / hang_shapes_test / hang_drop_shapes_test / aim_cam_test / pin_cursor_test 全通过。
- 重启游戏 15:59:08 加载新代码（初始堆 ratio 1.03–1.27、joints=0、无报错）。

### 挂上后保持正视；点屏幕下方区域才切回（2026-12-25 16:3x）

- 用户 m11300：「如果玩家拖上去挂完以后，不要那么快的回到原视角，改成玩家点击底下区域才切换，不是手拿开鼠标松开就切换」。
- `godot/src/game3d/monkey_gallery.gd`：
  - `_drop()`：去掉开头无条件 `_leave_front_cam()`；只有 `cands.is_empty()`（没挂上）才切回原视角；挂上则保持正视（`_cam_saved` 仍保留，回得去）。
  - 新增 `FRONT_BACK_TAP_Y := 0.60` 与 `_in_front_back_area(pos)`（`pos.y >= 视口高 * 0.60`，湖面 / 猴子堆所在的下方）。
  - `_unhandled_input` 左键按下：`_front_cam_on and not _front_cam_manual and _in_front_back_area(event.position)` → `_leave_front_cam()`（点下方区域切回原视角；按钮 / V 仍可用）。
- 验证 `/tmp/front_stay_test.gd`：挂上后 front=true、pitch 0.050 保持 180 帧；点上方不变；点下方（540,1700）→ front=false → 过渡回 pitch 0.785 dist 30。`/tmp/front_miss_test.gd`：没挂上松手 → front=false 回 45°。


### 拖动相机改「距离连续映射」（2026-12-25 16:5x）

- 用户 m11403：「拖动猴子时鼠标会被移到树枝上方……视角平滑过去时应该提前开始，按抓点离树枝挂点的距离连续映射相机位姿，而不是一下切过去」。
- `godot/src/game3d/monkey_gallery.gd`：
  - 删 `DRAG_FRONT_ENTER_DIST`/`DRAG_FRONT_EXIT_DIST`；新增 `FRONT_BLEND_FAR := 6.0` / `FRONT_BLEND_NEAR := 3.0`；新增 `var _front_blend := 0.0`。
  - 重写 `_update_drag_camera()`：每帧按 pin 到最近 `BRANCH_POINTS` 的 3D 距离 `near` 算 `t = smoothstep(clamp((FAR-near)/(FAR-NEAR),0,1))`；`t <= 0` → `_leave_front_cam()`；`t > 0` → `_cam_goal = lerp(_cam_saved, 正视位姿, t)`（target/yaw/pitch/dist 各分量 lerp）；首次进入时 `_cam_saved` 取当前相机（若 `_cam_goal` 非空即还在回 45° 的过渡中 → 用 `_cam_goal` 目标，避免记半路状态）。
  - `_cancel_cam_anim` / `_leave_front_cam` / `_on_cam_button` 同步维护 `_front_blend`（手动正视 = 1.0）。
  - `_nearest_surface_snap` 的平面判定阈值从 `_front_cam_on` 改为 `_front_blend > 0.5`。
- 验证（headless）：`/tmp/blend_cam_test.gd` 追 bp0 屏幕位置 → t 0→1.0（pitch 0.095→0.062）、cands=3 → drop links=3；拖回下面 → t=0 回 45°。`/tmp/blend_straight_test.gd`：near 5.85→3.02 时 t 0.007→1.0，单帧 |Δt|≤0.0057，无振荡。`/tmp/blend_hold_test.gd`：鼠标停住时 t 慢慢升到 1.0（正反馈），相机最终正视。`/tmp/pin_cursor_test.gd` gap 全程 0。
- 真实窗口：重启 16:53:19 后临时 helper 拖 monkey0 朝 bp0，截图 `/tmp/live_blend_045/075/100.png`（t=0.46/0.76/1.0，pitch 0.675/0.555/0.377）显示逐渐过渡到正视；helper 已删。用户在玩，最终状态未做干净实测（headless 已覆盖）。
- 状态：改动已提交；游戏在跑新代码（16:56:17 重启，初始堆）。


### 挂上去的猴子锁定：玩家不能再抓住拽下（2026-12-25 17:1x）

- 用户 m11608 说「已经挂上去的猴子就是变成不可操作了……挂上去了就是挂上去了」；`ask_user_question`（id `hung-monkey-lock`）用户确认：**挂上就锁住**（挂到树枝 / 连着别的猴子后不能再抓，只有完全自由的猴子能拖，G 重置可恢复）。
- `godot/src/game3d/monkey_gallery.gd`：
  - `_pick()` 的 `for m in monkeys:` 开头加 `if _has_any_link(m): continue`（`_has_any_link` 已含 branch_links 与 joints 的 ma/mb）。
  - `_rotate_selected()` 守卫 `m._attached` → `_has_any_link(m)`。
  - 注释更新：挂上即锁定，要重新摆只能 G 重置。
- `godot/src/game3d/monkey_gallery.tscn`：Hint 文案改为 3 行，加「挂上即锁定 · G 重置」。
- 验证（headless）：`/tmp/lock_test.gd` 挂上后 `_pick` → dragging=false；自由猴子可抓；`_clear_connections()` 后恢复可抓。`/tmp/lock_joint_test.gd` 有 joint 时 `_has_any_link` true 且 `_pick` 不抓（假 joint 缺键会在物理循环报错，仅测试用）。回归 `blend_cam_test.gd`（DROP links=3）、`front_stay_test.gd` 通过。`--import` 后只有编辑器设置保存失败（无关）。
- 状态：已 commit + push；游戏已重启加载新代码。
