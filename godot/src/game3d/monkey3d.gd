extends Node3D
## 3D 猴子身体（throwaway 原型）
##
## 模型 = OpenGameArt 上 tomk 的 CC0 卡通猴（monkey_rigged.scn = 原 FBX 34 骨 + 加出来的 12 根手指骨）。
## 形状 = 骨骼姿势：不同 shape_id 把肩 / 髋绕骨架 Z 轴转成不同角度，猴子就摆成 I / L / T / X / W。
## 绒毛 = sofluffy：尾巴 / 身体 / 头 三个 surface 各挂一个 Fur 节点（各用自己那张贴图）。
## 抓点 / 挂点分开：抓点 = 长在身上的 5 个固定抓取点（左右手掌 / 左右脚掌 / 尾巴尖）；
## 挂点 = 别的猴子身上可以被抓的地方（预设挂点 + 表面任意点）。

const FUR_SCRIPT := preload("res://addons/so_fluffy/so_fluffy.gd")
const MONKEY_SCENE := preload("res://assets/models/monkey_tomk/monkey_rigged.scn")

## 模型缩放与竖向偏移：模型原高 5.04 → 约 2.0，范围对齐原来的程序猴（脚 -0.87、头 1.15）
const MODEL_SCALE := 0.4
const MODEL_Y_OFFSET := -0.31

## 绒毛根部颜色（sofluffy 默认 height_col = pow(h,0.9)，h=0 是纯黑：
## 毛间和轮廓处会露出黑底 → 黑点 + 头顶「黑帽子」；用 0.62 灰 → 白 的渐变把根部提亮）
const FUR_ROOT_COLOR := Color(0.62, 0.60, 0.56)
const FUR_TIP_COLOR := Color(1.0, 1.0, 1.0)

## 要长毛的 surface：0 眼睛 / 1 尾巴 / 2 身体 / 3 头
const FUR_SURFACES: Array[int] = [1, 2, 3]

## 形状 = 骨骼姿势：骨名 → 角度（度）。
## 数字 = 绕骨架 Z 轴（屏幕法线）转；Vector3(x, y, z) = 依次绕骨架 X / Y / Z 轴转。
## 正 Z = +X 转向 +Y（正面看逆时针）；正 X = +Y 转向 +Z（往屏幕外倾）；正 Y = +Z 转向 +X。
## 模型静止姿势：双臂斜下外张约 35°，双腿竖直向下，正面朝 +Z。
## 姿势只是「形状」；猴子节点本身可任意旋转（画廊 Q/E/A/D/W/S），同一形状能朝任何角度。
## 上凸 / 下凸 共用：尾巴拉直、双臂并拢、脚掌放平（腿本来竖直向下）
const POSE_STRAIGHT: Dictionary = {
	"b_Tail01": Vector3(50.8, 0, 0), "b_Tail02": Vector3(-13.5, 0, 0),
	"b_Tail03": Vector3(-40.5, 0, 0), "b_Tail04": Vector3(-25.2, 0, 0),
	"b_Tail05": Vector3(9.6, 0, 0), "b_Tail06": Vector3(22.5, 0, 0),
	"b_Left_UpperArm": -35.0, "b_Right_UpperArm": 35.0,
	"b_Left_Foot01": Vector3(90, 0, 0), "b_Right_Foot01": Vector3(90, 0, 0),
}

## 上凹 / 下凹 共用：四肢朝骨架 +Z（肚皮方向）前伸。配合朝向：仰躺（下凸朝向）→ 四肢朝上；趴（上凸朝向）→ 四肢朝下
const POSE_CUP: Dictionary = {
	"b_Left_UpperArm": Vector3(0, -90, 45), "b_Right_UpperArm": Vector3(0, 90, -45),
	"b_Left_Leg01": Vector3(-90, 0, 0), "b_Right_Leg01": Vector3(-90, 0, 0),
	"b_Left_Foot01": Vector3(90, 0, 0), "b_Right_Foot01": Vector3(90, 0, 0),
}

## 团：脊柱三节前屈 60°、头再低一点、大腿抬到胸前、小腿折回、双臂前伸抱膝、尾巴绕身
const POSE_BALL: Dictionary = {
	"b_Spine01": Vector3(30, 0, 0), "b_Spine02": Vector3(30, 0, 0), "b_Spine03": Vector3(30, 0, 0),
	"b_Neck": Vector3(20, 0, 0), "b_Head": Vector3(25, 0, 0),
	"b_Left_Leg01": Vector3(-140, 0, 0), "b_Right_Leg01": Vector3(-140, 0, 0),
	"b_Left_Leg02": Vector3(-110, 0, 0), "b_Right_Leg02": Vector3(-110, 0, 0),
	# 上臂 / 前臂用「瞄准膝盖前方」算出来的四元数（骨架空间）：双手抱住小腿
	"b_Left_UpperArm": Quaternion(-0.3306, -0.3440, -0.5052, 0.7192),
	"b_Right_UpperArm": Quaternion(-0.3306, 0.3440, 0.5052, 0.7192),
	"b_Left_ForeArm": Quaternion(-0.4296, -0.4821, 0.5620, 0.5169),
	"b_Right_ForeArm": Quaternion(-0.4296, 0.4821, -0.5620, 0.5169),
	# 尾巴从身侧绕到身前（绕 Y 轴）
	"b_Tail01": Vector3(0, 70, 0), "b_Tail02": Vector3(0, 45, 0), "b_Tail03": Vector3(0, 45, 0),
	"b_Tail04": Vector3(0, 45, 0), "b_Tail05": Vector3(0, 40, 0), "b_Tail06": Vector3(0, 35, 0),
}

const POSES: Dictionary = {
	# 长条：两臂举过头顶，双腿并拢，整个人是一条竖线
	"I": {"b_Left_UpperArm": 125.0, "b_Right_UpperArm": -125.0},
	# L 形：右臂上举（正面看左边竖线）+ 左臂平伸（往右横线），双腿并拢
	"L": {"b_Right_UpperArm": -125.0, "b_Left_UpperArm": 35.0},
	# 宽条：两臂平伸，双腿并拢
	"T": {"b_Left_UpperArm": 35.0, "b_Right_UpperArm": -35.0},
	# 十字：两臂平伸 + 两腿分开
	"X": {"b_Left_UpperArm": 35.0, "b_Right_UpperArm": -35.0, "b_Left_Leg01": 38.0, "b_Right_Leg01": -38.0},
	# 双尾（W 形）：两臂斜下垂（静止姿势）+ 两腿分开，四条肢向下外张
	"W": {"b_Left_Leg01": 38.0, "b_Right_Leg01": -38.0},
	# 上凸：身体横放趴着（节点绕 Z 90° 再绕 X 90°），尾巴拉直朝上，双臂双腿并拢拉直
	"上凸": POSE_STRAIGHT,
	# 下凸：身体横放仰躺（节点绕 Z 90° 再绕 X -90°），尾巴拉直朝下，双臂双腿并拢拉直
	"下凸": POSE_STRAIGHT,
	# 上凹：仰躺，四肢朝肚皮方向（+Z）前伸，抬头和尾巴 → 一个「凵」形槽
	"上凹": POSE_CUP,
	# 下凹：趴着，四肢朝肚皮方向（+Z）前伸 → 一个「∏」形槽
	"下凹": POSE_CUP,
	# 团：抱膝蜷成一团，脊柱前屈，尾巴绕到身侧
	"团": POSE_BALL,
}

