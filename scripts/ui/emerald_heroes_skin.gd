extends RefCounted
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const SELECTED = preload("res://ui/figma_screens/slot_selected.png")
const AVAILABLE = preload("res://ui/figma_screens/slot.png")
const LOCKED = preload("res://ui/figma_screens/slot_locked.png")
const PANEL = preload("res://ui/emerald/hero_panel.svg")
const BUTTON = preload("res://ui/emerald/hero_button.svg")
const GOLD_BUTTON = preload("res://ui/emerald/hero_button_gold.svg")
const SLOT = preload("res://ui/emerald/hero_slot.svg")
const LIGHT_PANEL = preload("res://ui/emerald/light_glass_panel.svg")
const LIGHT_SLOT = preload("res://ui/emerald/light_glass_slot.svg")
const LIGHT_BUTTON = preload("res://ui/emerald/light_glass_button.svg")
const LIGHT_SELECTED = preload("res://ui/emerald/light_glass_selected.svg")
const FX = preload("res://scripts/ui/emerald_visual_fx.gd")

static func effects(parent: Control, kind: String) -> Control:
	var fx: Control = FX.new()
	fx.name = "EmeraldFX"
	fx.set("effect_kind", kind)
	parent.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return fx

static func textured_plate(texture: Texture2D, margin: int = 18) -> StyleBoxTexture:
	var figma := FigmaSkin.legacy_surface(texture)
	if figma != null:
		return figma
	var style := StyleBoxTexture.new()
	style.texture = texture
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, margin)
		style.set_content_margin(side, 0.0)
	return style

static func panel_texture(node: Control, texture: Texture2D, margin: int = 18) -> void:
	for child in node.get_children():
		if child is Panel:
			(child as Panel).add_theme_stylebox_override("panel", textured_plate(texture, margin))

static func finish_button(b: Button, primary: bool = false) -> void:
	b.add_theme_stylebox_override("normal", textured_plate(LIGHT_SELECTED if primary else LIGHT_BUTTON))
	b.add_theme_stylebox_override("hover", textured_plate(LIGHT_SELECTED if primary else LIGHT_BUTTON))
	b.add_theme_stylebox_override("pressed", textured_plate(LIGHT_SELECTED))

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
	finish_button(b, true)
	parent.add_child(b)
	Emerald.rect(b, bounds)
	return b

static func style_slot(slot: Control, filled: bool, unavailable: bool, rarity: Color) -> void:
	var border: Color = rarity if filled and not unavailable else Emerald.EDGE
	var row_index: int = clampi(roundi((slot.position.y - 18.0) / 142.0), 0, 3)
	slot.position.y = 19.0 + row_index * 155.0
	slot.size.y = 143.0
	surface(slot, Color("#123331") if not unavailable else Color("#172b2d"), border)
	if not filled and not unavailable:
		surface(slot, Color(0.06, 0.17, 0.16, 0.64), Color("#4b6c60"))
	else:
		var item_frame := slot.get_node_or_null("RarityFrame") as TextureRect
		if item_frame != null:
			item_frame.size = slot.size - Vector2(16, 16)
	for child in slot.get_children():
		if child is Label:
			var label := child as Label
			var is_title: bool = label.position.y < 95.0
			label.position.y += 7.0
			var ink: Color = (Type.INK if filled or unavailable else Type.SECONDARY) if is_title else (label.get_theme_color("font_color") if filled or unavailable else Type.SECONDARY.darkened(0.12))
			Type.label(label, Type.FONT_TITLE if is_title else Type.FONT_SMALL, 25 if is_title else 22, ink)
			label.clip_text = true
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			Type.fit_width(label, label.size.x - 4.0, 25 if is_title else 22, 17)
		elif child is TextureRect and child.name != &"RarityFrame" and child.name != &"ProtectionLock":
			var picture := child as TextureRect
			picture.position.y += 5.0
			if not filled and not unavailable:
				picture.modulate.a = 0.65

