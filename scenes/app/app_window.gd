extends Control

const ART_SIZE := Vector2(320, 180)

@onready var game_canvas: SubViewportContainer = $GameCanvas


func _ready() -> void:
	get_window().min_size = Vector2i(ART_SIZE)
	resized.connect(_fit_canvas)
	_fit_canvas()


func _fit_canvas() -> void:
	# Render at the fitted pixel size while laying out controls in logical units.
	var art_scale := maxi(1, floori(minf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)))
	var fitted_size := ART_SIZE * art_scale
	game_canvas.position = ((size - fitted_size) * 0.5).floor()
	game_canvas.size = fitted_size
