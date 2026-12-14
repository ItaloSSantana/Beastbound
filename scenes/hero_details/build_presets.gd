extends Control

signal close_requested

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")

var hero_id: StringName = &""
var _manager: Node
var _selected_id: StringName = &""
var _list: VBoxContainer
var _preview_label: Label
var _status_label: Label
var _name_field: LineEdit
var _apply_dialog: ConfirmationDialog
var _delete_dialog: ConfirmationDialog

func setup(selected_hero_id: StringName) -> void:
	hero_id = selected_hero_id
	if is_node_ready():
		_refresh()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_manager = get_node_or_null("/root/BuildPresets")
	_build()
	_refresh()

func _build() -> void:
	var shade := ColorRect.new()
	shade.name = "BuildPresetsShade"
	shade.color = Color("#071313")
	shade.modulate.a = 0.94
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var frame := PanelContainer.new()
	frame.name = "BuildPresetsFrame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 38
	frame.offset_top = 150
	frame.offset_right = -38
	frame.offset_bottom = -150
	frame.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	add_child(frame)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 22)
	frame.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	margin.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var heading := _label(header, "PRESETS DE BUILD", 39, Type.GOLD_INK)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Type.label(heading, Type.FONT_DISPLAY, 39, Type.GOLD_INK, true)
	var close := _button(header, "×", _close)
	close.custom_minimum_size = Vector2(72, 66)
	_label(body, "Até três configurações salvas para este herói. Itens continuam sendo referências aos equipamentos reais; não há cópias nem transferências automáticas.", 22, Type.SECONDARY).custom_minimum_size.y = 66
	var create_row := HBoxContainer.new()
	create_row.add_theme_constant_override("separation", 10)
	body.add_child(create_row)
	_name_field = LineEdit.new()
	_name_field.name = "BuildPresetName"
	_name_field.placeholder_text = "Nome do preset"
	_name_field.text = "Minha build"
	_name_field.custom_minimum_size.y = 56
	_name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_row.add_child(_name_field)
	_button(create_row, "SALVAR ATUAL", _create_current)
	var scroll := ScrollContainer.new()
	scroll.name = "BuildPresetListScroll"
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 280
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size.x = 900
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	var preview := PanelContainer.new()
	preview.name = "BuildPresetPreview"
	preview.custom_minimum_size.y = 290
	preview.add_theme_stylebox_override("panel", RoyalArt.adapted_style("card"))
	body.add_child(preview)
	var preview_body := VBoxContainer.new()
	preview_body.add_theme_constant_override("separation", 7)
	preview.add_child(preview_body)
	_label(preview_body, "PRÉVIA E RESTRIÇÕES", 25, Type.GOLD_INK)
	_preview_label = _label(preview_body, "Selecione um preset para comparar atributos e verificar se seus itens e talentos continuam disponíveis.", 20, Design.TEXT)
	_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_status_label = _label(body, "", 20, Type.SECONDARY)
	_status_label.custom_minimum_size.y = 35
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	_button(actions, "PRÉVIA", _preview_selected)
	_button(actions, "ATUALIZAR ATUAL", _update_current)
	_button(actions, "RENOMEAR", _rename_selected)
	_button(actions, "DUPLICAR", _duplicate_selected)
	_button(actions, "EXCLUIR", _confirm_delete)
	_button(actions, "APLICAR", _confirm_apply)
	_apply_dialog = ConfirmationDialog.new()
	_apply_dialog.title = "Aplicar preset"
	_apply_dialog.confirmed.connect(_apply_selected)
	add_child(_apply_dialog)
	_delete_dialog = ConfirmationDialog.new()
	_delete_dialog.title = "Excluir preset"
	_delete_dialog.dialog_text = "Esta ação remove o preset salvo. Nenhum equipamento será removido."
	_delete_dialog.confirmed.connect(_delete_selected)
	add_child(_delete_dialog)

