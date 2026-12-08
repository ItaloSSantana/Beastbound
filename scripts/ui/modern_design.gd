extends RefCounted
## Shared visual primitives for the experimental UI. No gameplay dependencies.
const BACKGROUND := Color("#201a2b")
const SURFACE := Color("#2c2438")
const ELEVATED := Color("#372d44")
const BORDER := Color("#483c54")
const GOLD := Color("#c5a06b")
const SUCCESS_SURFACE := Color("#293a30")
const SUCCESS_OUTLINE := Color("#64866b")
const SUCCESS_TEXT := Color("#a8d7a2")
const TEXT := Color("#f2edf6")
const MUTED := Color("#a99db8")
const RADIUS := 18
const BORDER_WIDTH := 2
const FAST_TRANSITION := 0.18
const STANDARD_TRANSITION := 0.22
const MODAL_TRANSITION := 0.20
const MODAL_START_SCALE := Vector2(0.97, 0.97)
const OFFENSE := Color("#e49a79")
const DEFENSE := Color("#82c8ed")
const UTILITY := Color("#9bd58a")
const COMPLETED := UTILITY
const BOSS := OFFENSE
const SHELL_HEADER := Color("#30243e")
const SHELL_NAVIGATION := Color("#292135")
const MODAL_GOLD := Color("#e8c58f")
const REFERENCE_SIZE := Vector2(1080, 1920)

static func surface(fill: Color = SURFACE, outline: Color = BORDER) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(RADIUS)
	return style

static func backdrop(target: Control, fill: Color = SURFACE, outline: Color = BORDER) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", surface(fill, outline))
	target.add_child(panel)
	target.move_child(panel, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return panel


# Shared layout and cached rarity textures.
const CONTENT_INSET := 18.0
const CONTROL_GAP := 16.0
const ACTION_OUTLINE := Color("#80657b")
static var _rarity_textures: Dictionary = {}

static func column_width(total: float, count: int, gap: float = CONTROL_GAP) -> float:
	return (total - gap * (count - 1)) / count

static func rarity_texture(hue: Color) -> GradientTexture2D:
	if _rarity_textures.has(hue):
		return _rarity_textures[hue] as GradientTexture2D
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(hue, 0.015), Color(hue, 0.045), Color(hue, 0.23)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 128
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	_rarity_textures[hue] = texture
	return texture

static func action_surface() -> StyleBoxFlat:
	return surface(Color("#3b3047"), ACTION_OUTLINE)

static func stat_surface() -> StyleBoxFlat:
	var style := surface(ELEVATED, Color("#69546f"))
	style.set_border_width_all(3)
	return style


static func center_ink(rect: TextureRect, area: Rect2) -> void:
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.position = area.position
	rect.size = area.size
	if rect.texture == null:
		return
	var bitmap := rect.texture.get_image()
	if bitmap == null or bitmap.is_empty():
		return
	var ink := bitmap.get_used_rect()
	if ink.size == Vector2i.ZERO:
		return
	var original := Vector2(bitmap.get_size())
	var factor := minf(area.size.x / original.x, area.size.y / original.y)
	var ink_center := Vector2(ink.position) + Vector2(ink.size) * 0.5
	rect.position += (original * 0.5 - ink_center) * factor



# Shared motion policy; preserve the approved timings and easing.
const PRESS_DURATION := 0.07
const RELEASE_DURATION := 0.13
const PRESS_SCALE := Vector2(0.96, 0.96)
const SELECTION_DURATION := 0.15

static func motion(owner: Node, target: Node = null, parallel: bool = false) -> Tween:
	var tween := owner.create_tween()
	if target != null:
		tween.bind_node(target)
	tween.set_parallel(parallel)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	return tween


# Button tokens shared by native and composed button content.
const PRIMARY_BUTTON := Color("#b18a55")
const DESTRUCTIVE_SURFACE := Color("#382630")
const DESTRUCTIVE_OUTLINE := Color("#79505b")
const DESTRUCTIVE_TEXT := Color("#d98888")
const BUTTON_ICON_SIZE := 42
const BUTTON_ICON_MAX := 48
const BUTTON_CONTENT_GAP := 12
static func action_caption() -> Color:
	return GOLD.lightened(0.35)

static func button_palette(variant: int) -> Array[Color]:
	match variant:
		0:
			return [PRIMARY_BUTTON, GOLD, TEXT]
		2:
			return [Color.TRANSPARENT, BORDER, TEXT]
		3:
			return [DESTRUCTIVE_SURFACE, DESTRUCTIVE_OUTLINE, DESTRUCTIVE_TEXT]
		_:
			return [ELEVATED, ACTION_OUTLINE, TEXT]


# Typography tokens retain the approved 1080x1920 reference sizes.
const FONT_DISPLAY_FIXED = preload("res://fonts/typography_test/Exo2-Bold.ttf")
const FONT_BODY = preload("res://fonts/typography_test/Nunito-Bold.ttf")
const FONT_EMPHASIS = preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const FONT_DISPLAY = preload("res://inventory_ui/Components/beastbound/fonts/Exo2.ttf")
const STAT_TITLE_SIZE := 34
const STAT_VALUE_SIZE := 50
const STAT_TITLE_COLOR := Color("ceb8d6")
const STAT_VALUE_COLOR := Color("ffe4b4")
const SLOT_TITLE_SIZE := 27
const SLOT_LONG_TITLE_SIZE := 23
const SLOT_STATUS_SIZE := 25
const SLOT_UNAVAILABLE_SIZE := 22
static var _display_heavy: FontVariation

static func display_heavy() -> FontVariation:
	if _display_heavy == null:
		_display_heavy = FontVariation.new()
		_display_heavy.base_font = FONT_DISPLAY
		_display_heavy.variation_opentype = {2003265652: 800}
	return _display_heavy

static func label_style(label: Label, font: Font, font_size: int, ink: Color) -> void:
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)


static func make_label(value: String, font: Font, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label_style(label, font, font_size, ink)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

# Ornamental action surface, opt-in for fantasy controls.
static func fantasy_action_surface(active: bool = false) -> StyleBoxFlat:
	var style := surface(Color("#473047") if active else Color("#302438"), Color("#e8bb75") if active else Color("#a77b65"))
	style.set_border_width_all(3)
	style.border_width_top = 4
	style.shadow_color = Color("#160f20")
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 3)
	return style


# Ornamental RPG surfaces, opt-in across screens.
static func rpg_surface(fill: Color, outline: Color, radius: int = 14) -> StyleBoxFlat:
	var style := surface(fill, outline)
	style.set_corner_radius_all(radius)
	style.set_border_width_all(3)
	style.border_width_top = 5
	style.border_width_bottom = 5
	style.shadow_color = Color("#160f20")
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	return style

static func rpg_frame(target: Control, fill: Color, outline: Color) -> Panel:
	var panel := backdrop(target, fill, outline)
	panel.add_theme_stylebox_override("panel", rpg_surface(fill, outline))
	var inner := Panel.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var trim := surface(Color.TRANSPARENT, Color(outline, 0.45))
	trim.set_corner_radius_all(9)
	trim.set_border_width_all(2)
	inner.add_theme_stylebox_override("panel", trim)
	panel.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 8
	inner.offset_top = 8
	inner.offset_right = -8
	inner.offset_bottom = -8
	return panel
