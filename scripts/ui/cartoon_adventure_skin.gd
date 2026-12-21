extends RefCounted
## Adventure presentation using the local Dobo UI demo textures.
const ROOT := "res://ui/dobo_ui/"
const BUTTON := "grey_button.png"
const ACTIVE := "blue_button.png"
const SLOT := "grey_square.png"
const BANNER := "grey_banner.png"
const CONTAINER := "grey_surface.png"
const TRACK := "grey_track.png"
const FILL := "yellow_fill.png"
const HP_FILL := "green_fill.png"
const STAR := "grey_star.png"
const DISPLAY_FONT := preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const INK := Color("#fff0db")
const CORAL := Color.WHITE
const DARK_INK := Color("#20212b")
const BASE := Color("#171b2b")
const CARD := Color("#282d43")
const EDGE := Color("#727996")
const ROUND_BUTTON := "round_depth_gradient.png"
const ROUND_BORDER := "round_depth_border.png"
const REQUIRED := [BUTTON, ACTIVE, SLOT, BANNER, CONTAINER, TRACK, FILL, HP_FILL, STAR, ROUND_BUTTON, ROUND_BORDER]
static var _textures: Dictionary = {}

# Original Kenney textures are tinted only when used as dark surfaces.
static func art(file_name: String) -> Texture2D:
	if _textures.has(file_name):
		return _textures[file_name] as Texture2D
	var path := ROOT + file_name
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	var source := load(path) as Texture2D
	if source != null:
		_textures[file_name] = source
	return source

static var _missing_assets_reported := false

static func available() -> bool:
	for file_name in REQUIRED:
		if art(file_name) == null:
			if not _missing_assets_reported:
				_missing_assets_reported = true
				push_warning("Dobo UI ausente. Importe a demo com tools/import_dobo_ui.ps1 e reabra o editor.")
			return false
	return true

static var _plates: Dictionary = {}

# Every surface uses the downloaded Kenney PNG directly.
static func plate(kind: String) -> StyleBoxTexture:
	if _plates.has(kind):
		return _plates[kind] as StyleBoxTexture
	var files := {"surface": ROUND_BORDER, "button": ROUND_BUTTON, "active": ACTIVE, "banner": BANNER, "track": TRACK}
	var tints := {"surface": Color("#555b73"), "button": Color.WHITE, "active": Color.WHITE, "banner": Color.WHITE, "track": Color.WHITE}
	var file_name: String = files.get(kind, CONTAINER)
	var margin := 36.0 if file_name == ROUND_BUTTON else (24.0 if file_name == ACTIVE else 18.0)
	var box := _make_texture(file_name, tints.get(kind, Color.WHITE), margin, margin)
	_plates[kind] = box
	return box

static func _make_texture(file_name: String, tint: Color, horizontal: float, vertical: float) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = art(file_name)
	box.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		box.set_texture_margin(side, horizontal)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, vertical)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(side, 0.0)
	return box

static func surface() -> StyleBoxTexture:
	return plate("surface")

static func portrait_frame() -> StyleBoxTexture:
	return _make_texture(CONTAINER, Color.WHITE, 18.0, 18.0)

static func textured(file_name: String, horizontal: float = 0.0, vertical: float = 0.0) -> StyleBoxTexture:
	if file_name == BANNER:
		return plate("banner")
	if file_name == CONTAINER:
		return surface()
	if file_name == TRACK:
		return plate("track")
	var tint := Color.WHITE
	return _make_texture(file_name, tint, minf(horizontal, 12.0), minf(vertical, 12.0))

static func button(active: bool = false) -> StyleBoxTexture:
	return plate("active" if active else "button")

static func spark(parent: Control, rect: Rect2) -> void:
	var star := fill_image(parent, "Spark", art(STAR), rect)
	star.self_modulate = Color("#e6c88d")

static func apply_panel(node: Panel, style: StyleBox) -> void:
	if is_instance_valid(node):
		node.add_theme_stylebox_override("panel", style)

static func restyle_children(node: Control, style: StyleBox) -> void:
	for child in node.get_children():
		if child is Panel:
			apply_panel(child as Panel, style)