static func apply_layout(content: Control, scroll_content: Control, scroll: ScrollContainer) -> void:
	var root_bg := content.get_parent().get_node_or_null("Fundo_Base") as ColorRect
	if root_bg != null:
		root_bg.color = Emerald.DARK
	for child in content.get_children():
		if child is ColorRect:
			child.color = Emerald.DARK
			ScreenBackdrop.mount(child, FigmaSkin.FOREST, 0.0)
	var heading := content.get_node("Titulo") as Control
	Emerald.rect(heading, Rect2(37.8, 0, 1004.4, 75))
	var title := heading.get_node("Herois") as Label
	Type.label(title, Type.FONT_DISPLAY, 55, Type.INK, true)
	Emerald.rect(title, Rect2(87, 0, 300, 70))
	var crest := TextureRect.new()
	crest.texture = preload("res://ui/emerald/hero_crest.svg")
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(crest)
	Emerald.fit(crest, Rect2(10, 8, 66, 66))
	var ornament := TextureRect.new()
	ornament.texture = preload("res://ui/emerald/hero_heading.svg")
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heading.add_child(ornament)
	Emerald.rect(ornament, Rect2(304, 27, 674, 20))
	var roster := content.get_node("Escolha_Seu_Heroi") as Control
	Emerald.rect(roster, Rect2(37.8, 80, 1004.4, 192))
	panel_texture(roster, LIGHT_PANEL, 24)
	for card in roster.get_children():
		if not String(card.name).begins_with("Retrato_"):
			continue
		var portrait_card := card as Control
		portrait_card.size.y = 160
		var card_frame := portrait_card.get_child(0) as TextureRect
		card_frame.size.y = 160
		var selection_fx: Control = effects(portrait_card, "selection")
		selection_fx.modulate.a = 0.30
		selection_fx.hide()
		for child in card.get_children():
			if child is Label and child.visible:
				var caption := child as Label
				Type.label(caption, Type.FONT_DISPLAY, 28, Type.INK, true)
				Emerald.rect(caption, Rect2(4, 116, 152, 39))
				caption.clip_text = true
				caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			elif child is Control and String(child.name).begins_with("ModernDot"):
				(child as Control).position.y = 172
	for child in roster.get_children():
		if child is Label and String(child.name).begins_with("ModernArrow"):
			Type.label(child, Type.FONT_DISPLAY, 55, Type.GOLD_INK)
		elif child is Control and String(child.name).begins_with("ModernDot"):
			(child as Control).position.y = 173
	var focus := scroll_content.get_node("Destaque") as Control
	Emerald.rect(focus, Rect2(37.8, 0, 1004.4, 1070))
	panel_texture(focus, LIGHT_PANEL, 26)
	for child in focus.get_children():
		if child is Label and child.visible:
			Type.label(child, Type.FONT_DISPLAY, 34, Type.INK, true)
			Emerald.rect(child, Rect2(25, 10, 620, 70))
	var sanctuary := focus.get_node("Santuario") as Control
	Emerald.rect(sanctuary, Rect2(18, 91, 968.4, 639))
	sanctuary.clip_contents = true
	var art := sanctuary.get_node("heroes_sanctuary") as TextureRect
	art.texture = FigmaSkin.FOREST
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color.WHITE
	Emerald.rect(art, Rect2(Vector2.ZERO, sanctuary.size))
	(sanctuary.get_node("heroes_sanctuary_trim") as TextureRect).hide()
	# Remove the legacy purple fade and border without touching sprite or slots.
	for child in sanctuary.get_children():
		if child is Panel or (child is TextureRect and String(child.name).begins_with("@TextureRect")):
			child.hide()
	var architecture := TextureRect.new()
	architecture.hide()
	architecture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	architecture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sanctuary.add_child(architecture)
	sanctuary.move_child(architecture, sanctuary.get_node("sprite_shadow").get_index())
	Emerald.rect(architecture, Rect2(Vector2.ZERO, sanctuary.size))
	var hero := sanctuary.get_node("placeholder_tigran") as TextureRect
	Emerald.fit(hero, Rect2(252, 60, 464, 523))
	var shadow := sanctuary.get_node("sprite_shadow") as TextureRect
	Emerald.rect(shadow, Rect2(300, 530, 368, 68))
	var ambient: Control = effects(sanctuary, "sanctuary")
	sanctuary.move_child(ambient, hero.get_index())
	ambient.modulate.a = 0.30
	var ornate_frame := NinePatchRect.new()
	ornate_frame.name = "SanctuaryFrame"
	ornate_frame.texture = preload("res://ui/emerald/frame.svg")
	ornate_frame.draw_center = false
	ornate_frame.hide()
	ornate_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornate_frame.patch_margin_left = 28
	ornate_frame.patch_margin_top = 28
	ornate_frame.patch_margin_right = 28
	ornate_frame.patch_margin_bottom = 28
	sanctuary.add_child(ornate_frame)
	ornate_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var identity := focus.get_node("Identidade") as Control
	identity.position.y = 747
	var name_label := identity.get_node("Tigran") as Label
	Type.label(name_label, Type.FONT_DISPLAY, 60, Type.INK, true)
	name_label.clip_text = true
	name_label.size.x = 338
	var class_row := identity.get_node("ClassRow") as Control
	for child in class_row.get_children():
		if child is Label:
			Type.label(child, Type.FONT_TITLE if child.name == &"Guerreiro" else Type.FONT_NUMERIC, 25, Type.GOLD_INK if child.name == &"Guerreiro" else Type.INK)
	var equipment := focus.get_node("EquipmentAction") as Control
	Emerald.rect(equipment, Rect2(687, 10, 299, 70))
	for action in [equipment, identity.get_node("Ver_Detalhes"), identity.get_node("SkillsVisualOnly"), identity.get_node("BondsAction")]:
		var visual := action.get_node_or_null("ModernButtonVisual") as Button
		if visual == null:
			continue
		finish_button(visual, false)
		for caption in visual.find_children("*", "Label", true, false):
			var button_caption := caption as Label
			Type.label(button_caption, Type.FONT_TITLE, 28, Type.GOLD_INK, true)
			Type.fit_width(button_caption, maxf(60.0, (action as Control).size.x - 76.0), 28, 20)
	var attributes := scroll_content.get_node("Atributos") as Control
	attributes.position.y = 851
	for name_key in ["HP", "Ataque", "Defesa"]:
		var card := attributes.get_node("%s/ModernStatCard" % name_key) as Control
		panel_texture(card, LIGHT_SLOT, 18)
		for child in card.get_children():
			if child is Label:
				var stat_label: Label = child as Label
				var is_value: bool = stat_label.position.y >= 40.0
				Type.label(stat_label, Type.FONT_DISPLAY if is_value else Type.FONT_TITLE, 47 if is_value else 29, Type.GOLD_INK if is_value else Type.INK, true)
	for label_key in ["ExperienceLabel", "ExperienceCounter"]:
		Type.label(attributes.get_node(label_key) as Label, Type.FONT_BODY, 29, Type.SECONDARY)
	var track := attributes.get_node("ExperienceTrackA31") as TextureRect
	track.texture = preload("res://ui/emerald/hero_xp_track.svg")
	track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track.stretch_mode = TextureRect.STRETCH_SCALE
	track.size.y = 30
	var fill := track.get_node("ExperienceFillA31") as TextureRect
	fill.texture = preload("res://ui/emerald/hero_xp_fill.svg")
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	fill.position = Vector2(5, 5)
	fill.size.y = 20
	effects(fill, "xp")
	(scroll_content.get_node("Minha_Equipe") as Control).hide()
	scroll.position.y = 284
	scroll_content.custom_minimum_size = Vector2(1080, 1075)
