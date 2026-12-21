extends RefCounted
## Optional, presentation-only Dobo demo skin. No third-party files are tracked.
const ROOT := "res://ui/cartoon_demo/"
const BUTTON := "Button2_ultramarine.png"
const ACTIVE := "PatternLongButton2_green.png"
const SLOT := "itemSlot_default.png"
const SELECTED := "SquareButton3_green.png"
const BANNER := "Header2_ultramarine.png"
const CONTAINER := "Container3_default.png"
const TRACK := "ProgressBarBackground4.png"
const FILL := "ProgressBarMaxFill5_yellow.png"
const INK := Color("#fff1d0")
const DARK_INK := Color("#142b22")
const BASE := Color("#142b22")
const CARD := Color("#203d2f")
const BUTTON_GREEN := Color("#347d50")
const HIGHLIGHT := Color("#49a86d")
const EDGE := Color("#49674a")
const GOLD := Color("#b6a36a")
const REQUIRED := [BUTTON, ACTIVE, SLOT, SELECTED, BANNER, CONTAINER, TRACK, FILL]
static var _textures: Dictionary = {}

static func art(file_name: String) -> Texture2D:
	if _textures.has(file_name):
		return _textures[file_name] as Texture2D
	var path := ROOT + file_name
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	var source := load(path) as Texture2D
	if source == null:
		return null
	var result := _recolor(source, file_name in [ACTIVE, SELECTED, FILL], file_name in [SLOT, BANNER, CONTAINER, TRACK])
	_textures[file_name] = result
	return result

# Recolor once on demand in memory. Never edit or export the licensed PNG files.
# Preserve transparent pixels, black outlines and neutral specular highlights.
static func recolor_pixel(pixel: Color, bright: bool, muted: bool = false) -> Color:
	if pixel.a <= 0.0 or pixel.s < 0.12 or pixel.v < 0.065:
		return pixel
	# Map the source shading onto the forest palette while preserving alpha.
	var middle := CARD if muted else BUTTON_GREEN
	var high := EDGE if muted else (HIGHLIGHT if bright else BUTTON_GREEN.lerp(HIGHLIGHT, 0.48))
	var ink: Color
	if pixel.v < 0.60:
		ink = BASE.darkened(0.45).lerp(middle, clampf((pixel.v - 0.065) / 0.535, 0.0, 1.0))
	else:
		ink = middle.lerp(high, clampf((pixel.v - 0.60) / 0.40, 0.0, 1.0))
	return Color(ink.r, ink.g, ink.b, pixel.a)

static func _recolor(source: Texture2D, bright: bool, muted: bool) -> Texture2D:
	var bitmap := source.get_image()
	if bitmap == null or bitmap.is_empty():
		return source
	if bitmap.is_compressed() and bitmap.decompress() != OK:
		return source
	bitmap.convert(Image.FORMAT_RGBA8)
	for y in range(bitmap.get_height()):
		for x in range(bitmap.get_width()):
			bitmap.set_pixel(x, y, recolor_pixel(bitmap.get_pixel(x, y), bright, muted))
	return ImageTexture.create_from_image(bitmap)

static func available() -> bool:
	for file_name in REQUIRED:
		if art(file_name) == null:
			return false
	return true

static func surface() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = CARD
	style.border_color = EDGE.lerp(GOLD, 0.18)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	return style

