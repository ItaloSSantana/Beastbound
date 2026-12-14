extends Control
## Explicit, persistent loot-routing rules. Destructive routing is opt-in twice.

signal closed

const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const RulesScript = preload("res://scripts/rewards/auto_loot_rules.gd")

const CATEGORIES := ["any", "equipment", "materials"]
const TYPES := ["any", "equipment", "weapon", "material"]
const DESTINATIONS := ["inventory", "reserve", "disassembly"]
const SPACE_FILTERS := ["any", "has_space", "no_space"]
const SLOT_FILTERS := ["", "weapon", "offhand", "helmet", "armor", "boots", "pants", "amulet", "ring"]
const RARITY_FILTERS := ["any", "common", "uncommon", "rare", "epic", "legendary", "mythic"]

var _rules_model: RefCounted
## Optional shared RewardManager model; tests and isolated previews may inject a private model.
var rules_model: RefCounted
var persistence_test_path := ""
var _working_rules: Array[Dictionary] = []
var _rows: Array[Dictionary] = []
var _scroll: ScrollContainer
var _rows_root: VBoxContainer
var _destructive_toggle: CheckBox
var _feedback: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rules_model = rules_model if rules_model != null else RulesScript.new(persistence_test_path)
	_working_rules = _rules_model.call("get_rules")
	_build()

func _build() -> void:
	for child in get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.035, 0.03, 0.9)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := get_viewport_rect().size
	var width := minf(1010.0, viewport.x - 40.0)
	var height := minf(1710.0, viewport.y - 80.0)
	var panel := PanelContainer.new()
	panel.name = "AutoLootRulesPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.position = (viewport - Vector2(width, height)) * 0.5
	panel.size = Vector2(width, height)
	var bounds := Rect2(panel.position, panel.size)
	RoyalArt.page_chrome(self, bounds, "LOOT AUTOMÁTICO", "gear", preload("res://ui/emerald/premium/royal_icon_gear.svg"))
	add_child(panel)
	panel.position = bounds.position + Vector2(0, 132)
	panel.size = bounds.size - Vector2(0, 184)
	RoyalArt.page_close(self, RoyalArt.page_close_rect(bounds), _close)
	var margin := MarginContainer.new()
	for key in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(key, 22)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	margin.add_child(stack)
	var explanation := _label("As regras são avaliadas por prioridade, da maior para a menor. Sem regra válida, a recompensa vai para a mochila e depois para a Reserva. Nenhum item é destruído por padrão.", 23, Type.SECONDARY)
	explanation.custom_minimum_size.y = 86
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(explanation)
	_destructive_toggle = CheckBox.new()
	_destructive_toggle.name = "AllowAutomaticDisassembly"
	_destructive_toggle.text = "Permitir desmontagem automática (ação destrutiva)"
	_destructive_toggle.button_pressed = bool(_rules_model.get("destruction_enabled"))
	_destructive_toggle.add_theme_font_override("font", Type.FONT_BODY)
	_destructive_toggle.add_theme_font_size_override("font_size", 24)
	_destructive_toggle.add_theme_color_override("font_color", Type.INK)
	stack.add_child(_destructive_toggle)
	var add := _button("ADICIONAR REGRA")
	add.name = "AddLootRule"
	stack.add_child(add)
	add.pressed.connect(_add_rule)
	_scroll = ScrollContainer.new()
	_scroll.name = "LootRulesScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(_scroll)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_scroll)
	_rows_root = VBoxContainer.new()
	_rows_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_root.add_theme_constant_override("separation", 12)
	_scroll.add_child(_rows_root)
	_feedback = _label("", 22, Type.SECONDARY)
	_feedback.custom_minimum_size.y = 32
	stack.add_child(_feedback)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	stack.add_child(actions)
	var cancel := _button("CANCELAR")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(cancel)
	cancel.pressed.connect(_close)
	var save := _button("SALVAR REGRAS")
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(save)
	save.pressed.connect(_save)
	_rebuild_rows()

func _add_rule() -> void:
	if _working_rules.size() >= int(RulesScript.MAX_RULES):
		_feedback.text = "Limite de regras atingido."
		return
	var serial := Time.get_ticks_usec()
	_working_rules.append({
		"id": "loot_%d" % serial,
		"enabled": true,
		"priority": 0,
		"category": "any",
		"item_type": "any",
		"destination": "reserve",
		"rarity_min": -1,
		"rarity_max": 5,
		"level_min": 0,
		"level_max": 0,
		"inventory_space": "any",
		"reserve_space": "any",
		"slot": "",
		"weapon_family": "",
		"material_id": "",
		"material_family": "",
		"allow_destructive": false,
	})
	_feedback.text = "Nova regra: ajuste os filtros e destino, depois salve."
	_rebuild_rows()