## 形状朝向：shape_id → 节点 rotation_degrees（Godot YXZ 顺序）。
## 没列出的 = 面向屏幕。上凸 / 下凹 = 面朝下、头朝左；下凸 / 上凹 = 面朝上、头朝左。
const SHAPE_FACING: Dictionary = {
	"上凸": Vector3(90, -90, 0),
	"下凸": Vector3(-90, 90, 0),
	"上凹": Vector3(-90, 90, 0),
	"下凹": Vector3(90, -90, 0),
}

## 预设挂点：形状 → [{名, 骨(数组), 类型}]（类型 0=顶 1=底 2=侧）
## 一个挂点可以由多根骨取平均（I/L 的「顶」= 双手中点，对称地挂着不会歪）。
## 别的猴子的抓点可以抓在这些点上；除此之外还能抓表面任意一点。
## 上凸 / 下凸 的挂点：尾巴尖、头、双手、双脚
const HANG_STRAIGHT: Array = [
	{"name": "尾巴尖", "bones": ["b_Tail07"], "type": 0},
	{"name": "头", "bones": ["b_Head"], "type": 2},
	{"name": "左手", "bones": ["b_Left_Hand2"], "type": 2},
	{"name": "右手", "bones": ["b_Right_Hand2"], "type": 2},
	{"name": "左脚", "bones": ["b_Left_Foot02"], "type": 2},
	{"name": "右脚", "bones": ["b_Right_Foot02"], "type": 2},
]

## 上凹 / 下凹 的挂点：四肢末端 + 头
const HANG_CUP: Array = [
	{"name": "左手", "bones": ["b_Left_Hand2"], "type": 2},
	{"name": "右手", "bones": ["b_Right_Hand2"], "type": 2},
	{"name": "左脚", "bones": ["b_Left_Foot02"], "type": 2},
	{"name": "右脚", "bones": ["b_Right_Foot02"], "type": 2},
	{"name": "头", "bones": ["b_Head"], "type": 2},
]

## 团 的挂点：头 + 尾巴尖
const HANG_BALL: Array = [
	{"name": "头", "bones": ["b_Head"], "type": 0},
	{"name": "尾巴尖", "bones": ["b_Tail07"], "type": 2},
]


const HANG_PRESETS: Dictionary = {
	"I": [
		{"name": "顶", "bones": ["b_Left_Hand2", "b_Right_Hand2"], "type": 0},
		{"name": "底", "bones": ["b_Left_Foot02", "b_Right_Foot02"], "type": 1},
	],
	"L": [
		{"name": "顶", "bones": ["b_Left_Hand2", "b_Right_Hand2"], "type": 0},
		{"name": "底", "bones": ["b_Right_Foot02"], "type": 1},
		{"name": "左脚", "bones": ["b_Left_Foot02"], "type": 2},
	],
	"T": [
		{"name": "顶", "bones": ["b_Head"], "type": 0},
		{"name": "左手", "bones": ["b_Left_Hand2"], "type": 2},
		{"name": "右手", "bones": ["b_Right_Hand2"], "type": 2},
		{"name": "底", "bones": ["b_Left_Foot02", "b_Right_Foot02"], "type": 1},
	],
	"X": [
		{"name": "顶", "bones": ["b_Head"], "type": 0},
		{"name": "左手", "bones": ["b_Left_Hand2"], "type": 2},
		{"name": "右手", "bones": ["b_Right_Hand2"], "type": 2},
		{"name": "底", "bones": ["b_Left_Foot02", "b_Right_Foot02"], "type": 1},
	],
	"W": [
		{"name": "顶", "bones": ["b_Head"], "type": 0},
		{"name": "左手", "bones": ["b_Left_Hand2"], "type": 2},
		{"name": "右手", "bones": ["b_Right_Hand2"], "type": 2},
		{"name": "底", "bones": ["b_Left_Foot02", "b_Right_Foot02"], "type": 1},
	],
	# 上凸 / 下凸（横放拉直）：尾巴尖、头、四肢末端都能挂
	"上凸": HANG_STRAIGHT,
	"下凸": HANG_STRAIGHT,
	# 上凹 / 下凹（四肢前伸成槽）：四肢末端和头
	"上凹": HANG_CUP,
	"下凹": HANG_CUP,
	# 团：头和尾巴尖
	"团": HANG_BALL,
}

## 软体固定步长（和 2D 软体一样 1/60）
const SOFT_DT := 1.0 / 60.0
## 拖动成型：每步把质点往方块姿势拉的力度（× 成型进度 0→1）。
## 配合 拖动成型时间=2s：约 0.5s 拉到 1/3，1s 拉到 8 成，1.5~2s 完全成型（渐进，不是一下弹回去）。
const DRAG_POSE_PULL := 0.12
## nearest_surface 的粗筛余量：顶点离最近质点的最大距离（缩放 0.4 下实测 ~1.24）+ 余量
const SURFACE_COARSE_MARGIN := 1.5
## 不参与软体模拟的骨骼：b_Root 在脚底原点是假根；眼睛是头的附属
## 手指骨也不模拟：它们只跟着 Hand2 走，由「抓取姿势」单独卷起来
const SOFT_SKIP_BONES: Array[String] = [
	"b_Root", "b_Right_Eye", "b_Left_Eye",
	"b_Left_Finger1A", "b_Left_Finger1B", "b_Left_Finger2A", "b_Left_Finger2B", "b_Left_Finger3A", "b_Left_Finger3B",
	"b_Right_Finger1A", "b_Right_Finger1B", "b_Right_Finger2A", "b_Right_Finger2B", "b_Right_Finger3A", "b_Right_Finger3B",
]

## 抓点（固定的解剖点，一只猴子 5 个）：名 / 骨 / 骨局部偏移 / 类型 / 左右
## 手掌偏移 0.05 = 手腕到指根之间（Hand2 局部 x 是「腕 → 指尖」）
const GRAB_DEFS: Array = [
	{"name": "左手掌", "bone": "b_Left_Hand2", "offset": Vector3(0.05, 0.0, 0.0), "kind": "hand", "side": "Left"},
	{"name": "右手掌", "bone": "b_Right_Hand2", "offset": Vector3(0.05, 0.0, 0.0), "kind": "hand", "side": "Right"},
	{"name": "左脚掌", "bone": "b_Left_Foot02", "offset": Vector3.ZERO, "kind": "foot", "side": "Left"},
	{"name": "右脚掌", "bone": "b_Right_Foot02", "offset": Vector3.ZERO, "kind": "foot", "side": "Right"},
	{"name": "尾巴尖", "bone": "b_Tail07", "offset": Vector3.ZERO, "kind": "tail", "side": ""},
]

