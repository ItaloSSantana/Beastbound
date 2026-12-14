extends Control

signal closed
const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Premium = preload("res://scripts/ui/emerald_premium.gd")
const Presentation = preload("res://scripts/ui/equipment_presentation.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const ForgeRecipes = preload("res://scripts/ui/forge_catalog.gd")
const RARITY_COLORS := [Color("#b5aebd"), Color("#96ce8d"), Color("#8eb2ed"), Color("#bd8be6"), Color("#e8ba66"), Color("#e9869d")]
var selected: Array[StringName] = []
var guaranteed := ""
var _rewards: Node
var _list_scroll: ScrollContainer
var _pending := false
var _confirming := false
var _message := ""
var _result_id: StringName = &""
var _scroll_position := 0
var _last_affordable := false
var mode := "reforge"
var enhancement_id: StringName = &""
var _expected_enhancement := -1
var craft_recipe_id: StringName = &""
var _disassembly_selection: Array[StringName] = []
var _disassembly_rarity_filter := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rewards = get_node("/root/RewardManager")
	_rewards.connect("inventory_changed", _on_inventory)
	_rewards.connect("item_lock_changed", _on_inventory)
	_rewards.connect("equipment_changed", _on_equipment)
	_rewards.connect("currency_changed", _on_currency)
	_queue_rebuild()

func close() -> void:
	hide()
	closed.emit()
	queue_free()

func _on_inventory(_id: StringName, _value: Variant) -> void:
	_queue_rebuild()

func _on_equipment(_id: StringName) -> void:
	_queue_rebuild()

func _on_currency(_value: int) -> void:
	if mode == "enhancement":
		if enhancement_id != &"" and _rewards.has_method("preview_enhancement"):
			var preview: Dictionary = _rewards.call("preview_enhancement", enhancement_id)
			if bool(preview.get("affordable", false)) != _last_affordable:
				_queue_rebuild()
		return
	if mode == "reforge" and selected.size() == 3 and _rewards.has_method("preview_reforge"):
		var preview: Dictionary = _rewards.call("preview_reforge", selected)
		if bool(preview.get("affordable", false)) != _last_affordable:
			_queue_rebuild()
	elif mode in ["craft", "disassembly"]:
		_queue_rebuild()

func _queue_rebuild() -> void:
	if _pending:
		return
	if is_instance_valid(_list_scroll):
		_scroll_position = _list_scroll.scroll_vertical
	_pending = true
	call_deferred("_rebuild")

func toggle_item(id: StringName) -> void:
	if _confirming:
		return
	if id in selected:
		selected.erase(id)
	elif selected.size() < 3 and _compatible(id):
		selected.append(id)
	guaranteed = ""
	_message = ""
	_result_id = &""
	_queue_rebuild()

func _compatible(id: StringName) -> bool:
	if not bool(_rewards.call("reforge_eligible", id)):
		return false
	if selected.is_empty():
		return true
	var first: Dictionary = Catalog.instances.get(selected[0], {})
	var data: Dictionary = Catalog.instances.get(id, {})
	return Catalog.template_for(id) == Catalog.template_for(selected[0]) and int(data.get("rarity", -1)) == int(first.get("rarity", -2))

func _panel(parent: Control, rect: Rect2, fill: Color = Design.SURFACE, outline: Color = Design.BORDER) -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	var surface := Design.backdrop(node, fill, outline)
	surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile" if fill == Design.ELEVATED else "card", outline == Design.GOLD))
	return node

func _label(parent: Control, value: String, rect: Rect2, font_size: int = 30, ink: Color = Design.TEXT, wrap: bool = false) -> Label:
	var label := Design.make_label(value, Type.FONT_TITLE if font_size >= 34 else Type.FONT_BODY, font_size, ink)
	label.position = rect.position
	label.size = rect.size
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable, primary: bool = false) -> Button:
	var button := preload("res://ui/components/modern/ModernButton.tscn").instantiate() as Button
	button.set("variant", 0 if primary else 1)
	button.custom_minimum_size = Vector2.ZERO
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.text = caption
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 30)
	RoyalArt.adapted_button(button, primary)
	button.pressed.connect(callback)
	return button

func _confirm() -> void:
	if not _confirming:
		_confirming = true
		_queue_rebuild()
		return
	var result: Dictionary = _rewards.call("reforge_items", selected.duplicate(), guaranteed)
	_confirming = false
	if bool(result.get("ok", false)):
		_result_id = StringName(result["item_id"])
		_message = "RARIDADE ELEVADA!" if bool(result["upgraded"]) else "Reforja concluída!"
		selected.clear()
		guaranteed = ""
		_scroll_position = 0
	else:
		_message = str(result.get("error", "Reforja indisponível."))
	_queue_rebuild()

func _select_guaranteed(index: int, choice: OptionButton) -> void:
	guaranteed = str(choice.get_item_metadata(index))
	_confirming = false
	_queue_rebuild()

