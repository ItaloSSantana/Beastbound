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

func _draw() -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#071922")
	track.set_corner_radius_all(10)
	draw_style_box(track, Rect2(Vector2.ZERO, size))
	var width := maxf(0.0, (size.x - 4.0) * _progress)
	if width > 0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#f5a623")
		fill.set_corner_radius_all(8)
		draw_style_box(fill, Rect2(2, 3, width, maxf(1.0, size.y - 6)))
		draw_line(Vector2(5, 5), Vector2(maxf(5.0, width - 3), 5), Color("#ffd27d"), 2, true)
