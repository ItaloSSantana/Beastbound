extends RefCounted
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Design = preload("res://scripts/ui/modern_design.gd")

static func plate(parent: Control, bounds: Rect2, kind: String = "panel") -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", FigmaSkin.style(kind))
	parent.add_child(panel)
	Emerald.rect(panel, bounds)
	return panel

static func text(parent: Control, value: String, bounds: Rect2, font_size: int, ink: Color = Type.INK, title: bool = false) -> Label:
	var label := Emerald.label(parent, value, bounds, font_size, ink)
	Type.label(label, Type.FONT_TITLE if title else Type.FONT_BODY, font_size, ink, title)
	label.clip_text = true
	Type.fit_width(label, bounds.size.x - 4.0, font_size, mini(font_size, 18))
	return label

static func art(parent: Control, path: String, bounds: Rect2, cover: bool = false, tint: Color = Color.WHITE) -> TextureRect:
	var resolved := path
	var replacements := {
		"mission_combat.svg":"icon_hunter.png",
		"mission_phase.svg":"icon_mission4.png",
		"mission_claim_chest.svg":"icon_chest.png",
		"mission_medallion.svg":"slot.png",
		"anvil.svg":"icon_forge.png"
	}
	var filename := path.get_file()
	if replacements.has(filename):
		resolved = FigmaSkin.ROOT + str(replacements[filename])
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(resolved, "Texture2D"):
		picture.texture = load(resolved) as Texture2D
	parent.add_child(picture)
	Emerald.fit(picture, bounds)
	if cover:
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.clip_contents = true
	picture.modulate = tint
	return picture

static func rule(parent: Control, bounds: Rect2) -> void:
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color("#8b8060")
	parent.add_child(line)
	Emerald.rect(line, bounds)
