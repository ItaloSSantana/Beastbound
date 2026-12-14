@tool
extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const AtlasPalette = preload("res://skill_tree_ui/royal_atlas_palette.gd")

@export_enum("Principal", "Atributo", "Passiva", "Ativa equipada", "Ativa não equipada", "Modificador", "Bloqueada", "Suprema", "Substituição", "Redefinição", "Alterações pendentes", "Árvore aproximada") var estado: int = 0:
	set(value):
		estado = clampi(value, 0, 11)
		if is_node_ready():
			call_deferred("_build_layout")

var preview_hero_id: StringName = &""
var read_only_preview := false

const EXO := Design.FONT_DISPLAY_FIXED
const NUNITO := Design.FONT_EMPHASIS
const STATES := ["Principal", "Atributo", "Passiva", "Ativa equipada", "Ativa não equipada", "Modificador", "Bloqueada", "Suprema", "Substituição", "Redefinição", "Alterações pendentes", "Árvore aproximada"]
const FILES := ["arvore-tigran", "arvore-atributo", "arvore-passiva", "arvore-equipada", "arvore-desbloqueada", "arvore-modificador", "arvore-bloqueada", "arvore-suprema", "arvore-substituicao", "arvore-redefinicao", "arvore-pendentes", "arvore-aproximada"]
const ASSETS := "res://skill_tree_ui/figma/"
var nodes: Array = []
var modifiers: Array = []
var elements: Dictionary = {}
var textures: Dictionary = {}
var layout_root: Control
var exo_reference: FontFile
var nunito_reference: FontFile
var interactions: Node

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	exo_reference = FontFile.new()
	nunito_reference = FontFile.new()
	exo_reference.load_dynamic_font(ASSETS + "Exo2.ttf")
	nunito_reference.load_dynamic_font(ASSETS + "Nunito.ttf")
	var topology: Dictionary = _read_json(ASSETS + "atlas-topology.json")
	nodes = topology.get("skills", [])
	modifiers = topology.get("modifiers", [])
	var initial_skill := ""
	if not Engine.is_editor_hint() and estado == 0:
		initial_skill = _first_active_skill(nodes)
	_build_layout()
	if not Engine.is_editor_hint():
		interactions = preload("res://skill_tree_ui/skill_tree_interactions.gd").new()
		interactions.name = "Interactions"
		add_child(interactions)
		interactions.set("selected_id", initial_skill if estado == 0 or not initial_skill.is_empty() else "brutal")
		interactions.set("sheet_open", estado != 0)
		interactions.call("bind_layout")
		var back := Button.new()
		back.name = "BackButton"
		back.flat = true
		back.position = Vector2(38, 37)
		back.size = Vector2(72, 72)
		back.pressed.connect(queue_free)
		add_child(back)
		back.button_down.connect(func() -> void: interactions.call("back_feedback", true))
		back.button_up.connect(func() -> void: interactions.call("back_feedback", false))

func _first_active_skill(skills: Array) -> String:
	var first_available := ""
	var first_equipped := ""
	var first_slot := 2147483647
	for raw in skills:
		if raw is not Dictionary or raw.get("kind") != "active" or raw.get("state") == "locked":
			continue
		var skill_id := str(raw.get("id", ""))
		if skill_id.is_empty():
			continue
		if first_available.is_empty():
			first_available = skill_id
		var equipped: String = str(raw.get("equipped", ""))
		if equipped.is_valid_int() and int(equipped) < first_slot:
			first_equipped = skill_id
			first_slot = int(equipped)
	return first_equipped if not first_equipped.is_empty() else first_available

func _read_json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

func _build_layout() -> void:
	if is_instance_valid(layout_root):
		remove_child(layout_root)
		layout_root.queue_free()
	layout_root = Control.new()
	layout_root.name = "AtlasLayout"
	layout_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout_root)
	move_child(layout_root, 0)
	ScreenBackdrop.mount(layout_root, ScreenBackdrop.RUNIC, 0.64)
	elements.clear()
	var data: Dictionary = _read_json(ASSETS + FILES[estado] + ".json")
	_expand_advanced_layout(data)
	for raw in data.get("placements", []):
		_add_element(raw)
	for raw in data.get("texts", []):
		_add_text(raw)
	_rebuild_native_presentation()
	if is_instance_valid(interactions):
		interactions.call("bind_layout")