## 抓取姿势：手指 / 脚 / 尾巴卷起来的关节角（度）
const FINGER_CURL_A := 70.0
const FINGER_CURL_B := 80.0
const FOOT_CURL := 22.0
const TAIL_CURL := 18.0
## 每根骨用哪根子骨的方向来定朝向；没列出的（叶子）继承父骨的旋转
const SOFT_PRIMARY: Dictionary = {
	"b_Hip": "b_Spine01",
	"b_Spine01": "b_Spine02",
	"b_Spine02": "b_Spine03",
	"b_Spine03": "b_Neck",
	"b_Neck": "b_Head",
	"b_Left_Shoulder": "b_Left_UpperArm",
	"b_Left_UpperArm": "b_Left_ForeArm",
	"b_Left_ForeArm": "b_Left_Hand",
	"b_Left_Hand": "b_Left_Hand2",
	"b_Right_Shoulder": "b_Right_UpperArm",
	"b_Right_UpperArm": "b_Right_ForeArm",
	"b_Right_ForeArm": "b_Right_Hand",
	"b_Right_Hand": "b_Right_Hand2",
	"b_Left_Leg01": "b_Left_Leg02",
	"b_Left_Leg02": "b_Left_Foot01",
	"b_Left_Foot01": "b_Left_Foot02",
	"b_Right_Leg01": "b_Right_Leg02",
	"b_Right_Leg02": "b_Right_Foot01",
	"b_Right_Foot01": "b_Right_Foot02",
	"b_Tail01": "b_Tail02",
	"b_Tail02": "b_Tail03",
	"b_Tail03": "b_Tail04",
	"b_Tail04": "b_Tail05",
	"b_Tail05": "b_Tail06",
	"b_Tail06": "b_Tail07",
}

@export var shape_id: String = "T":
	set(v):
		shape_id = v
		apply_pose()
		_apply_facing()

@export var tint: Color = Color("#e8a05a"):
	set(v):
		tint = v
		_apply_tint()

@export_group("绒毛")
## 壳层数：越多毛越密，越吃性能
@export_range(4, 128, 1) var 壳数 := 64
## 毛长（骨架单位；模型缩放了 0.4，挂到 sofluffy 上要除以缩放）
## 0.05 是「脸还看得见」的长度；再长会把眼睛和嘴埋掉
@export_range(0.0, 0.5, 0.005) var 毛长 := 0.05
## 毛密度：越小毛丝格越粗、亚像素噪点越少
@export_range(0.05, 3.0, 0.01) var 毛密 := 0.3
## 凌乱度：越小毛越齐、噪点越少
@export_range(0.0, 1.0, 0.01) var 凌乱度 := 0.2
## 毛粗细：越粗越不容易露出黑底
@export_range(0.5, 4.0, 0.05) var 毛粗细 := 2.0

@export_group("软体")
## 软体开关：关掉 = 硬邦邦的静止姿势；打开 = 关节当 PBD 质点，受重力下垂、会晃
@export var 软体启用 := true:
	set(v):
		软体启用 = v
		if skeleton != null:
			apply_pose()
## 重力（骨架单位/s²）：模型缩放 0.4 → 1 骨架单位 = 0.4 m，9.8 m/s² ≈ 24.5
@export_range(0.0, 100.0, 0.5) var 重力 := 24.5
## 姿势刚度（硬度）：每次迭代把质点拉回目标姿势的比例（越小越软、垂得越狠）
## 0.001 = 软到被吊着会折；0.02 = 挂着只轻微弯；0.1 = 几乎保持原形（运行时可调，面板「软体」页签）
@export_range(0.0, 0.2, 0.0005) var 姿势刚度 := 0.02
## 骨长刚度：相邻关节的距离约束（1 = 骨头拉不长）
@export_range(0.1, 1.0, 0.01) var 骨长刚度 := 0.9
## 软体阻尼（1/s）：越大晃几下就停
@export_range(0.0, 20.0, 0.1) var 软体阻尼 := 0.9
## 约束迭代次数
@export_range(1, 16, 1) var 迭代次数 := 8
## 拖动成型时间（秒）：鼠标抓着拖着走时，软体从「被手提着垂下」逐渐过渡回预设方块姿势（0→1）。
## 0 = 永远保持物理悬垂；2 = 抓 2 秒后完全成型（挂树枝前更好对准）。
@export_range(0.0, 5.0, 0.1) var 拖动成型时间 := 2.0

var skeleton: Skeleton3D
var body: MeshInstance3D
## 第一个 Fur 节点（fur_panel 的 refresh 从这里读回参数）
var fur: Node
## 全部 Fur 节点（尾巴 / 身体 / 头 各一个）
var furs: Array = []
var _bone_idx: Dictionary = {}
## 每个 surface 一份复制出来的材质（共享网格的材质不能直接改）
var _mats: Array = []

## ---- 软体：每根骨骼的关节 = 一个 PBD 质点（骨架局部坐标） ----
var _sim_ids: PackedInt32Array = []      # 模拟的骨骼索引
var _sim_pos: PackedVector3Array = []    # 当前质点位置
var _sim_prev: PackedVector3Array = []   # 上一帧位置（Verlet）
var _sim_rest: PackedVector3Array = []   # 静止姿势的质点位置
var _sim_rest_basis: Array = []          # 静止姿势的全局基
var _sim_parent: PackedInt32Array = []   # 父质点在 _sim_* 里的下标（-1 = 没有）
var _sim_parent_global: Array = []       # 父骨不参与模拟时，它的静止全局姿势（如 b_Root 带旋转）
var _sim_primary: PackedInt32Array = []  # 用来定朝向的子质点下标（-1 = 叶子）
var _sim_delta_q: Array = []             # 每根骨相对静止姿势的旋转
var _sim_edge_a: PackedInt32Array = []
var _sim_edge_b: PackedInt32Array = []
var _sim_edge_rest: PackedFloat32Array = []
var _sim_pinned: PackedByteArray = []    # 1 = 挂点（不动）
var _sim_globals: Array = []             # 每根模拟骨当前全局姿势（_apply_soft_pose 算出来后存着）
var _bone_to_sim: Dictionary = {}        # 骨骼索引 → 模拟质点下标
## 质点碰撞半径（骨架局部单位）：主权重归这根骨的蒙皮顶点里，离质点最远的距离。
## 画廊的跨猴子碰撞用（_sim_radius[k] = 0 表示这根骨没有蒙皮顶点，不参与碰撞）。
var _sim_radius: PackedFloat32Array = []
var _sim_accum := 0.0
var _sim_ready := false
## 形状匹配（Horn 四元数法）算出的「静止 → 当前」最优旋转；幂迭代从上一帧接着算
var _sm_q := Quaternion.IDENTITY

## ---- 抓点（固定 5 个）与挂点 ----
var _grabs: Array = []        # [{name, kind, side, sim, offset, used}]
## 姿势字典写完后每根骨的姿势旋转（= 抓取卷曲的基准，没抓时回到它而不是 rest）
var _pose_rots: Array = []
## 预设挂点：[{name, type, ks: PackedInt32Array, used: bool}]
var _hang_presets: Array = []
## 表面任意挂点的顶点数据：每顶点 4 个槽（sim 下标 / 权重 / 骨局部偏移）
var _surf_k: PackedInt32Array = []
var _surf_w: PackedFloat32Array = []
var _surf_off: PackedVector3Array = []
var _surf_ready := false
## 已经接到树枝或别的猴子（= 不再用「最高质点钉死」的展示悬空）
var _attached := false
## 玩家拖过一次之后才「激活」：只有激活过的猴子才参与接触抓取（堆里没动过的静止猴子
## 不主动抓别人，也不会被摆动的猴子抓上）。G 复位时清空。
var activated := false
## 挂在树枝上的抓点：[{gi, world}]。可以同时挂多个（手、脚各抓一个挂点），每个每步拉回对应的树枝点
var _branch_pins: Array = []
## 拖动中：鼠标像一只手抓住身上一颗质点（drag_pin_sim），把它钉到鼠标的世界位置（drag_pin_world）。
## 其余质点照常受重力 / 骨长 / 形状弹簧 → 身体悬垂，提不同位置摆法不同，移动时会晃。
var dragging := false
var drag_pin_sim := -1
var drag_pin_world := Vector3.ZERO
## 拖动成型进度 0→1（见 拖动成型时间）；松手清零
var _drag_pose := 0.0