func _rebuild_rows() -> void:
	_rows.clear()
	for child in _rows_root.get_children():
		child.queue_free()
	for index in _working_rules.size():
		_rows.append(_make_rule_row(_working_rules[index], index))
	if _working_rules.is_empty():
		var empty := _label("Nenhuma regra personalizada. O padrão seguro armazena na mochila e, se cheia, na Reserva.", 25, Type.SECONDARY)
		empty.custom_minimum_size.y = 110
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows_root.add_child(empty)

func _make_rule_row(rule: Dictionary, index: int) -> Dictionary:
	var card := PanelContainer.new()
	card.name = "LootRule_%s" % str(rule.get("id", index))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
	_rows_root.add_child(card)
	var inset := MarginContainer.new()
	for key in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		inset.add_theme_constant_override(key, 10)
	card.add_child(inset)
	var fields := VBoxContainer.new()
	fields.add_theme_constant_override("separation", 6)
	inset.add_child(fields)
	var head := HBoxContainer.new()
	fields.add_child(head)
	var enabled := CheckBox.new()
	enabled.text = "Ativa"
	enabled.button_pressed = bool(rule.get("enabled", true))
	enabled.add_theme_font_override("font", Type.FONT_BODY)
	enabled.add_theme_font_size_override("font_size", 21)
	head.add_child(enabled)
	var id_label := _label(str(rule.get("id", "rule_%d" % index)), 20, Type.SECONDARY)
	id_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(id_label)
	var priority := _spin(head, "Prio.", int(rule.get("priority", index)), -9999, 9999, 72)
	var remove := _button("REMOVER")
	remove.custom_minimum_size = Vector2(118, 54)
	head.add_child(remove)
	remove.pressed.connect(_remove_rule.bind(index))
	var choice_row := HBoxContainer.new()
	choice_row.add_theme_constant_override("separation", 6)
	fields.add_child(choice_row)
	var category := _option(choice_row, "Tipo", CATEGORIES, str(rule.get("category", "any")))
	var item_type := _option(choice_row, "Item", TYPES, str(rule.get("item_type", "any")))
	var destination := _option(choice_row, "Destino", DESTINATIONS, str(rule.get("destination", "reserve")))
	var rarity_row := HBoxContainer.new()
	fields.add_child(rarity_row)
	var rarity_min := _option(rarity_row, "Raridade mín.", RARITY_FILTERS, _rarity_choice(int(rule.get("rarity_min", -1))))
	var rarity_max := _option(rarity_row, "Raridade máx.", RARITY_FILTERS, _rarity_choice(int(rule.get("rarity_max", 5))))
	var level_min := _spin(rarity_row, "Nível mín.", int(rule.get("level_min", 0)), 0, 999, 90)
	var level_max := _spin(rarity_row, "Nível máx.", int(rule.get("level_max", 0)), 0, 999, 90)
	var fields_row := HBoxContainer.new()
	fields_row.add_theme_constant_override("separation", 6)
	fields.add_child(fields_row)
	var slot := _line(fields_row, "Slot", str(rule.get("slot", "")))
	var weapon_family := _line(fields_row, "Família da arma", str(rule.get("weapon_family", "")))
	var material_id := _line(fields_row, "ID material", str(rule.get("material_id", "")))
	var material_family := _line(fields_row, "Família material", str(rule.get("material_family", "")))
	var space_row := HBoxContainer.new()
	space_row.add_theme_constant_override("separation", 6)
	fields.add_child(space_row)
	var inv_space := _option(space_row, "Mochila", SPACE_FILTERS, str(rule.get("inventory_space", "any")))
	var reserve_space := _option(space_row, "Reserva", SPACE_FILTERS, str(rule.get("reserve_space", "any")))
	var destructive := CheckBox.new()
	destructive.text = "Esta regra permite desmontar"
	destructive.button_pressed = bool(rule.get("allow_destructive", false))
	destructive.add_theme_font_override("font", Type.FONT_BODY)
	destructive.add_theme_font_size_override("font_size", 20)
	space_row.add_child(destructive)
	return {"enabled": enabled, "priority": priority, "category": category, "item_type": item_type, "destination": destination, "rarity_min": rarity_min, "rarity_max": rarity_max, "level_min": level_min, "level_max": level_max, "slot": slot, "weapon_family": weapon_family, "material_id": material_id, "material_family": material_family, "inventory_space": inv_space, "reserve_space": reserve_space, "allow_destructive": destructive}

