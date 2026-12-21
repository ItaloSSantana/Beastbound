extends RefCounted
## Adventure presentation. Kenney controls with reusable Beastbound bevels.
const ROOT := "res://ui/kenney_ui/"
const BUTTON := "grey_button.png"
const ACTIVE := "blue_button.png"
const SLOT := "grey_square.png"
const BANNER := "grey_banner.png"
const CONTAINER := "grey_surface.png"
const TRACK := "grey_track.png"
const FILL := "yellow_fill.png"
const HP_FILL := "green_fill.png"
const CONCEPT := "res://ui/beast_concept/"
const PLATE_TEXTURES := {
	"surface": preload("res://ui/beast_concept/surface.svg"),
	"button": preload("res://ui/beast_concept/button.svg"),
	"active": preload("res://ui/beast_concept/active.svg"),
	"banner": preload("res://ui/beast_concept/banner.svg"),
	"track": preload("res://ui/beast_concept/track.svg"),
}
const SPARK_TEXTURE := preload("res://ui/beast_concept/spark.svg")
const FRAME_TEXTURE := preload("res://ui/beast_concept/avatar_frame.svg")
const LayeredStyle = preload("res://scripts/ui/beast_concept_style.gd")
const DISPLAY_FONT := preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const INK := Color("#fff0db")
const CORAL := Color("#f66b50")
const DARK_INK := Color("#20212b")
const BASE := Color("#181a2b")
const CARD := Color("#272940")
const EDGE := Color("#77729a")
const REQUIRED := [BUTTON, ACTIVE, SLOT, BANNER, CONTAINER, TRACK, FILL, HP_FILL]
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

static func available() -> bool:
	for file_name in REQUIRED:
		if art(file_name) == null:
			return false
	return true

static var _plates: Dictionary = {}

static func plate(kind: String) -> StyleBoxTexture:
	if _plates.has(kind):
		return _plates[kind] as StyleBoxTexture
	var box := StyleBoxTexture.new()
	box.texture = PLATE_TEXTURES.get(kind) as Texture2D
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		box.set_texture_margin(side, 30.0 if kind != "banner" else 36.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, 24.0)
	_plates[kind] = box
	return box

static func surface() -> StyleBoxTexture:
	return plate("surface")

static func textured(file_name: String, horizontal: float = 0.0, vertical: float = 0.0) -> StyleBoxTexture:
	if file_name == BANNER:
		return plate("banner")
	if file_name in [CONTAINER, SLOT]:
		return surface()
	if file_name == TRACK:
		return plate("track")
	var style := StyleBoxTexture.new()
	style.texture = art(file_name)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		style.set_texture_margin(side, horizontal)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		style.set_texture_margin(side, vertical)
	return style

