extends Node

const HERO_IDS: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const PORTRAIT_NAMES := {
	&"tigran": "Retrato_Tigran",
	&"fyra": "Retrato_Fyra",
	&"luma": "Retrato_Luma",
	&"brutus": "Retrato_Brutus",
	&"niko": "Retrato_Niko",
}
const SELECTED_FRAME = preload("res://ui/heroes_portrait_selected.svg")
const AVAILABLE_FRAME = preload("res://ui/heroes_portrait_available.svg")
const LOCKED_FRAME = preload("res://ui/heroes_portrait_locked.svg")
const LOCKED_PLACEHOLDER_MODULATE := Color(1.0, 1.0, 1.0, 0.45)
const ACTION_ACTIVE = preload("res://ui/heroes_action_active.svg")
const ACTION_ADD = preload("res://ui/heroes_action_add.svg")
const CHECK_ICON = preload("res://icons/heroes_check.svg")
const PLUS_ICON = preload("res://icons/heroes_plus.svg")
const TEAM_SLOT_PATHS: Array[NodePath] = [
	NodePath("../Conteudo/HeroScroll/ScrollContent/Minha_Equipe/Equipe_Tigran"),
	NodePath("../Conteudo/HeroScroll/ScrollContent/Minha_Equipe/Equipe_Fyra"),
]

const HP_BAR_MAX := 1200.0
const ATTACK_BAR_MAX := 150.0
const DEFENSE_BAR_MAX := 70.0
const ADD_COLOR := Color(1.0, 0.88, 0.67, 1.0)
const FULL_COLOR := Color(0.63, 0.60, 0.69, 1.0)
const ACTIVE_COLOR := Color(0.78, 0.93, 0.74, 1.0)
const SCROLL_TRACK_TEXTURE = preload("res://Beastbound_UI_Export/Components/beastbound/scrollbars/track.svg")
const SCROLL_THUMB_TEXTURE = preload("res://Beastbound_UI_Export/Components/beastbound/scrollbars/thumb.svg")
const EMPTY_SLOT_TEXTURE = preload("res://Beastbound_UI_Export/Components/beastbound/equipment/slot_unequipped.svg")
const EQUIPMENT_SLOT_ICONS := {
	"Capacete": "res://inventory_ui/Components/beastbound/equipment/icons/helmet.svg",
	"Calça": "res://inventory_ui/Components/beastbound/equipment/icons/pants.svg",
	"Anel": "res://inventory_ui/Components/beastbound/equipment/icons/ring.svg",
	"Armadura": "res://inventory_ui/Components/beastbound/equipment/icons/armor.svg",
	"Bota": "res://inventory_ui/Components/beastbound/equipment/icons/boots.svg",
	"Amuleto": "res://inventory_ui/Components/beastbound/equipment/icons/amulet.svg",
}
const SCROLL_TOP := 356.0
const SCROLL_VIEW_HEIGHT := 1220.0
const SCROLL_CONTENT_HEIGHT := 1405.0
const PANEL_WIDTH := 980.0
const NUNITO_BOLD = preload("res://fonts/typography_test/Nunito-Bold.ttf")
const NUNITO_EXTRA_BOLD = preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const EXO_VARIABLE = preload("res://Beastbound_UI_Export/Components/beastbound/fonts/Exo2.ttf")

var _roster: Node
var _portrait_nodes: Dictionary = {}
var _pressed_targets: Dictionary = {}
var _action_button: Control
var _action_background: TextureRect
var _action_icon: TextureRect
var _action_label: Label
var _scroll_container: ScrollContainer
var _scroll_thumb: TextureRect
var _scroll_track: TextureRect
var _scroll_drag_id := ""
var _scroll_drag_y := 0.0
var _pointer_dragged := false

