extends RefCounted
## Shared visual primitives for the experimental UI. No gameplay dependencies.
const BACKGROUND := Color("#201a2b")
const SURFACE := Color("#2c2438")
const ELEVATED := Color("#372d44")
const BORDER := Color("#483c54")
const GOLD := Color("#c5a06b")
const TEXT := Color("#f2edf6")
const MUTED := Color("#a99db8")
const RADIUS := 18
const BORDER_WIDTH := 2
const FAST_TRANSITION := 0.18
const STANDARD_TRANSITION := 0.22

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
