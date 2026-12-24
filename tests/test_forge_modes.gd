extends SceneTree

var failures := 0
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var packed := load("res://scripts/ui/reforge_view.gd")
	var forge := packed.new() as Control
	forge.name = "ForgeTest"
	forge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(forge)
	await process_frame
	await process_frame
	_check(forge.find_child("ReforgeBack", true, false) is Button, "Forja apresenta retorno")
	var chrome := forge.get_node_or_null("RoyalPageChrome") as Panel
	_check(chrome != null and (chrome.get_theme_stylebox("panel") as StyleBoxTexture).texture == preload("res://ui/figma_screens/dialog.png"), "Forja usa a moldura do Figma")
	_check(forge.find_child("EnhancementTab", true, false) is Button, "Aba Aprimorar existe")
	_check(forge.find_child("ReforgeTab", true, false) is Button, "Aba Reforjar existe")
	_check(forge.find_child("CraftingTab", true, false) is Button, "Aba Fabricar existe")
	_check(forge.find_child("DisassemblyTab", true, false) is Button, "Aba Desmontar existe")
	_check(forge.find_child("ReforgeItems", true, false) is ScrollContainer, "Aba Reforjar mantém o modo funcional existente")

	await _tap_tab(forge, "EnhancementTab", "enhancement", "EnhancementItems")
	await _tap_tab(forge, "ReforgeTab", "reforge", "ReforgeItems")
	await _tap_tab(forge, "CraftingTab", "craft", "CraftRecipes")
	var confirm_craft := forge.find_child("ConfirmCraft", true, false) as Button
	var rewards := root.get_node("RewardManager")
	if not rewards.has_method("preview_craft") or not rewards.has_method("craft_item"):
		_check(confirm_craft != null and confirm_craft.disabled, "Fabricar não finge sucesso quando API está indisponível")
		var visible_status := false
		for child in forge.get_children():
			var labels := child.find_children("*", "Label", true, false)
			for label in labels:
				if (label as Label).text.contains("nenhum item será criado"):
					visible_status = true
		_check(visible_status, "Fabricar informa que a API está indisponível")
	await _tap_tab(forge, "DisassemblyTab", "disassembly", "DisassemblyItems")
	var confirm_disassembly := forge.find_child("ConfirmDisassembly", true, false) as Button
	if not rewards.has_method("preview_disassembly") or not rewards.has_method("disassemble_items"):
		_check(confirm_disassembly != null and confirm_disassembly.disabled, "Desmontar não finge sucesso quando API está indisponível")
	await _tap_tab(forge, "EnhancementTab", "enhancement", "EnhancementItems")
	_check(forge.find_child("ConfirmEnhancement", true, false) is Button, "Retorno a Aprimorar mantém a ação atual")
	await _tap_tab(forge, "ReforgeTab", "reforge", "ReforgeItems")
	_check(forge.find_child("ConfirmReforge", true, false) is Button, "Retorno a Reforjar mantém a ação atual")
	await _test_disassembly_selection(forge, rewards)
	forge.call("close")
	await process_frame
	print("Forge mode failures: %d" % failures)
	quit(1 if failures else 0)

func _tap_tab(forge: Control, button_name: String, expected_mode: String, expected_node: String) -> void:
	var button := forge.find_child(button_name, true, false) as Button
	_check(button != null, "Aba encontrada: %s" % button_name)
	if button == null:
		return
	button.emit_signal("pressed")
	await process_frame
	await process_frame
	_check(str(forge.get("mode")) == expected_mode, "Aba %s atualiza o modo" % button_name)
	_check(forge.find_child(expected_node, true, false) != null, "Conteúdo da aba %s renderiza" % button_name)

