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
	NodePath("../Conteudo/Minha_Equipe/Equipe_Tigran"),
	NodePath("../Conteudo/Minha_Equipe/Equipe_Fyra"),
]

const HP_BAR_MAX := 1200.0
const ATTACK_BAR_MAX := 150.0
const DEFENSE_BAR_MAX := 70.0
const ADD_COLOR := Color(1.0, 0.88, 0.67, 1.0)
const FULL_COLOR := Color(0.63, 0.60, 0.69, 1.0)
const ACTIVE_COLOR := Color(0.78, 0.93, 0.74, 1.0)

var _roster: Node
var _portrait_nodes: Dictionary = {}
var _pressed_targets: Dictionary = {}
var _action_button: Control
var _action_background: TextureRect
var _action_icon: TextureRect
var _action_label: Label

func _ready() -> void:
	_roster = get_node("/root/HeroRoster")
	_action_button = get_node("../Conteudo/Atributos/Na_Equipe") as Control
	_action_background = _action_button.get_node("heroes_action_active") as TextureRect
	_action_icon = _action_button.get_node("heroes_check") as TextureRect
	_action_label = _action_button.get_node("Na_equipe") as Label

	for hero_id in HERO_IDS:
		var portrait_name: String = PORTRAIT_NAMES[hero_id]
		_portrait_nodes[hero_id] = get_node("../Conteudo/Escolha_Seu_Heroi/%s" % portrait_name) as Control

	_roster.selected_hero_changed.connect(_on_selected_hero_changed)
	_roster.team_changed.connect(_on_team_changed)
	_refresh_all()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		_pressed_targets[pointer_id] = _target_at(point)
		return
	if not _pressed_targets.has(pointer_id):
		return

	var target: Dictionary = _pressed_targets[pointer_id]
	_pressed_targets.erase(pointer_id)
	if target.is_empty() or not _target_contains(target, point):
		return

	match StringName(target.get("kind", &"")):
		&"hero":
			_select_hero_if_needed(StringName(target.get("id", &"")))
		&"team_slot":
			_select_team_slot(target)
		&"action":
			_apply_action()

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

	var focus := get_node("../Conteudo/Destaque")
	var focus_portrait := focus.get_node("Santuario/placeholder_tigran") as TextureRect
	focus_portrait.texture = _portrait_texture(hero_id)
	(focus.get_node("Identidade/Tigran") as Label).text = profile.display_name.to_upper()
	(focus.get_node("Identidade/Guerreiro") as Label).text = profile.hero_class.to_upper()
	(focus.get_node("Identidade/Nivel_1") as Label).text = "NÍVEL %d" % profile.level

	var attributes := get_node("../Conteudo/Atributos")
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
	var count_label := get_node("../Conteudo/Minha_Equipe/Ocupacao/2_2") as Label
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
	var fill := get_node("../Conteudo/Atributos/%s" % relative_path) as TextureRect
	var bar := fill.get_parent() as Control
	fill.offset_left = 0.0
	fill.offset_right = bar.size.x * clampf(value / maximum, 0.0, 1.0)

func _portrait_texture(hero_id: StringName) -> Texture2D:
	return load("res://characters/placeholder_%s.svg" % String(hero_id)) as Texture2D
