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
const INK := Color("#f2efdc")
const DARK_INK := Color("#10282d")
const BASE := Color("#193638")
const EDGE := Color("#51675b")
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
	var result := _recolor(source, file_name in [ACTIVE, SELECTED, FILL])
	_textures[file_name] = result
	return result

# Recolor once on demand in memory. Never edit or export the licensed PNG files.
# Preserve transparent pixels, black outlines and neutral specular highlights.
static func recolor_pixel(pixel: Color, bright: bool) -> Color:
	if pixel.a <= 0.0 or pixel.s < 0.12 or pixel.v < 0.065:
		return pixel
	var hue := 0.43 if not bright else 0.405
	var saturation := clampf(pixel.s * (0.84 if bright else 1.1), 0.28, 0.72)
	var value := clampf(pixel.v * (0.73 if bright else 1.12), 0.0, 1.0)
	return Color.from_hsv(hue, saturation, value, pixel.a)

static func _recolor(source: Texture2D, bright: bool) -> Texture2D:
	var bitmap := source.get_image()
	if bitmap == null or bitmap.is_empty():
		return source
	if bitmap.is_compressed() and bitmap.decompress() != OK:
		return source
	bitmap.convert(Image.FORMAT_RGBA8)
	for y in range(bitmap.get_height()):
		for x in range(bitmap.get_width()):
			bitmap.set_pixel(x, y, recolor_pixel(bitmap.get_pixel(x, y), bright))
	return ImageTexture.create_from_image(bitmap)

static func available() -> bool:
	for file_name in REQUIRED:
		if art(file_name) == null:
			return false
	return true

static func surface() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BASE
	style.border_color = EDGE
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
		label.add_theme_color_override("font_color", DARK_INK if active else INK)

static func apply_adventure(root: Control, party_views: Array[Dictionary]) -> void:
	var region := root.get_node("Regiao/Painel_Regiao") as Control
	apply_panel(region.get_node_or_null("CompactRegionTitlePlate") as Panel, textured(BANNER))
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
		restyle_children(health, surface())
		var old_plate := health.get_node_or_null("EmeraldPlate") as CanvasItem
		if old_plate != null:
			old_plate.hide()
		(view["fill"] as TextureRect).texture = art(FILL)
		caption(view["name_label"] as Label)
		caption(view["level_label"] as Label)
		caption(view["current_hp_label"] as Label)
		caption(view["maximum_hp_label"] as Label)
	var skills := root.get_node("Habilidades/Painel_Habilidades") as Control
	var glass := skills.get_node_or_null("EmeraldSkillGlass") as TextureRect
	if glass != null:
		glass.texture = art(CONTAINER)
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	caption(title)
	for child in title.get_children():
		if child is TextureRect:
			(child as TextureRect).texture = art(BANNER)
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
		forge.add_theme_color_override("font_color", INK)
		forge.add_theme_color_override("font_pressed_color", DARK_INK)