func _test_disassembly_selection(forge: Control, rewards: Node) -> void:
	ItemCatalogScript.instances[&"forge_common_probe"] = {"name": "Peça comum", "description": "Teste", "category": "equipment", "icon": "res://inventory_ui/Components/beastbound/equipment/icons/armor.svg", "slot": &"armor", "modifiers": {"hp": 1.0}, "rarity": 0, "level": 1}
	ItemCatalogScript.instances[&"forge_rare_probe"] = {"name": "Peça rara", "description": "Teste", "category": "equipment", "icon": "res://inventory_ui/Components/beastbound/equipment/icons/armor.svg", "slot": &"armor", "modifiers": {"hp": 1.0}, "rarity": 2, "level": 1}
	rewards.set("_inventory", {&"training_accessory": 1, &"training_sword": 1, &"training_armor": 1, &"forge_common_probe": 1, &"forge_rare_probe": 1})
	rewards.set("_equipped", {&"tigran": {&"weapon": &"training_sword"}})
	rewards.set("_locked_items", {&"training_armor": true})
	forge.call("set_mode", "disassembly")
	await process_frame
	await process_frame
	var equipped_row := forge.find_child("DisassemblyItem_training_sword", true, false) as Button
	var locked_row := forge.find_child("DisassemblyItem_training_armor", true, false) as Button
	_check(equipped_row != null and equipped_row.disabled, "Desmontagem protege equipamento equipado")
	_check(locked_row != null and locked_row.disabled, "Desmontagem protege item bloqueado")
	var accessory_row := forge.find_child("DisassemblyItem_training_accessory", true, false) as Button
	var common_row := forge.find_child("DisassemblyItem_forge_common_probe", true, false) as Button
	_check(accessory_row != null and not accessory_row.disabled and common_row != null and not common_row.disabled, "Itens elegíveis aceitam seleção múltipla")
	if accessory_row != null and common_row != null:
		accessory_row.emit_signal("pressed")
		await process_frame
		await process_frame
		common_row = forge.find_child("DisassemblyItem_forge_common_probe", true, false) as Button
		if common_row != null:
			common_row.emit_signal("pressed")
			await process_frame
			await process_frame
		_check((forge.get("_disassembly_selection") as Array).size() == 2, "Seleção em lote mantém os itens escolhidos")
	var filter := forge.find_child("DisassemblyRarityFilter", true, false) as OptionButton
	_check(filter != null, "Filtro de raridade existe")
	if filter != null:
		filter.emit_signal("item_selected", 3)
		await process_frame
		await process_frame
		_check(forge.find_child("DisassemblyItem_forge_rare_probe", true, false) != null, "Filtro apresenta a raridade selecionada")
		_check(forge.find_child("DisassemblyItem_forge_common_probe", true, false) == null, "Filtro remove raridades não selecionadas")
	var confirm := forge.find_child("ConfirmDisassembly", true, false) as Button
	var preview: Dictionary = rewards.call("preview_disassembly", [&"training_accessory", &"forge_common_probe"])
	_check(bool(preview.get("ok", false)) and int(preview.get("removed", 0)) == 2, "serviço valida prévia da desmontagem múltipla")
	_check(confirm != null and not confirm.disabled, "desmontagem habilita confirmação somente com prévia válida")
	var jelly_before := int(rewards.call("get_item_quantity", &"slime_jelly"))
	var result: Dictionary = rewards.call("disassemble_items", [&"training_accessory", &"forge_common_probe"])
	_check(bool(result.get("ok", false)), "serviço conclui desmontagem após confirmação")
	_check(not (rewards.call("get_inventory") as Dictionary).has(&"training_accessory") and not (rewards.call("get_inventory") as Dictionary).has(&"forge_common_probe"), "equipamentos desmontados são removidos sem duplicação")
	_check(int(rewards.call("get_item_quantity", &"slime_jelly")) > jelly_before, "materiais retornados entram no armazenamento real")
	ItemCatalogScript.instances.erase(&"forge_common_probe")
	ItemCatalogScript.instances.erase(&"forge_rare_probe")

func _check(condition: bool, message: String) -> void:
	print("%s %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		failures += 1
		push_error(message)