func _ready() -> void:
	build()


## 把模型 / 绒毛搭出来（_ready 调；测试里也可以直接调）
func build() -> void:
	if skeleton != null:
		return
	_build_model()
	_build_fur()
	apply_pose()
	_apply_facing()


func _build_model() -> void:
	var model: Node3D = MONKEY_SCENE.instantiate()
	model.name = "Model"
	model.scale = Vector3.ONE * MODEL_SCALE
	model.position = Vector3(0.0, MODEL_Y_OFFSET, 0.0)
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	body = skeleton.find_child("monkey", true, false) as MeshInstance3D
	for i in range(skeleton.get_bone_count()):
		_bone_idx[skeleton.get_bone_name(i)] = i
	# 网格和材质是共享资源：每个实例复制一份材质（后面要按 tint 改 albedo_color）
	for i in range(body.mesh.get_surface_count()):
		var src: Material = body.mesh.surface_get_material(i)
		if src == null:
			_mats.append(null)
			continue
		var mat: StandardMaterial3D = src.duplicate()
		body.set_surface_override_material(i, mat)
		_mats.append(mat)


func _build_fur() -> void:
	furs.clear()
	fur = null
	for surf in FUR_SURFACES:
		var f = FUR_SCRIPT.new()
		f.name = "Fur%d" % surf
		var ts: Array[int] = [surf]
		f.target_surfaces = ts
		f.number_of_shells = 壳数
		f.length = 毛长 / MODEL_SCALE
		f.density = 毛密
		f.scruffiness = 凌乱度
		f.thickness_scale = 毛粗细
		f.albedo_color = tint
		var m: StandardMaterial3D = _mats[surf] if surf < _mats.size() else null
		if m != null:
			f.albedo_texture = m.albedo_texture
		f.height_gradient = make_height_gradient()
		f.render_skin = true
		f.physics_enabled = false
		f.lod_enabled = true
		body.add_child(f)
		furs.append(f)
		if fur == null:
			fur = f


## 毛根 → 毛尖 的亮度渐变（sofluffy 的 height_gradient；不设时 h=0 会乘 0 变纯黑）
func make_height_gradient() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, FUR_ROOT_COLOR)
	grad.set_color(1, FUR_TIP_COLOR)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 1
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(1.0, 0.0)
	return tex


## 毛色 = 给身体 / 尾巴 / 头 的材质和绒毛都乘上 tint（眼睛 surface 0 保持原色）
func _apply_tint() -> void:
	for i in range(_mats.size()):
		var m: StandardMaterial3D = _mats[i]
		if m == null or i == 0:
			continue
		m.albedo_color = tint
	for f in furs:
		f.albedo_color = tint


## 按 shape_id 摆朝向：节点本身旋转（之后玩家/画廊仍可继续 Q/E/A/D/W/S 转它）。
## 只在换形状时调；切「软体启用」不会重置朝向。
func _apply_facing() -> void:
	rotation_degrees = SHAPE_FACING.get(shape_id, Vector3.ZERO)


## 按 shape_id 摆姿势。
## 注意：Godot 4 的 bone pose 是「绝对局部姿势」（不是相对 rest 的增量），
## 所以绕骨架 Z 轴转 Q 角的局部姿势 = Rp⁻¹ · Q · Rg（Rp 父骨静止全局基，Rg 本骨静止全局基）。
func apply_pose() -> void:
	apply_pose_dict(POSES.get(shape_id, {}))


## 按给定的姿势字典摆一次（不改 shape_id；测试 / 调姿势用）。
## 值：数字 = 绕骨架 Z 轴转（度）；Vector3(x,y,z) = 先 X 再 Y 后 Z；Quaternion = 骨架空间里的 Q。
func apply_pose_dict(pose: Dictionary) -> void:
	if skeleton == null:
		return
	skeleton.reset_bone_poses()
	for bone_name in pose.keys():
		var idx: int = int(_bone_idx.get(bone_name, -1))
		if idx < 0:
			continue
		var parent_idx: int = skeleton.get_bone_parent(idx)
		var parent_basis := Basis.IDENTITY
		if parent_idx >= 0:
			parent_basis = skeleton.get_bone_global_rest(parent_idx).basis
		var rest_basis: Basis = skeleton.get_bone_global_rest(idx).basis
		var q: Quaternion = _pose_quat(pose[bone_name])
		var local_basis: Basis = parent_basis.inverse() * Basis(q) * rest_basis
		skeleton.set_bone_pose_rotation(idx, local_basis.get_rotation_quaternion())
	_pose_rots.clear()
	for i in range(skeleton.get_bone_count()):
		_pose_rots.append(skeleton.get_bone_pose_rotation(i))
	_init_soft()


## 姿势角度 → 四元数：数字 = 绕骨架 Z 轴；Vector3(x, y, z) = 先绕 X、再绕 Y、后绕 Z（骨架空间）
static func _pose_quat(v) -> Quaternion:
	if v is Quaternion:
		return v
	if v is Basis:
		return v.get_rotation_quaternion()
	if v is Vector3:
		var qx := Quaternion(Vector3(1, 0, 0), deg_to_rad(v.x))
		var qy := Quaternion(Vector3(0, 1, 0), deg_to_rad(v.y))
		var qz := Quaternion(Vector3(0, 0, 1), deg_to_rad(v.z))
		return qz * qy * qx
	return Quaternion(Vector3(0, 0, 1), deg_to_rad(float(v)))


