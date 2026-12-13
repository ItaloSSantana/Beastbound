extends Control

## Spotlight guide whose target is a live Control, not a fixed coordinate.
const Design = preload("res://scripts/ui/modern_design.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
var manager: Node
var tutorial_id: StringName
var step_data: Dictionary = {}
var target: Control
var _continue_button: Button
var _welcome_name: LineEdit
var _welcome_avatar: OptionButton
var _welcome_status: Label

func setup(owner_manager: Node, id: StringName, data: Dictionary, target_control: Control) -> void:
	manager = owner_manager
	tutorial_id = id
	step_data = data.duplicate(true)
	target = target_control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_card()
	set_process(true)

func _draw() -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	var bounds := Rect2(target.global_position - global_position, target.size).grow(12.0)
	var safe := bounds.intersection(Rect2(Vector2.ZERO, size))
	var shade := Color(0.015, 0.035, 0.035, 0.76)
	_draw_shade(Rect2(0, 0, size.x, safe.position.y), shade)
	_draw_shade(Rect2(0, safe.end.y, size.x, size.y - safe.end.y), shade)
	_draw_shade(Rect2(0, safe.position.y, safe.position.x, safe.size.y), shade)
	_draw_shade(Rect2(safe.end.x, safe.position.y, size.x - safe.end.x, safe.size.y), shade)
	draw_rect(safe, Design.GOLD, false, 4.0)

func _process(_delta: float) -> void:
	if is_instance_valid(target):
		queue_redraw()

func _build_card() -> void:
	var outer := MarginContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.anchor_left = 0.06
	outer.anchor_right = 0.94
	outer.anchor_top = 1.0
	outer.anchor_bottom = 1.0
	outer.offset_top = -410.0
	outer.offset_bottom = -54.0
	add_child(outer)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", Design.surface(Design.SURFACE, Design.GOLD))
	outer.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title := Label.new()
	title.text = str(step_data.get("title", "Orientação"))
	Type.label(title, Type.FONT_TITLE, 30, Type.GOLD_INK)
	column.add_child(title)
	var body := Label.new()
	body.text = str(step_data.get("body", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.y = 86
	Type.label(body, Type.FONT_BODY, 23, Type.SECONDARY)
	column.add_child(body)
	if tutorial_id == &"first_access" and StringName(step_data.get("id", &"")) == &"welcome":
		_build_welcome_identity(column)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	column.add_child(actions)
	var skip := Button.new()
	skip.text = "PULAR"
	_customize_button(skip)
	skip.pressed.connect(func() -> void:
		if manager != null: manager.call("skip_tutorial")
		queue_free()
	)
	actions.add_child(skip)
	_continue_button = Button.new()
	_continue_button.text = "CONTINUAR"
	_customize_button(_continue_button, true)
	_continue_button.pressed.connect(_continue)
	actions.add_child(_continue_button)
	_continue_button.visible = StringName(step_data.get("completion_event", &"")) == &"tutorial_continue"

func _build_welcome_identity(parent: VBoxContainer) -> void:
	var identity := HBoxContainer.new()
	identity.name = "WelcomeIdentityEditor"
	identity.add_theme_constant_override("separation", 12)
	parent.add_child(identity)
	_welcome_name = LineEdit.new()
	_welcome_name.name = "WelcomePlayerName"
	_welcome_name.placeholder_text = "Seu nome (opcional)"
	_welcome_name.max_length = 24
	_welcome_name.custom_minimum_size = Vector2(0, 58)
	_welcome_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(_welcome_name)
	_welcome_avatar = OptionButton.new()
	_welcome_avatar.name = "WelcomeAvatar"
	_welcome_avatar.custom_minimum_size = Vector2(270, 58)
	var roster := get_node_or_null("/root/HeroRoster")
	var selected_id := StringName("tigran")
	if roster != null and roster.has_method("get_roster"):
		for hero in roster.call("get_roster"):
			if not bool(hero.is_unlocked):
				continue
			_welcome_avatar.add_item(str(hero.display_name))
			_welcome_avatar.set_item_metadata(_welcome_avatar.item_count - 1, String(hero.id))
			if StringName(hero.id) == selected_id:
				_welcome_avatar.select(_welcome_avatar.item_count - 1)
	identity.add_child(_welcome_avatar)
	_welcome_status = Label.new()
	_welcome_status.name = "WelcomeIdentityStatus"
	_welcome_status.text = "Deixe vazio para continuar sem personalizar."
	Type.label(_welcome_status, Type.FONT_SMALL, 19, Type.SECONDARY)
	parent.add_child(_welcome_status)

func _customize_button(button: Button, primary: bool = false) -> void:
	button.custom_minimum_size = Vector2(180, 66)
	Emerald.glass_button(button, primary)

func _continue() -> void:
	if is_instance_valid(_welcome_name) and not _welcome_name.text.strip_edges().is_empty():
		var profile := get_node_or_null("/root/PlayerProfile")
		if profile == null or _welcome_avatar.item_count == 0:
			_welcome_status.text = "Não foi possível salvar a identidade agora."
			return
		var avatar_id := StringName(_welcome_avatar.get_item_metadata(_welcome_avatar.selected))
		if not bool(profile.call("update_identity", _welcome_name.text, avatar_id)):
			_welcome_status.text = "Use um nome de 2 a 24 caracteres."
			return
	if manager != null: manager.call("continue_current_step")
	queue_free()

func _draw_shade(rect: Rect2, color: Color) -> void:
	if rect.size.x > 0.0 and rect.size.y > 0.0:
		draw_rect(rect, color, true)
