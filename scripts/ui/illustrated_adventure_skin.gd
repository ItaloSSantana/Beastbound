extends RefCounted
## Presentation for the illustrated adventure. Existing controls retain their signals.

const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const SURFACE := Color("#123645")
const DEEP := Color("#071922")
const EDGE := Color("#4ca9a4")
const GOLD := Color("#ffd27d")
const INK := Color("#fff1d6")
const CORAL := Color("#c94332")
const STITCH_PADDING := 64.0
const NATIVE_THEME = preload("res://scenes/ui/adventure_theme.tres")
const HEADER_FRAME = preload("res://ui/adventure/stitch/header.png")
const FONT = preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const HEADLINE = preload("res://fonts/illustrated/Baloo2.tres")
const MONO = preload("res://fonts/illustrated/JetBrainsMono.tres")

static func glyph(name: String) -> Texture2D:
	return load("res://ui/adventure/illustrated_icons/%s.svg" % name) as Texture2D

static func icon(parent: Control, name: String, bounds: Rect2, tint: Color = INK) -> TextureRect:
	var node := TextureRect.new()
	node.texture = glyph(name)
	node.modulate = tint
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	Emerald.fit(node, bounds)
	return node

static func label(node: Label, points: int, ink: Color = INK) -> void:
	Type.label(node, FONT, points, ink)

static func headline(node: Label, points: int, ink: Color = INK) -> void:
	Type.label(node, HEADLINE, points, ink)

static func mono(node: Label, points: int, ink: Color = INK) -> void:
	Type.label(node, MONO, points, ink)

static func native_panel_style(variation: StringName) -> StyleBox:
	return NATIVE_THEME.get_stylebox("panel", variation)

static func header_frame(parent: Control) -> TextureRect:
	var frame := TextureRect.new()
	frame.texture = HEADER_FRAME
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	Emerald.rect(frame, Rect2(Vector2(-64, -64), parent.size + Vector2(128, 128)))
	parent.move_child(frame, 0)
	return frame

