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

# Shared lightweight glass plates; immutable cached styles for ordinary UI.
static var _glass_styles: Dictionary = {}

static func glass_style(kind: String = "panel") -> StyleBoxTexture:
	if not _glass_styles.has(kind):
		var texture := load("res://ui/emerald/light_glass_%s.svg" % kind) as Texture2D
		var style := StyleBoxTexture.new()
		style.texture = texture
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			style.set_texture_margin(side, 18)
			style.set_content_margin(side, 0.0)
		_glass_styles[kind] = style
	return _glass_styles[kind] as StyleBoxTexture

static func glass_button(button: Button, primary: bool = false) -> void:
	button.add_theme_stylebox_override("normal", glass_style("selected" if primary else "button"))
	button.add_theme_stylebox_override("hover", glass_style("selected"))
	button.add_theme_stylebox_override("pressed", glass_style("slot"))
	button.add_theme_stylebox_override("disabled", glass_style("slot"))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Type.GOLD_INK if primary else Type.INK)
	button.add_theme_color_override("font_disabled_color", Type.SECONDARY.darkened(0.15))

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

# Opt-in secondary screen family. Existing inventory/adventure skins remain untouched.
static func secondary_style(kind: String = "card", emphasized: bool = false) -> StyleBoxFlat:
	var fill := Color("#172f2b")
	var edge := Color("#567365")
	var radius := 18
	var border := 2
	match kind:
		"frame":
			fill = Color("#0b211f")
			edge = Color("#c2a36a")
			radius = 24
			border = 3
		"tile":
			fill = Color("#0e2422")
			edge = Color("#385b50")
			radius = 12
		"button":
			fill = Color("#3b4931") if emphasized else Color("#21463d")
			edge = Color("#e1bf79") if emphasized else Color("#80977b")
			radius = 14
		"track":
			fill = Color("#091c1b")
			edge = Color("#405f51")
			radius = 12
		"fill":
			fill = Color("#82c9a3")
			edge = Color("#b9e3c4")
			radius = 12
	if emphasized and kind == "card":
		fill = Color("#273d2e")
		edge = Color("#c9a86a")
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	if kind == "frame" or kind == "card":
		style.shadow_color = Color(0.0, 0.025, 0.02, 0.55)
		style.shadow_size = 12 if kind == "frame" else 5
		style.shadow_offset = Vector2(0, 4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 0)
	if kind == "button":
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
	return style

static func secondary_frame(panel: Panel, rule_y: float = 88.0) -> void:
	panel.add_theme_stylebox_override("panel", secondary_style("frame"))
	var header := Panel.new()
	header.name = "SecondaryHeaderSurface"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header_style := secondary_style("card", true)
	header_style.bg_color = Color("#243c30")
	header_style.shadow_size = 0
	header.add_theme_stylebox_override("panel", header_style)
	panel.add_child(header)
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 14
	header.offset_right = -14
	header.offset_top = 14
	header.offset_bottom = rule_y + 5
	frame(panel)
	var rule := TextureRect.new()
	rule.name = "SecondaryHeaderRule"
	rule.texture = preload("res://ui/emerald/premium/mission_section_rule.svg")
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(rule)
	rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rule.offset_left = 30
	rule.offset_right = -30
	rule.offset_top = rule_y
	rule.offset_bottom = rule_y + 8

static func secondary_button(button: Button, primary: bool = false) -> void:
	button.add_theme_stylebox_override("normal", secondary_style("button", primary))
	button.add_theme_stylebox_override("hover", secondary_style("button", true))
	button.add_theme_stylebox_override("pressed", secondary_style("tile"))
	button.add_theme_stylebox_override("disabled", secondary_style("tile"))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Type.GOLD_INK if primary else Type.INK)
	button.add_theme_color_override("font_disabled_color", Type.SECONDARY.darkened(0.25))
	button.add_theme_font_override("font", Type.FONT_TITLE)

static func secondary_progress(bar: ProgressBar) -> void:
	bar.add_theme_stylebox_override("background", secondary_style("track"))
	bar.add_theme_stylebox_override("fill", secondary_style("fill"))
	bar.show_percentage = false