static func button(active: bool = false) -> StyleBox:
	var style := LayeredStyle.new()
	style.base = StyleBoxTexture.new()
	style.base.texture = art(BUTTON)
	style.base.modulate_color = Color("#e46a50") if active else Color("#44415c")
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		style.base.set_texture_margin(side, 34.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		style.base.set_texture_margin(side, 12.0)
	style.rim = plate("active" if active else "button")
	return style

static func spark(parent: Control, rect: Rect2) -> void:
	fill_image(parent, "Spark", SPARK_TEXTURE, rect)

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
		ribbon.texture = PLATE_TEXTURES["banner"] as Texture2D
		ribbon.self_modulate = Color.WHITE
	for view in party_views:
		var health := (view["name_label"] as Label).get_parent() as Control
		restyle_children(health, surface())
		var old_plate := health.get_node_or_null("EmeraldPlate") as CanvasItem
		if old_plate != null:
			old_plate.hide()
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
			(child as TextureRect).texture = PLATE_TEXTURES["banner"] as Texture2D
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
const HEADER_BOTTOM := 170.0
const REGION_HEIGHT := 150.0
const FIELD_HEIGHT := 950.0
const ACTION_HEIGHT := 100.0
const SKILLS_HEIGHT := 414.0
const NAV_TOP := 1765.0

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
	var region := root.get_node("Regiao") as Control
	var backdrop := Panel.new()
	backdrop.name = "CartoonRegionSurface"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(backdrop, surface())
	region.add_child(backdrop)
	region.move_child(backdrop, 0)
	bounds(backdrop, Rect2(28, 36, 1024, REGION_HEIGHT - 36))
	var panel := region.get_node("Painel_Regiao") as Control
	spark(panel, Rect2(194, 23, 24, 24))
	spark(panel, Rect2(862, 23, 24, 24))
	var area := root.get_node("Combate") as Control
	# JourneyController keeps using the original 950-unit battle coordinates.
	area.size = Vector2(1080, FIELD_HEIGHT)
	area.pivot_offset = Vector2.ZERO
	area.clip_contents = false
	bounds(area.get_node("Fundo") as Control, Rect2(0, 0, 1080, FIELD_HEIGHT))
	var forest := area.get_node("background_forest") as TextureRect
	forest.position.y = -REGION_HEIGHT
	forest.size.y = FIELD_HEIGHT + REGION_HEIGHT
	for view in root.get_node("Habilidades").get_children():
		if view is TextureRect or view is Panel:
			(view as CanvasItem).hide()
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	for child in skills.get_children():
		if child is TextureRect or child is Panel:
			(child as CanvasItem).hide()
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	for child in title.get_children():
		if child is CanvasItem:
			(child as CanvasItem).hide()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bounds(title, Rect2(48, 0, 620, 50))
	title.add_theme_font_size_override("font_size", 38)
	var section_frame := Panel.new()
	section_frame.name = "ConceptSkillsFrame"
	section_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(section_frame, surface())
	skills.add_child(section_frame)
	skills.move_child(section_frame, 0)
	bounds(section_frame, Rect2(0, 0, 1024, SKILLS_HEIGHT))
	spark(skills, Rect2(12, 8, 28, 28))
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
	bounds(region, Rect2(0, HEADER_BOTTOM + maxf(0.0, safe_top), 1080, REGION_HEIGHT))
	region.clip_contents = false
	var panel := region.get_node("Painel_Regiao") as Control
	bounds(panel, Rect2(28, 0, 1024, REGION_HEIGHT))
	panel.clip_contents = false
	bounds(panel.get_node("CompactRegionTitlePlate") as Control, Rect2(106, 0, 868, 72))
	bounds(panel.get_node("forest_emblem") as Control, Rect2(126, 8, 56, 56))
	var heading := panel.get_node("Floresta_Encantada") as Label
	bounds(heading, Rect2(224, 0, 630, 72))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var phase := panel.get_node("PhaseWaveText") as Label
	bounds(phase, Rect2(32, 82, 240, 52))
	phase.add_theme_font_size_override("font_size", 34)
	var progress := panel.get_node("Progresso") as Control
	bounds(progress, Rect2(292, 91, 692, 42))
	bounds(progress.get_node("EmeraldWaveBar") as Control, Rect2(0, 0, 644, 34))
	bounds(progress.get_node("badge_boss") as Control, Rect2(658, 0, 34, 34))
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
			bounds(child, Rect2(42, 26, 48, 48))
		elif child is Label:
			bounds(child, Rect2(110, 0, 190, ACTION_HEIGHT))
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.add_theme_font_size_override("font_size", 36)
	var section := root.get_node("Habilidades") as Control
	bounds(section, Rect2(0, skills_top, 1080, SKILLS_HEIGHT))
	var skills := section.get_node("Painel_Habilidades") as Control
	bounds(skills, Rect2(28, 0, 1024, SKILLS_HEIGHT))
	for index in range(2):
		var key := "Habilidades_do_Heroi_Tigran" if index == 0 else "Habilidades_do_Heroi_Fyra"
		bounds(skills.get_node(key) as Control, Rect2(0, 54 + index * 180, 1024, 174))
	var forge := section.get_node_or_null("EmeraldForgeShortcut") as Button
	if forge != null:
		bounds(forge, Rect2(812, 0, 240, 44))
	for child in section.get_children():
		if child is Label and (child as Label).text == "Guilda":
			(child as Label).hide()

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
	var plate := Panel.new()
	plate.name = "CartoonPartyPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(plate, surface())
	group.add_child(plate)
	group.move_child(plate, 0)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := fill_image(group, "CartoonPortraitFrame", FRAME_TEXTURE, Rect2(10, 12, 146, 150))
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.self_modulate = Color.WHITE
	fill_image(group, "CartoonPortrait", null, Rect2(18, 20, 130, 134))
	add_text(group, "CartoonLevel", Rect2(168, 50, 440, 38), 32)
	add_text(group, "CartoonHPText", Rect2(168, 119, 440, 43), 30)
	var bar := ProgressBar.new()
	bar.name = "CartoonHP"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#202036")
	track.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#42e4a2")
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	group.add_child(bar)
	bounds(bar, Rect2(168, 94, 438, 23))
	var index := 0
	for child in group.get_children():
		if child is Label and child.name in [&"TIGRAN", &"FYRA"]:
			bounds(child, Rect2(168, 3, 440, 48))
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.add_theme_font_size_override("font_size", 42)
			child.clip_text = true
		elif child.name == &"divider_heroes" or String(child.name).begins_with("marker_"):
			(child as CanvasItem).hide()
		elif String(child.name).begins_with("Habilidade_"):
			bounds(child as Control, Rect2(634 + index * 188, 2, 184, 172))
			var slot := child.get_node("Espaco_da_Habilidade") as Control
			bounds(slot, Rect2(42, 2, 100, 100))
			for caption_node in child.get_children():
				if caption_node is Label:
					bounds(caption_node as Control, Rect2(0, 102, 184, 72))
					caption_node.add_theme_font_size_override("font_size", 30)
					caption_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					caption_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					caption_node.max_lines_visible = 2
			index += 1

static func update_party_row(root: Control, index: int, current_hp: int, max_hp: int, level: int, portrait: Texture2D = null) -> void:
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
