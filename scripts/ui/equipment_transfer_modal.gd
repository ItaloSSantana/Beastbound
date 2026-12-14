extends Control
## Manual, confirmed transfer of an equipped unique item between recruited heroes.

signal closed

const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Presentation = preload("res://scripts/ui/equipment_presentation.gd")

var item_id: StringName = &""
var source_hero_id: StringName = &""
var _destination_id: StringName = &""
var _rewards: Node
var _roster: Node
var _preview_label: Label
var _message_label: Label
var _confirm_button: Button
var _target_choices: VBoxContainer
var _busy := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rewards = get_node("/root/RewardManager")
	_roster = get_node("/root/HeroRoster")
	_build()

func _build() -> void:
	for child in get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.035, 0.03, 0.87)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := get_viewport_rect().size
	var width := minf(980.0, viewport.x - 48.0)
	var height := minf(1100.0, viewport.y - 100.0)
	var panel := PanelContainer.new()
	panel.name = "EquipmentTransferPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.size = Vector2(width, height)
	panel.position = (viewport - panel.size) * 0.5
	var bounds := Rect2(panel.position, panel.size)
	RoyalArt.page_chrome(self, bounds, "TRANSFERIR EQUIPAMENTO", "armor", preload("res://ui/emerald/premium/royal_icon_armor.svg"))
	add_child(panel)
	panel.position = bounds.position + Vector2(0, 132)
	panel.size = bounds.size - Vector2(0, 184)
	RoyalArt.page_close(self, RoyalArt.page_close_rect(bounds), _close)
	var margin := MarginContainer.new()
	for key in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(key, 26)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	margin.add_child(stack)
	var item := Catalog.get_item(item_id)
	var item_label := _label("%s · Origem: %s" % [item.display_name if item != null else "Equipamento indisponível", _hero_name(source_hero_id)], 29, Type.INK)
	item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(item_label)
	var scroll := ScrollContainer.new()
	scroll.name = "TransferTargets"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var choices := VBoxContainer.new()
	_target_choices = choices
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation", 10)
	scroll.add_child(choices)
	for profile in _roster.call("get_roster"):
		if not profile.is_unlocked or profile.id == source_hero_id:
			continue
		var button := Button.new()
		button.name = "Destination_%s" % String(profile.id)
		button.custom_minimum_size.y = 84
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = "%s · %s · Nv. %d" % [profile.display_name, profile.hero_class, profile.level]
		button.add_theme_font_override("font", Type.FONT_BODY)
		button.add_theme_font_size_override("font_size", 27)
		RoyalArt.adapted_button(button, profile.id == _destination_id)
		choices.add_child(button)
		button.pressed.connect(_select_destination.bind(profile.id))
	_preview_label = _label("Selecione um herói para comparar os atributos.", 25, Type.SECONDARY)
	_preview_label.custom_minimum_size.y = 160
	_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_preview_label)
	_message_label = _label("", 24, Type.SECONDARY)
	_message_label.custom_minimum_size.y = 44
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_message_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	stack.add_child(actions)
	var cancel := _button("CANCELAR")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(cancel)
	cancel.pressed.connect(_close)
	_confirm_button = _button("CONFIRMAR TRANSFERÊNCIA")
	_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_button.disabled = true
	actions.add_child(_confirm_button)
	_confirm_button.pressed.connect(_confirm)
	if item == null or not _rewards.has_method("preview_equipment_transfer"):
		_message_label.text = "Transferência indisponível para este item."

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Type.FONT_BODY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 76
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 25)
	RoyalArt.adapted_button(button, true)
	return button

func _select_destination(hero_id: StringName) -> void:
	if _busy or not _rewards.has_method("preview_equipment_transfer"):
		return
	_destination_id = hero_id
	var result: Dictionary = _rewards.call("preview_equipment_transfer", source_hero_id, hero_id, item_id)
	if not bool(result.get("ok", false)):
		_preview_label.text = str(result.get("error", "Transferência indisponível."))
		_confirm_button.disabled = true
		return
	var lines := PackedStringArray(["Origem · %s" % _hero_name(source_hero_id), "Destino · %s" % _hero_name(hero_id)])
	var source_before: Dictionary = result.get("source_before", {})
	var source_after: Dictionary = result.get("source_after", {})
	var destination_before: Dictionary = result.get("destination_before", {})
	var destination_after: Dictionary = result.get("destination_after", {})
	for stat in ["hp", "physical", "magic", "armor", "magic_defense"]:
		var source_delta := float(source_after.get(stat, 0.0)) - float(source_before.get(stat, 0.0))
		var destination_delta := float(destination_after.get(stat, 0.0)) - float(destination_before.get(stat, 0.0))
		if is_zero_approx(source_delta) and is_zero_approx(destination_delta):
			continue
		lines.append("%s: origem %s · destino %s" % [Catalog.STAT_LABELS.get(stat, stat), Presentation.stat_value(stat, source_delta, true), Presentation.stat_value(stat, destination_delta, true)])
	for displaced in result.get("displaced_item_ids", []):
		var displaced_item := Catalog.get_item(StringName(displaced))
		if displaced_item != null:
			lines.append("Retorna ao inventário: %s" % displaced_item.display_name)
	_preview_label.text = "\n".join(lines)
	_message_label.text = "O item mantém seus atributos e aprimoramento."
	_confirm_button.disabled = false
	_build_target_selection_state()

func _build_target_selection_state() -> void:
	if not is_instance_valid(_target_choices):
		return
	for button in _target_choices.get_children():
		if button is Button:
			RoyalArt.adapted_button(button, StringName(button.name.trim_prefix("Destination_")) == _destination_id)

func _confirm() -> void:
	if _busy or _destination_id == &"" or not _rewards.has_method("transfer_equipment"):
		return
	_busy = true
	_confirm_button.disabled = true
	var result: Dictionary = _rewards.call("transfer_equipment", source_hero_id, _destination_id, item_id)
	_busy = false
	if bool(result.get("ok", false)):
		_close()
		return
	_message_label.text = str(result.get("error", "A transferência não foi concluída. Confira novamente."))
	_confirm_button.disabled = false

func _hero_name(hero_id: StringName) -> String:
	var profile := _roster.call("get_profile", hero_id) as HeroProfile
	return profile.display_name if profile != null else String(hero_id)

func _close() -> void:
	closed.emit()
	queue_free()
