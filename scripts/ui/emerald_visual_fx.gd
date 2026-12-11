extends Control
# Presentation-only effects: a few textured quads, no particles physics or lights.
const SPARK = preload("res://ui/emerald/hero_spark.svg")
const LIGHT = preload("res://ui/emerald/hero_light.svg")
const RING = preload("res://ui/emerald/hero_ring_glow.svg")
var effect_kind: String = "selection"
var _time: float = 0.0
var _elapsed: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visibility_changed.connect(_sync_processing)
	resized.connect(queue_redraw)
	_sync_processing()

func _sync_processing() -> void:
	set_process(is_visible_in_tree())
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_elapsed += delta
	if _elapsed >= 1.0 / 24.0:
		_elapsed = 0.0
		queue_redraw()

func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.6)
	match effect_kind:
		"sanctuary":
			draw_texture_rect(LIGHT, Rect2(size.x * 0.25, 0.0, size.x * 0.50, size.y * 0.80), false, Color(1.0, 1.0, 1.0, 0.60 + pulse * 0.22))
			draw_texture_rect(RING, Rect2(size.x * 0.255, size.y * 0.785, size.x * 0.49, size.y * 0.145), false, Color(1.0, 1.0, 1.0, 0.72 + pulse * 0.25))
			for i in range(14):
				var seed: float = float(i)
				var travel: float = fposmod(_time * (0.065 + fmod(seed, 4.0) * 0.018) + seed * 0.173, 1.0)
				var x: float = size.x * (0.26 + fposmod(seed * 0.137, 0.48)) + sin(_time * 0.8 + seed * 2.2) * 13.0
				var y: float = size.y * (0.84 - travel * 0.74)
				var alpha: float = sin(travel * PI) * (0.48 + 0.36 * sin(_time * 1.8 + seed))
				var radius: float = 5.0 + fmod(seed, 3.0) * 2.0
				draw_texture_rect(SPARK, Rect2(x - radius, y - radius, radius * 2.0, radius * 2.0), false, Color(1.0, 0.94, 0.72, alpha))
		"xp":
			var width: float = minf(48.0, size.x)
			draw_texture_rect(SPARK, Rect2(size.x - width, 0.0, width, size.y), false, Color(1.0, 0.78, 1.0, 0.7 + pulse * 0.3))
		_:
			# Small edge glints, never a solid overlay covering the portrait.
			var glint_width: float = minf(54.0, size.x * 0.35)
			var top_x: float = lerpf(18.0, maxf(18.0, size.x - 18.0), 0.5 + 0.5 * sin(_time * 0.85))
			draw_texture_rect(SPARK, Rect2(top_x - glint_width * 0.5, 0.0, glint_width, 13.0), false, Color(1.0, 0.95, 0.72, 0.64 + pulse * 0.34))
			draw_texture_rect(SPARK, Rect2(size.x * 0.5 - 18.0, size.y - 11.0, 36.0, 11.0), false, Color(1.0, 0.91, 0.55, 0.55 + pulse * 0.4))
