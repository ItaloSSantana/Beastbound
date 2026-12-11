extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Presentation = preload("res://scripts/ui/equipment_presentation.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_check(Presentation.stat_value("crit", 0.035, true) == "+3,5%", "Percent formatting")
	_check(Presentation.stat_value("hp", -20.0, true) == "−20", "Negative formatting")
	_check(Presentation.stat_value("hp", 0.0, true) == "0", "Zero formatting")
	var original := Catalog.instances.duplicate(true)
	Catalog.instances[&"test_ui_weapon"] = {"name": "Arma teste", "category": "equipment", "slot": &"weapon", "modifiers": {"physical": 12.0}}
	Catalog.instances[&"test_ui_offhand"] = {"name": "Escudo teste", "category": "equipment", "slot": &"offhand", "modifiers": {"armor": 8.0}}
	Catalog.instances[&"test_ui_two_handed"] = {"name": "Arma dupla teste", "category": "equipment", "slot": &"weapon", "two_handed": true, "modifiers": {"physical": 20.0}}
	var slots := {&"weapon": &"test_ui_weapon", &"offhand": &"test_ui_offhand"}
	var combined := Presentation.displaced_modifiers(Catalog.get_item(&"test_ui_two_handed"), slots)
	_check(combined == {"physical": 12.0, "armor": 8.0}, "Two-handed comparison includes both displaced items")
	var single := Presentation.displaced_modifiers(Catalog.get_item(&"test_ui_weapon"), slots)
	_check(single == {"physical": 12.0}, "One-handed comparison keeps offhand")
	_check(slots.size() == 2, "Presentation must not mutate equipment")
	Catalog.instances = original
	print("Equipment presentation failures: ", failures)
	quit(0 if failures == 0 else 1)
