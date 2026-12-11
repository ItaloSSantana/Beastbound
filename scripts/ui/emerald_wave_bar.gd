extends Control
# Presentation only. Ten capsules represent the exact current wave fraction.
const TRACK = preload("res://ui/emerald/wave_track.svg")
const FULL = preload("res://ui/emerald/wave_continuous.svg")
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
	visibility_changed.connect(_sync_processing)

func _sync_processing() -> void:
	set_process(is_visible_in_tree() and target_progress > 0.0)

func set_wave(current: int, total: int) -> void:
	var next := clampf(float(current) / float(maxi(1, total)), 0.0, 1.0)
	if _initialized and is_equal_approx(next, target_progress):
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var previous_target := target_progress
	target_progress = next
	if not _initialized or next < previous_target or next <= displayed_progress or not is_inside_tree():
		_set_displayed(next)
	else:
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_set_displayed, displayed_progress, next, 0.38)
	_initialized = true
	_sync_processing()

func _set_displayed(value: float) -> void:
	displayed_progress = value
	queue_redraw()

func _process(delta: float) -> void:
	_pulse += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 1.0 / 30.0:
		_redraw_elapsed = 0.0
		queue_redraw()

# True continuous width, independent of the ten decorative divisions.
func fill_width() -> float:
	return maxf(0.0, size.x - 8.0) * displayed_progress

func _draw() -> void:
	draw_texture_rect(TRACK, Rect2(Vector2.ZERO, size), false)
	var inner := Rect2(4.0, 4.0, maxf(0.0, size.x - 8.0), maxf(0.0, size.y - 8.0))
	var width := fill_width()
	if width <= 0.0:
		return
	var front := inner.position.x + width
	var fraction := clampf(displayed_progress, 0.0, 1.0)
	# Crop the source rather than stretching the gradient as progress changes.
	var source := Rect2(Vector2.ZERO, Vector2(float(FULL.get_width()) * fraction, float(FULL.get_height())))
	draw_texture_rect_region(FULL, Rect2(inner.position, Vector2(width, inner.size.y)), source)
	var pitch := inner.size.x / float(SEGMENTS)
	# Subtle bevels on completed divisions; the unfilled track is uninterrupted.
	for i in range(1, SEGMENTS):
		var x := inner.position.x + pitch * i
		if x + 4.0 >= front:
			break
		var top := inner.position.y
		var middle := inner.get_center().y
		var bottom := inner.end.y
		var seam := PackedVector2Array([Vector2(x - 3, top), Vector2(x + 1, middle), Vector2(x - 3, bottom)])
		draw_polyline(seam, Color("#235e48"), 2.0, true)
		var highlight := PackedVector2Array([Vector2(x + 1, top), Vector2(x + 5, middle), Vector2(x + 1, bottom)])
		draw_polyline(highlight, Color("#a5e8b6"), 1.1, true)
	# Two luminous layers plus a short gold tail; the leading edge follows the exact fill.
	var pulse := 0.5 + 0.5 * sin(_pulse * 5.2)
	var reach := 25.0 + 7.0 * pulse
	var glow_left := maxf(inner.position.x, front - reach)
	var glow_right := minf(inner.end.x, front + 7.0)
	draw_texture_rect(GLINT, Rect2(glow_left, 1.0, maxf(1.0, glow_right - glow_left), size.y - 2.0), false, Color(1, 1, 1, 0.75 + pulse * 0.25))
	var core_x := clampf(front - 2.0, inner.position.x + 1.0, inner.end.x - 1.0)
	draw_line(Vector2(core_x, inner.position.y + 3), Vector2(core_x, inner.end.y - 3), Color(1.0, 0.99, 0.75, 0.85 + pulse * 0.15), 2.6, true)