func _refresh() -> void:
	if not is_instance_valid(_list) or _manager == null:
		return
	for child in _list.get_children():
		child.queue_free()
	var rows: Array = _manager.call("list_presets", hero_id)
	if rows.is_empty():
		var empty := _label(_list, "Nenhum preset salvo para este herói. Escolha um nome e salve a configuração atual.", 22, Type.SECONDARY)
		empty.custom_minimum_size.y = 75
		_selected_id = &""
		_preview_label.text = "Sem preset selecionado. A prévia não altera o personagem."
		return
	var selection_exists := false
	for row in rows:
		var preset: Dictionary = row
		var id := StringName(preset.get("preset_id", &""))
		if id == _selected_id:
			selection_exists = true
		var card := PanelContainer.new()
		card.custom_minimum_size.y = 132
		card.add_theme_stylebox_override("panel", RoyalArt.adapted_style("card", id == _selected_id))
		_list.add_child(card)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 4)
		card.add_child(stack)
		var title := _label(stack, str(preset.get("name", "Preset")), 25, Type.GOLD_INK)
		title.custom_minimum_size.y = 34
		_label(stack, _preset_summary(preset), 18, Type.SECONDARY).custom_minimum_size.y = 42
		var select := _button(stack, "SELECIONAR E VER ALTERAÇÕES", func() -> void: _selected_id = id; _refresh())
		select.custom_minimum_size.y = 46
	if not selection_exists:
		_selected_id = StringName(rows[0].get("preset_id", &""))
		call_deferred("_refresh")
	else:
		_preview_selected()

func _preset_summary(preset: Dictionary) -> String:
	var equipment: Dictionary = preset.get("equipment", {})
	var equipment_names: Array[String] = []
	for slot in equipment:
		var item := Catalog.get_item(StringName(equipment[slot]))
		equipment_names.append("%s: %s" % [str(slot), item.display_name if item != null else "indisponível"])
	if equipment_names.is_empty():
		equipment_names.append("Sem equipamentos associados")
	var skills: Array[String] = []
	for skill in preset.get("skills", []):
		skills.append(String(skill))
	return "%s\nTalentos: %d pontos • Habilidades: %s" % [" • ".join(equipment_names), _talent_points(preset.get("talents", {})), ", ".join(skills) if not skills.is_empty() else "nenhuma"]

func _preview_selected() -> void:
	if _manager == null or _selected_id.is_empty():
		return
	var result: Dictionary = _manager.call("preview_apply", hero_id, _selected_id)
	if not bool(result.get("can_apply", false)):
		var errors: Array[String] = []
		for raw_error in result.get("errors", []):
			var error_text := str(raw_error)
			if error_text.begins_with("insufficient_talent_reset_currency:"):
				var parts := error_text.split(":")
				error_text = "Moedas insuficientes para resetar talentos (necessárias %s; disponíveis %s)." % [parts[1] if parts.size() > 1 else "?", parts[2] if parts.size() > 2 else "?"]
			errors.append(error_text)
		_preview_label.text = "NÃO APLICÁVEL\n%s\nO sistema não transfere itens de outro herói e não ignora restrições de talento, inventário ou arma de duas mãos." % ", ".join(PackedStringArray(errors))
		return
	var before: Dictionary = result.get("before", {})
	var after: Dictionary = result.get("after", {})
	var delta: Dictionary = result.get("delta", {})
	var changes: Dictionary = result.get("changes", {})
	var lines: Array[String] = ["Aplicação disponível • sem alteração permanente nesta prévia."]
	for key in ["hp", "physical", "magic", "armor", "magic_defense", "speed"]:
		if not delta.has(key):
			continue
		lines.append("%s  %s → %s  (%+0.2f)" % [String(key).replace("_", " ").capitalize(), _format_stat(float(before.get(key, 0.0))), _format_stat(float(after.get(key, 0.0))), float(delta[key])])
	var cost := int(changes.get("talent_reset_cost", 0))
	lines.append("Reset de talentos: %d moedas" % cost if cost > 0 else "Custo de reset: nenhum")
	lines.append("Equipamentos serão aplicados somente se continuarem disponíveis e compatíveis.")
	_preview_label.text = "\n".join(lines)

