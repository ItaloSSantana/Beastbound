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
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
