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
	var drop_seed := -1
	for candidate in range(1, 10000):
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var outcome: Dictionary = rewards.call("roll_enemy_rewards", &"mushroom", 1, rng)
		for drop in outcome.get("items", []):
			if drop["item_id"] == &"training_sword":
				drop_seed = candidate
				break
		if drop_seed >= 0:
			break
	if drop_seed < 0:
		_fail("semente de obtenção")
		return
	var drop_rng := RandomNumberGenerator.new()
	drop_rng.seed = drop_seed
	rewards.call("begin_run")
	rewards.call("begin_wave", 1, [&"tigran"])
	rewards.call("register_enemy_defeat", &"mushroom", 1, "equipment-test", [&"tigran"], drop_rng)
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
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
