extends RefCounted
## Presentation for the illustrated adventure. Existing controls retain their signals.

const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const SURFACE := Color("#193e48")
const DEEP := Color("#0d2932")
const EDGE := Color("#468f91")
const GOLD := Color("#f3ce83")
const INK := Color("#fff2d6")
const CORAL := Color("#e45138")
const BACKDROP = preload("res://ui/adventure/forest_backdrop.webp")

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
	panel.add_theme_stylebox_override("panel", surface(fill, EDGE, radius))
	parent.add_child(panel)
	Emerald.rect(panel, bounds)
	parent.move_child(panel, 0)
	return panel

static func apply(root: Control, heading: Label, phase: Label, wave: Control) -> void:
	var base_layer := root.get_node("Fundo_Base") as ColorRect
	base_layer.color = Color.WHITE
	var backdrop := TextureRect.new()
	backdrop.name = "IllustratedAdventureBackdrop"
	backdrop.texture = BACKDROP
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.z_index = 0
	base_layer.add_child(backdrop)
	Emerald.rect(backdrop, Rect2(0, 0, 1080, 1920))

	var region := root.get_node("Regiao") as Control
	region.position.y = 190.0
	var panel := region.get_node("Painel_Regiao") as Control
	Emerald.rect(panel, Rect2(40, 0, 1000, 188))
	panel.clip_contents = false
	# Remove the ornamental Emerald plates, leaving the live labels and controls.
	for child in panel.get_children():
		if child is Panel or child is NinePatchRect or child.name == &"CompactRegionTitlePlate":
			(child as CanvasItem).hide()
	plate(panel, Rect2(0, 0, 1000, 188))
	var emblem := panel.get_node("forest_emblem") as TextureRect
	emblem.show()
	Emerald.fit(emblem, Rect2(14, 10, 42, 46))
	Emerald.rect(heading, Rect2(62, 7, 660, 51))
	Type.label(heading, Type.FONT_TITLE, 35, GOLD, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.clip_text = true
	Type.fit_width(heading, 650, 35, 24)
	# The phase title already includes the phase ID. Wave updates use this label.
	Emerald.rect(phase, Rect2(795, 59, 225, 37))
	Type.label(phase, Type.FONT_BODY, 26, INK)
	phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for child in phase.get_children():
		if child is CanvasItem:
			(child as CanvasItem).hide()
	var progress := panel.get_node("Progresso") as Control
	Emerald.rect(progress, Rect2(16, 66, 714, 24))
	Emerald.rect(wave, Rect2(0, 0, 714, 24))
	(progress.get_node("badge_boss") as Control).hide()

	var indicators := root.get_node("Combate/Indicadores_do_Combate") as Control
	Emerald.rect(indicators, Rect2(40, -200, 1000, 188))
	# Only the status chip and controls remain visible in this overlay.
	indicators.z_index = 3
	var chip := indicators.get_node("chip_combat") as Control
	Emerald.rect(chip, Rect2(735, 10, 249, 45))
	for child in chip.get_children():
		if child is Panel:
			child.add_theme_stylebox_override("panel", surface(DEEP, EDGE, 22))
	var status := indicators.get_node("EM_COMBATE") as Label
	Emerald.rect(status, Rect2(765, 10, 205, 45))
	Type.label(status, Type.FONT_BODY, 25, INK, true)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dot := indicators.get_node_or_null("Panel") as Panel
	# The existing status dot is positioned separately from the chip.
	for child in indicators.get_children():
		if child is Panel:
			Emerald.rect(child, Rect2(748, 25, 14, 14))
			child.show()
	var controls := indicators.get_node("Controles") as Control
	controls.custom_minimum_size = Vector2(0, 72)
	Emerald.rect(controls, Rect2(16, 106, 640, 72))
	controls.scale = Vector2.ONE
	for button_path in ["ContentMargin/ButtonRow/Pausa", "ContentMargin/ButtonRow/RepetirCombate"]:
		var button := controls.get_node(button_path) as Button
		button.custom_minimum_size = Vector2(96, 64)
		var row := button.get_node("Content").get_child(0) as HBoxContainer
		row.add_theme_constant_override("separation", 6)
		for item in row.get_children():
			if item is TextureRect:
				item.custom_minimum_size = Vector2(32, 32)
			elif item is Label:
				item.add_theme_font_size_override("font_size", 24)
	var map_button := panel.get_node("Botao_Mapa") as TextureRect
	Emerald.rect(map_button, Rect2(682, 107, 300, 72))
	for child in map_button.get_children():
		if child is Panel:
			child.add_theme_stylebox_override("panel", surface(SURFACE, EDGE, 28))
		elif child is TextureRect:
			Emerald.fit(child, Rect2(70, 12, 42, 46))
		elif child is Label:
			Emerald.rect(child, Rect2(115, 0, 165, 72))
			Type.label(child, Type.FONT_BODY, 28, INK, true)

	var area := root.get_node("Combate") as Control
	var base := area.get_node("Fundo") as ColorRect
	base.color = Color.TRANSPARENT
	Emerald.rect(base, Rect2(0, 0, area.size.x, area.size.y))
	# The portrait illustration supplies the forest. The independent ground
	# continues scrolling through JourneyController's existing loop.
	var forest := area.get_node("background_forest") as Control
	forest.modulate.a = 0.0
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	Emerald.rect(skills, Rect2(40, -48, 1000, 238))
	var glass := skills.get_node_or_null("EmeraldSkillGlass") as Control
	if glass != null:
		glass.hide()
	var skill_plate := plate(skills, Rect2(0, 0, 1000, 238))
	skill_plate.name = "IllustratedSkillSurface"
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	for child in title.get_children():
		if child is CanvasItem:
			child.hide()
	Emerald.rect(title, Rect2(20, 4, 380, 42))
	Type.label(title, Type.FONT_TITLE, 32, GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var group_index := 0
	for group_name in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := skills.get_node(group_name) as Control
		Emerald.rect(group, Rect2(12 + group_index * 490, 48, 480, 180))
		for child in group.get_children():
			if child is Label:
				Emerald.rect(child, Rect2(0, 0, 480, 28))
				Type.label(child, Type.FONT_SMALL, 22, Type.SECONDARY)
			elif child.name == &"divider_heroes":
				child.hide()
		var slot_index := 0
		for child in group.get_children():
			if not String(child.name).begins_with("Habilidade_"):
				continue
			var holder := child as Control
			Emerald.rect(holder, Rect2(slot_index * 240, 30, 236, 148))
			var slot := holder.get_node("Espaco_da_Habilidade") as Control
			Emerald.rect(slot, Rect2(72, 0, 92, 92))
			Emerald.restyle(slot, surface(DEEP, EDGE, 22))
			for sub in holder.get_children():
				if sub is Label:
					Emerald.rect(sub, Rect2(0, 94, 236, 50))
			slot_index += 1
		group_index += 1
	var skill_section := root.get_node("Habilidades") as Control
	for child in skill_section.get_children():
		if child is Label and child.text == "Guilda":
			Emerald.rect(child, Rect2(680, -44, 145, 38))
			Type.label(child, Type.FONT_SMALL, 24, INK)
		elif child is Button and child.name == &"EmeraldForgeShortcut":
			Emerald.rect(child, Rect2(835, -44, 175, 38))
			child.add_theme_stylebox_override("normal", surface(DEEP, EDGE, 18))

static func style_health(view: Dictionary) -> void:
	var name_label := view["name_label"] as Label
	var health := name_label.get_parent() as Control
	Emerald.rect(health, Rect2(0, 0, 480, 125))
	for child in health.get_children():
		if child is Panel or child is NinePatchRect or child.name == &"panel_character_status":
			(child as CanvasItem).hide()
	plate(health, Rect2(0, 0, 480, 125), SURFACE, 24)
	Emerald.rect(name_label, Rect2(18, 5, 285, 40))
	Type.label(name_label, Type.FONT_TITLE, 30, INK, true)
	var level := view["level_label"] as Label
	Emerald.rect(level, Rect2(408, 5, 52, 40))
	Type.label(level, Type.FONT_SMALL, 25, GOLD)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var track := view["track"] as TextureRect
	var bar := track.get_parent() as Control
	Emerald.rect(bar, Rect2(18, 48, 444, 18))
	Emerald.rect(track, Rect2(0, 0, 444, 18))
	var fill := view["fill"] as TextureRect
	Emerald.rect(fill, Rect2(0, 0, 444, 18))
	var current := view["current_hp_label"] as Label
	var maximum := view["maximum_hp_label"] as Label
	Emerald.rect(current, Rect2(245, 72, 105, 40))
	Emerald.rect(maximum, Rect2(352, 72, 110, 40))
	Type.label(current, Type.FONT_NUMERIC, 25, INK)
	Type.label(maximum, Type.FONT_NUMERIC, 25, INK)
	current.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	maximum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for key in ["Rotulo", "HP", "NV"]:
		var caption := health.get_node_or_null(key) as Label
		if caption == null:
			continue
		caption.show()
		Type.label(caption, Type.FONT_SMALL, 25, GOLD)
		match key:
			"HP":
				Emerald.rect(caption, Rect2(18, 72, 100, 40))
			"NV":
				Emerald.rect(caption, Rect2(350, 5, 60, 40))
			"Rotulo":
				Emerald.rect(caption, Rect2(349, 72, 22, 40))