func _create_current() -> void:
	if _manager == null:
		return
	var result: Dictionary = _manager.call("create_from_current", hero_id, _name_field.text)
	_status(result, "Preset criado.")
	if bool(result.get("ok", false)):
		_selected_id = StringName(result.get("preset", {}).get("preset_id", &""))
	_refresh()

func _update_current() -> void:
	if _manager == null or _selected_id.is_empty():
		return
	_status(_manager.call("update_from_current", hero_id, _selected_id), "Preset atualizado com a configuração atual.")
	_refresh()

func _rename_selected() -> void:
	if _manager == null or _selected_id.is_empty():
		return
	_status(_manager.call("rename_preset", hero_id, _selected_id, _name_field.text), "Preset renomeado.")
	_refresh()

func _duplicate_selected() -> void:
	if _manager == null or _selected_id.is_empty():
		return
	var result: Dictionary = _manager.call("duplicate_preset", hero_id, _selected_id, _name_field.text)
	_status(result, "Preset duplicado.")
	if bool(result.get("ok", false)):
		_selected_id = StringName(result.get("preset", {}).get("preset_id", &""))
	_refresh()

func _confirm_delete() -> void:
	if _manager == null or _selected_id.is_empty():
		return
	_delete_dialog.popup_centered(Vector2i(620, 240))

func _delete_selected() -> void:
	if _manager != null and not _selected_id.is_empty():
		var ok := bool(_manager.call("delete_preset", hero_id, _selected_id))
		_status({"ok": ok, "error": "save_failed" if not ok else ""}, "Preset excluído.")
		_selected_id = &""
		_refresh()

func _confirm_apply() -> void:
	if _manager == null or _selected_id.is_empty():
		return
	var preview: Dictionary = _manager.call("preview_apply", hero_id, _selected_id)
	if not bool(preview.get("can_apply", false)):
		_preview_selected()
		return
	var changes: Dictionary = preview.get("changes", {})
	var cost := int(changes.get("talent_reset_cost", 0))
	_apply_dialog.dialog_text = "Aplicar este preset ao herói?\n\n%s\n\nTalentos diferentes exigem o custo atual de reset (%d moedas). A aplicação é coordenada e não transfere itens de outros personagens." % [str(preview.get("preset", {}).get("name", "Preset")), cost]
	_apply_dialog.popup_centered(Vector2i(700, 330))

func _apply_selected() -> void:
	if _manager == null:
		return
	var result: Dictionary = _manager.call("apply_preset", hero_id, _selected_id)
	_status(result, "Preset aplicado.")
	if not bool(result.get("ok", false)):
		_preview_selected()
	else:
		_refresh()

func _status(result: Dictionary, success: String) -> void:
	if not is_instance_valid(_status_label):
		return
	_status_label.text = success if bool(result.get("ok", false)) else "Operação não concluída: %s" % str(result.get("error", "erro desconhecido"))
	_status_label.add_theme_color_override("font_color", Type.SECONDARY if bool(result.get("ok", false)) else Color("#ffb7be"))

func _close() -> void:
	close_requested.emit()
	queue_free()

func _talent_points(talents: Dictionary) -> int:
	var total := 0
	for value in talents.values():
		total += int(value)
	return total

func _format_stat(value: float) -> String:
	return ("%.2f" % value).trim_suffix(".00").replace(".", ",")

func _label(parent: Control, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", Type.FONT_BODY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(126, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	RoyalArt.adapted_button(button)
	button.add_theme_font_override("font", Type.FONT_TITLE)
	button.add_theme_font_size_override("font_size", 18)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
