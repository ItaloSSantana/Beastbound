extends RefCounted
# Shared presentation-only background. Never attach to combat scenes.
const SANCTUARY = preload("res://ui/emerald/backgrounds/heroes_sanctuary.svg")
const STORAGE = preload("res://ui/emerald/backgrounds/inventory_camp.svg")
const RUNIC = preload("res://ui/emerald/backgrounds/runic_hall.svg")
const FORGE = preload("res://ui/emerald/premium/forge_scene.svg")
const FOREST = preload("res://scenario/emerald_forest/forest.webp")
const SHADE = preload("res://ui/emerald/premium/mission_backdrop_shade.svg")

static func mount(parent: Control, image: Texture2D, darkness: float = 0.48, child_index: int = 0) -> TextureRect:
	# A fixed name makes repeated skin applications idempotent.
	var art := parent.get_node_or_null("EmeraldScreenBackdrop") as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = "EmeraldScreenBackdrop"
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.clip_contents = true
		parent.add_child(art)
		parent.move_child(art, clampi(child_index, 0, parent.get_child_count() - 1))
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var shade := ColorRect.new()
		shade.name = "EmeraldTint"
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var fade := TextureRect.new()
		fade.name = "EmeraldGradient"
		fade.texture = SHADE
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.modulate.a = 0.50
		art.add_child(fade)
		fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.texture = image
	art.modulate = Color.WHITE
	var baked := image != null and image.resource_path.begins_with("res://ui/figma_screens/")
	(art.get_node("EmeraldGradient") as TextureRect).visible = not baked
	var tint := art.get_node("EmeraldTint") as ColorRect
	tint.color = Color.TRANSPARENT if baked else Color(0.035, 0.15, 0.14, clampf(darkness, 0.0, 1.0))
	return art
