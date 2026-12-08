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