## 软体：用当前姿势的关节位置当静止形状（apply_pose 之后调）
func _init_soft() -> void:
	_sim_ids.clear()
	_sim_pos.clear()
	_sim_prev.clear()
	_sim_rest.clear()
	_sim_rest_basis.clear()
	_sim_parent.clear()
	_sim_parent_global.clear()
	_sim_primary.clear()
	_sim_delta_q.clear()
	_sim_edge_a.clear()
	_sim_edge_b.clear()
	_sim_edge_rest.clear()
	_sim_pinned.clear()
	_sim_globals.clear()
	_bone_to_sim.clear()
	_sim_ready = false
	_grabs.clear()
	_hang_presets.clear()
	_attached = false
	_branch_pins.clear()
	if skeleton == null:
		return
	# 自己按父→子累出全局姿势（不依赖 skeleton 的脏标记缓存）
	var bc: int = skeleton.get_bone_count()
	var globals: Array = []
	globals.resize(bc)
	for i in range(bc):
		var p: int = skeleton.get_bone_parent(i)
		var local: Transform3D = skeleton.get_bone_pose(i)
		globals[i] = (globals[p] as Transform3D) * local if p >= 0 else local
	var idx_to_sim: Dictionary = {}
	for i in range(bc):
		if SOFT_SKIP_BONES.has(skeleton.get_bone_name(i)):
			continue
		idx_to_sim[i] = _sim_ids.size()
		_sim_ids.append(i)
	_bone_to_sim = idx_to_sim
	var n: int = _sim_ids.size()
	_sim_pos.resize(n)
	_sim_prev.resize(n)
	_sim_rest.resize(n)
	_sim_rest_basis.resize(n)
	_sim_parent.resize(n)
	_sim_parent_global.resize(n)
	_sim_primary.resize(n)
	_sim_delta_q.resize(n)
	_sim_pinned.resize(n)
	_sim_globals.resize(n)
	for k in range(n):
		var idx: int = _sim_ids[k]
		var g: Transform3D = globals[idx]
		_sim_rest[k] = g.origin
		_sim_pos[k] = g.origin
		_sim_prev[k] = g.origin
		_sim_rest_basis[k] = g.basis
		_sim_globals[k] = g
		var parent_idx: int = skeleton.get_bone_parent(idx)
		_sim_parent[k] = int(idx_to_sim.get(parent_idx, -1))
		_sim_parent_global[k] = (globals[parent_idx] as Transform3D) if parent_idx >= 0 else Transform3D.IDENTITY
		var primary_name: String = String(SOFT_PRIMARY.get(skeleton.get_bone_name(idx), ""))
		_sim_primary[k] = int(idx_to_sim.get(int(_bone_idx.get(primary_name, -1)), -1))
		_sim_delta_q[k] = Quaternion.IDENTITY
	for k in range(n):
		var p2: int = _sim_parent[k]
		if p2 < 0:
			continue
		_sim_edge_a.append(p2)
		_sim_edge_b.append(k)
		_sim_edge_rest.append(_sim_rest[p2].distance_to(_sim_rest[k]))
	# 预设挂点：形状定义里的骨骼 → 质点下标
	for a in HANG_PRESETS.get(shape_id, []):
		var ks := PackedInt32Array()
		for bn in a["bones"]:
			var sk: int = int(idx_to_sim.get(int(_bone_idx.get(bn, -1)), -1))
			if sk >= 0:
				ks.append(sk)
		if ks.size() > 0:
			_hang_presets.append({"name": a["name"], "type": a["type"], "ks": ks, "used": false})
	# 抓点：固定 5 个（手掌 ×2 / 脚掌 ×2 / 尾巴尖）
	for gd in GRAB_DEFS:
		var gb: int = int(_bone_idx.get(gd["bone"], -1))
		var gs: int = int(idx_to_sim.get(gb, -1))
		if gs < 0:
			continue
		_grabs.append({"name": gd["name"], "kind": gd["kind"], "side": gd["side"], "sim": gs,
			"offset": gd["offset"], "used": false})
	if not _surf_ready:
		_build_surface_data()
	_build_sim_radii()
	_apply_grab_pose()
	_refresh_pins()
	_sim_accum = 0.0
	_sim_ready = true


## 给每个质点算一个碰撞球的半径：把蒙皮顶点按「权重最大的那根骨」分给质点，
## 半径取该质点离它最远顶点的距离（宁可有缝也不要穿模）。
## 挂点 / 抓点仍然按质点位置算，和这里的球径无关。
func _build_sim_radii() -> void:
	var n: int = _sim_pos.size()
	_sim_radius.resize(n)
	_sim_radius.fill(0.0)
	if _surf_k.is_empty():
		return
	var vcount: int = _surf_k.size() / 4
	for vi in range(vcount):
		var dom := -1
		var bw := 0.0
		var p := Vector3.ZERO
		for s in range(4):
			var k: int = _surf_k[vi * 4 + s]
			if k < 0:
				continue
			var w: float = _surf_w[vi * 4 + s]
			p += (Transform3D(_sim_rest_basis[k], _sim_rest[k]) * _surf_off[vi * 4 + s]) * w
			if w > bw:
				bw = w
				dom = k
		if dom < 0:
			continue
		var d: float = p.distance_to(_sim_rest[dom])
		if d > _sim_radius[dom]:
			_sim_radius[dom] = d


func _physics_process(delta: float) -> void:
	if not _sim_ready or _sim_ids.is_empty() or not 软体启用:
		return
	# 拖动 = 鼠标抓住一颗质点（不是把整只摆成固定姿势）：每 tick 把抓点钉到鼠标世界位置，
	# 其余质点照常跑重力 + 骨长 + 形状弹簧 → 身体悬垂，提不同位置摆法不同，移动时会晃
	if drag_pin_sim >= 0 and drag_pin_sim < _sim_pos.size():
		_sim_pos[drag_pin_sim] = skeleton.global_transform.affine_inverse() * drag_pin_world
		_sim_prev[drag_pin_sim] = _sim_pos[drag_pin_sim]
	if dragging:
		if 拖动成型时间 > 0.0:
			_drag_pose = minf(1.0, _drag_pose + delta / 拖动成型时间)
		else:
			_drag_pose = 1.0
	_sim_accum += delta
	var steps := 0
	while _sim_accum >= SOFT_DT and steps < 4:
		_sim_accum -= SOFT_DT
		_soft_step(SOFT_DT)
		steps += 1
	if steps > 0:
		_apply_soft_pose()


## 一步 PBD：重力 + 骨长约束（硬）+ 姿势弹簧（软）
func _soft_step(dt: float) -> void:
	var n: int = _sim_pos.size()
	if n == 0:
		return
	var damp: float = exp(-软体阻尼 * dt)
	# 重力按猴子当前朝向换算回骨架局部：节点能任意旋转，重力仍朝世界下方
	var g_world := Vector3(0.0, -重力, 0.0)
	var g_local: Vector3 = skeleton.global_transform.basis.orthonormalized().inverse() * g_world
	var gdt: Vector3 = g_local * dt * dt
	for k in range(n):
		if _sim_pinned[k] == 1:
			_sim_prev[k] = _sim_pos[k]
			continue
		var cur: Vector3 = _sim_pos[k]
		var vel: Vector3 = (cur - _sim_prev[k]) * damp
		_sim_prev[k] = cur
		_sim_pos[k] = cur + vel + gdt
	for _it in range(maxi(1, 迭代次数)):
		for e in range(_sim_edge_a.size()):
			var a: int = _sim_edge_a[e]
			var b: int = _sim_edge_b[e]
			var pa: Vector3 = _sim_pos[a]
			var pb: Vector3 = _sim_pos[b]
			var d: Vector3 = pb - pa
			var dist: float = d.length()
			if dist < 1e-6:
				continue
			var corr: Vector3 = d * ((dist - _sim_edge_rest[e]) / dist * 骨长刚度)
			var afree: bool = _sim_pinned[a] == 0
			var bfree: bool = _sim_pinned[b] == 0
			if afree and bfree:
				_sim_pos[a] = pa + corr * 0.5
				_sim_pos[b] = pb - corr * 0.5
			elif afree:
				_sim_pos[a] = pa + corr
			elif bfree:
				_sim_pos[b] = pb - corr
		# 形状匹配弹簧：只保持形状、不锁朝向 → 挂着的绕挂点摆（钟摆），
		# 没挂的落地就是布娃娃，不会被硬拉回直立的静止姿势
		_shape_match_spring()
	# 挂在树枝上的抓点：每个抓点所在的那根骨拉回对应树枝点（硬约束；可同时挂多个）
	if _attached:
		for bp in _branch_pins:
			var bgi: int = bp["gi"]
			if bgi < 0 or bgi >= _grabs.size():
				continue
			var pin_target: Vector3 = skeleton.global_transform.affine_inverse() * (bp["world"] as Vector3)
			var pin_err: Vector3 = pin_target - grab_local(bgi)
			# 只改 _sim_pos、不挪 _sim_prev（同 shift_grab_world）：位置约束的修正要变成速度的一部分
			# （v = pos - prev）。以前连 prev 一起挪 = 保留旧速度 → 被钉住的抓点每帧带着旧速度冲出去
			# 再被拉回，冲量被约束吃掉不了 → 挂着几分钟身体越拉越长（头被扯开）。
			_sim_pos[_grabs[bgi]["sim"]] += pin_err
	# 拖动成型：抓得越久，身体越回到预设方块姿势（整只按抓点对齐，抓点仍钉在鼠标处）。
	# 刚抓起时 = 0（纯物理悬垂、提不同位置摆法不同），逐渐过渡到方块位姿 → 好对准挂点挂树枝。
	if dragging and _drag_pose > 0.0 and drag_pin_sim >= 0 and drag_pin_sim < n:
		var pin_local: Vector3 = skeleton.global_transform.affine_inverse() * drag_pin_world
		var shift: Vector3 = pin_local - _sim_rest[drag_pin_sim]
		var w: float = _drag_pose * DRAG_POSE_PULL
		for k in range(n):
			_sim_pos[k] = _sim_pos[k].lerp(_sim_rest[k] + shift, w)


