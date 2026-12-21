extends "res://scripts/ui/emerald_wave_bar.gd"
const Cartoon = preload("res://scripts/ui/cartoon_adventure_skin.gd")

func _draw() -> void:
	var track := Cartoon.art(Cartoon.TRACK)
	var fill := Cartoon.art(Cartoon.FILL)
	if track == null or fill == null:
		super._draw()
		return
	draw_texture_rect(track, Rect2(Vector2.ZERO, size), false, Color("#45536a"))
	var width := fill_width()
	if width <= 0.0:
		return
	var fraction := clampf(displayed_progress, 0.0, 1.0)
	var source := Rect2(Vector2.ZERO, Vector2(float(fill.get_width()) * fraction, float(fill.get_height())))
	draw_texture_rect_region(fill, Rect2(4.0, 4.0, width, maxf(0.0, size.y - 8.0)), source)
