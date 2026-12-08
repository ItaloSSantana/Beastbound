@tool
extends Control

const Design = preload("res://scripts/ui/modern_design.gd")

signal close_requested

@export_enum("Comum", "Incomum", "Raro", "Épico", "Lendário", "Mítico", "Aprimorado", "Bloqueado", "Equipado", "Gelatina", "Esporo", "Nível insuficiente", "Classe incompatível") var estado: int = 0:
	set(value):
		estado = clampi(value, 0, 12)
		if is_node_ready():
			call_deferred("_build_layout")

const FILES := ["itens-detalhe-comum", "itens-detalhe-incomum", "itens-detalhe-raro", "itens-detalhe-epico", "itens-detalhe-lendario", "itens-detalhe-mitico", "itens-detalhe-aprimorado", "itens-detalhe-bloqueado", "itens-detalhe-equipado", "itens-gelatina", "itens-esporo", "itens-detalhe-raro", "itens-detalhe-raro"]
var elements: Dictionary = {}
var textures: Dictionary = {}
var layout_root: Control
var exo_reference: FontFile
var nunito_reference: FontFile
var asset_map: Dictionary = {}
var _modal_element: Control
var _scroll_element: Control
var _native_scroll: ScrollContainer
var _scroll_base_position := Vector2.ZERO
var _scroll_child_positions: Dictionary = {}
var _last_touch_position := Vector2.ZERO
var _touch_scrolling := false
var _scrollbar_drag := false
var _scrollbar_thumb: ColorRect
var _max_scroll_offset := 0.0
var _closing := false
var _scroll_offset := 0.0
var _scroll_tween: Tween
var _layout_factor := 1.0
const TRANSITION_TIME := Design.MODAL_TRANSITION

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_priority = -10000
	exo_reference = FontFile.new()
	nunito_reference = FontFile.new()
	exo_reference.load_dynamic_font("res://skill_tree_ui/figma/Exo2.ttf")
	nunito_reference.load_dynamic_font("res://skill_tree_ui/figma/Nunito.ttf")
	asset_map = _read_json("res://item_details_ui/data/asset_map.json")
	resized.connect(_fit_layout)
	_build_layout()

func _read_json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

func _build_layout() -> void:
	if is_instance_valid(layout_root):
		remove_child(layout_root)
		layout_root.queue_free()
	layout_root = Control.new()
	layout_root.name = "ModalVisual"
	layout_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout_root)
	elements.clear()
	_scroll_offset = 0.0
	_scroll_child_positions.clear()
	var data := _read_json("res://item_details_ui/data/" + FILES[estado] + ".json")
	for element in data.get("placements", []):
		_add_element(element)
	for entry in data.get("texts", []):
		_add_text(entry)
	_modal_element = _find_element_by_name("Detalhes do")
	_scroll_element = _find_element_by_name("item-dialog-content")
	if _modal_element != null:
		_modal_element.position.y = 297.0
		_modal_element.size = Vector2(967.7, 1326.0)
		for child in _modal_element.get_children():
			if child is Control:
				var component_name := str(child.get_meta("figma_name", ""))
				if component_name == "item-art":
					child.size = _modal_element.size
				elif component_name == "item-dialog-actions":
					child.position.y = 1153.3
	if _scroll_element != null:
		_scroll_base_position = _scroll_element.position
		_scroll_child_positions.clear()
		for child in _scroll_element.get_children():
			if child is Control:
				_scroll_child_positions[child.get_instance_id()] = child.position
				if str(child.get_meta("figma_name", "")).contains("rolagem ilustrativo"):
					child.hide()
		var json_layout := _read_json("res://item_details_ui/data/" + FILES[estado] + ".json")
		var rect_by_id: Dictionary = {}
		var parent_by_id: Dictionary = {}
		_max_scroll_offset = 0.0
		for placement in json_layout.get("placements", []):
			rect_by_id[int(placement.id)] = _rect(placement.get("rect", {}))
			parent_by_id[int(placement.id)] = placement.get("parent")
		for placement in json_layout.get("placements", []):
			var cursor: Variant = placement.get("parent")
			while cursor != null:
				if int(cursor) == int(_scroll_element.name.trim_prefix("Element")):
					var item_rect: Rect2 = rect_by_id[int(placement.id)]
					_max_scroll_offset = maxf(_max_scroll_offset, item_rect.end.y - _scroll_element.get_meta("figma_origin").y)
					break
				cursor = parent_by_id.get(int(cursor))
		var content_height := maxf(_scroll_element.size.y, _max_scroll_offset)
		var viewport_height := 938.5
		_max_scroll_offset = maxf(0.0, content_height - viewport_height)
		var viewport := ScrollContainer.new()
		viewport.name = "ItemScroll"
		viewport.position = Vector2(_scroll_element.position.x, 187.8)
		viewport.size = Vector2(_scroll_element.size.x, viewport_height)
		viewport.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		viewport.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		viewport.mouse_filter = Control.MOUSE_FILTER_STOP
		var scroll_parent := _scroll_element.get_parent()
		scroll_parent.add_child(viewport)
		scroll_parent.move_child(viewport, _scroll_element.get_index())
		scroll_parent.remove_child(_scroll_element)
		viewport.add_child(_scroll_element)
		_scroll_element.position = Vector2.ZERO
		_scroll_element.custom_minimum_size = Vector2(viewport.size.x - 16.0, content_height)
		_scroll_element.clip_contents = false
		_native_scroll = viewport
	_fit_layout()
	if _modal_element != null and not Engine.is_editor_hint():
		layout_root.modulate.a = 0.0
		layout_root.scale = Vector2.ONE * _layout_factor * 0.97
		var opening := create_tween().set_parallel(true)
		opening.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		opening.tween_property(layout_root, "modulate:a", 1.0, TRANSITION_TIME)
		opening.tween_property(layout_root, "scale", Vector2.ONE * _layout_factor, TRANSITION_TIME)