## 形状匹配姿势弹簧（Horn 四元数法）：求出把静止形状转到当前形状的最优旋转 R，
## 再把质点拉向 R 旋转后的静止位置。它只保持形状、不锁定朝向 ——
## 所以挂着的猴子不会被按在原地，而是受重力绕挂点摆（钟摆）。
func _shape_match_spring() -> void:
	var n: int = _sim_pos.size()
	if n == 0:
		return
	var c := Vector3.ZERO
	var c0 := Vector3.ZERO
	for k in range(n):
		c += _sim_pos[k]
		c0 += _sim_rest[k]
	c /= float(n)
	c0 /= float(n)
	# S = Σ q pᵀ（q = 静止相对坐标，p = 当前相对坐标）：它的四元数最大特征向量 = 静止→当前的旋转
	var sxx := 0.0
	var sxy := 0.0
	var sxz := 0.0
	var syx := 0.0
	var syy := 0.0
	var syz := 0.0
	var szx := 0.0
	var szy := 0.0
	var szz := 0.0
	for k in range(n):
		var q: Vector3 = _sim_rest[k] - c0
		var p: Vector3 = _sim_pos[k] - c
		sxx += q.x * p.x
		sxy += q.x * p.y
		sxz += q.x * p.z
		syx += q.y * p.x
		syy += q.y * p.y
		syz += q.y * p.z
		szx += q.z * p.x
		szy += q.z * p.y
		szz += q.z * p.z
	var n0: float = sxx + syy + szz
	var n1: float = syz - szy
	var n2: float = szx - sxz
	var n3: float = sxy - syx
	var m11: float = sxx - syy - szz
	var m12: float = sxy + syx
	var m13: float = szx + sxz
	var m22: float = -sxx + syy - szz
	var m23: float = syz + szy
	var m33: float = -sxx - syy + szz
	# 平移到所有特征值为正，幂迭代才收敛到最大代数特征值（Horn 的最优旋转）
	var shift: float = maxf(
		absf(n0) + absf(n1) + absf(n2) + absf(n3),
		maxf(absf(n1) + absf(m11) + absf(m12) + absf(m13),
			maxf(absf(n2) + absf(m12) + absf(m22) + absf(m23),
				absf(n3) + absf(m13) + absf(m23) + absf(m33)))) + 1e-6
	var q4: Quaternion = _sm_q
	for _i in range(16):
		var w: float = n0 * q4.w + n1 * q4.x + n2 * q4.y + n3 * q4.z + shift * q4.w
		var x: float = n1 * q4.w + m11 * q4.x + m12 * q4.y + m13 * q4.z + shift * q4.x
		var y: float = n2 * q4.w + m12 * q4.x + m22 * q4.y + m23 * q4.z + shift * q4.y
		var z: float = n3 * q4.w + m13 * q4.x + m23 * q4.y + m33 * q4.z + shift * q4.z
		q4 = Quaternion(x, y, z, w)
		if q4.length_squared() < 1e-12:
			q4 = Quaternion.IDENTITY
			break
		q4 = q4.normalized()
	_sm_q = q4
	var basis := Basis(q4)
	for k in range(n):
		if _sim_pinned[k] == 1:
			continue
		var target: Vector3 = c + basis * (_sim_rest[k] - c0)
		_sim_pos[k] = _sim_pos[k].lerp(target, 姿势刚度)


## 只按 _sim_pos 重算 _sim_globals（朝向由主骨方向决定），不写骨架姿势。
## 解连接约束时会反复调用：刚被 shift_* 平移过的质点，其骨朝向要立刻反映到抓点/挂点上，
## 否则「迭代 4 次 → apply_soft_pose 重算朝向」会把已经对齐的挂点（表面挂点偏移长）又转开。
func _refresh_sim_globals() -> void:
	var n: int = _sim_pos.size()
	for k in range(n):
		var dq: Quaternion = Quaternion.IDENTITY
		var primary: int = _sim_primary[k]
		if primary >= 0:
			var d0: Vector3 = _sim_rest[primary] - _sim_rest[k]
			var d1: Vector3 = _sim_pos[primary] - _sim_pos[k]
			if d0.length_squared() > 1e-10 and d1.length_squared() > 1e-10:
				dq = Quaternion(d0.normalized(), d1.normalized())
		else:
			var pk: int = _sim_parent[k]
			if pk >= 0:
				dq = _sim_delta_q[pk]
		_sim_delta_q[k] = dq
		_sim_globals[k] = Transform3D(Basis(dq) * _sim_rest_basis[k], _sim_pos[k])


## 把质点位置/朝向写回骨骼：骨方向 = 静止方向转到当前方向；叶子继承父骨的旋转
func _apply_soft_pose() -> void:
	var n: int = _sim_pos.size()
	if n == 0:
		return
	_refresh_sim_globals()
	for k in range(n):
		var g: Transform3D = _sim_globals[k]
		var pk2: int = _sim_parent[k]
		var local: Transform3D = g
		if pk2 >= 0:
			local = (_sim_globals[pk2] as Transform3D).affine_inverse() * g
		else:
			# 父骨不模拟（b_Root / 眼睛）：它的 pose 保持静止，要把它算进去
			local = (_sim_parent_global[k] as Transform3D).affine_inverse() * g
		skeleton.set_bone_pose(_sim_ids[k], local)


## 给所有自由质点一个速度冲量（骨架单位/秒）：推一把看它晃
func poke(impulse: Vector3) -> void:
	if not _sim_ready:
		return
	for k in range(_sim_pos.size()):
		if _sim_pinned[k] == 0:
			_sim_prev[k] -= impulse * SOFT_DT


