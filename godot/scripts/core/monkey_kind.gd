class_name MonkeyKind
extends Resource
## Read-only definition of one monkey kind (GDD `monkey-data-model`, TR-monkey-data-002).
## Loaded from res://data/monkeys/*.tres and cached by MonkeyCatalog. Gameplay code reads
## these fields and must never assign to them at runtime; derived values (`max_children`,
## `w_eff`, `C_eff`, ...) are computed by the caller and never written back here.
##
## Usage:
##     var kind: MonkeyKind = MonkeyCatalog.get_kind("normal")
##     var load_capacity: float = kind.capacity

@export var id: StringName = &""
@export var display_name: String = ""
@export var weight: float = 0.0
@export var capacity: float = 0.0
@export var length: float = 0.0
@export var hand_anchors: int = 0
@export var tail_anchors: int = 0
@export var shear_factor: float = 1.0
## Optional presentation fields. They never take part in load/capacity math.
@export var color: Color = Color.WHITE
@export var scene: PackedScene = null
