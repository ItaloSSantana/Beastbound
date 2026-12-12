extends SceneTree

var failures := 0

func compare(unit: CombatantData, label: String) -> void:
	CombatantData.lab_cache_enabled = false
	var reference := unit.attributes()
	CombatantData.lab_cache_enabled = true
	var actual := unit.attributes()
	if reference != actual or reference != unit.attributes():
		failures += 1
		push_error("Attribute cache mismatch: " + label)
	actual["hp"] = -1.0
	if unit.attributes() != reference:
		failures += 1
		push_error("Attribute cache mutable return: " + label)

func _initialize() -> void:
	var unit := CharacterCatalog.create_profile(&"tigran").create_combatant()
	compare(unit, "base")
	unit.attribute_modifiers = {"equipment": {"hp": 100.0, "percent": {"armor": 0.2}}}
	compare(unit, "equipment")
	unit.attribute_modifiers["equipment"]["percent"]["armor"] = 0.4
	compare(unit, "nested mutation")
	unit.talent_ranks = {"frenzy": 1, "last": 1, "steel": 1}
	unit.current_hp = roundi(unit.max_hp * 0.35)
	compare(unit, "frenzy")
	unit.current_hp = roundi(unit.max_hp * 0.2)
	compare(unit, "last")
	unit.living_ally = true
	compare(unit, "ally")
	unit.apply_skill_guard(0.2, 2.0)
	compare(unit, "guard")
	unit.advance_skill_cooldowns(3.0)
	compare(unit, "guard expired")
	for kind in [&"slow", &"curse", &"blind"]:
		unit.status_effects.apply(kind, 2.0, 0.3, &"slime", 0.0, 0.5)
		compare(unit, str(kind))
	unit.status_effects.advance(3.0)
	compare(unit, "expired status")
	unit.attack += 5
	compare(unit, "base stat changed")
	CombatantData.lab_cache_enabled = false
	print("Cache failures: %d" % failures)
	quit(1 if failures else 0)