func _option(parent: Control, caption: String, choices: Array, selected: String) -> OptionButton:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(stack)
	var label := _label(caption, 17, Type.SECONDARY)
	stack.add_child(label)
	var option := OptionButton.new()
	option.add_theme_font_override("font", Type.FONT_BODY)
	option.add_theme_font_size_override("font_size", 19)
	option.add_theme_stylebox_override("normal", Emerald.glass_style("button"))
	for value in choices:
		option.add_item(_choice_label(caption, str(value)))
		option.set_item_metadata(option.item_count - 1, str(value))
		if str(value) == selected:
			option.select(option.item_count - 1)
	stack.add_child(option)
	return option

func _spin(parent: Control, caption: String, value: int, minimum: int, maximum: int, width: float) -> SpinBox:
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = width
	parent.add_child(stack)
	stack.add_child(_label(caption, 17, Type.SECONDARY))
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = 1
	spin.value = value
	spin.rounded = true
	spin.add_theme_font_override("font", Type.FONT_BODY)
	spin.add_theme_font_size_override("font_size", 20)
	stack.add_child(spin)
	return spin

func _line(parent: Control, caption: String, value: String) -> LineEdit:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(stack)
	stack.add_child(_label(caption, 17, Type.SECONDARY))
	var line := LineEdit.new()
	line.text = value
	line.placeholder_text = "qualquer"
	line.add_theme_font_override("font", Type.FONT_BODY)
	line.add_theme_font_size_override("font_size", 19)
	stack.add_child(line)
	return line

func _choice_label(caption: String, value: String) -> String:
	if caption.begins_with("Raridade"):
		return "Qualquer" if value == "any" else value.capitalize()
	match value:
		"any": return "Qualquer"
		"has_space": return "Com espaço"
		"no_space": return "Sem espaço"
		"equipment": return "Equipamento"
		"materials": return "Material"
		"weapon": return "Arma"
		"material": return "Material"
		"inventory": return "Mochila"
		"reserve": return "Reserva"
		"disassembly": return "Desmontar"
		"offhand": return "Mão secundária"
		"helmet": return "Capacete"
		"armor": return "Armadura"
		"boots": return "Botas"
		"pants": return "Calça"
		"amulet": return "Amuleto"
		"ring": return "Anel"
	return value

func _remove_rule(index: int) -> void:
	if index < 0 or index >= _rows.size() or index >= _working_rules.size():
		return
	_working_rules.remove_at(index)
	_rebuild_rows()

func _capture_rules() -> Array[Dictionary]:
	var captured: Array[Dictionary] = []
	for row in _rows:
		captured.append({
			"id": "",
			"enabled": (row["enabled"] as CheckBox).button_pressed,
			"priority": roundi((row["priority"] as SpinBox).value),
			"category": _selected(row["category"]),
			"item_type": _selected(row["item_type"]),
			"destination": _selected(row["destination"]),
			"rarity_min": _rarity_value(_selected(row["rarity_min"])),
			"rarity_max": _rarity_value(_selected(row["rarity_max"])),
			"level_min": roundi((row["level_min"] as SpinBox).value),
			"level_max": roundi((row["level_max"] as SpinBox).value),
			"slot": (row["slot"] as LineEdit).text.strip_edges(),
			"weapon_family": (row["weapon_family"] as LineEdit).text.strip_edges(),
			"material_id": (row["material_id"] as LineEdit).text.strip_edges(),
			"material_family": (row["material_family"] as LineEdit).text.strip_edges(),
			"inventory_space": _selected(row["inventory_space"]),
			"reserve_space": _selected(row["reserve_space"]),
			"allow_destructive": (row["allow_destructive"] as CheckBox).button_pressed,
		})
	for index in captured.size():
		captured[index]["id"] = str(_working_rules[index].get("id", "rule_%d" % index))
	return captured

func _selected(option: OptionButton) -> String:
	var selected := option.get_selected_id()
	var meta: Variant = option.get_item_metadata(selected) if selected >= 0 else ""
	return str(meta)

func _rarity_choice(rank: int) -> String:
	return "any" if rank < 0 else RARITY_FILTERS[clampi(rank + 1, 1, 6)]

func _rarity_value(value: String) -> int:
	return -1 if value == "any" else RARITY_FILTERS.find(value) - 1

func _save() -> void:
	var captured := _capture_rules()
	if not _rules_model.call("set_rules", captured):
		_feedback.text = "Confira os intervalos de raridade e nível das regras."
		return
	_rules_model.call("set_destruction_enabled", _destructive_toggle.button_pressed)
	if not bool(_rules_model.call("save_rules")):
		_feedback.text = "Não foi possível salvar as regras. Nenhuma alteração foi aplicada ao jogo."
		return
	closed.emit()
	queue_free()

func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 65
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 22)
	RoyalArt.adapted_button(button, true)
	return button

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Type.FONT_BODY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _close() -> void:
	closed.emit()
	queue_free()
