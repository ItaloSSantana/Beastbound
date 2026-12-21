extends "res://scripts/ui/emerald_wave_bar.gd"
const Cartoon = preload("res://scripts/ui/cartoon_adventure_skin.gd")

var _fill_style: StyleBoxFlat

func _draw() -> void:
	Cartoon.plate("track").draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
	var width := fill_width()
	if width <= 0.0:
		return
	if _fill_style == null:
		_fill_style = StyleBoxFlat.new()
		_fill_style.bg_color = Cartoon.CORAL
		_fill_style.border_color = Color("#ffae88")
		_fill_style.set_border_width_all(1)
		_fill_style.set_corner_radius_all(8)
	var inner := Rect2(4.0, 4.0, width, maxf(0.0, size.y - 8.0))
	_fill_style.draw(get_canvas_item(), inner)
	if width > 12.0:
		draw_line(Vector2(inner.position.x + 5.0, inner.position.y + 2.0), Vector2(inner.end.x - 5.0, inner.position.y + 2.0), Color("#ffba93"), 1.5, true)