func _add_element(data: Dictionary) -> void:
	var id: int = int(data.id)
	var parent_data: Variant = data.get("parent")
	var parent: Control = elements.get(int(parent_data)) if parent_data != null else layout_root
	if parent == null:
		return
	var rect := _rect(data.get("rect", {}))
	var control: Control
	if data.get("kind") == "texture":
		var image := TextureRect.new()
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_SCALE
		image.texture = _texture(str(data.get("asset", "")))
		control = image
		var asset := str(data.get("asset", ""))
		if asset.ends_with("heroes_small_panel.svg") or asset.ends_with("heroes_focus_panel.svg") or asset.ends_with("panel_expanded.svg"):
			image.self_modulate.a = 0.0
			var surface := Panel.new()
			surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
			surface.size = rect.size
			var prominent := asset.ends_with("panel_expanded.svg")
			surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame" if prominent else "card"))
			image.add_child(surface)
		elif asset.ends_with("atlas_grid.svg"):
			image.texture = _atlas_ornament()
			image.self_modulate.a = 1.0
		elif asset.contains("/skill_atlas/icons/"):
			image.self_modulate = Color(1.15, 1.15, 1.15)
		elif asset.contains("/connections/"):
			image.self_modulate = Color(0.85, 0.85, 0.85, 0.65)
	else:
		var panel := Panel.new()
		var panel_style := _style(data.get("style", {}), rect.size)
		var element_name := str(data.get("name", ""))
		if element_name == "bb-screen" or element_name.begins_with("Árvore de habilidades"):
			panel_style.bg_color = Design.BACKGROUND
		elif element_name == "atlas-chart":
			panel_style = Design.surface(AtlasPalette.BOARD, Color.TRANSPARENT)
		elif element_name in ["atlas-offense", "atlas-defense", "atlas-utility"] and rect.size.x > 200:
			var accent := Design.OFFENSE if element_name == "atlas-offense" else Design.DEFENSE if element_name == "atlas-defense" else Design.UTILITY
			panel_style = Design.rpg_surface(accent.darkened(0.68), accent, 10)
		elif element_name in ["Aproximar", "Afastar", "Centralizar", "Legenda de tipos"]:
			panel_style = Design.surface(AtlasPalette.ELEVATED, AtlasPalette.TRIM)
		elif element_name == "atlas-medal":
			panel_style.bg_color = Color.TRANSPARENT
			panel_style.shadow_size = 0
			panel_style.set_border_width_all(0)
		elif element_name == "atlas-sheet-status":
			panel_style = Design.surface(Design.ELEVATED, Design.BORDER)
		elif element_name == "atlas-points":
			panel_style = Design.surface(Design.BACKGROUND, Design.BORDER)
		elif element_name in ["atlas-rank", "atlas-node-name"]:
			panel_style.bg_color = Design.BACKGROUND
			panel_style.set_corner_radius_all(7)
		elif element_name == "atlas-node-fill":
			panel_style.bg_color = panel_style.bg_color.lightened(0.30)
			panel_style.shadow_color = panel_style.bg_color.darkened(0.15)
			panel_style.shadow_color.a = 0.35
			panel_style.shadow_size = 8
		# Only broad rectangular surfaces: preserve rarity colors and atlas geometry.
		if element_name != "atlas-chart" and rect.size.x >= 650 and rect.size.y >= 100 and panel_style.bg_color.a >= 0.95 and panel_style.border_width_top > 0 and panel_style.corner_radius_top_left > 0:
			panel_style = Design.rpg_surface(AtlasPalette.SURFACE, AtlasPalette.TRIM, panel_style.corner_radius_top_left)
		if data.get("name") == "atlas-node-fill" and data.get("style", {}).get("borderRadius") == "0px":
			var fill := Polygon2D.new()
			fill.color = panel_style.bg_color
			panel_style.bg_color = Color.TRANSPARENT
			var w := rect.size.x
			var h := rect.size.y
			fill.polygon = PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, h * 0.5), Vector2(w * 0.5, h), Vector2(0, h * 0.5)]) if w < 55 else PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, h * 0.25), Vector2(w, h * 0.75), Vector2(w * 0.5, h), Vector2(0, h * 0.75), Vector2(0, h * 0.25)])
			panel.add_child(fill)
		panel.add_theme_stylebox_override("panel", panel_style)
		control = panel
	control.name = "Element%d" % id
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.clip_contents = str(data.get("style", {}).get("overflow", "visible")) in ["hidden", "clip"]
	control.position = rect.position - parent.get_meta("figma_origin", Vector2.ZERO)
	control.size = rect.size
	# Enlarge artwork around its center without changing interaction bounds.
	var visual_asset := str(data.get("asset", ""))
	if visual_asset.contains("/skill_atlas/frames/") and rect.size.x >= 55 and rect.size.x <= 115:
		control.pivot_offset = rect.size * 0.5
		control.scale = Vector2(1.03, 1.03)
	control.set_meta("figma_origin", rect.position)
	control.set_meta("figma_name", str(data.get("name", "")))
	control.set_meta("figma_state", data.get("state", {}))
	control.set_meta("figma_asset", str(data.get("asset", "")))
	parent.add_child(control)
	var background: String = str(data.get("style", {}).get("backgroundImage", ""))
	if background.begins_with("url("):
		var background_image := TextureRect.new()
		background_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		background_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background_image.texture = _texture(background.get_slice('"', 1))
		background_image.size = rect.size
		control.add_child(background_image)
	elements[id] = control

func _add_text(data: Dictionary) -> void:
	var parent: Control = elements.get(int(data.get("parent", -1)))
	var lines: Array = data.get("lines", [])
	if parent == null or lines.is_empty():
		return
	var line := _rect(lines[0])
	var style: Dictionary = data.get("style", {})
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = line.position - parent.get_meta("figma_origin", Vector2.ZERO)
	var text_width := line.size.x
	var text_bottom := line.end.y
	for line_data in lines:
		var current := _rect(line_data)
		text_width = maxf(text_width, current.size.x)
		text_bottom = maxf(text_bottom, current.end.y)
	label.size = Vector2(maxf(text_width + 8.0, 1.0), maxf(text_bottom - line.position.y + 4.0, 1.0))
	if lines.size() > 1:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var value := str(data.get("text", ""))
	label.text = value.to_upper() if style.get("textTransform") == "uppercase" else value
	label.set_meta("figma_text", value)
	var font := FontVariation.new()
	font.base_font = exo_reference if str(style.get("fontFamily", "")).contains("Exo 2") else nunito_reference
	font.variation_opentype = {2003265652: _number(style.get("fontWeight", "750"))}
	font.spacing_glyph = roundi(_number(style.get("letterSpacing", "0")))
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", maxi(1, roundi(_number(style.get("fontSize", "24")))))
	var ink := _color(str(style.get("color", "rgb(255,255,255)")))
	if ink.r > 0.85 and ink.g > 0.82 and ink.b > 0.82:
		ink = Design.TEXT
	label.add_theme_color_override("font_color", ink)
	if str(parent.get_meta("figma_name", "")) in ["atlas-rank", "atlas-node-name"]:
		label.add_theme_color_override("font_outline_color", Design.BACKGROUND)
		label.add_theme_constant_override("outline_size", 3)
	if lines.size() == 1:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)

