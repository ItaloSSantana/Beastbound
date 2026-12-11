extends RefCounted
# Visual experiment; no gameplay dependencies. Optional extracted reference art
# can be installed under ui/emerald/reference without changing any scene paths.
const Design = preload("res://scripts/ui/modern_design.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const COMPACT_HEADER_HEIGHT := 170.0
const NAV_TOP := 1765.0
const DARK := Color("#10282d")
const SURFACE := Color("#193638")
const EDGE := Color("#728e7d")
const GOLD := Color("#c9a76c")
const PALE := Color("#b1c9bd")
const TEXT := Color("#f2efdc")
const FRAME := preload("res://ui/emerald/frame.svg")

static func art(name: String, fallback: Texture2D) -> Texture2D:
	if not name.is_empty():
		var path := "res://ui/emerald/reference/%s.png" % name
		if ResourceLoader.exists(path, "Texture2D"):
			var texture := load(path) as Texture2D
			if texture != null:
				return texture
	return fallback

static func rect(node: Control, bounds: Rect2) -> void:
	node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	node.position = bounds.position
	node.size = bounds.size

static func fit(node: TextureRect, bounds: Rect2) -> void:
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect(node, bounds)

static func panel_style(fill: Color = SURFACE, outline: Color = EDGE) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0.02, 0.08, 0.08, 0.5)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	return style

static func restyle(node: Control, style: StyleBoxFlat) -> void:
	for child in node.get_children():
		if child is Panel:
			child.add_theme_stylebox_override("panel", style)

static func frame(parent: Control) -> void:
	var frame_node := NinePatchRect.new()
	frame_node.name = "EmeraldFrame"
	frame_node.texture = FRAME
	frame_node.patch_margin_left = 28
	frame_node.patch_margin_right = 28
	frame_node.patch_margin_top = 28
	frame_node.patch_margin_bottom = 28
	frame_node.draw_center = false
	frame_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame_node)
	frame_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func label(parent: Control, value: String, bounds: Rect2, font_size: int, ink: Color = TEXT) -> Label:
	var label_node := Design.make_label(value, Type.FONT_BODY, font_size, ink)
	parent.add_child(label_node)
	rect(label_node, bounds)
	return label_node

static func add_plate(parent: Control, kind: String, inset: float = 0.0) -> void:
	var plate := NinePatchRect.new()
	plate.name = "EmeraldPlate"
	plate.texture = load("res://ui/emerald/plate_%s.svg" % kind) as Texture2D
	plate.patch_margin_left = 16
	plate.patch_margin_right = 16
	plate.patch_margin_top = 16
	plate.patch_margin_bottom = 16
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(plate)
	parent.move_child(plate, mini(1, parent.get_child_count() - 1))
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.offset_left = inset
	plate.offset_right = -inset
	plate.offset_top = inset
	plate.offset_bottom = -inset
