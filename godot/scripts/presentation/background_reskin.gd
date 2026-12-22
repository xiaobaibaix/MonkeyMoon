class_name BackgroundReskin
extends Node2D
## Presentation-only reskin for the static background, the tree trunk and the
## water surface (TR-scene-level-020, ADR-0007).
##
## The scene owns every node, position, z order and default texture: this
## script only swaps [member Sprite2D.texture] on five scene sprites. It never
## touches positions, z_index, the camera or level data, so a reskin leaves the
## coordinate system, the moon and its judgement circle untouched (AC3).
## No per-frame work: nothing here runs in _process, and the three background
## layers stay static (no parallax, AC1).

## Keys accepted by [method reskin] and returned by [method current_skin].
const SKIN_KEYS: Array[StringName] = [&"sky", &"far_hills", &"reeds", &"tree", &"water"]

@export_group("换皮贴图")
## 备用换皮组的星空贴图（检查器里配置；只有调用 use_alternate_skin() 才生效）
@export var 换皮星空: Texture2D
## 备用换皮组的远山贴图
@export var 换皮远山: Texture2D
## 备用换皮组的芦苇贴图
@export var 换皮芦苇: Texture2D
## 备用换皮组的树干贴图
@export var 换皮树干: Texture2D
## 备用换皮组的水面贴图
@export var 换皮水面: Texture2D

@export_group("贴图节点（场景内固定路径）")
## 星空 Sprite2D 节点路径（相对 Background）
@export var 星空节点: NodePath = ^"Sky/Sprite"
## 远山 Sprite2D 节点路径（相对 Background）
@export var 远山节点: NodePath = ^"FarHills/Sprite"
## 芦苇 Sprite2D 节点路径（相对 Background）
@export var 芦苇节点: NodePath = ^"Reeds/Sprite"
## 树干 Sprite2D 节点路径（相对 Background）
@export var 树干节点: NodePath = ^"../Tree/TrunkSprite"
## 水面 Sprite2D 节点路径（相对 Background）
@export var 水面节点: NodePath = ^"../Pond/WaterSurface/Water"

## Scene default textures, captured once when the scene enters the tree.
var _default_skin: Dictionary = {}
## Textures currently shown by the five sprites.
var _current_skin: Dictionary = {}


func _ready() -> void:
	_capture_defaults()


## Replaces the whole background/tree/water texture set at once.
##
## [param textures] must hold a [Texture2D] for every key in [constant SKIN_KEYS]
## (sky, far_hills, reeds, tree, water). A missing key, a null or a non-texture
## value rejects the whole request: no sprite is changed and [code]false[/code]
## is returned. Only [member Sprite2D.texture] is written; node positions,
## scale, z order and the level data stay untouched.
func reskin(textures: Dictionary) -> bool:
	if not _has_complete_set(textures):
		return false
	var sprites := _sprites()
	for key: StringName in SKIN_KEYS:
		if sprites[key] == null:
			return false
	_capture_defaults()
	for key: StringName in SKIN_KEYS:
		var sprite: Sprite2D = sprites[key]
		var texture: Texture2D = textures[key]
		sprite.texture = texture
		_current_skin[key] = texture
	return true


## Applies the alternate texture set exported on this node (换皮星空/远山/芦苇/
## 树干/水面). Returns [code]false[/code] without changing anything when any of
## the five exports is empty.
func use_alternate_skin() -> bool:
	var alternate: Dictionary = {
		&"sky": 换皮星空,
		&"far_hills": 换皮远山,
		&"reeds": 换皮芦苇,
		&"tree": 换皮树干,
		&"water": 换皮水面,
	}
	return reskin(alternate)


## Restores the texture set the scene was saved with.
func restore_default_skin() -> void:
	_capture_defaults()
	var sprites := _sprites()
	for key: StringName in SKIN_KEYS:
		var sprite: Sprite2D = sprites[key]
		if sprite == null:
			continue
		var texture: Texture2D = _default_skin[key]
		sprite.texture = texture
		_current_skin[key] = texture


## Read-only snapshot of the textures currently shown (key -> Texture2D).
func current_skin() -> Dictionary:
	_capture_defaults()
	return _current_skin.duplicate()


## Read-only snapshot of the scene default textures (key -> Texture2D).
func default_skin() -> Dictionary:
	_capture_defaults()
	return _default_skin.duplicate()


## The five scene sprites, keyed like [constant SKIN_KEYS]. Missing nodes map
## to [code]null[/code]; this never creates a node.
func _sprites() -> Dictionary:
	return {
		&"sky": _sprite(星空节点),
		&"far_hills": _sprite(远山节点),
		&"reeds": _sprite(芦苇节点),
		&"tree": _sprite(树干节点),
		&"water": _sprite(水面节点),
	}


func _sprite(path: NodePath) -> Sprite2D:
	if path.is_empty():
		return null
	return get_node_or_null(path) as Sprite2D


func _has_complete_set(textures: Dictionary) -> bool:
	for key: StringName in SKIN_KEYS:
		if not textures.has(key):
			return false
		if not (textures[key] is Texture2D):
			return false
	return true


## Captures the scene default textures once. A sprite without a texture keeps
## an explicit [code]null[/code] entry so the snapshot still has all five keys.
func _capture_defaults() -> void:
	if not _default_skin.is_empty():
		return
	var sprites := _sprites()
	for key: StringName in SKIN_KEYS:
		var sprite: Sprite2D = sprites[key]
		var texture: Texture2D = null
		if sprite != null:
			texture = sprite.texture
		_default_skin[key] = texture
		_current_skin[key] = texture