func _style(css: Dictionary, dimensions: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = _color(str(css.get("backgroundColor", "transparent")))
	var background := str(css.get("backgroundImage", ""))
	if background.begins_with("radial-gradient") or background.begins_with("linear-gradient"):
		box.bg_color = _color(background)
	box.border_color = _color(str(css.get("border", "transparent")))
	box.set_border_width_all(maxi(0, roundi(_number(css.get("border", "0")))))
	var radius := str(css.get("borderRadius", "0"))
	box.set_corner_radius_all(roundi(minf(dimensions.x, dimensions.y) * 0.5) if radius.ends_with("%") else maxi(0, roundi(_number(radius))))
	return box

func _number(value: Variant) -> float:
	return float(str(value).trim_suffix("px").get_slice(" ", 0))

func _color(css: String) -> Color:
	if not css.contains("rgb"):
		return Color.TRANSPARENT
	var color_part := css.substr(css.find("rgb"))
	var parts := color_part.get_slice("(", 1).get_slice(")", 0).split(",")
	if parts.size() < 3:
		return Color.TRANSPARENT
	return AtlasPalette.from_legacy(Color(float(parts[0]) / 255.0, float(parts[1]) / 255.0, float(parts[2]) / 255.0, float(parts[3]) if parts.size() > 3 else 1.0))

func _rect(value: Dictionary) -> Rect2:
	return Rect2(float(value.get("x", 0)), float(value.get("y", 0)), float(value.get("width", 0)), float(value.get("height", 0)))

func _texture(asset: String) -> Texture2D:
	if asset.is_empty():
		return null
	if textures.has(asset):
		return textures[asset]
	var path := ASSETS + asset
	if asset.ends_with("skill_atlas/ornaments/atlas_grid.svg"):
		# Godot não renderiza o elemento SVG <pattern>; a cópia raster mantém o asset original.
		path = ASSETS + "Components/beastbound/skill_atlas/ornaments/atlas_grid_godot.png"
	var texture: Texture2D
	if path.ends_with(".svg"):
		var image := Image.new()
		var source := FileAccess.get_file_as_string(path)
		if asset.contains("/skill_atlas/icons/"):
			source = source.replace('stroke-width="2.6"', 'stroke-width="4.0"').replace('stroke-width="2.2"', 'stroke-width="3.5"').replace('stroke-width="1.8"', 'stroke-width="3.0"')
			source = _native_skill_icon(asset.get_file().get_basename(), source)
		elif asset.contains("/skill_atlas/connections/"):
			source = source.replace('stroke-width="2.2"', 'stroke-width="3.5"')
		elif asset.contains("/skill_atlas/frames/"):
			source = source.replace('stroke-width="2.6"', 'stroke-width="4.2"').replace('stroke-width="1.35"', 'stroke-width="2.2"')
			if asset.ends_with("/active.svg"):
				source = '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96"><path d="M48 3 88 25 88 71 48 93 8 71 8 25Z" fill="#092721" stroke="#061b18" stroke-width="6"/><path d="M48 5 86 26 86 70 48 91 10 70 10 26Z" fill="none" stroke="#e8c58f" stroke-width="4"/><path d="M48 12 79 30 79 66 48 84 17 66 17 30Z" fill="none" stroke="#b18a55" stroke-width="2"/></svg>'
		if asset.contains("/skill_atlas/frames/"):
			source = _rune_frame(asset.get_file().get_basename(), source)
		# Exported artwork is scoped to this atlas. Convert UI colors only;
		# never recolor hero portraits or combat effect artwork.
		if not asset.contains("/characters/"):
			source = AtlasPalette.recolor_svg(source)
		if image.load_svg_from_string(source, 2.0 if asset.contains("/skill_atlas/icons/") else 1.0) == OK:
			texture = ImageTexture.create_from_image(image)
	else:
		texture = load(path) as Texture2D
	textures[asset] = texture
	return texture

func _rune_frame(kind: String, fallback: String) -> String:
	var shape: String
	match kind:
		"basic", "passive":
			shape = '<circle cx="48" cy="48" r="43" fill="url(#stone)" stroke="#739b89" stroke-width="3"/><path d="M18 28 A36 36 0 0 1 78 28" fill="none" stroke="#b9d4c1" stroke-width="2" opacity=".55"/>'
		"active":
			shape = '<rect x="4" y="4" width="88" height="88" rx="21" fill="url(#stone)" stroke="#d6b77e" stroke-width="3"/><path d="M15 32 V23 Q15 15 23 15 H33 M63 81 H73 Q81 81 81 73 V63" fill="none" stroke="#ffe1a0" stroke-width="3" stroke-linecap="round"/>'
		"modifier":
			shape = '<path d="M48 5 91 48 48 91 5 48Z" fill="url(#stone)" stroke="#bfa36a" stroke-width="3"/><path d="M48 14 57 23 M14 48 23 39" fill="none" stroke="#f2d492" stroke-width="2"/>'
		"ultimate", "origin":
			shape = '<rect x="4" y="4" width="88" height="88" rx="26" fill="url(#royal)" stroke="#e8c58f" stroke-width="4"/><path d="M48 7 53 14 48 21 43 14Z M48 75 53 82 48 89 43 82Z" fill="#ffe4ab"/><path d="M15 36 V27 Q15 15 27 15 H36 M60 81 H69 Q81 81 81 69 V60" fill="none" stroke="#e8c58f" stroke-width="2" opacity=".7"/>'
		_:
			return fallback
	var gradients: String = '<defs><linearGradient id="stone" x1="0" y1="0" x2="0%" y2="100%"><stop offset="0" stop-color="#285345"/><stop offset="1" stop-color="#102a24"/></linearGradient><linearGradient id="royal" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#34614e"/><stop offset="1" stop-color="#0d3027"/></linearGradient></defs>'
	return '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">' + gradients + shape + '</svg>'

# Native atlas artwork, independent of the exported Figma grid.
func _atlas_ornament() -> Texture2D:
	const KEY := "native_atlas_ornament"
	if textures.has(KEY):
		return textures[KEY]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="1120" viewBox="0 0 1000 1120">'
	svg += '<g fill="none" stroke="#b18a55" opacity=".09">'
	for radius in [210, 330, 420]:
		svg += '<circle cx="500" cy="560" r="%d" stroke-width="3"/>' % radius
	for index in range(12):
		var angle := TAU * float(index) / 12.0
		var p := Vector2(500, 560) + Vector2.from_angle(angle) * 420.0
		var q := Vector2(500, 560) + Vector2.from_angle(angle) * 440.0
		svg += '<path d="M%.2f %.2f L%.2f %.2f" stroke-width="3"/>' % [p.x, p.y, q.x, q.y]
	svg += '<path d="M500 100 L960 560 500 1020 40 560Z" stroke-width="1.5"/></g>'
	svg += '<g fill="#b18a55" opacity=".12"><path d="M500 110 l8 12 -8 12 -8 -12Z M500 986 l8 12 -8 12 -8 -12Z"/></g></svg>'
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	textures[KEY] = texture
	return texture

func _native_skill_icon(kind: String, fallback: String) -> String:
	var shape := ""
	var ink := "#f2c28d"
	match kind:
		"fist":
			shape = '<path d="M9 24 9 12 15 9 19 13 19 7 25 5 30 10 35 8 41 14 41 29 30 43 17 43Z"/><path d="M10 24 24 24 29 30 M19 13 V21 M30 10 V21" fill="none" stroke="#70412f" stroke-width="3"/>'
		"target", "eye":
			shape = '<circle cx="24" cy="24" r="18" fill="none" stroke-width="4" stroke="#f2c28d"/><circle cx="24" cy="24" r="8"/><path d="M24 1 V12 M24 36 V47 M1 24 H12 M36 24 H47" stroke="#f2c28d" stroke-width="3"/>'
		"flare", "blood", "drop":
			shape = '<path d="M24 3 Q43 25 39 34 Q35 46 24 46 Q8 46 8 32 Q8 23 24 3Z"/><path d="M17 29 Q13 37 22 40" fill="none" stroke="#fff0cf" stroke-width="3"/>'
		"rock", "fort":
			ink = "#9edcff"
			shape = '<path d="M5 42 5 14 14 14 14 5 21 5 21 14 28 14 28 5 35 5 35 14 43 14 43 42Z"/><path d="M19 42 V29 Q24 22 29 29 V42" fill="#243c59"/>'
		"wind", "rush":
			ink = "#b5e59a"
			shape = '<path d="M3 12 H30 Q42 12 38 4 M3 24 H40 M3 36 H28 Q40 36 36 44" fill="none" stroke="#b5e59a" stroke-width="5" stroke-linecap="round"/>'
		"crown":
			shape = '<path d="M4 10 15 23 24 4 33 23 44 10 39 39 9 39Z"/><path d="M10 32 H38" stroke="#80562c" stroke-width="3"/>'
		"brutal":
			shape = '<path d="M8 35 30 5 25 23 40 10 32 31 16 43 20 30Z"/><path d="M5 19 15 10 M34 39 43 30" fill="none" stroke="#fff1d3" stroke-width="3"/>'
		"blade":
			shape = '<path d="M38 4 42 8 21 31 17 27Z M10 24 25 39 29 35 14 20Z M16 33 6 43 3 40 12 30Z"/>'
		"shield":
			ink = "#9edcff"
			shape = '<path d="M24 4 41 10 39 28 Q35 38 24 44 Q13 38 9 28 L7 10Z"/><path d="M24 10 24 36 M13 17 35 17" fill="none" stroke="#243c59" stroke-width="3"/>'
		"heart":
			ink = "#9edcff"
			shape = '<path d="M24 42 7 25 Q-1 12 11 7 Q19 4 24 13 Q29 4 37 7 Q49 12 41 25Z"/><path d="M7 24 H17 L21 15 26 32 30 24 H41" fill="none" stroke="#263e59" stroke-width="3"/>'
		"leaf":
			ink = "#b5e59a"
			shape = '<path d="M8 37 Q-1 10 43 5 Q44 42 14 40Z"/><path d="M7 44 34 14 M18 32 16 20 M26 23 36 25" fill="none" stroke="#284a35" stroke-width="3"/>'
		"spark":
			ink = "#b5e59a"
			shape = '<path d="M27 2 9 27 H22 L17 46 40 19 H26Z"/><path d="M7 6 12 12 M39 36 44 41" fill="none" stroke="#e9ffcf" stroke-width="3"/>'
		_:
			return fallback
	return '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><g fill="' + ink + '" stroke="#132b25" stroke-width="1.5" stroke-linejoin="round">' + shape + '</g></svg>'

# Native presentation pass. Export metadata remains the interaction/data adapter.
func _rebuild_native_presentation() -> void:
	_native_screen_surfaces()
	_native_screen_geometry()
	_native_content_typography()
	_apply_royal_page_chrome()
	for item: Control in elements.values():
		var role := str(item.get_meta("figma_name", ""))
		if role == "atlas-branches":
			_native_categories(item)
		elif role.begins_with("Ficha:"):
			_native_sheet(item)
		elif item.get_meta("figma_state", {}).has("data-node"):
			_native_talent(item)

func _native_categories(parent: Control) -> void:
	var categories: Array[Control] = []
	for child in parent.get_children():
		if child is Control and str(child.get_meta("figma_name", "")) in ["atlas-offense", "atlas-defense", "atlas-utility"]:
			categories.append(child)
	if categories.size() != 3:
		return
	var colors := [Design.OFFENSE, Design.DEFENSE, Design.UTILITY]
	var width := Design.column_width(parent.size.x, 3, 12.0)
	for i in range(3):
		var tile := categories[i] as Panel
		if tile == null:
			continue
		tile.position = Vector2(i * (width + 12.0), 3)
		tile.size = Vector2(width, parent.size.y - 6.0)
		var accent: Color = colors[i]
		tile.add_theme_stylebox_override("panel", Design.surface(Color.TRANSPARENT, Color.TRANSPARENT))
		for child in tile.get_children():
			if child is TextureRect:
				child.position = Vector2(24, (tile.size.y - 30) * 0.5)
				child.size = Vector2(30, 30)
				child.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			elif child is Label:
				child.position = Vector2(58, 0)
				child.size = Vector2(width - 70, tile.size.y)
				Type.label(child, Type.FONT_BODY, 27, accent)
				child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _native_sheet(target: Control) -> void:
	# Keep semantic children and their original action bounds; replace the skin.
	if target is Panel:
		var sheet_style: StyleBoxFlat = Design.surface(Design.SURFACE, Design.BORDER)
		sheet_style.set_border_width_all(0)
		sheet_style.border_width_top = 3
		sheet_style.border_color = Design.GOLD.darkened(0.35)
		sheet_style.shadow_color = Color(0.02, 0.07, 0.06, 0.5)
		sheet_style.shadow_size = 8
		target.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	for child in target.get_children():
		if child is not Control:
			continue
		var role: String = str(child.get_meta("figma_name", ""))
		if role == "atlas-art":
			child.hide()
		elif role == "atlas-sheet-heading":
			var surface := Design.backdrop(child, Design.SURFACE, Color.TRANSPARENT)
			surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
			_native_sheet_heading(child)
		elif role == "atlas-effects":
			_native_sheet_row(child, false)
			for tile in child.get_children():
				if tile is Panel:
					var stat_style: StyleBoxFlat = Design.surface(Design.BACKGROUND, Color.TRANSPARENT)
					stat_style.set_border_width_all(0)
					stat_style.border_width_left = 3
					stat_style.border_color = Design.GOLD.darkened(0.45)
					tile.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
		elif role == "atlas-requirement" and child is Panel:
			child.add_theme_stylebox_override("panel", Design.surface(Design.BACKGROUND, Color.TRANSPARENT))
		elif role == "atlas-sheet-actions":
			_native_sheet_row(child, true)
			for action in child.get_children():
				if action is Panel:
					var primary: bool = str(action.get_meta("figma_name", "")).contains("action-gold")
					action.add_theme_stylebox_override("panel", RoyalArt.adapted_style("button", primary))
	for label in target.find_children("*", "Label", true, false):
		var role := str(label.get_parent().get_meta("figma_name", ""))
		if role == "atlas-sheet-title":
			Type.label(label, Type.FONT_TITLE, 40, Type.INK, true)
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		elif role == "revision-overline":
			Type.label(label, Type.FONT_SMALL, 23, Type.GOLD_INK)
		elif role == "atlas-desc":
			Type.label(label, Type.FONT_BODY, 30, Type.INK)
		elif role.contains("atlas-action"):
			Type.label(label, Type.FONT_TITLE, 30, Type.INK)
		elif role == "strong":
			Type.label(label, Type.FONT_BODY, 27, Type.GOLD_INK)

func _native_talent(node: Control) -> void:
	var state: Dictionary = node.get_meta("figma_state", {})
	var node_id: String = str(state.get("data-node", ""))
	var offensive: bool = false
	var talent_state: String = ""
	for skill: Dictionary in nodes + modifiers:
		if str(skill.get("id", "")) == node_id:
			offensive = str(skill.get("path", "")) == "offense"
			talent_state = str(skill.get("state", ""))
			break
	for child: TextureRect in node.find_children("*", "TextureRect", true, false):
		var asset: String = str(child.get_meta("figma_asset", ""))
		if asset.contains("/skill_atlas/icons/"):
			if offensive:
				child.texture = _offensive_icon(asset, child.texture)
				child.self_modulate = Color.WHITE
			child.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			child.pivot_offset = child.size * 0.5
			child.scale = Vector2.ONE * 0.98
			if talent_state == "locked":
				child.self_modulate.a = 0.58
		elif asset.contains("/skill_atlas/frames/"):
			child.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			child.pivot_offset = child.size * 0.5
			child.scale = Vector2.ONE
			if talent_state == "locked":
				child.self_modulate.a = 0.72
	for part: Control in node.find_children("*", "Control", true, false):
		if str(part.get_meta("figma_name", "")) in ["atlas-node-fill", "atlas-medal"]:
			part.self_modulate.a = 0.0
			for decoration: Node in part.get_children():
				if decoration is Polygon2D:
					(decoration as Polygon2D).hide()

# The heading owns its proportions; exported semantic nodes remain addressable.
func _native_sheet_heading(heading: Control) -> void:
	var icon: Control
	var title: Control
	var status: Control
	var chevron: Control
	for child in heading.get_children():
		if child is not Control:
			continue
		var role: String = str(child.get_meta("figma_name", ""))
		if role.begins_with("atlas-mini-node"):
			icon = child
		elif role == "div":
			title = child
		elif role == "atlas-sheet-status":
			status = child
		elif role == "atlas-chevron":
			chevron = child
	if icon == null or title == null or status == null or chevron == null:
		return
	var h := heading.size.y
	var w := heading.size.x
	var icon_side := minf(h - 12.0, 72.0)
	_place_heading_part(icon, Rect2(12, (h - icon_side) * 0.5, icon_side, icon_side))
	_place_heading_part(status, Rect2(w - 230, (h - 56) * 0.5, 150, 56))
	_place_heading_part(chevron, Rect2(w - 62, (h - 42) * 0.5, 42, 42))
	_place_heading_part(title, Rect2(icon_side + 28, 5, w - icon_side - 270, h - 10))
	for child in title.get_children():
		if child is not Control:
			continue
		var role: String = str(child.get_meta("figma_name", ""))
		if role == "revision-overline":
			child.position = Vector2.ZERO
			child.size = Vector2(title.size.x, 26)
		elif role == "atlas-sheet-title":
			child.position = Vector2(0, 27)
			child.size = Vector2(title.size.x, maxf(title.size.y - 27, 40))
		for label in child.find_children("*", "Label", true, false):
			label.position = Vector2.ZERO
			label.size = child.size
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _place_heading_part(part: Control, bounds: Rect2) -> void:
	var old_size := part.size
	part.position = bounds.position
	part.size = bounds.size
	var origin: Vector2 = part.get_parent().get_meta("figma_origin", Vector2.ZERO)
	part.set_meta("figma_origin", origin + bounds.position)
	if str(part.get_meta("figma_name", "")).begins_with("atlas-mini-node"):
		for child in part.get_children():
			if child is TextureRect and old_size.x > 0 and old_size.y > 0:
				child.position *= bounds.size / old_size
				child.size *= bounds.size / old_size
				child.pivot_offset = child.size * 0.5

# Equal-width native rows retain semantic controls and their action metadata.
func _native_sheet_row(row: Control, actions: bool) -> void:
	var tiles: Array[Control] = []
	for child in row.get_children():
		if child is Panel:
			var role: String = str(child.get_meta("figma_name", ""))
			if (actions and role.contains("atlas-action")) or (not actions and role == "div"):
				tiles.append(child)
	if tiles.is_empty():
		return
	var gap := 12.0
	var width := Design.column_width(row.size.x, tiles.size(), gap)
	var origin: Vector2 = row.get_meta("figma_origin", Vector2.ZERO)
	for i in range(tiles.size()):
		var tile := tiles[i]
		var old_width := maxf(tile.size.x, 1.0)
		tile.position = Vector2(i * (width + gap), 0)
		tile.size = Vector2(width, row.size.y)
		tile.set_meta("figma_origin", origin + tile.position)
		for child in tile.get_children():
			if child is Control:
				child.position.x *= width / old_width
				child.size.x *= width / old_width
				if child is Label:
					child.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

# One quiet surface per section; artwork is reserved for the actual talents.
func _native_screen_surfaces() -> void:
	for item: Control in elements.values():
		var role := str(item.get_meta("figma_name", ""))
		var asset := str(item.get_meta("figma_asset", ""))
		if asset.ends_with("/backgrounds/heroes_screen.svg"):
			item.hide()
		elif role.begins_with("Perfil e pontos") or role == "Habilidades equipadas":
			if item is Panel:
				item.add_theme_stylebox_override("panel", RoyalArt.adapted_style("card"))
			_hide_section_art(item)
		elif role.begins_with("Uma árvore,"):
			if item is Panel:
				item.add_theme_stylebox_override("panel", Design.surface(Color(0.025, 0.15, 0.12, 0.78), Color.TRANSPARENT))
			_hide_section_art(item)
		elif role.begins_with("Slot 1 ·") or role.begins_with("Slot 2 ·"):
			if item is Panel:
				item.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
			_hide_section_art(item)
		elif role == "atlas-points" and item is Panel:
			item.add_theme_stylebox_override("panel", Design.surface(Design.BACKGROUND, Color.TRANSPARENT))
		elif role == "atlas-chart-art" and asset.ends_with("atlas_grid.svg"):
			item.hide()
		elif role == "atlas-chart-art" and asset.ends_with("/bridge.svg"):
			item.modulate.a = 0.35
		elif role == "atlas-map-heading" or role == "atlas-loadout-heading":
			for label in item.find_children("*", "Label", true, false):
				Design.label_style(label, Design.FONT_EMPHASIS, 25, Design.MUTED)
		elif role == "atlas-node-name":
			if item is Panel:
				item.add_theme_stylebox_override("panel", Design.surface(Color.TRANSPARENT, Color.TRANSPARENT))
			for label in item.find_children("*", "Label", true, false):
				Type.label(label, Type.FONT_SMALL, 22, Type.INK)
		elif role == "atlas-rank" and item is Panel:
			item.add_theme_stylebox_override("panel", Design.surface(Design.BACKGROUND, Color.TRANSPARENT))
		elif role == "atlas-node-fill" and item is Panel:
			var fill := item.get_theme_stylebox("panel") as StyleBoxFlat
			if fill != null:
				var quiet := fill.duplicate() as StyleBoxFlat
				quiet.shadow_size = 0
				quiet.bg_color = quiet.bg_color.darkened(0.15)
				item.add_theme_stylebox_override("panel", quiet)
		elif role == "atlas-portrait" and item is Panel:
			item.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
			_hide_section_art(item)


func _hide_section_art(section: Control) -> void:
	for child in section.get_children():
		if child is TextureRect and str(child.get_meta("figma_name", "")) == "atlas-art":
			child.hide()

# Reclaim vertical space from the profile and loadout without changing atlas topology.
func _apply_royal_page_chrome() -> void:
	var page: Control
	var header: Control
	for item: Control in elements.values():
		var role := str(item.get_meta("figma_name", ""))
		if role.begins_with("Árvore de habilidades"):
			page = item
		elif role == "atlas-header":
			header = item
	if page == null or header == null:
		return
	var frame := RoyalArt.page_chrome(page, Rect2(12, 10, 1056, 1900), "HABILIDADES", "swords", preload("res://ui/emerald/premium/royal_icon_swords.svg"), false, 108.0)
	page.move_child(frame, 0)
	# The atlas keeps its left back and right info controls, including all
	# interaction metadata and original hit regions. Only its old text hides.
	for child in header.get_children():
		if child is Control and str(child.get_meta("figma_name", "")) == "div":
			for label in child.find_children("*", "Label", true, false):
				label.hide()
	# Keep the original back/info buttons unobscured by decorative art.
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

# Apply to every exported state, including dialogs, before interaction binding.
func _native_screen_geometry() -> void:
	var profile: Control
	var loadout: Control
	var board: Control
	for item: Control in elements.values():
		var role: String = str(item.get_meta("figma_name", ""))
		if role.begins_with("Perfil e pontos"):
			profile = item
		elif role == "Habilidades equipadas":
			loadout = item
		elif role.begins_with("Uma árvore,"):
			board = item
	if profile == null or loadout == null or board == null:
		return
	# Keep the semantic controls but remove the stacked-card composition.
	(profile as Panel).add_theme_stylebox_override("panel", Design.surface(Color.TRANSPARENT, Color.TRANSPARENT))
	(loadout as Panel).add_theme_stylebox_override("panel", Design.surface(Color.TRANSPARENT, Color.TRANSPARENT))
	_shift_section(loadout, -8.0)
	_shift_section(board, -8.0)
	board.size.y += 8.0
	for child: Node in board.get_children():
		var part := child as Control
		if part == null:
			continue
		var role: String = str(part.get_meta("figma_name", ""))
		if role == "Recorte do mapa de talentos":
			part.size.y += 8.0
		elif part.position.y >= board.size.y - 90.0:
			_shift_section(part, 8.0)

func _shift_section(section: Control, delta: float) -> void:
	section.position.y += delta
	_shift_origin_tree(section, delta)

func _shift_origin_tree(section: Control, delta: float) -> void:
	if section.has_meta("figma_origin"):
		var origin: Vector2 = section.get_meta("figma_origin")
		section.set_meta("figma_origin", origin + Vector2(0, delta))
	for child: Node in section.get_children():
		if child is Control:
			_shift_origin_tree(child as Control, delta)

# Content-only typography and spacing. Keep header and navigation untouched.
func _native_content_typography() -> void:
	for item: Control in elements.values():
		var role: String = str(item.get_meta("figma_name", ""))
		if role == "atlas-hero":
			for label: Label in item.find_children("*", "Label", true, false):
				var parent_role: String = str(label.get_parent().get_meta("figma_name", ""))
				Design.label_style(label, Design.FONT_EMPHASIS if parent_role == "strong" else Design.FONT_BODY, 38 if parent_role == "strong" else 25, Design.TEXT if parent_role == "strong" else Design.MUTED)
		elif role == "atlas-points":
			for label: Label in item.find_children("*", "Label", true, false):
				var parent_role: String = str(label.get_parent().get_meta("figma_name", ""))
				Type.label(label, Type.FONT_NUMERIC if parent_role == "strong" else Type.FONT_SMALL, 40 if parent_role == "strong" else 23, Type.GOLD_INK if parent_role == "strong" else Type.SECONDARY)
		elif role.begins_with("Slot 1 ·") or role.begins_with("Slot 2 ·"):
			for label: Label in item.find_children("*", "Label", true, false):
				var parent_role: String = str(label.get_parent().get_meta("figma_name", ""))
				Type.label(label, Type.FONT_TITLE if parent_role == "strong" else Type.FONT_SMALL, 29 if parent_role == "strong" else 23, Type.INK if parent_role == "strong" else Type.SECONDARY)
				label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		elif role == "atlas-map-heading":
			for label: Label in item.find_children("*", "Label", true, false):
				if label.text.to_lower().contains("mapa"):
					Type.label(label, Type.FONT_TITLE, 30, Type.INK)
		elif role == "atlas-sheet-status":
			for label: Label in item.find_children("*", "Label", true, false):
				label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				Design.label_style(label, Design.FONT_EMPHASIS, 23, Design.TEXT)

# Match the offensive category accent, preserving the icon's alpha and shading.
func _offensive_icon(asset: String, original: Texture2D) -> Texture2D:
	if original == null:
		return original
	var key: String = "offensive:" + asset
	if textures.has(key):
		return textures[key]
	var image: Image = original.get_image()
	if image == null or image.is_empty():
		return original
	image.convert(Image.FORMAT_RGBA8)
	var accent := Design.OFFENSE
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a <= 0.0:
				continue
			var shade: float = clampf(maxf(pixel.r, maxf(pixel.g, pixel.b)), 0.0, 1.0)
			var recolored: Color = accent * shade
			recolored.a = pixel.a
			image.set_pixel(x, y, recolored)
	var result: ImageTexture = ImageTexture.create_from_image(image)
	textures[key] = result
	return result

# Reuse the active and modifier art in every exported layout state. Stable node IDs
# retain saves; old passive visuals are replaced at their original centers.
func _expand_advanced_layout(data: Dictionary) -> void:
	var placements: Array = data.get("placements", [])
	var texts: Array = data.get("texts", [])
	var original: Array = placements.duplicate()
	var original_texts: Array = texts.duplicate()
	var indexed := {}
	var next_id := 1
	for item: Dictionary in original:
		next_id = maxi(next_id, int(item["id"]) + 1)
		var id := str(item.get("state", {}).get("data-node", ""))
		if not id.is_empty():
			indexed[id] = item
	for entry in [["bastion", "quake", "area", "stun", "bastion-strength", "bastion-duration"], ["roots", "rush", "quick", "break", "roots-power", "roots-quick"]]:
		if not indexed.has(entry[0]) or not indexed.has(entry[1]) or not indexed.has(entry[2]) or not indexed.has(entry[3]):
			continue
		var old: Dictionary = indexed[entry[0]]
		var source: Dictionary = indexed[entry[1]]
		var destination := _rect(old["rect"]).get_center()
		var source_center := _rect(source["rect"]).get_center()
		var removed := _atlas_descendants(original, int(old["id"]))
		for i in range(placements.size() - 1, -1, -1):
			if removed.has(int(placements[i]["id"])):
				placements.remove_at(i)
		for i in range(texts.size() - 1, -1, -1):
			if removed.has(int(texts[i].get("parent", -1))):
				texts.remove_at(i)
		next_id = _clone_atlas_node(original, original_texts, placements, texts, source, str(entry[0]), destination, next_id)
		for i in range(2):
			var modifier: Dictionary = indexed[entry[i + 2]]
			var offset := _rect(modifier["rect"]).get_center() - source_center
			next_id = _clone_atlas_node(original, original_texts, placements, texts, modifier, str(entry[i + 4]), destination + offset, next_id)

func _atlas_descendants(placements: Array, root_id: int) -> Dictionary:
	var result := {root_id: true}
	for item: Dictionary in placements:
		# Exported root has a null parent; it is not a numeric node ID.
		var parent_id: Variant = item.get("parent", null)
		if parent_id == null:
			continue
		if result.has(int(parent_id)):
			result[int(item["id"])] = true
	return result

func _clone_atlas_node(original: Array, original_texts: Array, placements: Array, texts: Array, source: Dictionary, new_node_id: String, center: Vector2, next_id: int) -> int:
	var included := _atlas_descendants(original, int(source["id"]))
	var remap := {}
	var offset := center - _rect(source["rect"]).get_center()
	var definition: Dictionary = {}
	for item: Dictionary in nodes + modifiers:
		if str(item.get("id", "")) == new_node_id:
			definition = item
			break
	for item: Dictionary in original:
		var old_id := int(item["id"])
		if not included.has(old_id):
			continue
		var copy := item.duplicate(true)
		remap[old_id] = next_id
		copy["id"] = next_id
		next_id += 1
		if old_id == int(source["id"]):
			copy["state"] = {"data-node": new_node_id}
			copy["name"] = str(definition.get("name", new_node_id))
		else:
			copy["parent"] = remap[int(item["parent"])]
			if str(copy.get("asset", "")).contains("/skill_atlas/icons/"):
				copy["asset"] = definition.get("icon", copy["asset"])
			if str(copy.get("name", "")) in ["Equipada", "learned", "available", "atlas-focus"]:
				copy["style"]["opacity"] = "0"
		_offset_atlas_rect(copy["rect"], offset)
		placements.append(copy)
	for item: Dictionary in original_texts:
		var parent_id := int(item.get("parent", -1))
		if not remap.has(parent_id):
			continue
		var copy := item.duplicate(true)
		copy["parent"] = remap[parent_id]
		for line: Dictionary in copy.get("lines", []):
			_offset_atlas_rect(line, offset)
		if str(copy.get("text", "")).contains("/5"):
			copy["text"] = "0/5"
		texts.append(copy)
	return next_id

func _offset_atlas_rect(rect: Dictionary, offset: Vector2) -> void:
	rect["x"] = float(rect.get("x", 0.0)) + offset.x
	rect["y"] = float(rect.get("y", 0.0)) + offset.y
