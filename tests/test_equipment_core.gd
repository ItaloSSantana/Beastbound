extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var rewards := root.get_node("RewardManager")
	var roster := root.get_node("HeroRoster")
	var hero := roster.call("get_profile", &"tigran") as HeroProfile
	var original := float(hero.effective_attributes()["physical"])
	if rewards.call("equip_item", &"tigran", &"slime_jelly"):
		_fail("material equipado")
		return
	if not rewards.call("grant_item", &"training_sword", 1):
		_fail("obtenção de equipamento")
		return
	if rewards.call("get_item_quantity", &"training_sword") != 1 or not rewards.call("equip_item", &"tigran", &"training_sword"):
		_fail("equipar")
		return
	if float(hero.effective_attributes()["physical"]) != original + 12.0 or rewards.call("discard_item", &"training_sword", 1):
		_fail("atributos ou proteção de item equipado")
		return
	if rewards.call("equip_item", &"brutus", &"training_sword"):
		_fail("cópia equipada duas vezes")
		return
	if not rewards.call("unequip_item", &"tigran", &"weapon") or float(hero.effective_attributes()["physical"]) != original:
		_fail("desequipar")
		return
	print("PASS: equipar, posse, proteção e remoção de bônus")
	var catalog = preload("res://scripts/rewards/item_catalog.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 921
	var template: Array = catalog.TEMPLATES[0]
	var ids: Array[StringName] = []
	for i in range(3):
		var id: StringName = catalog.generate_reforged(rng, 10 + i * 10, 910001 + i, template, 2, "crit")
		ids.append(id)
		if not rewards.call("grant_item", id, 1):
			_fail("geração de itens para reforja")
			return
	var before: Dictionary = rewards.call("get_inventory")
	var coins: int = rewards.call("get_currency_balance")
	var preview: Dictionary = rewards.call("preview_reforge", ids, "crit")
	if not preview.get("ok", false) or int(preview["level"]) != 10 or not "crit" in preview["options"]:
		_fail("prévia, nível mínimo ou atributo garantido")
		return
	if rewards.call("reforge_items", [ids[0], ids[0], ids[2]], "crit").get("ok", false) or rewards.call("reforge_items", ids, "invalid").get("ok", false):
		_fail("reforja inválida aceita")
		return
	var other: StringName = catalog.generate_reforged(rng, 10, 910004, catalog.TEMPLATES[1], 2)
	var different_rank: StringName = catalog.generate_reforged(rng, 10, 910005, template, 3)
	rewards.call("grant_item", other, 1)
	rewards.call("grant_item", different_rank, 1)
	if rewards.call("preview_reforge", [ids[0], ids[1], other]).get("ok", false) or rewards.call("preview_reforge", [ids[0], ids[1], different_rank]).get("ok", false):
		_fail("mistura de tipo ou raridade aceita")
		return
	rewards.call("discard_item", other, 1)
	rewards.call("discard_item", different_rank, 1)
	rewards.set("_currency_balance", 0)
	if rewards.call("reforge_items", ids, "crit").get("ok", false):
		_fail("reforja sem moedas aceita")
		return
	rewards.set("_currency_balance", coins)
	rewards.call("set_item_locked", ids[0], true)
	if rewards.call("reforge_items", ids, "crit").get("ok", false):
		_fail("reforja de item bloqueado")
		return
	rewards.call("set_item_locked", ids[0], false)
	rewards.call("equip_item", &"tigran", ids[0])
	if rewards.call("reforge_items", ids, "crit").get("ok", false):
		_fail("reforja de item equipado")
		return
	rewards.call("unequip_item", &"tigran", &"weapon")
	if rewards.call("get_inventory") != before or rewards.call("get_currency_balance") != coins:
		_fail("tentativa inválida alterou inventário")
		return
	rewards.set("persistence_test_path", "user://test_reforge_economy.cfg")
	var result: Dictionary = rewards.call("reforge_items", ids, "crit")
	if not result.get("ok", false):
		_fail("reforja válida recusada")
		return
	var new_id := StringName(result["item_id"])
	var gear: Dictionary = catalog.instances[new_id]
	if int(gear["rarity"]) not in [2, 3] or not gear["modifiers"].has("crit") or catalog.template_for(new_id) != template or rewards.call("get_currency_balance") != coins - 300:
		_fail("raridade, atributo, tipo ou custo incorreto")
		return
	for id in ids:
		if rewards.call("get_item_quantity", id) != 0:
			_fail("material não consumido")
			return
	var cfg := ConfigFile.new()
	if cfg.load("user://test_reforge_economy.cfg") != OK or not cfg.get_value("economy", "gear_instances", {}).has(new_id) or rewards.call("get_item_quantity", new_id) != 1:
		_fail("persistência da reforja")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_reforge_economy.cfg"))
	print("PASS: reforja, atributo garantido, proteções, custo e persistência")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
