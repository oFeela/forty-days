class_name WardRoom
extends Control

const PANTRY_FULL := preload("res://assets/ui/ui08_pantry_full.png")
const PANTRY_LOW := preload("res://assets/ui/ui08_pantry_low.png")
const THOMAS_FEVER := preload("res://assets/characters/spr02_thomas_reclining.png")
const THOMAS_PROPPED := preload("res://assets/characters/spr04_thomas_propped.png")
const THOMAS_AT_THRESHOLD := preload("res://assets/characters/spr05_thomas_threshold.png")
const DOOR_RELEASE := preload("res://assets/lighting/bg03_release_door.png")
const DOOR_HELD := preload("res://assets/lighting/bg03_clearance_held.png")
const TINT_SECONDS := 0.18

var _tint_transition: Tween

@onready var _pantry: Sprite2D = $Art/Pantry
@onready var _doorway: Sprite2D = $Art/Doorway
@onready var _thomas: Sprite2D = $Art/Thomas
@onready var _tint: Sprite2D = $Art/Tint
@onready var _previous_tint: Sprite2D = $Art/PreviousTint


func present(snapshot: Dictionary, reduce_motion := false) -> void:
	var food: int = snapshot.stock[RunState.FOOD]
	var ending: Dictionary = snapshot.result if snapshot.phase == RunState.Phase.ENDING else {}
	_pantry.visible = food > 0
	_pantry.texture = PANTRY_FULL if food >= 6 else PANTRY_LOW
	for person: Dictionary in snapshot.people:
		if person.id == "CH02":
			_thomas.visible = person.presence == "Home"
			var fever_passed: bool = person.symptom in ["Visible signs passed", "First fever passed"]
			_thomas.texture = THOMAS_PROPPED if fever_passed else THOMAS_FEVER
			if ending.get("id") == "END01":
				_thomas.position = Vector2(268, 100)
				_thomas.texture = THOMAS_AT_THRESHOLD
			break
	if ending.is_empty():
		_set_tint(snapshot.turn.tint, reduce_motion)
	else:
		_set_final_door(ending.cleared, reduce_motion)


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


func finish_motion() -> void:
	if _tint_transition != null and _tint_transition.is_running():
		_tint_transition.kill()
	_previous_tint.hide()
	_doorway.modulate.a = 1.0
	_tint.modulate.a = 1.0
	_tint.visible = not (_doorway.visible and _doorway.texture == DOOR_RELEASE)


func _set_tint(path: String, reduce_motion: bool) -> void:
	if _tint.texture.resource_path == path:
		return
	var next := load(path) as Texture2D
	if next == null:
		return
	if _tint_transition != null and _tint_transition.is_running():
		_tint_transition.kill()
	_previous_tint.texture = _tint.texture
	_tint.texture = next
	_previous_tint.visible = not reduce_motion
	if not _previous_tint.visible:
		_tint.modulate.a = 1.0
		return
	_previous_tint.modulate.a = 1.0
	_tint.modulate.a = 0.0
	_tint_transition = create_tween().set_parallel()
	_tint_transition.tween_property(_tint, "modulate:a", 1.0, TINT_SECONDS)
	_tint_transition.tween_property(_previous_tint, "modulate:a", 0.0, TINT_SECONDS)
	_tint_transition.finished.connect(_previous_tint.hide)
