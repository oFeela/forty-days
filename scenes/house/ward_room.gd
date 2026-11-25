class_name WardRoom
extends Control

const ROOM_PATH := "res://assets/backgrounds/bg01_ward_household.png"
const PANTRY_FULL := "res://assets/ui/ui08_pantry_full.png"
const PANTRY_LOW := "res://assets/ui/ui08_pantry_low.png"
const THOMAS_FEVER := preload("res://assets/characters/spr02_thomas_reclining.png")
const THOMAS_PROPPED := "res://assets/characters/spr04_thomas_propped.png"
const THOMAS_AT_THRESHOLD := "res://assets/characters/spr05_thomas_threshold.png"
const DOOR_RELEASE := preload("res://assets/lighting/bg03_release_door.png")
const DOOR_HELD := preload("res://assets/lighting/bg03_clearance_held.png")
const TINT_SECONDS := 0.18

var _tint_transition: Tween

@onready var _pantry: Sprite2D = $Art/Pantry
@onready var _doorway: Sprite2D = $Art/Doorway
@onready var _thomas: Sprite2D = $Art/Thomas
@onready var _margaret: Sprite2D = $Art/Margaret
@onready var _nell: Sprite2D = $Art/Nell
@onready var _tint: Sprite2D = $Art/Tint
@onready var _previous_tint: Sprite2D = $Art/PreviousTint
@onready var _hearth: AnimatedSprite2D = $Art/HearthFlame


func _ready() -> void:
	if ResourceLoader.exists(ROOM_PATH):
		$Art/Background.texture = load(ROOM_PATH) as Texture2D
	else:
		_build_fallback()
	_pantry.texture = _texture(PANTRY_FULL)
	_set_tint("res://assets/lighting/bg03_t01_key_turn.png", true)
	var atlas := "res://assets/lighting/an01_hearth_flame.png"
	var frames := "res://assets/lighting/an01_hearth_frames.tres"
	if ResourceLoader.exists(atlas) and ResourceLoader.exists(frames):
		_hearth.sprite_frames = load(frames) as SpriteFrames
		_hearth.animation = &"low_flame"
		_hearth.show()
		_apply_hearth_motion(get_node("/root/UserSettings").reduce_motion)


func present(snapshot: Dictionary, reduce_motion := false) -> void:
	var food: int = snapshot.stock[RunState.FOOD]
	var ending: Dictionary = snapshot.result if snapshot.phase == RunState.Phase.ENDING else {}
	_pantry.visible = food > 0
	_pantry.texture = _texture(PANTRY_FULL if food >= 6 else PANTRY_LOW) if food > 0 else null
	for person: Dictionary in snapshot.people:
		match person.id:
			"CH01":
				_margaret.visible = person.presence == "Home"
			"CH03":
				_nell.visible = person.presence == "Home"
			"CH02":
				_thomas.visible = person.presence == "Home"
				var fever_passed: bool = person.illness_stage == 0
				var propped := _texture(THOMAS_PROPPED) if fever_passed else null
				_thomas.texture = propped if propped != null else THOMAS_FEVER
				var threshold := _texture(THOMAS_AT_THRESHOLD) if ending.get("id") == "END01" and ending.get("cleared", false) else null
				if threshold != null:
					_thomas.position = Vector2(268, 100)
					_thomas.texture = threshold
	if ending.is_empty():
		_set_tint(snapshot.turn.tint, reduce_motion)
	else:
		_set_final_door(ending.cleared, reduce_motion)
	_apply_hearth_motion(reduce_motion)


func _set_final_door(cleared: bool, reduce_motion: bool) -> void:
	if _doorway.visible:
		return
	if _tint_transition != null and _tint_transition.is_running():
		_tint_transition.kill()
	_previous_tint.hide()
	_tint.modulate.a = 1.0
	_doorway.texture = DOOR_RELEASE if cleared else DOOR_HELD
	_doorway.show()
	if reduce_motion:
		_tint.visible = not cleared
		return
	_doorway.modulate.a = 0.0
	_tint_transition = create_tween().set_parallel()
	_tint_transition.tween_property(_doorway, "modulate:a", 1.0, TINT_SECONDS)
	if cleared:
		_tint_transition.tween_property(_tint, "modulate:a", 0.0, TINT_SECONDS)
		_tint_transition.finished.connect(_tint.hide)


func apply_motion_preference(reduced: bool) -> void:
	_apply_hearth_motion(reduced)
	if not reduced:
		return
	if _tint_transition != null and _tint_transition.is_running():
		_tint_transition.kill()
	_previous_tint.hide()
	_doorway.modulate.a = 1.0
	_tint.modulate.a = 1.0
	_tint.visible = not (_doorway.visible and _doorway.texture == DOOR_RELEASE)


func _apply_hearth_motion(reduced: bool) -> void:
	if not _hearth.visible:
		return
	if reduced:
		_hearth.stop()
	elif not _hearth.is_playing():
		_hearth.play()


func _set_tint(path: String, reduce_motion: bool) -> void:
	if _tint.texture != null and _tint.texture.resource_path == path:
		return
	var next := _texture(path)
	if _tint_transition != null and _tint_transition.is_running():
		_tint_transition.kill()
	_previous_tint.texture = _tint.texture
	_tint.texture = next
	_previous_tint.visible = not reduce_motion and _previous_tint.texture != null and next != null
	if not _previous_tint.visible:
		_tint.modulate.a = 1.0
		return
	_previous_tint.modulate.a = 1.0
	_tint.modulate.a = 0.0
	_tint_transition = create_tween().set_parallel()
	_tint_transition.tween_property(_tint, "modulate:a", 1.0, TINT_SECONDS)
	_tint_transition.tween_property(_previous_tint, "modulate:a", 0.0, TINT_SECONDS)
	_tint_transition.finished.connect(_previous_tint.hide)


static func _texture(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _build_fallback() -> void:
	var blocks := [
		[Rect2(0, 0, 320, 180), "#242b35"], [Rect2(0, 144, 320, 36), "#332a28"],
		[Rect2(0, 14, 320, 6), "#1d1c20"], [Rect2(24, 57, 51, 96), "#43332e"],
		[Rect2(29, 84, 40, 3), "#776150"], [Rect2(29, 111, 40, 3), "#776150"],
		[Rect2(172, 31, 44, 40), "#1d1c20"], [Rect2(176, 35, 36, 32), "#536377"],
		[Rect2(193, 35, 2, 32), "#242b35"], [Rect2(142, 115, 57, 25), "#43332e"],
		[Rect2(210, 111, 58, 31), "#43332e"], [Rect2(213, 107, 51, 13), "#777b82"],
		[Rect2(282, 46, 36, 101), "#43332e"], [Rect2(282, 47, 1, 97), "#777b82"],
		[Rect2(285, 104, 8, 2), "#1d1c20"], [Rect2(4, 132, 20, 14), "#1d1c20"],
	]
	for block: Array in blocks:
		var rect := ColorRect.new()
		rect.position = block[0].position
		rect.size = block[0].size
		rect.color = Color(block[1])
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Art/Background.add_child(rect)