func _rebuild() -> void:
	_pending = false
	if not is_inside_tree() or is_queued_for_deletion():
		return
	for id in selected.duplicate():
		if not bool(_rewards.call("reforge_eligible", id)):
			selected.erase(id)
			guaranteed = ""
			_confirming = false
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var veil := ColorRect.new()
	veil.color = Color(0.025, 0.08, 0.07, 0.88)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel(self, Rect2(30, 160, 1020, 1510), Design.SURFACE, Design.ACTION_OUTLINE)
	panel.name = "RoyalForgePanel"
	panel.clip_contents = true
	var shell := panel.get_child(0) as Panel
	shell.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	var scene := ScreenBackdrop.mount(panel, ScreenBackdrop.FORGE, 0.68, 1)
	scene.offset_left = 14
	scene.offset_top = 14
	scene.offset_right = -14
	scene.offset_bottom = -14
	RoyalArt.adapted_heading(panel, "Ferreiro", Rect2(26, 12, 744, 70), RoyalArt.icon("gear", preload("res://ui/emerald/anvil.svg")), 46)
	Premium.rule(panel, Rect2(26, 154, 968, 2))
	var back := _button(panel, Rect2(796, 12, 198, 76), "‹ Voltar", close)
	back.name = "ReforgeBack"
	var refine_tab := _button(panel, Rect2(26, 92, 236, 60), "Aprimorar", set_mode.bind("enhancement"), mode == "enhancement")
	refine_tab.name = "EnhancementTab"
	var reforge_tab := _button(panel, Rect2(270, 92, 236, 60), "Reforjar", set_mode.bind("reforge"), mode == "reforge")
	reforge_tab.name = "ReforgeTab"
	var craft_tab := _button(panel, Rect2(514, 92, 236, 60), "Fabricar", set_mode.bind("craft"), mode == "craft")
	craft_tab.name = "CraftingTab"
	var disassembly_tab := _button(panel, Rect2(758, 92, 236, 60), "Desmontar", set_mode.bind("disassembly"), mode == "disassembly")
	disassembly_tab.name = "DisassemblyTab"
	if mode == "enhancement":
		_build_enhancement(panel)
		return
	if mode == "craft":
		_build_crafting(panel)
		return
	if mode == "disassembly":
		_build_disassembly(panel)
		return
	for index in range(3):
		var slot := _panel(panel, Rect2(26 + index * 326, 166, 316, 144), Design.ELEVATED, Design.GOLD if index < selected.size() else Design.BORDER)
		if index >= selected.size():
			Premium.art(slot, "res://ui/emerald/premium/rune.svg", Rect2(120, 8, 76, 76))
			var empty_slot := Premium.text(slot, "Peça %d · vazia" % (index + 1), Rect2(12, 88, 292, 44), 26, Type.SECONDARY)
			empty_slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		var id := selected[index]
		var item := Catalog.get_item(id)
		var data: Dictionary = Catalog.instances[id]
		Premium.art(slot, item.icon_path, Rect2(12, 10, 78, 78))
		_label(slot, item.display_name, Rect2(100, 8, 204, 85), 24, RARITY_COLORS[clampi(int(data["rarity"]), 0, 5)], true)
		var remove := _button(slot, Rect2(12, 95, 292, 50), "Remover", toggle_item.bind(id))
		remove.disabled = _confirming
	_label(panel, "Equipamentos disponíveis", Rect2(26, 318, 960, 50), 32, Design.TEXT)
	var scroll := ScrollContainer.new()
	scroll.name = "ReforgeItems"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	panel.add_child(scroll)
	scroll.position = Vector2(26, 374)
	scroll.size = Vector2(968, 527)
	_list_scroll = scroll
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 934
	stack.add_theme_constant_override("separation", 10)
	scroll.add_child(stack)
	var inventory: Dictionary = _rewards.call("get_inventory")
	var reserve: Dictionary = _rewards.call("get_reserved_inventory") if _rewards.has_method("get_reserved_inventory") else {}
	var reserved_ids: Dictionary = {}
	for reserved_id in reserve:
		if not inventory.has(reserved_id):
			inventory[reserved_id] = reserve[reserved_id]
			reserved_ids[StringName(reserved_id)] = true
	var eligible_count := 0
	for raw_id in inventory:
		var id := StringName(raw_id)
		if not _compatible(id):
			continue
		eligible_count += 1
		var item := Catalog.get_item(id)
		var data: Dictionary = Catalog.instances[id]
		var active := id in selected
		var row := Button.new()
		row.name = "ReforgeItem_" + String(id)
		row.custom_minimum_size = Vector2(934, 136)
		row.focus_mode = Control.FOCUS_NONE
		RoyalArt.adapted_button(row, active)
		row.disabled = _confirming or (selected.size() >= 3 and not active)
		stack.add_child(row)
		Premium.art(row, item.icon_path, Rect2(16, 18, 100, 100))
		Premium.text(row, ("✓ " if active else "") + item.display_name, Rect2(132, 4, 784, 45), 29, RARITY_COLORS[clampi(int(data["rarity"]), 0, 5)], true)
		_label(row, item.description, Rect2(132, 50, 784, 80), 23, Design.MUTED, true)
		row.pressed.connect(toggle_item.bind(id))
	if eligible_count == 0:
		var empty := Premium.plate(stack, Rect2(0, 0, 934, 500), "slot")
		empty.custom_minimum_size = Vector2(934, 500)
		Premium.art(empty, "res://ui/emerald/premium/item_altar.svg", Rect2(292, 8, 350, 280))
		Premium.art(empty, "res://ui/emerald/anvil.svg", Rect2(400, 68, 134, 134))
		var title := Premium.text(empty, "A forja aguarda suas peças", Rect2(24, 292, 886, 64), 38, Type.GOLD_INK, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var hint := _label(empty, "Selecione três equipamentos elegíveis do mesmo modelo e raridade. Itens de treino, equipados, bloqueados ou aprimorados não entram na reforja.", Rect2(44, 360, 846, 126), 27, Type.SECONDARY, true)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scroll.set_deferred("scroll_vertical", _scroll_position)
	var preview: Dictionary = _rewards.call("preview_reforge", selected)
	var valid := bool(preview.get("ok", false))
	_last_affordable = bool(preview.get("affordable", false))
	_label(panel, "Atributo garantido (opcional)", Rect2(26, 910, 968, 44), 29, Design.TEXT)
	var choice := OptionButton.new()
	choice.name = "GuaranteedAttribute"
	choice.add_theme_font_override("font", Type.FONT_BODY)
	choice.add_theme_font_size_override("font_size", 29)
	choice.add_theme_stylebox_override("normal", RoyalArt.adapted_style("button"))
	choice.get_popup().add_theme_font_override("font", Type.FONT_BODY)
	choice.get_popup().add_theme_stylebox_override("panel", Emerald.panel_style(Emerald.DARK, Emerald.EDGE))
	choice.get_popup().add_theme_font_size_override("font_size", 30)
	panel.add_child(choice)
	choice.position = Vector2(26, 956)
	choice.size = Vector2(968, 73)
	choice.add_item("Nenhum · sortear todos")
	choice.set_item_metadata(0, "")
	var options: Array = preview.get("options", [])
	if guaranteed not in options:
		guaranteed = ""
	for key in options:
		choice.add_item(str(Catalog.STAT_LABELS.get(key, key)))
		choice.set_item_metadata(choice.item_count - 1, key)
		if key == guaranteed:
			choice.select(choice.item_count - 1)
	choice.disabled = not valid or options.is_empty() or _confirming
	choice.item_selected.connect(_select_guaranteed.bind(choice))
	var info := "Selecione 3 peças. Comuns não têm secundário garantido."
	if valid:
		var rank := int(preview["rank"])
		var chance := roundi(float(preview["chance"]) * 100.0)
		info = "%s · Nv. %d   |   %d moedas\n%d%% manter %s" % [preview["template"][0], int(preview["level"]), int(preview["cost"]), 100 - chance, Catalog.RARITIES[rank]]
		if chance > 0:
			info += "   ·   %d%% evoluir para %s" % [chance, Catalog.RARITIES[rank + 1]]
	var outcome := Premium.plate(panel, Rect2(26, 1038, 968, 112), "selected")
	_label(outcome, info, Rect2(16, 4, 936, 104), 30, Design.MODAL_GOLD, true)
	var status := _message
	if _result_id != &"" and Catalog.has_item(_result_id):
		var result := Catalog.get_item(_result_id)
		status += "\n" + result.display_name + "\n" + result.description
	elif _confirming:
		status = "Confirmar? As três peças e as moedas serão consumidas permanentemente."
	elif valid and not bool(preview["affordable"]):
		status = "Moedas insuficientes."
	elif status.is_empty():
		status = "O atributo escolhido permanece, mas o valor é sorteado. Nunca diminui a raridade."
	_label(panel, status, Rect2(26, 1148, 968, 232), 28, Design.TEXT, true)
	var confirm := _button(panel, Rect2(26, 1391, 968 if not _confirming else 650, 88), "CONFIRMAR REFORJA" if _confirming else "REFORJAR", _confirm, true)
	confirm.name = "ConfirmReforge"
	confirm.disabled = not valid or not bool(preview.get("affordable", false))
	if _confirming:
		_button(panel, Rect2(692, 1391, 302, 88), "Cancelar", func() -> void:
			_confirming = false
			_queue_rebuild()
		)

func set_mode(next: String) -> void:
	if next not in ["reforge", "enhancement", "craft", "disassembly"] or next == mode:
		return
	mode = next
	_confirming = false
	_expected_enhancement = -1
	_message = ""
	_result_id = &""
	_queue_rebuild()
	_scroll_position = 0

func _get_crafting_recipes() -> Array[Dictionary]:
	var recipes: Variant = ForgeRecipes.get_recipes()
	if _rewards.has_method("get_crafting_recipes"):
		recipes = _rewards.call("get_crafting_recipes")
	if not recipes is Array:
		return []
	var result: Array[Dictionary] = []
	for entry in recipes:
		if entry is Dictionary and not StringName(entry.get("id", &"")).is_empty():
			result.append(entry.duplicate(true))
	return result

func _select_recipe(recipe_id: StringName) -> void:
	craft_recipe_id = recipe_id
	_confirming = false
	_message = ""
	_result_id = &""
	_queue_rebuild()

func _build_crafting(panel: Control) -> void:
	_label(panel, "Receitas de fabricação", Rect2(26, 160, 968, 50), 32, Design.TEXT)
	var recipes := _get_crafting_recipes()
	var scroll := ScrollContainer.new()
	scroll.name = "CraftRecipes"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	panel.add_child(scroll)
	scroll.position = Vector2(26, 218)
	scroll.size = Vector2(968, 512)
	_list_scroll = scroll
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 934
	stack.add_theme_constant_override("separation", 10)
	scroll.add_child(stack)
	for recipe in recipes:
		var recipe_id := StringName(recipe.get("id", &""))
		var output_id := StringName(recipe.get("output", &""))
		var output_item := Catalog.get_item(output_id)
		var row := Button.new()
		row.name = "CraftRecipe_" + String(recipe_id)
		row.custom_minimum_size = Vector2(934, 142)
		row.focus_mode = Control.FOCUS_NONE
		RoyalArt.adapted_button(row, recipe_id == craft_recipe_id)
		stack.add_child(row)
		if output_item != null and ResourceLoader.exists(output_item.icon_path):
			Premium.art(row, output_item.icon_path, Rect2(12, 14, 104, 104))
		var recipe_name := String(recipe.get("name", output_item.display_name if output_item != null else "Receita"))
		Premium.text(row, recipe_name, Rect2(128, 6, 782, 46), 29, Type.GOLD_INK, true)
		var recipe_details := _recipe_cost_summary(recipe)
		_label(row, recipe_details, Rect2(128, 52, 782, 76), 23, Design.MUTED, true)
		row.pressed.connect(_select_recipe.bind(recipe_id))
	if recipes.is_empty():
		stack.add_child(Design.make_label("Nenhuma receita disponível no catálogo.", Type.FONT_BODY, 30, Design.MUTED))
	scroll.set_deferred("scroll_vertical", _scroll_position)
	var selected_recipe := ForgeRecipes.recipe_for(craft_recipe_id)
	for recipe in recipes:
		if StringName(recipe.get("id", &"")) == craft_recipe_id:
			selected_recipe = recipe
			break
	var api_available := _rewards.has_method("preview_craft") and _rewards.has_method("craft_item")
	var preview: Dictionary = _rewards.call("preview_craft", craft_recipe_id) if api_available and craft_recipe_id != &"" else {}
	var valid := api_available and bool(preview.get("ok", false))
	_last_affordable = bool(preview.get("affordable", false))
	var material_text := "Selecione uma receita para conferir os materiais e o resultado."
	if not selected_recipe.is_empty():
		var item := Catalog.get_item(StringName(selected_recipe.get("output", &"")))
		material_text = "Resultado: %s\nAtributos possíveis: %s\n%s" % [item.display_name if item != null else String(selected_recipe.get("name", "Item")), _format_possible_attributes(selected_recipe), _recipe_cost_summary(selected_recipe)]
	if valid:
		var preview_recipe: Variant = preview.get("recipe", selected_recipe)
		var cost_text := _recipe_cost_summary(preview_recipe) if preview_recipe is Dictionary else _recipe_cost_summary(selected_recipe)
		var missing: Variant = preview.get("materials_missing", {})
		if missing is Dictionary and not missing.is_empty():
			cost_text += "\nFaltam: " + _format_materials(missing)
		material_text = "CUSTO DA RECEITA\n%s\nAtributos possíveis: %s\nResultado: %s" % [cost_text, _format_possible_attributes(preview.get("recipe", selected_recipe) if preview.get("recipe", selected_recipe) is Dictionary else selected_recipe), _craft_result_name(preview, selected_recipe)]
	var summary := Premium.plate(panel, Rect2(26, 748, 968, 300), "selected")
	_label(summary, material_text, Rect2(16, 8, 936, 220), 28, Design.MODAL_GOLD, true)
	var status := _message
	if not api_available:
		status = "Catálogo provisório para validação visual. As APIs de prévia e fabricação ainda não estão disponíveis; nenhum item será criado."
	elif craft_recipe_id == &"":
		status = "Escolha uma receita. Os valores exibidos estão marcados como provisórios."
	elif not valid:
		status = str(preview.get("error", "Não foi possível validar esta receita."))
	elif not bool(preview.get("affordable", false)):
		status = "Faltam moedas ou materiais para fabricar este item."
	elif _confirming:
		status = "Confirme o consumo dos materiais e moedas."
	elif _result_id != &"":
		status = "Fabricação concluída: %s" % _craft_result_name({"item_id": _result_id}, selected_recipe)
	else:
		status = "Receita e custos sujeitos a aprovação de balanceamento."
	_label(panel, status, Rect2(26, 1062, 968, 230), 28, Design.TEXT, true)
	var can_confirm := valid and bool(preview.get("affordable", false))
	var confirm := _button(panel, Rect2(26, 1391, 650 if _confirming else 968, 88), "CONFIRMAR FABRICAÇÃO" if _confirming else "FABRICAR", _confirm_craft, true)
	confirm.name = "ConfirmCraft"
	confirm.disabled = not can_confirm
	if _confirming:
		_button(panel, Rect2(692, 1391, 302, 88), "Cancelar", func() -> void:
			_confirming = false
			_queue_rebuild()
		)

func _confirm_craft() -> void:
	if not _rewards.has_method("preview_craft") or not _rewards.has_method("craft_item"):
		_message = "A fabricação ainda não está disponível. Nenhum item foi criado."
		_confirming = false
		_queue_rebuild()
		return
	var preview: Dictionary = _rewards.call("preview_craft", craft_recipe_id)
	if not bool(preview.get("ok", false)) or not bool(preview.get("affordable", false)):
		_message = str(preview.get("error", "A receita não está disponível."))
		_confirming = false
		_queue_rebuild()
		return
	if not _confirming:
		_confirming = true
		_queue_rebuild()
		return
	var result: Dictionary = _rewards.call("craft_item", craft_recipe_id)
	_confirming = false
	if bool(result.get("ok", false)):
		_result_id = StringName(result.get("item_id", &""))
		_message = "Fabricação concluída: %s ×%d" % [ _craft_result_name(result, ForgeRecipes.recipe_for(craft_recipe_id)), int(result.get("quantity", 1)) ]
		craft_recipe_id = &""
		_scroll_position = 0
	else:
		_message = str(result.get("error", "Falha ao fabricar item."))
	_queue_rebuild()

func _recipe_cost_summary(recipe: Dictionary) -> String:
	var costs := PackedStringArray()
	var materials: Variant = recipe.get("materials", {})
	if materials is Dictionary:
		for material_id in materials:
			var item := Catalog.get_item(StringName(material_id))
			costs.append("%s ×%d" % [item.display_name if item != null else String(material_id), int(materials[material_id])])
	var currency_cost := int(recipe.get("currency_cost", 0))
	if currency_cost > 0:
		costs.append("%d moedas" % currency_cost)
	if bool(recipe.get("provisional", false)):
		costs.append("Valores provisórios")
	return " · ".join(costs)

func _format_materials(materials: Variant) -> String:
	if not materials is Dictionary or materials.is_empty():
		return "Sem materiais retornados"
	var entries := PackedStringArray()
	for material_id in materials:
		var item := Catalog.get_item(StringName(material_id))
		entries.append("%s ×%d" % [item.display_name if item != null else String(material_id), int(materials[material_id])])
	return " · ".join(entries)

func _format_possible_attributes(recipe: Dictionary) -> String:
	var attributes: Variant = recipe.get("possible_attributes", [])
	if not attributes is Array or attributes.is_empty():
		return "Ver resultado da geração"
	var names := PackedStringArray()
	for attribute in attributes:
		names.append(str(attribute))
	return " · ".join(names)

func _craft_result_name(result: Dictionary, recipe: Dictionary) -> String:
	var item_id := StringName(result.get("item_id", recipe.get("output", &"")))
	var item := Catalog.get_item(item_id)
	return item.display_name if item != null else String(recipe.get("name", item_id))

func _build_disassembly(panel: Control) -> void:
	_label(panel, "Equipamentos disponíveis para desmontar", Rect2(26, 160, 968, 50), 30, Design.TEXT)
	var inventory: Dictionary = _rewards.call("get_inventory")
	var reserve: Dictionary = _rewards.call("get_reserved_inventory") if _rewards.has_method("get_reserved_inventory") else {}
	var reserved_ids: Dictionary = {}
	for reserved_id in reserve:
		if not inventory.has(reserved_id):
			inventory[reserved_id] = reserve[reserved_id]
			reserved_ids[StringName(reserved_id)] = true
	for selected_id in _disassembly_selection.duplicate():
		if not inventory.has(selected_id) or _disassembly_protection_reason(selected_id) != "":
			_disassembly_selection.erase(selected_id)
			_confirming = false
	var filter := OptionButton.new()
	filter.name = "DisassemblyRarityFilter"
	filter.add_theme_font_override("font", Type.FONT_BODY)
	filter.add_theme_font_size_override("font_size", 26)
	filter.add_theme_stylebox_override("normal", RoyalArt.adapted_style("button"))
	filter.get_popup().add_theme_font_override("font", Type.FONT_BODY)
	filter.get_popup().add_theme_stylebox_override("panel", Emerald.panel_style(Emerald.DARK, Emerald.EDGE))
	filter.get_popup().add_theme_font_size_override("font_size", 27)
	filter.add_item("Todas as raridades")
	for rarity_name in Catalog.RARITIES:
		filter.add_item(str(rarity_name))
	filter.select(_disassembly_rarity_filter + 1)
	panel.add_child(filter)
	filter.position = Vector2(26, 216)
	filter.size = Vector2(968, 64)
	filter.item_selected.connect(_set_disassembly_rarity_filter)
	var scroll := ScrollContainer.new()
	scroll.name = "DisassemblyItems"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	panel.add_child(scroll)
	scroll.position = Vector2(26, 292)
	scroll.size = Vector2(968, 590)
	_list_scroll = scroll
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 934
	stack.add_theme_constant_override("separation", 9)
	scroll.add_child(stack)
	var eligible_count := 0
	var ids: Array[StringName] = []
	for raw_id in inventory:
		var id := StringName(raw_id)
		var item := Catalog.get_item(id)
		if item != null and item.category == "equipment":
			ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var item_a := Catalog.get_item(a)
		var item_b := Catalog.get_item(b)
		return item_a.display_name.naturalcasecmp_to(item_b.display_name) < 0 if item_a != null and item_b != null else String(a) < String(b)
	)
	for id in ids:
		var item := Catalog.get_item(id)
		var data: Dictionary = Catalog.instances.get(id, {})
		var rarity := clampi(int(data.get("rarity", 0)), 0, Catalog.RARITIES.size() - 1)
		if _disassembly_rarity_filter >= 0 and rarity != _disassembly_rarity_filter:
			continue
		var protection := _disassembly_protection_reason(id)
		var can_select := protection.is_empty()
		var active := id in _disassembly_selection
		var row := Button.new()
		row.name = "DisassemblyItem_" + String(id)
		row.custom_minimum_size = Vector2(934, 120)
		row.focus_mode = Control.FOCUS_NONE
		RoyalArt.adapted_button(row, active)
		row.disabled = _confirming or not can_select
		stack.add_child(row)
		if ResourceLoader.exists(item.icon_path):
			Premium.art(row, item.icon_path, Rect2(14, 10, 94, 94))
		var color: Color = RARITY_COLORS[rarity]
		Premium.text(row, ("✓ " if active else "") + item.display_name, Rect2(124, 4, 790, 42), 27, color, true)
		var tags := "%s · ×%d" % [Catalog.RARITIES[rarity], int(inventory[id])]
		if reserved_ids.has(id):
			tags += " · Reserva"
		if not protection.is_empty():
			tags += " · " + protection
		elif not can_select:
			tags += " · Serviço de desmontagem indisponível"
		_label(row, tags, Rect2(124, 48, 790, 60), 22, Design.MUTED, true)
		row.pressed.connect(_toggle_disassembly_item.bind(id))
		if can_select:
			eligible_count += 1
	if ids.is_empty():
		stack.add_child(Design.make_label("Nenhum equipamento disponível para desmontar.", Type.FONT_BODY, 28, Design.MUTED))
	elif eligible_count == 0:
		stack.add_child(Design.make_label("Os itens equipados ou bloqueados ficam protegidos.", Type.FONT_BODY, 26, Design.MUTED))
	scroll.set_deferred("scroll_vertical", _scroll_position)
	var preview: Dictionary = {}
	var api_available := _rewards.has_method("preview_disassembly") and _rewards.has_method("disassemble_items")
	if api_available and not _disassembly_selection.is_empty():
		preview = _rewards.call("preview_disassembly", _disassembly_selection.duplicate())
	var preview_ok := api_available and bool(preview.get("ok", false)) and not _disassembly_selection.is_empty()
	var protected_text := ""
	var protected_ids: Variant = preview.get("protected_ids", [])
	if protected_ids is Array and not protected_ids.is_empty():
		protected_text = "\nItens protegidos: %d" % protected_ids.size()
	var summary_text := "Selecione equipamentos elegíveis. Itens equipados e bloqueados são protegidos."
	if preview_ok:
		summary_text = "Retorno previsto: %s%s" % [_format_materials(preview.get("returns", {})), protected_text]
	elif not api_available:
		summary_text = "A prévia real de desmontagem ainda não está disponível. Nenhum item será removido."
	elif not _disassembly_selection.is_empty():
		summary_text = str(preview.get("error", "Seleção indisponível.")) + protected_text
	var summary := Premium.plate(panel, Rect2(26, 902, 968, 222), "selected")
	_label(summary, "SELEÇÃO · %d equipamento(s)" % _disassembly_selection.size(), Rect2(16, 8, 936, 40), 26, Type.GOLD_INK)
	_label(summary, summary_text, Rect2(16, 52, 936, 152), 26, Design.MODAL_GOLD, true)
	var status := _message
	if _confirming:
		status = "Confirme a remoção permanente e o retorno provisório de materiais."
	elif status.is_empty() and preview_ok:
		status = "A prévia não remove itens. Bloqueios e equipagens são revalidados ao desmontar."
	elif status.is_empty() and not api_available:
		status = "Desmontagem indisponível até a integração do serviço de itens."
	_label(panel, status, Rect2(26, 1138, 968, 190), 28, Design.TEXT, true)
	var confirm := _button(panel, Rect2(26, 1391, 650 if _confirming else 968, 88), "CONFIRMAR DESMONTAGEM" if _confirming else "DESMONTAR SELECIONADOS", _confirm_disassembly, true)
	confirm.name = "ConfirmDisassembly"
	confirm.disabled = not preview_ok
	if _confirming:
		_button(panel, Rect2(692, 1391, 302, 88), "Cancelar", func() -> void:
			_confirming = false
			_queue_rebuild()
		)