static func caption(label: Label, active: bool = false) -> void:
	if is_instance_valid(label):
		label.add_theme_font_override("font", DISPLAY_FONT)
		label.add_theme_color_override("font_color", INK)
		label.add_theme_color_override("font_outline_color", Color("#18182b"))
		label.add_theme_constant_override("outline_size", 2)

static func apply_adventure(root: Control, party_views: Array[Dictionary]) -> void:
	(root.get_node("Fundo_Base") as ColorRect).color = BASE
	var region := root.get_node("Regiao/Painel_Regiao") as Control
	apply_panel(region.get_node_or_null("CompactRegionTitlePlate") as Panel, textured(BANNER, 80.0, 24.0))
	caption(region.get_node("Floresta_Encantada") as Label)
	caption(region.get_node("PhaseWaveText") as Label)
	var map := region.get_node("Botao_Mapa") as Control
	apply_panel(map.get_node_or_null("MapActionPlate") as Panel, button())
	for child in map.get_children():
		if child is Label:
			caption(child as Label)
	var area := root.get_node("Combate")
	(area.get_node("Fundo") as ColorRect).color = BASE
	var chip := area.get_node("Indicadores_do_Combate/chip_combat") as Control
	restyle_children(chip, button())
	var ribbon := chip.get_node_or_null("VictoryRibbon") as TextureRect
	if ribbon != null:
		ribbon.texture = art(BANNER)
		ribbon.self_modulate = Color.WHITE
	for view in party_views:
		var health := (view["name_label"] as Label).get_parent() as Control
		restyle_children(health, surface())
		var old_plate := health.get_node_or_null("EmeraldPlate") as CanvasItem
		if old_plate != null:
			old_plate.hide()
		(view["track"] as TextureRect).texture = art(TRACK)
		(view["track"] as TextureRect).self_modulate = Color.WHITE
		(view["fill"] as TextureRect).texture = art(HP_FILL)
		caption(view["name_label"] as Label)
		caption(view["level_label"] as Label)
		caption(view["current_hp_label"] as Label)
		caption(view["maximum_hp_label"] as Label)
		(view["level_label"] as Label).add_theme_font_size_override("font_size", 24)
		(view["current_hp_label"] as Label).add_theme_font_size_override("font_size", 26)
		(view["maximum_hp_label"] as Label).add_theme_font_size_override("font_size", 26)
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	var glass := skills.get_node_or_null("EmeraldSkillGlass") as TextureRect
	if glass != null:
		glass.hide()
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	caption(title)
	for child in title.get_children():
		if child is TextureRect:
			(child as TextureRect).texture = art(BANNER)
			(child as TextureRect).self_modulate = Color.WHITE
		elif child is Panel:
			(child as Panel).hide()
	for slot_node in skills.find_children("Espaco_da_Habilidade", "Control", true, false):
		var slot := slot_node as Control
		restyle_children(slot, textured(SLOT, 14.0, 14.0))
	for child in skills.find_children("*", "Label", true, false):
		caption(child as Label)
	var forge := root.get_node_or_null("Habilidades/EmeraldForgeShortcut") as Button
	if forge != null:
		forge.add_theme_stylebox_override("normal", button())
		forge.add_theme_stylebox_override("pressed", button(true))
		forge.add_theme_font_override("font", DISPLAY_FONT)
		forge.add_theme_font_size_override("font_size", 29)
		forge.add_theme_color_override("font_color", INK)
		forge.add_theme_color_override("font_pressed_color", INK)


# Layout uses a fixed 1080 x 950 logical battlefield. Only its presentation
# scales vertically when safe-area insets reduce the available screen space.
const HEADER_BOTTOM := 240.0
const REGION_HEIGHT := 165.0
const FIELD_HEIGHT := 950.0
const ACTION_HEIGHT := 112.0
const SKILLS_HEIGHT := 250.0
const NAV_TOP := 1700.0

