extends StyleBox
## Layer the original Kenney button underneath a reusable illustrated bevel.
var base: StyleBoxTexture
var rim: StyleBoxTexture

func _draw(canvas_item: RID, rect: Rect2) -> void:
	if rect.size.x < 20.0 or rect.size.y < 20.0:
		return
	base.draw(canvas_item, rect.grow(-7.0))
	rim.draw(canvas_item, rect)
