extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var heroes := [&"tigran", &"brutus", &"fyra", &"luma", &"niko"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 421
	var seen := {}
	for index in range(1, 501):
		var id := Catalog.generate(rng, 10, 900000 + index, heroes)
		var item := Catalog.get_item(id)
		if item.equipment_slot in [&"weapon", &"offhand"]:
			var owner := Catalog.required_hero(id)
			seen[owner] = true
			for hero in heroes:
				if Catalog.compatible_with(id, hero) != (hero == owner):
					printerr("FAIL: exclusive weapon ", id, " ", hero)
					quit(1)
					return
		Catalog.instances.erase(id)
	if seen.size() != heroes.size() or Catalog.compatible_with(&"training_sword", &"brutus") or Catalog.compatible_with(&"training_staff", &"niko"):
		printerr("FAIL: ownership coverage")
		quit(1)
		return
	print("PASS: exclusive weapons for all five heroes")
	quit(0)