func _ready() -> void:
	_build_scroll_layout()
	_roster = get_node("/root/HeroRoster")
	_action_button = get_node("../Conteudo/HeroScroll/ScrollContent/Atributos/Na_Equipe") as Control
	_action_background = _action_button.get_node("heroes_action_active") as TextureRect
	_action_icon = _action_button.get_node("heroes_check") as TextureRect
	_action_label = _action_button.get_node("Na_equipe") as Label

	for hero_id in HERO_IDS:
		var portrait_name: String = PORTRAIT_NAMES[hero_id]
		_portrait_nodes[hero_id] = get_node("../Conteudo/Escolha_Seu_Heroi/%s" % portrait_name) as Control

	_roster.selected_hero_changed.connect(_on_selected_hero_changed)
	_roster.team_changed.connect(_on_team_changed)
	_scroll_container.get_v_scroll_bar().value_changed.connect(_update_scroll_thumb)
	_scroll_container.resized.connect(_update_scroll_thumb)
	_refresh_all()
	_update_scroll_thumb()

func _build_scroll_layout() -> void:
	var content := get_node("../Conteudo") as Control
	_scroll_container = ScrollContainer.new()
	_scroll_container.name = "HeroScroll"
	_scroll_container.position = Vector2(0.0, SCROLL_TOP)
	_scroll_container.size = Vector2(1080.0, SCROLL_VIEW_HEIGHT)
	_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll_container.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(_scroll_container)
	var scroll_content := Control.new()
	scroll_content.name = "ScrollContent"
	scroll_content.custom_minimum_size = Vector2(1080.0, SCROLL_CONTENT_HEIGHT)
	scroll_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll_container.add_child(scroll_content)
	for node_name in ["Destaque", "Atributos", "Minha_Equipe"]:
		var section := content.get_node(node_name) as Control
		content.remove_child(section)
		scroll_content.add_child(section)
		section.position = Vector2(37.8, 0.0)
		section.size.x = PANEL_WIDTH
	content.move_child(_scroll_container, content.get_node("Titulo").get_index() + 1)
	var focus := scroll_content.get_node("Destaque") as Control
	focus.position = Vector2(37.8, 0.0)
	focus.size = Vector2(PANEL_WIDTH, 893.0)
	_resize_texture(focus.get_node("heroes_focus_panel") as TextureRect, focus.size)
	var sanctuary := focus.get_node("Santuario") as Control
	sanctuary.position = Vector2(8.0, 100.0)
	sanctuary.size = Vector2(964.0, 562.0)
	for child_name in ["heroes_sanctuary", "heroes_sanctuary_trim"]:
		_resize_texture(sanctuary.get_node(child_name) as TextureRect, sanctuary.size)
	var selection_chip := sanctuary.get_node("Selecionado") as Control
	selection_chip.position = Vector2(340.0, 20.0)
	var hero_sprite := sanctuary.get_node("placeholder_tigran") as TextureRect
	hero_sprite.position = Vector2(305.0, 90.0)
	hero_sprite.size = Vector2(354.0, 354.0)
	var shadow := sanctuary.get_node("sprite_shadow") as TextureRect
	shadow.position = Vector2(293.0, 430.0)
	shadow.size = Vector2(378.0, 95.0)
	var identity := focus.get_node("Identidade") as Control
	identity.position = Vector2(8.0, 662.0)
	identity.size = Vector2(964.0, 225.0)
	var name_label := identity.get_node("Tigran") as Label
	name_label.position = Vector2(0.0, 0.0)
	name_label.size = Vector2(964.0, 66.0)
	var name_font := FontVariation.new()
	name_font.base_font = EXO_VARIABLE
	name_font.variation_opentype = {2003265652: 800}
	name_font.spacing_glyph = 2
	name_label.add_theme_font_override("font", name_font)
	name_label.add_theme_font_size_override("font_size", 59)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var class_label := identity.get_node("Guerreiro") as Label
	class_label.position = Vector2(270.0, 78.0)
	class_label.size = Vector2(215.0, 33.0)
	(identity.get_node("heroes_diamond") as TextureRect).position = Vector2(490.0, 85.0)
	var level_label := identity.get_node("Nivel_1") as Label
	level_label.position = Vector2(520.0, 78.0)
	level_label.size = Vector2(420.0, 34.0)
	var details := identity.get_node("Ver_Detalhes") as Control
	details.position = Vector2(63.0, 119.0)
	details.size = Vector2(410.0, 88.0)
	_resize_action(details, details.size)
	_build_focus_header(focus)
	_build_equipment_slots(sanctuary)
	_build_skills_button(identity)
	var roster := content.get_node("Escolha_Seu_Heroi") as Control
	roster.position = Vector2(37.8, 122.6)
	roster.size = Vector2(PANEL_WIDTH, 214.6)
	for hero_id in HERO_IDS:
		var card := roster.get_node(PORTRAIT_NAMES[hero_id]) as Control
		card.scale.y = 0.888
	var attributes := scroll_content.get_node("Atributos") as Control
	attributes.position = Vector2(37.8, 910.0)
	attributes.size = Vector2(PANEL_WIDTH, 238.0)
	_resize_texture(attributes.get_node("heroes_small_panel") as TextureRect, attributes.size)
	for index in 3:
		var stat := attributes.get_node(["HP", "Ataque", "Defesa"][index]) as Control
		stat.position.x = 29.0 + 307.0 * index
		stat.scale.x = 0.97
	var xp_icon := TextureRect.new()
	xp_icon.texture = load("res://resources/icon_experience.svg") as Texture2D
	xp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	xp_icon.position = Vector2(720.0, 18.0)
	xp_icon.size = Vector2(27.0, 27.0)
	attributes.add_child(xp_icon)
	var xp_label := _new_label("Experiência", 27, Color(0.898, 0.792, 0.91), NUNITO_BOLD)
	xp_label.name = "ExperienceLabel"
	xp_label.position = Vector2(750.0, 15.0)
	xp_label.size = Vector2(200.0, 36.0)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	attributes.add_child(xp_label)
	var team_action := attributes.get_node("Na_Equipe") as Control
	team_action.position = Vector2(29.0, 145.0)
	team_action.size = Vector2(922.0, 78.0)
	for action_child in team_action.get_children():
		if action_child is Control:
			var action_control := action_child as Control
			if action_control is TextureRect:
				if action_control.name == "heroes_action_active":
					action_control.position = Vector2.ZERO
					action_control.size = team_action.size
				else:
					action_control.position = Vector2(330.0, 18.0)
					action_control.size = Vector2(42.0, 42.0)
			elif action_control is Label:
				action_control.position = Vector2(385.0, 21.0)
				action_control.size = Vector2(360.0, 36.0)
	var team := scroll_content.get_node("Minha_Equipe") as Control
	team.position = Vector2(37.8, 1165.0)
	team.size = Vector2(PANEL_WIDTH, 240.0)
	_resize_texture(team.get_node("heroes_small_panel") as TextureRect, team.size)
	(team.get_node("Ocupacao") as Control).position.x = 693.0
	for team_slot_name in ["Equipe_Tigran", "Equipe_Fyra"]:
		(team.get_node(team_slot_name) as Control).position.y = 95.0
	(team.get_node("Equipe_Fyra") as Control).position.x = 486.0
	var nav_label := content.get_node_or_null("../Navegacao/Aba_Equipamentos/Equipamentos") as Label
	if nav_label != null:
		nav_label.text = "Inventário"
	_build_custom_scrollbar(content)
	call_deferred("_update_scroll_thumb")