static func textured(file_name: String, horizontal: float = 0.0, vertical: float = 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = art(file_name)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		style.set_texture_margin(side, horizontal)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		style.set_texture_margin(side, vertical)
	return style

static func button(active: bool = false) -> StyleBoxTexture:
	return textured(ACTIVE if active else BUTTON, 34.0, 12.0)

static func apply_panel(node: Panel, style: StyleBox) -> void:
	if is_instance_valid(node):
		node.add_theme_stylebox_override("panel", style)

static func restyle_children(node: Control, style: StyleBox) -> void:
	for child in node.get_children():
		if child is Panel:
			apply_panel(child as Panel, style)

static func caption(label: Label, active: bool = false) -> void:
	if is_instance_valid(label):
		label.add_theme_color_override("font_color", INK)
		if active:
			label.add_theme_color_override("font_outline_color", BASE)
			label.add_theme_constant_override("outline_size", 3)

static func compact_actor_status(health: Control) -> void:
	# Detailed HP remains in the party cards below the battlefield.
	for child in health.get_children():
		if child is CanvasItem and child.name != &"Barra":
			(child as CanvasItem).hide()
	health.size = Vector2(180, 20)
	var bar := health.get_node("Barra") as Control
	bounds(bar, Rect2(0, 4, 180, 12))
	bounds(bar.get_node("bar_track") as Control, Rect2(0, 0, 180, 12))
	var fill := bar.get_node_or_null("bar_hp_fill") as Control
	if fill != null:
		fill.position = Vector2.ZERO
		fill.size.y = 12.0
	# The fill width continues to be driven by CombatUI.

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
	for view in party_views:
		var health := (view["name_label"] as Label).get_parent() as Control
		compact_actor_status(health)
		(view["fill"] as TextureRect).texture = art(FILL)
		caption(view["name_label"] as Label)
		caption(view["level_label"] as Label)
		caption(view["current_hp_label"] as Label)
		caption(view["maximum_hp_label"] as Label)
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	var glass := skills.get_node_or_null("EmeraldSkillGlass") as TextureRect
	if glass != null:
		glass.texture = art(CONTAINER)
	for divider in ["divider_heading", "divider_heading_2"]:
		(skills.get_node(divider) as CanvasItem).hide()
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	caption(title)
	for child in title.get_children():
		if child is TextureRect:
			(child as TextureRect).texture = art(BANNER)
		elif child is Panel:
			(child as Panel).hide()
	for slot_node in skills.find_children("Espaco_da_Habilidade", "Control", true, false):
		var slot := slot_node as Control
		for backing in slot.get_children():
			if backing is TextureRect and (String(backing.name).begins_with("slot_") or backing.name == &"skill_slot"):
				backing.hide()
		var frame := fill_rect(slot, "CartoonSkillFrame", art(SLOT), Rect2(Vector2.ZERO, slot.size))
		slot.move_child(frame, 0)
	for child in skills.find_children("*", "Label", true, false):
		caption(child as Label)
	var forge := root.get_node_or_null("Habilidades/EmeraldForgeShortcut") as Button
	if forge != null:
		forge.add_theme_stylebox_override("normal", button())
		forge.add_theme_stylebox_override("pressed", button(true))
		forge.add_theme_color_override("font_color", INK)
		forge.add_theme_color_override("font_pressed_color", INK)

# Layout close to the portrait mockup, retaining all existing input nodes.
# The battle area's local coordinate system remains 1080 x 950.
static func bounds(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size

static func fill_rect(parent: Control, node_name: String, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.name = node_name
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	bounds(image, rect)
	return image

static func text_label(parent: Control, node_name: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	caption(label)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	bounds(label, rect)
	return label

static func apply_prototype_layout(root: Control) -> void:
	root.set_meta("cartoon_layout", true)
	var area := root.get_node("Combate") as Control
	bounds(area, Rect2(0, 320, 1080, 950))
	area.clip_contents = true
	bounds(area.get_node("Fundo") as Control, Rect2(0, 0, 1080, 950))
	var region := root.get_node("Regiao") as Control
	var panel := region.get_node("Painel_Regiao") as Control
	bounds(panel, Rect2(28, 0, 1024, 150))
	bounds(panel.get_node("CompactRegionTitlePlate") as Control, Rect2(0, 0, 1024, 72))
	bounds(panel.get_node("forest_emblem") as Control, Rect2(32, 10, 52, 52))
	bounds(panel.get_node("Floresta_Encantada") as Control, Rect2(92, 0, 900, 72))
	bounds(panel.get_node("PhaseWaveText") as Control, Rect2(12, 84, 286, 48))
	var progress := panel.get_node("Progresso") as Control
	bounds(progress, Rect2(310, 92, 698, 40))
	bounds(progress.get_node("EmeraldWaveBar") as Control, Rect2(0, 0, 650, 34))
	bounds(progress.get_node("badge_boss") as Control, Rect2(658, 0, 34, 34))
	var indicators := area.get_node("Indicadores_do_Combate") as Control
	# Keep the chip over the field, then a single wide action row below.
	bounds(indicators, Rect2(28, 834, 1024, 108))
	bounds(indicators.get_node("chip_combat") as Control, Rect2(0, -65, 260, 56))
	bounds(indicators.get_node("EM_COMBATE") as Control, Rect2(45, -65, 205, 56))
	for child in indicators.get_children():
		if child is Panel and child.name != &"MapActionPlate":
			# The existing status dot is the only direct Panel here.
			child.position = Vector2(14, -48)
	bounds(indicators.get_node("Controles") as Control, Rect2(0, 10, 681, 98))
	var map := panel.get_node("Botao_Mapa") as Control
	map.size = Vector2(330, 98)
	for child in map.get_children():
		if child is TextureRect and child.visible:
			bounds(child, Rect2(42, 25, 48, 48))
		elif child is Label:
			bounds(child, Rect2(110, 0, 190, 98))
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.add_theme_font_size_override("font_size", 32)
	var section := root.get_node("Habilidades") as Control
	for child in section.get_children():
		if child is ColorRect or child is TextureRect:
			(child as CanvasItem).hide()
		elif child is Panel:
			apply_panel(child as Panel, surface())
	bounds(section, Rect2(0, 1276, 1080, 460))
	var skills := section.get_node("Painel_Habilidades") as Control
	bounds(skills, Rect2(28, 0, 1024, 430))
	var glass := skills.get_node_or_null("EmeraldSkillGlass") as CanvasItem
	if glass != null:
		glass.hide()
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bounds(title, Rect2(12, 0, 620, 44))
	for child in title.get_children():
		if child is CanvasItem:
			child.hide()
	var row_index := 0
	for group_name in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := skills.get_node(group_name) as Control
		bounds(group, Rect2(0, 48 + row_index * 198, 1024, 188))
		build_party_row(group)
		row_index += 1
	var forge := section.get_node_or_null("EmeraldForgeShortcut") as Button
	if forge != null:
		bounds(forge, Rect2(754, 0, 298, 44))
	for child in section.get_children():
		if child is Label and (child as Label).text == "Guilda":
			child.hide()
	apply_inset(root, 0.0)

static func apply_inset(root: Control, safe_top: float) -> void:
	var region := root.get_node("Regiao") as Control
	region.position.y = 154.0 + safe_top
	var panel := region.get_node("Painel_Regiao") as Control
	var indicators := root.get_node("Combate/Indicadores_do_Combate") as Control
	var map := panel.get_node("Botao_Mapa") as Control
	# Preserve its original path, input binding and alignment with the other actions.
	map.position = panel.get_global_transform().affine_inverse() * (indicators.get_global_transform() * Vector2(694, 10))

static func build_party_row(group: Control) -> void:
	var plate := Panel.new()
	plate.name = "CartoonPartyPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_panel(plate, surface())
	group.add_child(plate)
	group.move_child(plate, 0)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill_rect(group, "CartoonPortraitFrame", art(SLOT), Rect2(18, 18, 144, 144))
	var portrait := fill_rect(group, "CartoonPortrait", null, Rect2(25, 25, 130, 130))
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	text_label(group, "CartoonLevel", Rect2(180, 57, 400, 35), 26)
	fill_rect(group, "CartoonHPTrack", art(TRACK), Rect2(180, 102, 420, 28))
	fill_rect(group, "CartoonHPFill", art(FILL), Rect2(184, 106, 0, 20))
	text_label(group, "CartoonHPText", Rect2(180, 133, 420, 36), 25)
	var skill_index := 0
	for child in group.get_children():
		if child is Label and child.name in [&"TIGRAN", &"FYRA"]:
			bounds(child, Rect2(180, 12, 420, 44))
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			child.add_theme_font_size_override("font_size", 35)
			child.clip_text = true
		elif child.name == &"divider_heroes" or String(child.name).begins_with("marker_"):
			child.hide()
		elif String(child.name).begins_with("Habilidade_"):
			bounds(child as Control, Rect2(641 + skill_index * 185, 9, 180, 166))
			var slot := child.get_node("Espaco_da_Habilidade") as Control
			slot.position.x = (180.0 - slot.size.x) * 0.5
			skill_index += 1

static func update_party_row(root: Control, index: int, current_hp: int, max_hp: int, level: int, portrait: Texture2D = null) -> void:
	var key := "Habilidades_do_Heroi_Tigran" if index == 0 else "Habilidades_do_Heroi_Fyra"
	var group := root.get_node_or_null("Habilidades/Painel_Habilidades/" + key) as Control
	if group == null:
		return
	var label := group.get_node_or_null("CartoonLevel") as Label
	if label == null:
		return
	label.text = "NV. %d" % level
	var hp := group.get_node("CartoonHPText") as Label
	hp.text = "%d / %d" % [current_hp, max_hp]
	var fill := group.get_node("CartoonHPFill") as TextureRect
	fill.size.x = 412.0 * clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	if portrait != null:
		(group.get_node("CartoonPortrait") as TextureRect).texture = portrait
