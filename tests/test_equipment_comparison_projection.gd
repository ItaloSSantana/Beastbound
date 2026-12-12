extends SceneTree

const ComparisonProjection = preload("res://scripts/rewards/equipment_comparison.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")

var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	Catalog.instances[&"test_current_armor"] = {"name": "Armadura atual de teste", "category": "equipment", "slot": &"armor", "modifiers": {"physical": 3.0}, "icon": ""}
	var hero := HeroProfile.new(&"tigran", "Tigran", "Guerreiro", true, 1000, 1000, 100, 40, 1.0, 10)
	hero.attribute_modifiers = {"skills": {"physical": 5.0}, "affinity": {"hp": 25.0}, "equipment": {"physical": 3.0}}
	var before := hero.effective_attributes()
	var projection: Dictionary = ComparisonProjection.preview(hero, &"training_sword", {"armor": &"test_current_armor"})
	_check(bool(projection.get("ok", false)), "equipment preview validates unlocked compatible hero")
	_check(float(projection.get("before", {}).get("physical", 0.0)) == float(before["physical"]), "preview uses current final attributes as baseline")
	_check(is_equal_approx(float(projection.get("after", {}).get("physical", 0.0)), float(before["physical"]) + 12.0), "preview includes candidate equipment modifier")
	_check(float(projection.get("after", {}).get("hp", 0.0)) == float(before["hp"]), "preview preserves unrelated affinity and skill sources")
	_check(hero.attribute_modifiers["equipment"]["physical"] == 3.0, "preview does not mutate persistent hero modifiers")
	_check((root.get_node("RewardManager").call("get_equipment", &"tigran") as Dictionary).is_empty(), "preview does not equip the candidate item")
	var incompatible: Dictionary = ComparisonProjection.preview(hero, &"training_staff", {})
	_check(not bool(incompatible.get("ok", false)), "preview refuses class/hero incompatible equipment")
	var locked := HeroProfile.new(&"brutus", "Brutus", "Guardião", false, 1200, 1200, 80, 70, 0.8, 10)
	_check(not bool(ComparisonProjection.preview(locked, &"training_accessory", {}).get("ok", false)), "preview refuses a locked hero")
	var destination := HeroProfile.new(&"fyra", "Fyra", "Maga", true, 900, 900, 100, 30, 1.0, 10)
	var source_transfer := HeroProfile.new(&"tigran", "Tigran", "Guerreiro", true, 1000, 1000, 100, 40, 1.0, 10)
	source_transfer.attribute_modifiers = {"equipment": {"hp": 100.0, "armor": 8.0}}
	var transfer: Dictionary = ComparisonProjection.preview_transfer(source_transfer, destination, &"training_armor", {"armor": &"training_armor"}, {})
	_check(bool(transfer.get("ok", false)), "transfer preview accepts an owned compatible equipped item")
	_check(float(transfer.get("source_after", {}).get("hp", 0.0)) < float(transfer.get("source_before", {}).get("hp", 0.0)), "transfer preview shows source hero losing the item contribution")
	_check(float(transfer.get("destination_after", {}).get("hp", 0.0)) > float(transfer.get("destination_before", {}).get("hp", 0.0)), "transfer preview shows destination hero gaining item stats")
	var two_handed_id := Catalog.generate_reforged(RandomNumberGenerator.new(), 10, 989991, Catalog.TEMPLATES[1], 0)
	var two_handed_hero := HeroProfile.new(&"brutus", "Brutus", "Guardião", true, 1200, 1200, 80, 70, 0.8, 10)
	Catalog.instances[&"test_brutus_offhand"] = {"name": "Broquel de teste", "category": "equipment", "slot": &"offhand", "hero": "brutus", "modifiers": {"block": 0.1}, "icon": ""}
	var rejected_offhand: Dictionary = ComparisonProjection.preview(two_handed_hero, &"test_brutus_offhand", {"weapon": two_handed_id})
	_check(bool(Catalog.is_two_handed(two_handed_id)), "two-handed fixture is valid")
	_check(not bool(rejected_offhand.get("ok", false)), "preview respects two-handed weapon slot restriction")
	_check((Catalog.instances.get(two_handed_id, {}) as Dictionary).size() > 0, "comparison does not destroy the source equipment definition")
	Catalog.instances.erase(two_handed_id)
	Catalog.instances.erase(&"test_brutus_offhand")
	Catalog.instances.erase(&"test_current_armor")
	print("Equipment comparison projection failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error(label)
