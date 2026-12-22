class_name MonkeyView
extends Node2D
## Foundation-layer pickable monkey template (TR-scene-level-019, ADR-0007).
##
## [code]res://scenes/monkey_view.tscn[/code] is the scene-first template for
## one pickable monkey: its [code]MonkeyPickArea[/code] Area2D and the centred
## [code]CircleShape2D[/code] live in the scene and are never created at
## runtime. This is only the minimal Foundation placeholder for the future #5
## [code]ChainNode[/code]: [LevelView]'s pick registry stores plain [Node]
## values, so a ChainNode can take over this template's role without changing
## the registry API. This script owns no chain/state-machine logic and no pick
## gate (#5.can_pick stays the only gate); it never queries the physics space
## (#4 owns the single intersect_shape query).

## TR-scene-level-019: physics layer index of every pickable monkey. The
## pickable Area2D sets [code]collision_layer = 1 << LAYER_MONKEY[/code].
const LAYER_MONKEY: int = 1
## Bit mask of [constant LAYER_MONKEY] for the pick shape query.
const MONKEY_LAYER_MASK: int = 1 << LAYER_MONKEY
## #4 drag-and-snap PICK_RADIUS: 0.45 grid cells (one cell is 100 px). The
## numeric value stays owned by #4; it is mirrored here for the scene shape.
const PICK_RADIUS_CELLS: float = 0.45
## [constant PICK_RADIUS_CELLS] in world pixels: 45 px.
const PICK_RADIUS_PX: float = PICK_RADIUS_CELLS * 100.0

## The scene-placed pick body (Area2D). Its RID is the pick-registry key.
@onready var pick_area: Area2D = $MonkeyPickArea
## The scene-placed circle shape centred on the monkey (45 px radius).
@onready var pick_shape: CollisionShape2D = $MonkeyPickArea/PickShape