func _resize_texture(texture_rect: TextureRect, target_size: Vector2) -> void:
	texture_rect.position = Vector2.ZERO
	texture_rect.size = target_size

func _resize_action(action: Control, target_size: Vector2) -> void:
	action.size = target_size
	for child in action.get_children():
		if child is Control:
			var control := child as Control
			if control.name == "heroes_details":
				control.position = Vector2(28.0, 23.0)
				control.size = Vector2(42.0, 42.0)
			elif control is TextureRect:
				control.position = Vector2.ZERO
				control.size = target_size
			elif control is Label:
				control.position = Vector2(82.0, 25.0)
				control.size = Vector2(target_size.x - 98.0, 38.0)

func _build_focus_header(focus: Control) -> void:
	var heading := _new_label("PERSONAGEM E EQUIPAMENTOS", 28, Color(1.0, 0.84, 0.62), NUNITO_EXTRA_BOLD)
	var heading_font := FontVariation.new()
	heading_font.base_font = NUNITO_EXTRA_BOLD
	heading_font.spacing_glyph = 2
	heading.add_theme_font_override("font", heading_font)
	heading.position = Vector2(27.0, 12.0)
	heading.size = Vector2(590.0, 40.0)
	focus.add_child(heading)
	var subtitle := _new_label("Seis slots por herói", 23, Color(0.77, 0.68, 0.80), NUNITO_BOLD)
	subtitle.position = Vector2(27.0, 48.0)
	subtitle.size = Vector2(360.0, 34.0)
	focus.add_child(subtitle)
	var equipment_action := _make_action_button("Ver equipamentos", "res://Beastbound_UI_Export/Components/beastbound/icons/heroes_details.svg")
	(equipment_action.get_child(1) as Control).visible = false
	var equipment_label := equipment_action.get_child(2) as Label
	equipment_label.position = Vector2(8.0, 18.0)
	equipment_label.size = Vector2(276.0, 38.0)
	equipment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equipment_label.add_theme_font_size_override("font_size", 23)
	equipment_action.position = Vector2(670.0, 17.0)
	equipment_action.size = Vector2(292.0, 74.0)
	focus.add_child(equipment_action)

