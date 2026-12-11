extends Control
# Presentation only. Ten capsules represent the exact current wave fraction.
const TRACK = preload("res://ui/emerald/wave_track.svg")
const EMPTY = preload("res://ui/emerald/wave_empty.svg")
const FULL = preload("res://ui/emerald/wave_full.svg")
const GLINT = preload("res://ui/emerald/wave_glint.svg")
const SEGMENTS := 10
var displayed_progress := 0.0
var target_progress := 0.0
var _initialized := false
var _tween: Tween
var _pulse := 0.0
var _redraw_elapsed := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)

func set_wave(current: int, total: int) -> void:
	var next := clampf(float(current) / float(maxi(1, total)), 0.0, 1.0)
	if _initialized and is_equal_approx(next, target_progress):
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	target_progress = next
	if not _initialized or next < displayed_progress or not is_inside_tree():
		_set_displayed(next)
	else:
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_set_displayed, displayed_progress, next, 0.38)
	_initialized = true
	set_process(next > 0.0)

func _set_displayed(value: float) -> void:
	displayed_progress = value
	queue_redraw()

func _process(delta: float) -> void:
	_pulse += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 1.0 / 30.0:
		_redraw_elapsed = 0.0
		queue_redraw()

func _draw() -> void:
	draw_texture_rect(TRACK, Rect2(Vector2.ZERO, size), false)
	var inner := Rect2(4.0, 4.0, maxf(0.0, size.x - 8.0), maxf(0.0, size.y - 8.0))
	var gap := 1.5
	var pitch := inner.size.x / float(SEGMENTS)
	var segment_width := maxf(1.0, pitch - gap)
	var progress := displayed_progress * SEGMENTS
	for index in range(SEGMENTS):
		var bounds := Rect2(inner.position.x + pitch * index, inner.position.y, segment_width, inner.size.y)
		draw_texture_rect(EMPTY, bounds, false)
		var fraction := clampf(progress - index, 0.0, 1.0)
		if fraction > 0.0:
			var visible_part := Rect2(bounds.position, Vector2(bounds.size.x * fraction, bounds.size.y))
			var source := Rect2(Vector2.ZERO, Vector2(float(FULL.get_width()) * fraction, float(FULL.get_height())))
			draw_texture_rect_region(FULL, visible_part, source)
	if displayed_progress > 0.0:
		var front := clampf(inner.position.x + inner.size.x * displayed_progress, inner.position.x, inner.end.x)
		var glow_width := 32.0 + 8.0 * sin(_pulse * 5.0)
		var glow_left := maxf(inner.position.x, front - glow_width * 0.72)
		var glow_right := minf(inner.end.x, front + glow_width * 0.28)
		var glow_rect := Rect2(glow_left, 0.0, maxf(1.0, glow_right - glow_left), size.y)
		draw_texture_rect(GLINT, glow_rect, false, Color(1.0, 1.0, 1.0, 0.77 + 0.20 * sin(_pulse * 5.0)))