func _set_disassembly_rarity_filter(index: int) -> void:
	_disassembly_rarity_filter = index - 1
	_scroll_position = 0
	_confirming = false
	_queue_rebuild()

func _toggle_disassembly_item(id: StringName) -> void:
	if _confirming or not _disassembly_protection_reason(id).is_empty():
		return
	if id in _disassembly_selection:
		_disassembly_selection.erase(id)
	else:
		_disassembly_selection.append(id)
	_message = ""
	_queue_rebuild()

func _disassembly_protection_reason(id: StringName) -> String:
	if not _rewards.has_method("is_item_locked") or not _rewards.has_method("equipped_count"):
		return "Proteção indisponível"
	if bool(_rewards.call("is_item_locked", id)):
		return "Bloqueado"
	if int(_rewards.call("equipped_count", id)) > 0:
		return "Equipado"
	return ""

func _confirm_disassembly() -> void:
	if not _rewards.has_method("preview_disassembly") or not _rewards.has_method("disassemble_items"):
		_message = "A desmontagem ainda não está disponível. Nenhum item foi removido."
		_confirming = false
		_queue_rebuild()
		return
	var preview: Dictionary = _rewards.call("preview_disassembly", _disassembly_selection.duplicate())
	if not bool(preview.get("ok", false)):
		_message = str(preview.get("error", "A seleção não pode ser desmontada."))
		_confirming = false
		_queue_rebuild()
		return
	if not _confirming:
		_confirming = true
		_queue_rebuild()
		return
	var result: Dictionary = _rewards.call("disassemble_items", _disassembly_selection.duplicate())
	_confirming = false
	if bool(result.get("ok", false)):
		var removed_value: Variant = result.get("removed", _disassembly_selection.size())
		var removed_count: int = removed_value.size() if removed_value is Array else int(removed_value)
		_message = "Desmontagem concluída: %d equipamento(s). Retorno: %s" % [removed_count, _format_materials(result.get("returns", {}))]
		_disassembly_selection.clear()
		_scroll_position = 0
	else:
		_message = str(result.get("error", "Falha ao desmontar equipamentos."))
	_queue_rebuild()