func _build_equipment_slots(sanctuary: Control) -> void:
	var slots := [
		{"name": "Capacete", "position": Vector2(16.0, 52.0)},
		{"name": "Calça", "position": Vector2(16.0, 208.0)},
		{"name": "Anel", "position": Vector2(16.0, 364.0)},
		{"name": "Armadura", "position": Vector2(704.0, 52.0)},
		{"name": "Bota", "position": Vector2(704.0, 208.0)},
		{"name": "Amuleto", "position": Vector2(704.0, 364.0)},
	]
	for slot_variant in slots:
		var slot: Dictionary = slot_variant
		var panel := Control.new()
		panel.name = "Slot_%s" % String(slot["name"]).replace(" ", "_")
		panel.position = slot["position"]
		panel.size = Vector2(244.0, 145.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var background := TextureRect.new()
		background.texture = EMPTY_SLOT_TEXTURE
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background.stretch_mode = TextureRect.STRETCH_SCALE
		panel.add_child(background)
		var icon := TextureRect.new()
		icon.texture = load(EQUIPMENT_SLOT_ICONS[String(slot["name"])]) as Texture2D
		icon.position = Vector2(88.5, 5.0)
		icon.size = Vector2(67.0, 67.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(icon)
		var slot_font := FontVariation.new()
		slot_font.base_font = EXO_VARIABLE
		slot_font.variation_opentype = {2003265652: 800}
		var title := _new_label(String(slot["name"]), 30, Color(0.973, 0.89, 0.925), slot_font)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.position = Vector2(16.0, 72.0)
		title.size = Vector2(212.0, 30.0)
		panel.add_child(title)
		var status := _new_label("Vazio · Escolher", 24, Color(0.808, 0.722, 0.839), NUNITO_EXTRA_BOLD)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.position = Vector2(16.0, 103.0)
		status.size = Vector2(212.0, 27.0)
		panel.add_child(status)
		sanctuary.add_child(panel)

func _build_skills_button(identity: Control) -> void:
	var button := _make_action_button("HABILIDADES", "res://Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tree.svg")
	button.name = "SkillsVisualOnly"
	button.position = Vector2(490.3, 119.0)
	button.size = Vector2(410.0, 88.0)
	identity.add_child(button)

func _make_action_button(label_text: String, icon_path: String) -> Control:
	var button := Control.new()
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := TextureRect.new()
	background.texture = load("res://ui/heroes_action_details.svg") as Texture2D
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	button.add_child(background)
	var icon := TextureRect.new()
	icon.texture = load(icon_path) as Texture2D
	icon.position = Vector2(38.0, 20.0)
	icon.size = Vector2(47.5, 47.5)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(icon)
	var label := _new_label(label_text, 29, Color(1.0, 0.88, 0.69), NUNITO_EXTRA_BOLD)
	var action_font := FontVariation.new()
	action_font.base_font = NUNITO_EXTRA_BOLD
	action_font.spacing_glyph = 3
	label.add_theme_font_override("font", action_font)
	label.position = Vector2(98.0, 25.0)
	label.size = Vector2(294.0, 38.0)
	button.add_child(label)
	return button

func _new_label(label_text: String, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _build_custom_scrollbar(parent: Control) -> void:
	_scroll_track = TextureRect.new()
	_scroll_track.name = "HeroScrollTrack"
	_scroll_track.texture = SCROLL_TRACK_TEXTURE
	_scroll_track.position = Vector2(1028.0, SCROLL_TOP)
	_scroll_track.size = Vector2(12.0, SCROLL_VIEW_HEIGHT)
	_scroll_track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scroll_track.stretch_mode = TextureRect.STRETCH_SCALE
	_scroll_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_track.z_index = 5
	parent.add_child(_scroll_track)
	_scroll_thumb = TextureRect.new()
	_scroll_thumb.name = "HeroScrollThumb"
	_scroll_thumb.texture = SCROLL_THUMB_TEXTURE
	_scroll_thumb.position = _scroll_track.position
	_scroll_thumb.size = Vector2(10.0, SCROLL_VIEW_HEIGHT)
	_scroll_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scroll_thumb.stretch_mode = TextureRect.STRETCH_SCALE
	_scroll_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_thumb.z_index = 6
	parent.add_child(_scroll_thumb)

func _update_scroll_thumb(_value: float = 0.0) -> void:
	if not is_instance_valid(_scroll_container) or not is_instance_valid(_scroll_thumb):
		return
	var bar := _scroll_container.get_v_scroll_bar()
	var max_scroll := maxf(0.0, bar.max_value - bar.page)
	_scroll_track.visible = max_scroll > 0.0
	_scroll_thumb.visible = max_scroll > 0.0
	if max_scroll <= 0.0:
		return
	var thumb_height := maxf(90.0, SCROLL_VIEW_HEIGHT * bar.page / bar.max_value)
	var thumb_range := SCROLL_VIEW_HEIGHT - thumb_height
	_scroll_thumb.size.y = thumb_height
	_scroll_thumb.position.y = SCROLL_TOP + thumb_range * _scroll_container.scroll_vertical / max_scroll

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _scroll_container.get_global_rect().has_point(event.position):
			_scroll_drag_id = "mouse"
			_scroll_drag_y = event.position.y
			_pointer_dragged = false
		elif not event.pressed and _scroll_drag_id == "mouse":
			_scroll_drag_id = ""
		elif event.pressed:
			_scroll_drag_id = ""
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventMouseMotion and _scroll_drag_id == "mouse":
		_drag_scroll(event.position.y)
	elif event is InputEventMouseButton and event.pressed and _scroll_container.get_global_rect().has_point(event.position):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_container.scroll_vertical = maxi(0, _scroll_container.scroll_vertical - 90)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_container.scroll_vertical += 90
	elif event is InputEventScreenTouch:
		if event.pressed and _scroll_container.get_global_rect().has_point(event.position):
			_scroll_drag_id = "touch_%d" % event.index
			_scroll_drag_y = event.position.y
			_pointer_dragged = false
		elif not event.pressed and _scroll_drag_id == "touch_%d" % event.index:
			_scroll_drag_id = ""
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag and _scroll_drag_id == "touch_%d" % event.index:
		_drag_scroll(event.position.y)

func _drag_scroll(pointer_y: float) -> void:
	var delta_y := pointer_y - _scroll_drag_y
	if absf(delta_y) > 1.0:
		_pointer_dragged = _pointer_dragged or absf(pointer_y - _scroll_drag_y) > 12.0
		var bar := _scroll_container.get_v_scroll_bar()
		_scroll_container.scroll_vertical = clampi(
			_scroll_container.scroll_vertical - roundi(delta_y),
			0,
			maxi(0, int(bar.max_value - bar.page))
		)
	_scroll_drag_y = pointer_y
	if _pointer_dragged:
		for target: Dictionary in _pressed_targets.values():
			if target.get("kind") == &"details":
				_details_press_feedback(target.get("node"), false)
		_pressed_targets.clear()
		get_viewport().set_input_as_handled()

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		_pointer_dragged = false
		_pressed_targets[pointer_id] = _target_at(point)
		if _pressed_targets[pointer_id].get("kind") == &"details":
			_details_press_feedback(_pressed_targets[pointer_id].get("node"), true)
		return
	if not _pressed_targets.has(pointer_id):
		return

	var target: Dictionary = _pressed_targets[pointer_id]
	_pressed_targets.erase(pointer_id)
	if target.get("kind") == &"details":
		_details_press_feedback(target.get("node"), false)
	if _pointer_dragged or target.is_empty() or not _target_contains(target, point):
		return

	match StringName(target.get("kind", &"")):
		&"hero":
			_select_hero_if_needed(StringName(target.get("id", &"")))
		&"team_slot":
			_select_team_slot(target)
		&"action":
			_apply_action()
		&"details":
			_open_details()
		&"skills":
			_open_skills()

var _details_feedback_tween: Tween
func _details_press_feedback(target: Control, pressed: bool) -> void:
	if not is_instance_valid(target):
		return
	if _details_feedback_tween != null and _details_feedback_tween.is_valid():
		_details_feedback_tween.kill()
	target.pivot_offset = target.size * 0.5
	_details_feedback_tween = create_tween().bind_node(target)
	_details_feedback_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_details_feedback_tween.tween_property(target, "scale", Vector2(0.97, 0.97) if pressed else Vector2.ONE, 0.07 if pressed else 0.13)

func _select_hero_if_needed(hero_id: StringName) -> void:
	if hero_id == _roster.call("get_selected_hero_id"):
		return
	_roster.call("select_hero", hero_id)

func _select_team_slot(target: Dictionary) -> void:
	var slot_index := int(target.get("slot_index", -1))
	var team_ids: Array = _roster.call("get_team_ids")
	if slot_index < 0 or slot_index >= team_ids.size():
		return

	var hero_id: StringName = StringName(target.get("id", &""))
	if team_ids[slot_index] != hero_id:
		return
	_select_hero_if_needed(hero_id)

func _target_at(point: Vector2) -> Dictionary:
	var details := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/Ver_Detalhes") as Control
	if _scroll_container.get_global_rect().has_point(point) and details.get_global_rect().has_point(point):
		return {"kind": &"details", "node": details}
	var skills := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/SkillsVisualOnly") as Control
	if _scroll_container.get_global_rect().has_point(point) and skills.get_global_rect().has_point(point):
		return {"kind": &"skills", "node": skills}
	for hero_id in HERO_IDS:
		var portrait := _portrait_nodes[hero_id] as Control
		if portrait.get_global_rect().has_point(point):
			return {"kind": &"hero", "id": hero_id, "node": portrait}

	var team_ids: Array = _roster.call("get_team_ids")
	for slot_index in range(mini(TEAM_SLOT_PATHS.size(), team_ids.size())):
		var slot := get_node(TEAM_SLOT_PATHS[slot_index]) as Control
		if slot.get_global_rect().has_point(point):
			return {
				"kind": &"team_slot",
				"id": team_ids[slot_index],
				"slot_index": slot_index,
				"node": slot,
			}

	if _action_button.get_global_rect().has_point(point):
		return {"kind": &"action", "node": _action_button}
	return {}

func _open_details() -> void:
	var shell := get_tree().current_scene
	if shell == null or shell.get_node_or_null("HeroDetailsModal") != null:
		return
	var modal := (load("res://scenes/hero_details/hero_details.tscn") as PackedScene).instantiate() as Control
	modal.name = "HeroDetailsModal"
	modal.z_index = 100
	set_process_input(false)
	modal.tree_exiting.connect(func() -> void: if is_instance_valid(self): set_process_input(true))
	shell.add_child(modal)

func _open_skills() -> void:
	var shell := get_tree().current_scene
	if shell == null or shell.get_node_or_null("SkillTreePreview") != null:
		return
	var preview := (load("res://skill_tree_ui/skill_tree_preview.tscn") as PackedScene).instantiate() as Control
	preview.name = "SkillTreePreview"
	preview.z_index = 100
	set_process_input(false)
	preview.tree_exiting.connect(func() -> void: if is_instance_valid(self): set_process_input(true))
	shell.add_child(preview)

func _target_contains(target: Dictionary, point: Vector2) -> bool:
	var target_node := target.get("node") as Control
	return is_instance_valid(target_node) and target_node.get_global_rect().has_point(point)

func _apply_action() -> void:
	var hero_id: StringName = _roster.call("get_selected_hero_id")
	match _roster.call("get_action_state", hero_id):
		&"in_team":
			_roster.call("remove_from_team", hero_id)
		&"add":
			_roster.call("add_to_team", hero_id)

func _on_selected_hero_changed(_hero_id: StringName) -> void:
	_refresh_all()

func _on_team_changed() -> void:
	_refresh_team()
	_refresh_action_state()

func _refresh_all() -> void:
	_refresh_selection()
	_refresh_team()
	_refresh_action_state()

func _refresh_selection() -> void:
	var hero_id: StringName = _roster.call("get_selected_hero_id")
	var profile := _roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return

	var focus := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque")
	var focus_portrait := focus.get_node("Santuario/placeholder_tigran") as TextureRect
	focus_portrait.texture = _portrait_texture(hero_id)
	(focus.get_node("Identidade/Tigran") as Label).text = profile.display_name.to_upper()
	(focus.get_node("Identidade/Guerreiro") as Label).text = profile.hero_class.to_upper()
	(focus.get_node("Identidade/Nivel_1") as Label).text = "NÍVEL %d" % profile.level

	var attributes := get_node("../Conteudo/HeroScroll/ScrollContent/Atributos")
	(attributes.get_node("HP/120") as Label).text = str(profile.max_hp)
	(attributes.get_node("Ataque/24") as Label).text = str(profile.attack)
	(attributes.get_node("Defesa/16") as Label).text = str(profile.defense)
	_set_bar("HP/Barra/bar_hp_fill", profile.max_hp, HP_BAR_MAX)
	_set_bar("Ataque/Barra/heroes_bar_atk_fill", profile.attack, ATTACK_BAR_MAX)
	_set_bar("Defesa/Barra/heroes_bar_def_fill", profile.defense, DEFENSE_BAR_MAX)

	for portrait_id in HERO_IDS:
		var portrait := _portrait_nodes[portrait_id] as Control
		var unlocked: bool = _roster.call("is_unlocked", portrait_id)
		var frame := portrait.get_child(0) as TextureRect
		var lock_icon := portrait.get_node_or_null("heroes_lock") as TextureRect
		if lock_icon != null:
			lock_icon.visible = not unlocked

		var placeholder: TextureRect
		for child in portrait.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				placeholder = child as TextureRect
				break
		if placeholder != null:
			placeholder.modulate = Color.WHITE if unlocked else LOCKED_PLACEHOLDER_MODULATE

		if unlocked:
			frame.texture = SELECTED_FRAME if portrait_id == hero_id else AVAILABLE_FRAME
		else:
			frame.texture = LOCKED_FRAME

func _refresh_team() -> void:
	var team_ids: Array = _roster.call("get_team_ids")
	var count_label := get_node("../Conteudo/HeroScroll/ScrollContent/Minha_Equipe/Ocupacao/2_2") as Label
	count_label.text = "%d/%d" % [team_ids.size(), _roster.call("get_max_team_size")]

	for slot_index in TEAM_SLOT_PATHS.size():
		var slot := get_node(TEAM_SLOT_PATHS[slot_index]) as Control
		var portrait: TextureRect
		for child in slot.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				portrait = child as TextureRect
				break
		var name_label: Label
		for child in slot.get_children():
			if child is Label and child.name != "Ativo":
				name_label = child as Label
				break
		var indicator := slot.get_node("indicator_auto") as TextureRect
		var status := slot.get_node("Ativo") as Label

		if slot_index < team_ids.size():
			var member_id: StringName = team_ids[slot_index]
			var profile := _roster.call("get_profile", member_id) as HeroProfile
			if profile != null:
				portrait.texture = _portrait_texture(member_id)
				portrait.visible = true
				name_label.text = profile.display_name
				name_label.visible = true
				indicator.visible = true
				status.visible = true
		else:
			portrait.visible = false
			name_label.text = ""
			name_label.visible = false
			indicator.visible = false
			status.visible = false

func _refresh_action_state() -> void:
	var hero_id: StringName = _roster.call("get_selected_hero_id")
	var state: StringName = _roster.call("get_action_state", hero_id)
	_action_background.modulate = Color.WHITE
	_action_icon.modulate = Color.WHITE
	match state:
		&"in_team":
			_action_background.texture = ACTION_ACTIVE
			_action_icon.texture = CHECK_ICON
			_action_icon.visible = true
			_action_label.text = "NA EQUIPE"
			_action_label.add_theme_color_override("font_color", ACTIVE_COLOR)
		&"add":
			_action_background.texture = ACTION_ADD
			_action_icon.texture = PLUS_ICON
			_action_icon.visible = true
			_action_label.text = "ADICIONAR À EQUIPE"
			_action_label.add_theme_color_override("font_color", ADD_COLOR)
		&"full":
			_action_background.texture = ACTION_ADD
			_action_background.modulate = FULL_COLOR
			_action_icon.texture = PLUS_ICON
			_action_icon.modulate = FULL_COLOR
			_action_icon.visible = true
			_action_label.text = "EQUIPE CHEIA"
			_action_label.add_theme_color_override("font_color", FULL_COLOR)
		_:
			_action_background.texture = ACTION_ADD
			_action_background.modulate = FULL_COLOR
			_action_icon.visible = false
			_action_label.text = "BLOQUEADO"
			_action_label.add_theme_color_override("font_color", FULL_COLOR)

func _set_bar(relative_path: String, value: float, maximum: float) -> void:
	var fill := get_node("../Conteudo/HeroScroll/ScrollContent/Atributos/%s" % relative_path) as TextureRect
	var bar := fill.get_parent() as Control
	fill.offset_left = 0.0
	fill.offset_right = bar.size.x * clampf(value / maximum, 0.0, 1.0)

func _portrait_texture(hero_id: StringName) -> Texture2D:
	return load("res://characters/placeholder_%s.svg" % String(hero_id)) as Texture2D
