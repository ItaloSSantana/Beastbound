extends RefCounted
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const SELECTED = preload("res://ui/emerald/hero_selected.svg")
const AVAILABLE = preload("res://ui/emerald/hero_available.svg")
const LOCKED = preload("res://ui/emerald/hero_locked.svg")

static func surface(node: Control, color: Color = Emerald.SURFACE, border: Color = Emerald.EDGE) -> void:
	for child in node.get_children():
		if child is Panel:
			child.add_theme_stylebox_override("panel", Emerald.panel_style(color, border))

static func button(parent: Control, caption: String, bounds: Rect2, font_size: int) -> Button:
	var b := Button.new()
	b.text = caption
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Type.FONT_TITLE)
	b.add_theme_font_size_override("font_size", font_size)
	for key in ["font_color", "font_pressed_color", "font_hover_color"]:
		b.add_theme_color_override(key, Type.GOLD_INK)
	b.add_theme_color_override("font_disabled_color", Type.SECONDARY.darkened(0.25))
	b.add_theme_stylebox_override("normal", Emerald.panel_style(Color("#214941"), Emerald.GOLD))
	b.add_theme_stylebox_override("pressed", Emerald.panel_style(Color("#72512c"), Emerald.GOLD))
	b.add_theme_stylebox_override("hover", Emerald.panel_style(Color("#31534b"), Emerald.GOLD))
	b.add_theme_stylebox_override("disabled", Emerald.panel_style(Emerald.DARK, Emerald.EDGE))
	parent.add_child(b)
	Emerald.rect(b, bounds)
	return b

static func style_slot(slot: Control, filled: bool, unavailable: bool, rarity: Color) -> void:
	var border: Color = rarity if filled and not unavailable else Emerald.EDGE
	surface(slot, Color("#123331") if not unavailable else Color("#172b2d"), border)
	for child in slot.get_children():
		if child is Label:
			var label := child as Label
			var is_title: bool = label.position.y < 95.0
			var ink: Color = Type.INK if is_title else (label.get_theme_color("font_color") if filled or unavailable else Type.SECONDARY)
			Type.label(label, Type.FONT_TITLE if is_title else Type.FONT_SMALL, 25 if is_title else 22, ink)
			label.clip_text = true
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			Type.fit_width(label, label.size.x - 4.0, 25 if is_title else 22, 17)

