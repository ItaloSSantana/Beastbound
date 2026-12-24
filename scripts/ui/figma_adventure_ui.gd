extends RefCounted
## Coordinates are in the 390 × 884.5 Figma frame. Artwork is exported from
## the original Figma vector geometry; labels and input remain native.

const VERTICAL_RATIO := 0.7838703599020161
## Bordered combat frame from the supplied Figma file.
const ARENA_X := 12.0
const ARENA_TOP := 247.0
const ARENA_WIDTH := 366.0
const ARENA_BOTTOM := 654.0
const ARENA_RADIUS := 24.0
const ARENA_HERO_X := 26.0
const ARENA_HERO_Y := 568.0
const ARENA_HERO_WIDTH := 164.0
const ARENA_HERO_HEIGHT := 72.0
const ARENA_HERO_STEP := 174.0
const ROOT := "res://ui/adventure/figma/"
const DISPLAY = preload("res://fonts/illustrated/Baloo2.tres")
const MONO = preload("res://fonts/illustrated/JetBrainsMono.tres")
const BODY = preload("res://fonts/typography_test/Nunito-Bold.ttf")
const INK := Color("#fff1d6")
const GOLD := Color("#ffd27d")
const MUTED := Color("#b5ccD4")

static func metrics(view: Vector2, top: float = 0.0, bottom: float = 0.0) -> Vector2:
	var factor := minf(view.x / 390.0, maxf(1.0, view.y - top - bottom) / (884.5 * VERTICAL_RATIO))
	return Vector2((view.x - 390.0 * factor) * 0.5, factor)

static func group(parent: Control, node_name: String) -> Control:
	var node := Control.new()
	node.name = node_name
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func art(parent: Control, file: String, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = load(ROOT + file + ".png") as Texture2D
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	if file.begins_with("mask") or file in ["astral", "guard", "pause", "repeat"]:
		node.position.x += rect.size.x * (1.0 - VERTICAL_RATIO) * 0.5
		node.size.x *= VERTICAL_RATIO
	return node

static func label(parent: Control, node_name: String, value: String, rect: Rect2, points: float, ink: Color = INK, font: Font = DISPLAY, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	# Render at 4× before scaling to retain sharp text in the design coordinate space.
	var node := Label.new()
	node.name = node_name
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", font)
	node.add_theme_font_size_override("font_size", roundi(points * 4.0))
	node.add_theme_color_override("font_color", ink)
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.clip_text = true
	parent.add_child(node)
	node.scale = Vector2(VERTICAL_RATIO * 0.25, 0.25)
	node.position = rect.position
	node.size = Vector2(rect.size.x * 4.0 / VERTICAL_RATIO, rect.size.y * 4.0)
	node.text = value
	return node

static func hit(parent: Control, node_name: String, rect: Rect2, action: Callable, hint: String = "") -> Button:
	var button := Button.new()
	button.name = node_name
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = hint
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.pressed.connect(action)
	return button