# The live skill controls remain responsible for input. These layers only
# replace the legacy artwork and provide an honest empty-slot state.
static func skill_slot(holder: Control, index: int, definition: Dictionary) -> void:
	var slot := holder.get_node("Espaco_da_Habilidade") as Control
	for child in slot.get_children():
		if child is CanvasItem:
			(child as CanvasItem).hide()
	var plate_node := slot.get_node_or_null("IllustratedPlate") as Panel
	if plate_node == null:
		plate_node = Panel.new()
		plate_node.name = "IllustratedPlate"
		plate_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(plate_node)
		Emerald.rect(plate_node, Rect2(0, 0, 230, 135))
	plate_node.show()
	var active := not definition.is_empty()
	plate_node.add_theme_stylebox_override("panel", cozy("skill_active" if active and index == 0 else "skill" if active else "skill_disabled"))
	var symbol := slot.get_node_or_null("IllustratedGlyph") as TextureRect
	if symbol == null:
		symbol = icon(slot, "plus", Rect2(78, 30, 74, 74))
		symbol.name = "IllustratedGlyph"
	var kind := str(definition.get("icon", "plus"))
	var glyph_name: String = {"brutal":"flash", "rush":"swords", "quake":"spark", "blood":"magic", "shield":"armor", "wild":"leaf"}.get(kind, "plus")
	symbol.z_index = 12
	symbol.show()
	symbol.texture = glyph(glyph_name)
	symbol.modulate = (GOLD if index == 1 or kind == "shield" else Color("#7dd3fc") if index == 2 or kind == "quake" else INK) if active else Color("#78949c")
	var number := slot.get_node_or_null("IllustratedIndex") as Label
	if number == null:
		number = Label.new()
		number.name = "IllustratedIndex"
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(number)
	Emerald.rect(number, Rect2(12, 4, 35, 30))
	mono(number, 25, INK if active else Color("#78949c"))
	number.show()
	number.text = str(index + 1)
	var caption := slot.get_node_or_null("IllustratedCaption") as Label
	if caption == null:
		caption = Label.new()
		caption.name = "IllustratedCaption"
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(caption)
	Emerald.rect(caption, Rect2(0, 138, 230, 40))
	caption.z_index = 16
	caption.show()
	headline(caption, 30, INK if active else Color("#9bb5bf"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.clip_text = true
	caption.text = "Vazio"
	for child in holder.get_children():
		if child is Label:
			caption.text = child.text if active else "Vazio"
			child.hide()
	Type.fit_width(caption, 226, 30, 22)


# Textures are Chromium renders of the original Stitch CSS at the target size.
# Padding holds the original CSS shadows outside the interactive rectangle.
static func cozy(kind: String) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load("res://ui/adventure/stitch/%s.png" % kind) as Texture2D
	var radius := {
		"stage": 66, "health": 44, "skills": 66, "nav": 66,
		"control": 32, "control_active": 32, "status_combat": 20, "status_neutral": 20, "avatar": 46, "small": 20, "icon": 38, "skill": 44,
		"skill_active": 44, "skill_disabled": 44, "tab": 44
	}.get(kind, 44) as int
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, STITCH_PADDING + radius)
		style.set_expand_margin(side, STITCH_PADDING)
		style.set_content_margin(side, 0)
	return style

static func surface(fill: Color = SURFACE, edge: Color = EDGE, radius: int = 30) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.corner_detail = 12
	box.anti_aliasing = true
	return box

static func plate(parent: Control, bounds: Rect2, fill: Color = SURFACE, radius: int = 30) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind := "health" if bounds.size.x < 600 else "skills" if bounds.size.y > 265 else "stage"
	panel.add_theme_stylebox_override("panel", cozy(kind))
	parent.add_child(panel)
	Emerald.rect(panel, bounds)
	parent.move_child(panel, 0)
	return panel

static func apply(root: Control, heading: Label, phase: Label, wave: Control) -> void:
	var base_layer := root.get_node("Fundo_Base") as ColorRect
	base_layer.color = Color.WHITE
	var backdrop := TextureRect.new()
	backdrop.name = "IllustratedAdventureBackdrop"
	backdrop.texture = preload("res://ui/adventure/figma/background.webp")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.z_index = 0
	base_layer.add_child(backdrop)
	Emerald.rect(backdrop, Rect2(0, 0, 1080, 1920))

	var region := root.get_node("Regiao") as Control
	region.position.y = 275.0
	var panel := region.get_node("Painel_Regiao") as Control
	Emerald.rect(panel, Rect2(40, 0, 1000, 245))
	panel.clip_contents = false
	# Remove the ornamental Emerald plates, leaving the live labels and controls.
	for child in panel.get_children():
		if child is Panel or child is NinePatchRect or child.name == &"CompactRegionTitlePlate":
			(child as CanvasItem).hide()
	plate(panel, Rect2(0, 0, 1000, 245))
	var emblem := panel.get_node("forest_emblem") as TextureRect
	emblem.show()
	emblem.texture = glyph("tree")
	emblem.modulate = Color("#4ade80")
	Emerald.fit(emblem, Rect2(14, 19, 48, 48))
	Emerald.rect(heading, Rect2(70, 16, 650, 54))
	headline(heading, 43, INK)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.clip_text = true
	Type.fit_width(heading, 650, 43, 24)
	# The phase title already includes the phase ID. Wave updates use this label.
	Emerald.rect(phase, Rect2(765, 107, 215, 38))
	mono(phase, 28, GOLD)
	phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phase.clip_text = true
	for child in phase.get_children():
		if child is CanvasItem:
			(child as CanvasItem).hide()
	var progress := panel.get_node("Progresso") as Control
	Emerald.rect(progress, Rect2(18, 111, 680, 20))
	Emerald.rect(wave, Rect2(0, 0, 680, 20))
	(progress.get_node("badge_boss") as Control).hide()

	var indicators := root.get_node("Combate/Indicadores_do_Combate") as Control
	Emerald.rect(indicators, Rect2(40, -115, 1000, 245))
	# Only the status chip and controls remain visible in this overlay.
	indicators.z_index = 3
	var chip := indicators.get_node("chip_combat") as Control
	Emerald.rect(chip, Rect2(747, 18, 235, 44))
	for child in chip.get_children():
		if child is Panel:
			child.add_theme_stylebox_override("panel", surface(Color("#073c31"), Color("#237d50"), 22))
	var status := indicators.get_node("EM_COMBATE") as Label
	Emerald.rect(status, Rect2(747, 18, 235, 44))
	label(status, 22, Color("#83e6a3"))
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dot := indicators.get_node_or_null("Panel") as Panel
	# The existing status dot is positioned separately from the chip.
	for child in indicators.get_children():
		if child is Panel:
			Emerald.rect(child, Rect2(760, 32, 14, 14))
			child.hide()
	var controls := indicators.get_node("Controles") as Control
	controls.custom_minimum_size = Vector2(0, 72)
	Emerald.rect(controls, Rect2(18, 158, 648, 68))
	controls.scale = Vector2.ONE
	for button_path in ["ContentMargin/ButtonRow/Pausa", "ContentMargin/ButtonRow/RepetirCombate"]:
		var button := controls.get_node(button_path) as Button
		button.custom_minimum_size = Vector2(96, 64)
		var row_name := "PauseRow" if button_path.ends_with("/Pausa") else "RepeatRow"
		var row := button.get_node_or_null("Content/" + row_name) as HBoxContainer
		if row == null:
			push_error("Adventure control row not found: %s/Content/%s" % [button_path, row_name])
			continue
		row.add_theme_constant_override("separation", 6)
		for item in row.get_children():
			if item is TextureRect:
				item.custom_minimum_size = Vector2(32, 32)
			elif item is Label:
				item.add_theme_font_size_override("font_size", 24)
	var map_button := panel.get_node("Botao_Mapa") as TextureRect
	Emerald.rect(map_button, Rect2(682, 158, 300, 68))
	for child in map_button.get_children():
		if child is Panel:
			child.add_theme_stylebox_override("panel", cozy("control"))
		elif child is TextureRect:
			child.texture = glyph("map")
			child.modulate = GOLD
			Emerald.fit(child, Rect2(49, 15, 36, 36))
		elif child is Label:
			Emerald.rect(child, Rect2(94, 0, 156, 68))
			label(child, 27, INK)

	var area := root.get_node("Combate") as Control
	var base := area.get_node("Fundo") as ColorRect
	base.color = Color.TRANSPARENT
	base.hide()
	Emerald.rect(base, Rect2(0, 0, area.size.x, area.size.y))
	# JourneyController adds the ground above the full-screen backdrop.
	var forest := area.get_node("background_forest") as Control
	forest.modulate.a = 0.0
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	Emerald.rect(skills, Rect2(40, -100, 1000, 270))
	var glass := skills.get_node_or_null("EmeraldSkillGlass") as Control
	if glass != null:
		glass.hide()
	var skill_plate := plate(skills, Rect2(0, 0, 1000, 270))
	skill_plate.name = "IllustratedSkillSurface"
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	for child in title.get_children():
		if child is CanvasItem:
			child.hide()
	Emerald.rect(title, Rect2(20, 4, 380, 42))
	headline(title, 43, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var group_index := 0
	for group_name in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := skills.get_node(group_name) as Control
		Emerald.rect(group, Rect2(18 + group_index * 484, 53, 480, 185))
		for child in group.get_children():
			if child is Label:
				child.hide()
			elif child.name == &"divider_heroes":
				child.hide()
		var slot_index := 0
		for child in group.get_children():
			if not String(child.name).begins_with("Habilidade_"):
				continue
			var holder := child as Control
			Emerald.rect(holder, Rect2(slot_index * 240, 0, 230, 182))
			var slot := holder.get_node("Espaco_da_Habilidade") as Control
			Emerald.rect(slot, Rect2(0, 0, 230, 135))
			Emerald.restyle(slot, surface(Color("#073c31"), Color("#237d50"), 22))
			for sub in holder.get_children():
				if sub is Label:
					Emerald.rect(sub, Rect2(0, 138, 230, 40))
			slot_index += 1
		group_index += 1
	var skill_section := root.get_node("Habilidades") as Control
	for child in skill_section.get_children():
		if child is Label and child.text == "Guilda":
			child.reparent(skills, false)
			Emerald.rect(child, Rect2(660, 7, 145, 42))
			label(child, 25, INK)
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			child.modulate = Color.WHITE
			var guild_plate := Panel.new()
			guild_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			guild_plate.add_theme_stylebox_override("panel", cozy("small"))
			skills.add_child(guild_plate)
			skills.move_child(guild_plate, child.get_index())
			Emerald.rect(guild_plate, Rect2(660, 7, 145, 42))
		elif child is Button and child.name == &"EmeraldForgeShortcut":
			child.reparent(skills, false)
			Emerald.rect(child, Rect2(817, 7, 165, 42))
			child.icon = null
			child.add_theme_font_override("font", FONT)
			child.add_theme_font_size_override("font_size", 25)
			child.add_theme_stylebox_override("normal", cozy("small"))

static func style_health(view: Dictionary) -> void:
	var name_label := view["name_label"] as Label
	var health := name_label.get_parent() as Control
	Emerald.rect(health, Rect2(0, 0, 480, 150))
	for child in health.get_children():
		if child is Panel or child is NinePatchRect or child.name == &"panel_character_status":
			(child as CanvasItem).hide()
	plate(health, Rect2(0, 0, 480, 150), SURFACE, 24)
	Emerald.rect(name_label, Rect2(44, 5, 280, 40))
	headline(name_label, 36, INK)
	var hero_glyph := icon(health, "spark" if name_label.name == &"Fyra" else "shield", Rect2(13, 12, 25, 25), Color("#63cbef") if name_label.name == &"Fyra" else GOLD)
	hero_glyph.name = "IllustratedHeroGlyph"
	var level := view["level_label"] as Label
	Emerald.rect(level, Rect2(408, 5, 54, 40))
	mono(level, 25, GOLD)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var track := view["track"] as TextureRect
	var bar := track.get_parent() as Control
	Emerald.rect(bar, Rect2(18, 49, 444, 15))
	Emerald.rect(track, Rect2(0, 0, 444, 15))
	var fill := view["fill"] as TextureRect
	fill.texture = preload("res://ui/adventure/stitch/mint_fill.png")
	Emerald.rect(fill, Rect2(0, 0, 444, 15))
	var current := view["current_hp_label"] as Label
	var maximum := view["maximum_hp_label"] as Label
	Emerald.rect(current, Rect2(265, 76, 113, 40))
	Emerald.rect(maximum, Rect2(397, 76, 78, 40))
	mono(current, 25, INK)
	mono(maximum, 25, INK)
	current.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	maximum.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for key in ["Rotulo", "HP", "NV"]:
		var caption := health.get_node_or_null(key) as Label
		if caption == null:
			continue
		caption.show()
		label(caption, 24, Color("#b5ccd4"))
		match key:
			"HP":
				Emerald.rect(caption, Rect2(18, 76, 100, 40))
			"NV":
				Emerald.rect(caption, Rect2(350, 5, 55, 40))
			"Rotulo":
				Emerald.rect(caption, Rect2(379, 76, 18, 40))

static func health_icon(view: Dictionary, hero_id: StringName) -> void:
	var health := (view["name_label"] as Label).get_parent() as Control
	var symbol := health.get_node_or_null("IllustratedHeroGlyph") as TextureRect
	if symbol == null:
		return
	var kind: String = {"tigran":"armor", "fyra":"spark", "luma":"leaf", "brutus":"armor", "niko":"spark"}.get(String(hero_id), "armor")
	symbol.texture = glyph(kind)
	symbol.modulate = Color("#63cbef") if kind == "spark" else Color("#83e6a3") if kind == "leaf" else GOLD