## 刷新「钉住」状态：
## 现在猴子都是自由软体（布娃娃）——不再把最高那批质点钉在静止位置悬空展示；
## 挂到树枝 / 别的猴子身上时，由「挂到树枝」的挂点约束 / 跨猴子焊接拉住。
func _refresh_pins() -> void:
	_sim_pinned.fill(0)


# ---------------------------------------------------------------- 抓点（grab）

func grab_count() -> int:
	return _grabs.size()


## 抓点的骨架局部坐标 = 该骨当前全局姿势 * 骨局部偏移
func grab_local(gi: int) -> Vector3:
	var g: Dictionary = _grabs[gi]
	return _sim_global_now(g["sim"]) * (g["offset"] as Vector3)


## 解连接约束时 _sim_globals 的朝向还是上一次写回时的；位置以 _sim_pos 为准
## （刚被 shift_* 平移过，没重写姿势）
func _sim_global_now(k: int) -> Transform3D:
	var g: Transform3D = _sim_globals[k]
	g.origin = _sim_pos[k]
	return g


func grab_world(gi: int) -> Vector3:
	return skeleton.global_transform * grab_local(gi)


## 把抓点所在骨整体平移（世界坐标增量）
## 只挪 _sim_pos、不挪 _sim_prev：约束修正要变成速度的一部分（PBD 的 vel = pos - prev）。
## 以前连 prev 一起挪 = 保留旧速度 → 被钉住的抓点每帧带着旧速度飞出去再被拉回，
## 冲量被约束吃掉不了 → 挂着时身体越拉越长（撕裂）。实测去掉后边只伸 ~1.2–1.8 倍就稳住。
func shift_grab_world(gi: int, delta_world: Vector3) -> void:
	var dl: Vector3 = skeleton.global_transform.basis.inverse() * delta_world
	var k: int = _grabs[gi]["sim"]
	_sim_pos[k] += dl


## 用上的抓点 → 把手 / 脚 / 尾巴卷起来（抓取姿势）；没用上的回静止姿势
func _apply_grab_pose() -> void:
	if skeleton == null:
		return
	for g in _grabs:
		var used: bool = g["used"]
		match g["kind"]:
			"hand":
				var sgn: float = -1.0 if g["side"] == "Left" else 1.0
				for fi in range(1, 4):
					for seg in ["A", "B"]:
						var bi: int = int(_bone_idx.get("b_%s_Finger%d%s" % [g["side"], fi, seg], -1))
						if bi < 0:
							continue
						var rest_q: Quaternion = _pose_rot_of(bi)
						if used:
							var ang: float = deg_to_rad((FINGER_CURL_A if seg == "A" else FINGER_CURL_B) * sgn)
							rest_q = rest_q * Quaternion(Vector3(0.0, 0.0, 1.0), ang)
						skeleton.set_bone_pose_rotation(bi, rest_q)
			"foot":
				var bi2: int = int(_bone_idx.get("b_%s_Foot02" % g["side"], -1))
				if bi2 >= 0:
					var rest_q2: Quaternion = _pose_rot_of(bi2)
					if used:
						var sgn2: float = -1.0 if g["side"] == "Left" else 1.0
						rest_q2 = rest_q2 * Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(FOOT_CURL * sgn2))
					skeleton.set_bone_pose_rotation(bi2, rest_q2)
			"tail":
				for ti in range(2, 8):
					var bi3: int = int(_bone_idx.get("b_Tail%02d" % ti, -1))
					if bi3 < 0:
						continue
					var rest_q3: Quaternion = _pose_rot_of(bi3)
					if used:
						rest_q3 = rest_q3 * Quaternion(Vector3(0.0, 1.0, 0.0), deg_to_rad(TAIL_CURL))
					skeleton.set_bone_pose_rotation(bi3, rest_q3)


## 抓取卷曲的基准旋转：姿势字典写完后存的姿势旋转（没存过就用 rest）
func _pose_rot_of(bi: int) -> Quaternion:
	if bi < _pose_rots.size():
		return _pose_rots[bi]
	return skeleton.get_bone_rest(bi).basis.get_rotation_quaternion()


# ---------------------------------------------------------------- 挂点（hang）

func hang_count() -> int:
	return _hang_presets.size()


## 预设挂点位置（骨架局部坐标）= 组成它的质点平均
func hang_local(hi: int) -> Vector3:
	var ks: PackedInt32Array = _hang_presets[hi]["ks"]
	var sum := Vector3.ZERO
	for k in ks:
		sum += _sim_pos[k]
	return sum / float(ks.size())


func hang_world(hi: int) -> Vector3:
	return skeleton.global_transform * hang_local(hi)


## 把预设挂点的所有质点整体平移（世界坐标增量）
func shift_hang_world(hi: int, delta_world: Vector3) -> void:
	var dl: Vector3 = skeleton.global_transform.basis.inverse() * delta_world
	for k in _hang_presets[hi]["ks"]:
		_sim_pos[k] += dl
		_sim_prev[k] += dl


## 表面任意挂点：顶点数据预计算（只做一次）
func _build_surface_data() -> void:
	_surf_k.clear()
	_surf_w.clear()
	_surf_off.clear()
	_surf_ready = true
	if body == null or body.skin == null or body.mesh == null:
		return
	var skin: Skin = body.skin
	var mesh: ArrayMesh = body.mesh as ArrayMesh
	var bind_bone: Array = []
	for bi in range(skin.get_bind_count()):
		var b: int = skin.get_bind_bone(bi)
		if b < 0:
			b = int(_bone_idx.get(String(skin.get_bind_name(bi)), -1))
		bind_bone.append(b)
	# FBX 的 bind 约定：g_rest * bind = R（模型 → 骨架 的固定旋转）
	var r := Basis.IDENTITY
	if skin.get_bind_count() > 0:
		r = skeleton.get_bone_global_rest(bind_bone[0]).basis * skin.get_bind_pose(0).basis
	for s in FUR_SURFACES:
		var arr: Array = mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per: int = bones.size() / maxi(verts.size(), 1)
		for vi in range(verts.size()):
			var rest_world: Vector3 = r * verts[vi]
			var sum_w := 0.0
			var start: int = _surf_k.size()
			var slots := 0
			for k in range(per):
				if slots >= 4:
					break
				var w: float = weights[vi * per + k]
				if w <= 0.0:
					continue
				var bone: int = bind_bone[bones[vi * per + k]]
				var sk: int = int(_bone_to_sim.get(bone, -1))
				if sk < 0:
					continue
				var off: Vector3 = skeleton.get_bone_global_rest(bone).affine_inverse() * rest_world
				_surf_k.append(sk)
				_surf_w.append(w)
				_surf_off.append(off)
				sum_w += w
				slots += 1
			if sum_w > 0.0 and sum_w < 0.9999:
				for k in range(start, _surf_k.size()):
					_surf_w[k] = _surf_w[k] / sum_w
			# 每个顶点固定 4 个槽（不足补空槽），nearest_surface 按 4 的步长扫
			while slots < 4:
				_surf_k.append(-1)
				_surf_w.append(0.0)
				_surf_off.append(Vector3.ZERO)
				slots += 1


