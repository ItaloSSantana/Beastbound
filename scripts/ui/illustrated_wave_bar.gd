extends Control
## Rounded wave progress for the illustrated adventure.

var _progress := 0.0
var _initialized := false
var _animation: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_wave(current: int, total: int) -> void:
	var next := clampf(float(current) / float(maxi(1, total)), 0.0, 1.0)
	if _animation != null and _animation.is_valid():
		_animation.kill()
	if not _initialized or next <= _progress:
		_set_progress(next)
	else:
		_animation = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_animation.tween_method(_set_progress, _progress, next, 0.35)
	_initialized = true

func _set_progress(value: float) -> void:
	_progress = value
	queue_redraw()

const TRACK = preload("res://ui/adventure/stitch/well.png")
const FILL = preload("res://ui/adventure/stitch/amber_fill.png")

func _draw() -> void:
	draw_texture_rect(TRACK, Rect2(Vector2.ZERO, size), false)
	var width := maxf(0.0, size.x * _progress)
	if width > 0:
		draw_texture_rect(FILL, Rect2(0, 2, width, maxf(1.0, size.y - 4)), false)