func _find_element_by_name(prefix: String) -> Control:
	for value in elements.values():
		var control := value as Control
		if control != null and str(control.get_meta("figma_name", "")).begins_with(prefix):
			return control
	return null

func _input(event: InputEvent) -> void:
	if _native_scroll != null:
		return
	if _closing:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _scrollbar_thumb != null and _scrollbar_thumb.get_global_rect().grow(12.0).has_point(event.position):
			_scrollbar_drag = true
			get_viewport().set_input_as_handled()
		elif not event.pressed and _scrollbar_drag:
			_scrollbar_drag = false
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and _scrollbar_drag:
		_scrollbar_to(event.position.y)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _scroll_element != null and _scroll_element.get_global_rect().has_point(event.position):
			_scroll_by(90.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -90.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_last_touch_position = event.position
			_touch_scrolling = _scroll_element != null and _scroll_element.get_global_rect().has_point(event.position)
		elif _last_touch_position != Vector2.ZERO:
			_last_touch_position = Vector2.ZERO
			_touch_scrolling = false
		if _touch_scrolling:
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _last_touch_position != Vector2.ZERO and _touch_scrolling:
		_scroll_by(_last_touch_position.y - event.position.y)
		_last_touch_position = event.position
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if _closing:
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _modal_element != null and not _modal_element.get_global_rect().has_point(event.position):
			close_modal()
			accept_event()

func _scroll_by(amount: float) -> void:
	if _scroll_element == null:
		return
	var previous := _scroll_offset
	_scroll_offset = clampf(_scroll_offset + amount, 0.0, _max_scroll_offset)
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scroll_tween.tween_method(_apply_scroll_offset, previous, _scroll_offset, 0.12)

func _create_scrollbar() -> void:
	_scrollbar_thumb = null
	if _max_scroll_offset <= 0.0:
		return
	var track := ColorRect.new()
	track.color = Design.BACKGROUND
	track.position = Vector2(_scroll_element.size.x - 12.0, 0.0)
	track.size = Vector2(10.0, _scroll_element.size.y)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_element.add_child(track)
	_scrollbar_thumb = ColorRect.new()
	_scrollbar_thumb.color = Design.GOLD
	_scrollbar_thumb.size = Vector2(10.0, maxf(35.0, track.size.y * track.size.y / (track.size.y + _max_scroll_offset)))
	_scrollbar_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_scrollbar_thumb)

func _scrollbar_to(global_y: float) -> void:
	if _scrollbar_thumb == null:
		return
	var track := _scrollbar_thumb.get_parent() as Control
	var available := track.size.y - _scrollbar_thumb.size.y
	if available <= 0.0:
		return
	var local_y := (global_y - track.get_global_rect().position.y) / maxf(_layout_factor, 0.001)
	_scroll_offset = clampf((local_y - _scrollbar_thumb.size.y * 0.5) / available, 0.0, 1.0) * _max_scroll_offset
	_apply_scroll_offset(_scroll_offset)

func _apply_scroll_offset(offset: float) -> void:
	if _scroll_element == null:
		return
	for child in _scroll_element.get_children():
		if child is Control and _scroll_child_positions.has(child.get_instance_id()):
			child.position = _scroll_child_positions[child.get_instance_id()] - Vector2(0.0, offset)
	if _scrollbar_thumb != null and _max_scroll_offset > 0.0:
		var track := _scrollbar_thumb.get_parent() as Control
		_scrollbar_thumb.position.y = (track.size.y - _scrollbar_thumb.size.y) * offset / _max_scroll_offset