## 表面挂点（宿主骨 + 骨局部偏移）的世界位置
func surface_hang_world(h: Dictionary) -> Vector3:
	return skeleton.global_transform * (_sim_global_now(h["sim"]) * (h["off"] as Vector3))


## 表面挂点的偏移通常很长（骨局部 0.8~1.15，而宿主骨本身才 ~0.25 长）：
## 只平移宿主骨那一个质点，骨头朝向会被带着转 → 挂点被放大甩出去（头顶/背部尤其明显），
## 求解器两三轮就来回抽、头乱晃。所以这里整只猴子一起平移：纯刚体平移，
## 挂点正好走 delta、朝向不变，误差直接减到 0。
func shift_surface_hang_world(h: Dictionary, delta_world: Vector3) -> void:
	var dl: Vector3 = skeleton.global_transform.basis.inverse() * delta_world
	for k in range(_sim_pos.size()):
		_sim_pos[k] += dl
		_sim_prev[k] += dl


## 在表面找离 point_world 最近的顶点（< max_dist 才算）
## 返回 {sim, off, dist, world}；sim/off = 该顶点的主导骨（挂点跟着这根骨走）
func nearest_surface(point_world: Vector3, max_dist: float) -> Dictionary:
	if _surf_k.is_empty():
		return {}
	var local_pt: Vector3 = skeleton.global_transform.affine_inverse() * point_world
	# 先用骨骼粗筛：抓点离整只猴子都远就不必扫顶点。
	# 余量必须和 max_dist 无关地足够大：实测顶点离最近质点最远 ~1.24（模型缩放 0.4），
	# 用 max_dist + 0.7 这种写法在 max_dist 很小时会把「离表面 0.05」误判成「远」而漏检。
	var near := false
	for k in range(_sim_pos.size()):
		if _sim_pos[k].distance_to(local_pt) < max_dist + SURFACE_COARSE_MARGIN:
			near = true
			break
	if not near:
		return {}
	var best: float = max_dist
	var best_v := -1
	var best_p := Vector3.ZERO
	var vcount: int = _surf_k.size() / 4
	for vi in range(vcount):
		var p := Vector3.ZERO
		for s in range(4):
			var k2: int = _surf_k[vi * 4 + s]
			if k2 < 0:
				continue
			p += ((_sim_globals[k2] as Transform3D) * _surf_off[vi * 4 + s]) * _surf_w[vi * 4 + s]
		var d: float = p.distance_to(local_pt)
		if d < best:
			best = d
			best_v = vi
			best_p = p
	if best_v < 0:
		return {}
	var bk := -1
	var bw := -1.0
	var boff := Vector3.ZERO
	for s in range(4):
		var k3: int = _surf_k[best_v * 4 + s]
		if k3 >= 0 and _surf_w[best_v * 4 + s] > bw:
			bw = _surf_w[best_v * 4 + s]
			bk = k3
			boff = _surf_off[best_v * 4 + s]
	if bk < 0:
		# 这个顶点的主骨不在模拟列表里（眼睛等）：没有可移动的质点，别当成挂点
		# （以前会返回 sim=-1，之后 _sim_pos[-1] 落到尾巴最后一个质点，挂到莫名其妙的骨上）
		return {}
	return {"sim": bk, "off": boff, "dist": best, "world": skeleton.global_transform * best_p}


## 平面（屏幕）版最近表面点：只按「沿相机视线的垂直距离」找，忽略深度（正视图下的吸附用）。
## 返回的 world 仍是那个顶点真实的世界坐标 —— 松手时 _drop 会把整只猴挪过去对齐。
func nearest_surface_planar(point_world: Vector3, max_dist: float, view_dir: Vector3) -> Dictionary:
	if _surf_k.is_empty():
		return {}
	var n: Vector3 = view_dir.normalized()
	var gt: Transform3D = skeleton.global_transform
	# 粗筛：骨骼质点离「过 point_world、沿视线的直线」的垂直距离
	var near := false
	for k in range(_sim_pos.size()):
		var sw: Vector3 = gt * _sim_pos[k]
		var dv0: Vector3 = sw - point_world
		if (dv0 - n * dv0.dot(n)).length() < max_dist + SURFACE_COARSE_MARGIN:
			near = true
			break
	if not near:
		return {}
	var best: float = max_dist
	var best_depth: float = 1e9
	var best_v := -1
	var best_p := Vector3.ZERO
	var vcount: int = _surf_k.size() / 4
	for vi in range(vcount):
		var p := Vector3.ZERO
		for s in range(4):
			var k2: int = _surf_k[vi * 4 + s]
			if k2 < 0:
				continue
			p += ((_sim_globals[k2] as Transform3D) * _surf_off[vi * 4 + s]) * _surf_w[vi * 4 + s]
		var pw: Vector3 = gt * p
		var dvec: Vector3 = pw - point_world
		var d: float = (dvec - n * dvec.dot(n)).length()
		var dd: float = absf(dvec.dot(n))
		if d < best:
			best = d
			best_depth = dd
			best_v = vi
			best_p = p
		elif d <= best + 0.001 and dd < best_depth - 0.001:
			# 屏幕位置几乎一样（身体前后两面）→ 取深度离抓点更近的那个，别前后乱跳
			best_depth = dd
			best_v = vi
			best_p = p
	if best_v < 0:
		return {}
	var bk := -1
	var bw := -1.0
	var boff := Vector3.ZERO
	for s in range(4):
		var k3: int = _surf_k[best_v * 4 + s]
		if k3 >= 0 and _surf_w[best_v * 4 + s] > bw:
			bw = _surf_w[best_v * 4 + s]
			bk = k3
			boff = _surf_off[best_v * 4 + s]
	if bk < 0:
		return {}
	return {"sim": bk, "off": boff, "dist": best, "world": gt * best_p}


## 开始拖动：不复位软体 —— 保持它现在的姿势（躺着被提起来），由 drag_pin_sim 那颗质点被鼠标提着
func begin_drag() -> void:
	dragging = true
	_sim_accum = 0.0
	_drag_pose = 0.0


## 软体回到静止姿势（速度清零）
func reset_to_rest() -> void:
	for k in range(_sim_pos.size()):
		_sim_pos[k] = _sim_rest[k]
		_sim_prev[k] = _sim_rest[k]
	_sm_q = Quaternion.IDENTITY
	_apply_soft_pose()


func end_drag() -> void:
	dragging = false
	_sim_accum = 0.0
	_drag_pose = 0.0
	# 松开鼠标这只「手」：解除被抓质点的硬钉（挂上之后 _refresh_pins 已经清零也无妨）
	if drag_pin_sim >= 0 and drag_pin_sim < _sim_pinned.size():
		_sim_pinned[drag_pin_sim] = 0
	drag_pin_sim = -1


## 清掉自己的连接状态（画廊里同时要把 _joints / _branch_links 删掉）
func clear_attachments() -> void:
	_attached = false
	_branch_pins.clear()
	for a in _hang_presets:
		a["used"] = false
	for g in _grabs:
		g["used"] = false
	_apply_grab_pose()


## 这个抓点是不是正挂在树枝上（画廊解跨猴子连接约束时用）
func has_branch_grab(gi: int) -> bool:
	for bp in _branch_pins:
		if bp["gi"] == gi:
			return true
	return false
	_refresh_pins()