static func apply_layout(content: Control, scroll_content: Control, scroll: ScrollContainer) -> void:
	var root_bg := content.get_parent().get_node_or_null("Fundo_Base") as ColorRect
	if root_bg != null:
		root_bg.color = Emerald.DARK
	for child in content.get_children():
		if child is ColorRect:
			child.color = Emerald.DARK
	var heading := content.get_node("Titulo") as Control
	Emerald.rect(heading, Rect2(37.8, 0, 1004.4, 75))
	var title := heading.get_node("Herois") as Label
	Type.label(title, Type.FONT_DISPLAY, 53, Type.INK, true)
	Emerald.rect(title, Rect2(20, 0, 350, 70))
	var ornament := TextureRect.new()
	ornament.texture = preload("res://ui/emerald/hero_heading.svg")
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heading.add_child(ornament)
	Emerald.rect(ornament, Rect2(230, 27, 748, 20))
	var roster := content.get_node("Escolha_Seu_Heroi") as Control
	Emerald.rect(roster, Rect2(37.8, 76, 1004.4, 178.8))
	surface(roster, Color("#123431"), Emerald.EDGE)
	for card in roster.get_children():
		if not String(card.name).begins_with("Retrato_"):
			continue
		for child in card.get_children():
			if child is Label and child.visible:
				Type.label(child, Type.FONT_TITLE, 29, Type.INK)
				child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for child in roster.get_children():
		if child is Label and String(child.name).begins_with("ModernArrow"):
			Type.label(child, Type.FONT_DISPLAY, 55, Type.GOLD_INK)
	var focus := scroll_content.get_node("Destaque") as Control
	Emerald.rect(focus, Rect2(37.8, 0, 1004.4, 1015))
	surface(focus, Color("#113530"), Emerald.GOLD.darkened(0.22))
	Emerald.frame(focus)
	for child in focus.get_children():
		if child is Label and child.visible:
			Type.label(child, Type.FONT_DISPLAY, 32, Type.INK)
			Emerald.rect(child, Rect2(22, 12, 610, 66))
	var sanctuary := focus.get_node("Santuario") as Control
	Emerald.rect(sanctuary, Rect2(18, 91, 968.4, 592))
	sanctuary.clip_contents = true
	var art := sanctuary.get_node("heroes_sanctuary") as TextureRect
	art.texture = preload("res://scenario/emerald_forest/forest.webp")
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color(0.47, 0.68, 0.58, 1)
	(sanctuary.get_node("heroes_sanctuary_trim") as TextureRect).hide()
	# Remove the legacy purple fade and border without touching sprite or slots.
	for child in sanctuary.get_children():
		if child is Panel or (child is TextureRect and String(child.name).begins_with("@TextureRect")):
			child.hide()
	var architecture := TextureRect.new()
	architecture.texture = preload("res://ui/emerald/hero_sanctuary.svg")
	architecture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	architecture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sanctuary.add_child(architecture)
	sanctuary.move_child(architecture, sanctuary.get_node("sprite_shadow").get_index())
	Emerald.rect(architecture, Rect2(Vector2.ZERO, sanctuary.size))
	var hero := sanctuary.get_node("placeholder_tigran") as TextureRect
	Emerald.fit(hero, Rect2(250, 31, 470, 525))
	Emerald.frame(sanctuary)
	var identity := focus.get_node("Identidade") as Control
	identity.position.y = 698
	var name_label := identity.get_node("Tigran") as Label
	Type.label(name_label, Type.FONT_DISPLAY, 54, Type.INK, true)
	var class_row := identity.get_node("ClassRow") as Control
	for child in class_row.get_children():
		if child is Label:
			Type.label(child, Type.FONT_TITLE if child.name == &"Guerreiro" else Type.FONT_NUMERIC, 25, Type.GOLD_INK if child.name == &"Guerreiro" else Type.INK)
	var equipment := focus.get_node("EquipmentAction") as Control
	equipment.position.y = 8
	for action in [equipment, identity.get_node("Ver_Detalhes"), identity.get_node("SkillsVisualOnly"), identity.get_node("BondsAction")]:
		var visual := action.get_node_or_null("ModernButtonVisual") as Button
		if visual == null:
			continue
		visual.add_theme_stylebox_override("normal", Emerald.panel_style(Color("#21443b"), Emerald.GOLD))
		visual.add_theme_stylebox_override("pressed", Emerald.panel_style(Color("#72512c"), Emerald.GOLD))
		for caption in visual.find_children("*", "Label", true, false):
			Type.label(caption as Label, Type.FONT_TITLE, 27, Type.GOLD_INK)
	var attributes := scroll_content.get_node("Atributos") as Control
	attributes.position.y = 802
	for name_key in ["HP", "Ataque", "Defesa"]:
		var card := attributes.get_node("%s/ModernStatCard" % name_key) as Control
		surface(card, Color("#193e36"), Emerald.EDGE)
		for child in card.get_children():
			if child is Label:
				var stat_label: Label = child as Label
				var is_value: bool = stat_label.position.y >= 40.0
				Type.label(stat_label, Type.FONT_DISPLAY if is_value else Type.FONT_TITLE, 43 if is_value else 29, Type.GOLD_INK if is_value else Type.INK)
	for label_key in ["ExperienceLabel", "ExperienceCounter"]:
		Type.label(attributes.get_node(label_key) as Label, Type.FONT_BODY, 29, Type.SECONDARY)
	var track := attributes.get_node("ExperienceTrackA31") as TextureRect
	track.texture = preload("res://ui/emerald/xp_track.svg")
	track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track.stretch_mode = TextureRect.STRETCH_SCALE
	track.size.y = 26
	var fill := track.get_node("ExperienceFillA31") as TextureRect
	fill.texture = preload("res://ui/emerald/xp_fill.svg")
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	fill.position = Vector2(5, 5)
	fill.size.y = 16
	(scroll_content.get_node("Minha_Equipe") as Control).hide()
	scroll.position.y = 266
	scroll_content.custom_minimum_size = Vector2(1080, 1028)