func close_modal() -> void:
	if _closing:
		return
	_closing = true
	var closing := create_tween().set_parallel(true)
	closing.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	closing.tween_property(layout_root, "modulate:a", 0.0, TRANSITION_TIME)
	closing.tween_property(layout_root, "scale", Vector2.ONE * _layout_factor * 0.97, TRANSITION_TIME)
	closing.finished.connect(func() -> void:
		close_requested.emit()
	)

func _fit_layout() -> void:
	if not is_instance_valid(layout_root):
		return
	var factor := minf(size.x / 1080.0, size.y / 1920.0)
	_layout_factor = factor
	layout_root.scale = Vector2.ONE * factor
	layout_root.position = (size - Vector2(1080, 1920) * factor) * 0.5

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
		if str(data.get("style", {}).get("imageRendering", "")) == "pixelated" or "/icons/" in str(data.get("asset", "")) or "/materials/" in str(data.get("asset", "")):
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.texture = _texture(str(data.get("asset", "")))
		control = image
	else:
		var panel := Panel.new()
		var panel_style := _style(data.get("style", {}), rect.size)
		# Only broad rectangular surfaces: preserve rarity colors and atlas geometry.
		if rect.size.x >= 650 and rect.size.y >= 100 and panel_style.bg_color.a >= 0.95 and panel_style.border_width_top > 0 and panel_style.corner_radius_top_left > 0:
			panel_style = Design.rpg_surface(Design.SURFACE, panel_style.border_color, panel_style.corner_radius_top_left)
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
	var text_left := line.position.x
	var text_right := line.end.x
	var text_bottom := line.end.y
	for line_data in lines:
		var current := _rect(line_data)
		text_left = minf(text_left, current.position.x)
		text_right = maxf(text_right, current.end.x)
		text_bottom = maxf(text_bottom, current.end.y)
	label.position = Vector2(text_left, line.position.y) - parent.get_meta("figma_origin", Vector2.ZERO)
	if str(parent.get_meta("figma_name", "")) == "dt":
		for sibling in parent.get_children():
			if sibling is Control and str(sibling.get_meta("figma_name", "")).begins_with("item-tier"):
				label.position.x += 8.0
				break
	label.size = Vector2(maxf(text_right - text_left + 8.0, 1.0), maxf(text_bottom - line.position.y + 4.0, 1.0))
	if style.get("textAlign", "") == "right":
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	elif style.get("textAlign", "") == "center":
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if lines.size() > 1:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var value := str(data.get("text", ""))
	label.text = value.to_upper() if style.get("textTransform") == "uppercase" else value
	var warning := (estado == 11 and value == "Nível requerido") or (estado == 12 and value == "Classes compatíveis")
	if warning:
		label.text = "Nível insuficiente" if estado == 11 else "Classe incompatível"
		label.size.x += 100.0
	label.set_meta("figma_text", value)
	var font := FontVariation.new()
	font.base_font = exo_reference if str(style.get("fontFamily", "")).contains("Exo 2") else nunito_reference
	font.variation_opentype = {2003265652: _number(style.get("fontWeight", "750"))}
	font.spacing_glyph = roundi(_number(style.get("letterSpacing", "0")))
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", maxi(1, roundi(_number(style.get("fontSize", "24")))))
	label.add_theme_color_override("font_color", _color(str(style.get("color", "rgb(255,255,255)"))))
	if warning:
		label.add_theme_color_override("font_color", Color("ffb7be"))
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
	if css.begins_with("color(srgb "):
		var body := css.trim_prefix("color(srgb ").trim_suffix(")").replace(" / ", " ")
		var values := body.split(" ", false)
		if values.size() >= 3:
			return Color(float(values[0]), float(values[1]), float(values[2]), float(values[3]) if values.size() > 3 else 1.0)
	if not css.contains("rgb"):
		return Color.TRANSPARENT
	var color_part := css.substr(css.find("rgb"))
	var parts := color_part.get_slice("(", 1).get_slice(")", 0).split(",")
	if parts.size() < 3:
		return Color.TRANSPARENT
	return Color(float(parts[0]) / 255.0, float(parts[1]) / 255.0, float(parts[2]) / 255.0, float(parts[3]) if parts.size() > 3 else 1.0)

func _rect(value: Dictionary) -> Rect2:
	return Rect2(float(value.get("x", 0)), float(value.get("y", 0)), float(value.get("width", 0)), float(value.get("height", 0)))

func _texture(asset: String) -> Texture2D:
	if not asset_map.has(asset):
		return null
	if textures.has(asset):
		return textures[asset]
	var path: String = asset_map[asset]
	var image := Image.new()
	if path.ends_with(".svg"):
		if image.load_svg_from_string(FileAccess.get_file_as_string(path)) != OK:
			push_error("Falha ao carregar: " + path)
			return null
	else:
		image = Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	var result := ImageTexture.create_from_image(image)
	textures[asset] = result
	return result