static func bounds(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size

static func layout_metrics(safe_top: float, safe_bottom: float) -> Dictionary:
	var field_top := HEADER_BOTTOM + maxf(0.0, safe_top) + REGION_HEIGHT
	var available := NAV_TOP - maxf(0.0, safe_bottom) - field_top - ACTION_HEIGHT - SKILLS_HEIGHT - 28.0
	var field_height := clampf(available, 1.0, FIELD_HEIGHT)
	var actions_top := field_top + field_height + 8.0
	var skills_top := actions_top + ACTION_HEIGHT + 8.0
	return {"field_top": field_top, "field_height": field_height, "actions_top": actions_top, "skills_top": skills_top}

static func prepare_layout(root: Control) -> void:
	root.set_meta("cartoon_layout", true)
	var panel := root.get_node("Regiao/Painel_Regiao") as Control
	var emblem := panel.get_node("forest_emblem") as TextureRect
	emblem.hide()
	var title_plate := panel.get_node("CompactRegionTitlePlate") as Panel
	apply_panel(title_plate, plate("banner"))
	var inset := Panel.new()
	inset.name = "TitleInset"
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(inset, surface())
	title_plate.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inset.offset_left = 5
	inset.offset_top = 5
	inset.offset_right = -5
	inset.offset_bottom = -5
	var crystal := load("res://resources/icon_crystal.svg") as Texture2D
	fill_image(panel, "LeftCrystal", crystal, Rect2(105, 0, 72, 72))
	fill_image(panel, "RightCrystal", crystal, Rect2(847, 0, 72, 72))
	var wave_plate := Panel.new()
	wave_plate.name = "WaveCaptionPlate"
	wave_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(wave_plate, plate("track"))
	panel.add_child(wave_plate)
	panel.move_child(wave_plate, 0)
	bounds(wave_plate, Rect2(380, 75, 264, 40))
	var area := root.get_node("Combate") as Control
	area.size = Vector2(1080, FIELD_HEIGHT)
	area.pivot_offset = Vector2.ZERO
	area.clip_contents = false
	bounds(area.get_node("Fundo") as Control, Rect2(0, 0, 1080, FIELD_HEIGHT))
	var forest := area.get_node("background_forest") as TextureRect
	(area.get_node("Fundo") as CanvasItem).z_index = 0
	forest.z_index = 1
	(area.get_node("background_decorations") as CanvasItem).z_index = 2
	bounds(forest, Rect2(0, -REGION_HEIGHT, 1080, FIELD_HEIGHT + REGION_HEIGHT))
	for view in root.get_node("Habilidades").get_children():
		if view is TextureRect or view is Panel:
			(view as CanvasItem).hide()
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	for child in skills.get_children():
		if child is TextureRect or child is Panel or child.name == &"HABILIDADES_EQUIPADAS":
			(child as CanvasItem).hide()
	for index in range(2):
		var key := "Habilidades_do_Heroi_Tigran" if index == 0 else "Habilidades_do_Heroi_Fyra"
		build_party_row(skills.get_node(key) as Control)
	apply_layout(root, 0.0, 0.0)

static func apply_layout(root: Control, safe_top: float, safe_bottom: float) -> void:
	var metrics := layout_metrics(safe_top, safe_bottom)
	var field_top: float = metrics["field_top"]
	var field_height: float = metrics["field_height"]
	var actions_top: float = metrics["actions_top"]
	var skills_top: float = metrics["skills_top"]
	var region := root.get_node("Regiao") as Control
	region.z_index = 60
	bounds(region, Rect2(0, HEADER_BOTTOM + maxf(0.0, safe_top), 1080, REGION_HEIGHT))
	region.clip_contents = false
	var panel := region.get_node("Painel_Regiao") as Control
	bounds(panel, Rect2(28, 0, 1024, REGION_HEIGHT))
	panel.clip_contents = false
	bounds(panel.get_node("CompactRegionTitlePlate") as Control, Rect2(152, 4, 720, 68))
	bounds(panel.get_node("LeftCrystal") as Control, Rect2(108, 2, 70, 70))
	bounds(panel.get_node("RightCrystal") as Control, Rect2(846, 2, 70, 70))
	var heading := panel.get_node("Floresta_Encantada") as Label
	bounds(heading, Rect2(187, 4, 650, 68))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var phase := panel.get_node("PhaseWaveText") as Label
	bounds(phase, Rect2(312, 72, 400, 42))
	phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var progress := panel.get_node("Progresso") as Control
	bounds(progress, Rect2(210, 117, 604, 40))
	bounds(progress.get_node("EmeraldWaveBar") as Control, Rect2(40, 2, 560, 34))
	bounds(progress.get_node("badge_boss") as Control, Rect2(0, 0, 38, 38))
	var area := root.get_node("Combate") as Control
	var vertical_scale := field_height / FIELD_HEIGHT
	area.position = Vector2(0, field_top)
	area.scale = Vector2(1, vertical_scale)
	var indicators := area.get_node("Indicadores_do_Combate") as Control
	indicators.scale = Vector2(1, 1.0 / vertical_scale)
	indicators.position = Vector2(28, FIELD_HEIGHT + 8.0 / vertical_scale)
	indicators.size = Vector2(1024, ACTION_HEIGHT)
	bounds(indicators.get_node("Controles") as Control, Rect2(0, 0, 680, ACTION_HEIGHT))
	bounds(indicators.get_node("chip_combat") as Control, Rect2(0, -58, 260, 52))
	bounds(indicators.get_node("EM_COMBATE") as Control, Rect2(44, -58, 206, 52))
	for child in indicators.get_children():
		if child is Panel:
			child.position = Vector2(14, -44)
	var map := panel.get_node("Botao_Mapa") as Control
	bounds(map, Rect2(694, actions_top - region.position.y, 330, ACTION_HEIGHT))
	for child in map.get_children():
		if child is TextureRect and child.visible:
			bounds(child, Rect2(40, 24, 64, 64))
		elif child is Label:
			bounds(child, Rect2(112, 0, 190, ACTION_HEIGHT))
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.add_theme_font_size_override("font_size", 36)
	var section := root.get_node("Habilidades") as Control
	bounds(section, Rect2(0, skills_top, 1080, SKILLS_HEIGHT))
	var skills := section.get_node("Painel_Habilidades") as Control
	bounds(skills, Rect2(28, 0, 1024, SKILLS_HEIGHT))
	for index in range(2):
		var key := "Habilidades_do_Heroi_Tigran" if index == 0 else "Habilidades_do_Heroi_Fyra"
		bounds(skills.get_node(key) as Control, Rect2(index * 518, 6, 506, 232))
	for child in section.get_children():
		if child is Label:
			(child as Label).hide()
	var forge := section.get_node_or_null("EmeraldForgeShortcut") as Button
	if forge != null:
		# Keep the existing forge shortcut available in the upper corner.
		bounds(forge, Rect2(1004, 16 - skills_top, 56, 56))
		forge.text = ""
		forge.tooltip_text = "Ferreiro"
		forge.add_theme_constant_override("icon_max_width", 32)
		forge.add_theme_stylebox_override("normal", surface())
		forge.add_theme_stylebox_override("hover", button())
		forge.add_theme_stylebox_override("pressed", button(true))
		forge.z_index = 20

static func compact_actor_status(health: Control) -> void:
	for child in health.get_children():
		if child is CanvasItem and child.name != &"Barra":
			(child as CanvasItem).hide()
	health.size = Vector2(180, 20)
	var bar := health.get_node("Barra") as Control
	bounds(bar, Rect2(0, 4, 180, 12))
	bounds(bar.get_node("bar_track") as Control, Rect2(0, 0, 180, 12))
	var fill := bar.get_node("bar_hp_fill") as TextureRect
	fill.position = Vector2.ZERO
	fill.size.y = 12
	fill.texture = art(HP_FILL)

static func fill_image(parent: Control, node_name: String, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.name = node_name
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	bounds(image, rect)
	return image

static func add_text(parent: Control, node_name: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption(label)
	label.add_theme_font_size_override("font_size", font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	bounds(label, rect)
	return label

static func build_party_row(group: Control) -> void:
	var card := Panel.new()
	card.name = "CartoonPartyPlate"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(card, surface())
	group.add_child(card)
	group.move_child(card, 0)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := Panel.new()
	frame.name = "CartoonPortraitFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(frame, portrait_frame())
	group.add_child(frame)
	bounds(frame, Rect2(10, 22, 120, 174))
	fill_image(group, "CartoonPortrait", null, Rect2(18, 30, 104, 158))
	var role_icon := fill_image(group, "CartoonRoleIcon", null, Rect2(422, 16, 64, 64))
	role_icon.hide()
	var level := add_text(group, "CartoonLevel", Rect2(136, 64, 320, 28), 26)
	level.hide()
	var bar := ProgressBar.new()
	bar.name = "CartoonHP"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", plate("track"))
	bar.add_theme_stylebox_override("fill", _make_texture(HP_FILL, Color.WHITE, 8.0, 8.0))
	group.add_child(bar)
	bounds(bar, Rect2(140, 140, 350, 48))
	var hp_label := add_text(group, "CartoonHPText", Rect2(143, 140, 344, 48), 26)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_text(group, "CartoonHPHeading", Rect2(140, 100, 220, 36), 28).text = "HP"
	var index := 0
	for child in group.get_children():
		if child is Label and child.name in [&"TIGRAN", &"FYRA"]:
			bounds(child, Rect2(140, 22, 242, 56))
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			child.add_theme_font_size_override("font_size", 34)
			child.clip_text = true
		elif child.name == &"divider_heroes" or String(child.name).begins_with("marker_"):
			(child as CanvasItem).hide()
		elif String(child.name).begins_with("Habilidade_"):
			bounds(child as Control, Rect2(382 + index * 52, 20, 48, 48))
			var slot := child.get_node("Espaco_da_Habilidade") as Control
			bounds(slot, Rect2(0, 0, 48, 48))
			for art_node in slot.get_children():
				if art_node is TextureRect:
					if art_node.name == &"indicator_auto":
						bounds(art_node as Control, Rect2(34, 0, 14, 14))
					elif art_node.name == &"chip_cooldown":
						(art_node as CanvasItem).hide()
					else:
						bounds(art_node as Control, Rect2(2, 2, 44, 44))
				elif art_node is Label:
					(art_node as CanvasItem).hide()
			for caption_node in child.get_children():
				if caption_node is Label:
					(caption_node as CanvasItem).hide()
			index += 1

static func style_skill_caption(label: Label) -> void:
	caption(label)
	label.custom_minimum_size = Vector2.ZERO
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	var font := label.get_theme_font("font")
	var font_size := 28
	while font_size > 24 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 198.0:
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)
	bounds(label, Rect2(0, 96, 204, 74))

static func update_party_row(root: Control, index: int, current_hp: int, max_hp: int, level: int, portrait: Texture2D = null, hero_id: StringName = &"") -> void:
	var key := "Habilidades_do_Heroi_Tigran" if index == 0 else "Habilidades_do_Heroi_Fyra"
	var group := root.get_node_or_null("Habilidades/Painel_Habilidades/" + key) as Control
	if group == null or not group.has_node("CartoonHP"):
		return
	(group.get_node("CartoonLevel") as Label).text = "NV. %d" % level
	(group.get_node("CartoonHPText") as Label).text = "%d / %d" % [current_hp, max_hp]
	var bar := group.get_node("CartoonHP") as ProgressBar
	bar.max_value = maxi(1, max_hp)
	bar.value = current_hp
	if portrait != null:
		(group.get_node("CartoonPortrait") as TextureRect).texture = portrait

	if hero_id != &"":
		var icons := {&"tigran": "blade", &"fyra": "spark", &"brutus": "shield", &"luma": "heart", &"niko": "target"}
		var icon_name: String = icons.get(hero_id, "")
		var role_icon := group.get_node("CartoonRoleIcon") as TextureRect
		if not icon_name.is_empty():
			role_icon.texture = load("res://skill_tree_ui/figma/Components/beastbound/skill_atlas/icons/%s.svg" % icon_name) as Texture2D
			role_icon.self_modulate = Color("#e9c68b")
		var has_skill := false
		for child in group.get_children():
			if String(child.name).begins_with("Habilidade_") and (child as Control).visible:
				has_skill = true
		role_icon.visible = not has_skill and role_icon.texture != null

