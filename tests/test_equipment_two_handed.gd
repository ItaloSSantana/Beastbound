extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var rewards := root.get_node("RewardManager")
	var roster := root.get_node("HeroRoster")
	var hero := roster.call("get_profile", &"brutus") as HeroProfile
	hero.is_unlocked = true
	var before := float(hero.effective_attributes()["armor"])
	var shield := &"gear_990001"
	var offhand := &"gear_990002"
	var weapon := &"gear_990003"
	for entry in [[shield, &"weapon", true, 16.0], [offhand, &"offhand", false, 4.0], [weapon, &"weapon", false, 5.0]]:
		Catalog.instances[entry[0]] = {"name": "Test", "category": "equipment", "slot": entry[1], "hero": "brutus", "two_handed": entry[2], "modifiers": {"armor": entry[3]}}
		if not rewards.call("grant_item", entry[0], 1):
			_fail("grant")
			return
	if not rewards.call("equip_item", &"brutus", offhand) or not rewards.call("equip_item", &"brutus", shield):
		_fail("equip shield")
		return
	var slots: Dictionary = rewards.call("get_equipment", &"brutus")
	if slots.has(&"offhand") or rewards.call("equip_item", &"brutus", offhand) or rewards.call("get_item_quantity", offhand) != 1:
		_fail("offhand occupancy")
		return
	if not is_equal_approx(float(hero.effective_attributes()["armor"]), before + 16.0):
		_fail("shield bonus")
		return
	if not rewards.call("equip_item", &"brutus", weapon) or not rewards.call("equip_item", &"brutus", offhand):
		_fail("release offhand")
		return
	if not is_equal_approx(float(hero.effective_attributes()["armor"]), before + 9.0):
		_fail("replacement bonus")
		return
	print("PASS: two-handed occupancy and attributes")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)