func select_enhancement(id: StringName) -> void:
	if not bool(_rewards.call("enhancement_eligible", id)):
		return
	enhancement_id = id
	_confirming = false
	_expected_enhancement = -1
	_message = ""
	_queue_rebuild()

func _confirm_enhancement() -> void:
	var preview: Dictionary = _rewards.call("preview_enhancement", enhancement_id)
	if not bool(preview.get("ok", false)) or not bool(preview.get("affordable", false)):
		return
	if not _confirming:
		_expected_enhancement = int(preview["current"])
		_confirming = true
		_queue_rebuild()
		return
	var result: Dictionary = _rewards.call("enhance_item", enhancement_id, _expected_enhancement)
	_confirming = false
	_expected_enhancement = -1
	_message = "Aprimoramento concluído: +%d!" % int(result.get("enhancement", 0)) if result.get("ok", false) else str(result.get("error", "Falha no aprimoramento."))
	_queue_rebuild()

func _build_enhancement(panel: Control) -> void:
	_label(panel, "Escolha um equipamento", Rect2(26, 160, 968, 56), 30, Design.TEXT)
	var showcase := Premium.plate(panel, Rect2(412, 223, 582, 550))
	showcase.clip_contents = true
	Premium.art(showcase, "res://ui/emerald/premium/forge_scene.svg", Rect2(0, 0, 582, 305), true)
	Premium.art(showcase, "res://ui/emerald/premium/item_altar.svg", Rect2(116, 8, 350, 290))
	Premium.rule(showcase, Rect2(20, 307, 542, 2))
	var chosen := Catalog.get_item(enhancement_id)
	if chosen != null:
		Premium.art(showcase, chosen.icon_path, Rect2(141, 28, 300, 270))
		var rarity_index := clampi(int(Catalog.instances.get(enhancement_id, {}).get("rarity", 0)), 0, 5)
		var rarity_label := Premium.text(showcase, Catalog.RARITIES[rarity_index], Rect2(20, 316, 542, 44), 27, RARITY_COLORS[rarity_index])
		rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var name_label := Premium.text(showcase, Presentation.title(chosen), Rect2(18, 366, 546, 60), 34, Type.INK, true)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label(showcase, "Aprimoramento com sucesso garantido", Rect2(24, 438, 534, 86), 26, Type.GOLD_INK, true)
	else:
		Premium.art(showcase, "res://ui/emerald/anvil.svg", Rect2(220, 84, 142, 142))
		var empty_title := _label(showcase, "Selecione uma peça\npara visualizar", Rect2(30, 330, 522, 170), 36, Type.SECONDARY, true)
		empty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scroll := ScrollContainer.new()
	scroll.name = "EnhancementItems"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	panel.add_child(scroll)
	scroll.position = Vector2(26, 223)
	scroll.size = Vector2(374, 550)
	_list_scroll = scroll
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 340
	stack.add_theme_constant_override("separation", 10)
	scroll.add_child(stack)
	var inventory: Dictionary = _rewards.call("get_inventory")
	var count := 0
	for raw_id in inventory:
		var id := StringName(raw_id)
		if not bool(_rewards.call("enhancement_eligible", id)):
			continue
		count += 1
		var item := Catalog.get_item(id)
		var data: Dictionary = Catalog.instances[id]
		var row := Button.new()
		row.name = "EnhanceItem_" + String(id)
		row.custom_minimum_size = Vector2(340, 120)
		row.focus_mode = Control.FOCUS_NONE
		RoyalArt.adapted_button(row, id == enhancement_id)
		stack.add_child(row)
		Premium.art(row, item.icon_path, Rect2(10, 16, 88, 88))
		Premium.text(row, Presentation.title(item), Rect2(108, 8, 220, 48), 24, RARITY_COLORS[clampi(int(data.get("rarity", 0)), 0, 5)], true)
		var tags := "Nv. %d" % int(data.get("level", 1))
		if int(_rewards.call("equipped_count", id)) > 0:
			tags += " · Equipado"
		if bool(_rewards.call("is_item_locked", id)):
			tags += " · Bloqueado"
		_label(row, tags, Rect2(108, 58, 220, 58), 21, Design.MUTED, true)
		row.pressed.connect(select_enhancement.bind(id))
	if count == 0:
		var empty := Design.make_label("Nenhum equipamento gerado disponível.", Design.FONT_BODY, 29, Design.MUTED)
		empty.custom_minimum_size = Vector2(340, 130)
		stack.add_child(empty)
	scroll.set_deferred("scroll_vertical", _scroll_position)
	var preview: Dictionary = _rewards.call("preview_enhancement", enhancement_id)
	var valid := bool(preview.get("ok", false))
	_last_affordable = bool(preview.get("affordable", false))
	if valid:
		Premium.plate(panel, Rect2(26, 780, 968, 336), "slot")
		_label(panel, "+%d → +%d    |    100%% de sucesso" % [int(preview["current"]), int(preview["next"])], Rect2(26, 783, 968, 62), 38, Design.MODAL_GOLD)
		var stats := ScrollContainer.new()
		stats.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(stats)
		stats.position = Vector2(26, 850)
		stats.size = Vector2(968, 262)
		var stats_stack := VBoxContainer.new()
		stats_stack.custom_minimum_size.x = 930
		stats.add_child(stats_stack)
		var before: Dictionary = preview["before"]
		var after: Dictionary = preview["after"]
		for key in before:
			var old_value := float(before[key])
			var next_value := float(after[key])
			var stat := Design.make_label("%s: %s → %s (%s)" % [Catalog.STAT_LABELS.get(key, key), Presentation.stat_value(str(key), old_value), Presentation.stat_value(str(key), next_value), Presentation.stat_value(str(key), next_value - old_value, true)], Type.FONT_BODY, 28, Design.SUCCESS_TEXT if next_value > old_value else Type.INK)
			stat.custom_minimum_size.y = 42
			stats_stack.add_child(stat)
		var costs := PackedStringArray(["Moedas: %d / %d" % [int(_rewards.call("get_currency_balance")), int(preview["cost"])]])
		for material in preview["materials"]:
			var item := Catalog.get_item(StringName(material))
			costs.append("%s: %d/%d%s" % [item.display_name, int(_rewards.call("get_item_quantity", material)), int(preview["materials"][material]), " (bloqueado)" if bool(_rewards.call("is_item_locked", material)) else ""])
		var cost_plate := Premium.plate(panel, Rect2(26, 1122, 968, 128), "selected")
		_label(cost_plate, "CUSTO DE APRIMORAMENTO", Rect2(16, 4, 936, 38), 25, Type.GOLD_INK)
		_label(cost_plate, "  ·  ".join(costs), Rect2(16, 44, 936, 80), 27, Type.INK, true)
	else:
		_label(panel, str(preview.get("error", "Selecione um equipamento.")), Rect2(26, 785, 968, 250), 34, Design.MUTED, true)
	var status := _message
	if _confirming:
		status = "Confirme o consumo de moedas e materiais. O equipamento será preservado."
	elif valid and not _last_affordable:
		status = "Moedas ou materiais insuficientes ou bloqueados."
	elif status.is_empty():
		status = "Aumenta os atributos originais em 5% por nível, até +15."
	_label(panel, status, Rect2(26, 1260, 968, 120), 29, Design.TEXT, true)
	var confirm := _button(panel, Rect2(26, 1391, 650 if _confirming else 968, 88), "CONFIRMAR" if _confirming else "APRIMORAR", _confirm_enhancement, true)
	confirm.name = "ConfirmEnhancement"
	confirm.disabled = not valid or not _last_affordable
	if _confirming:
		_button(panel, Rect2(692, 1391, 302, 88), "Cancelar", func() -> void:
			_confirming = false
			_expected_enhancement = -1
			_queue_rebuild()
		)
