extends RefCounted
## Side-effect-free projection of a real equipment change on resolved hero stats.

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const CombatAttributes = preload("res://scripts/combat/combat_attributes.gd")

static func preview(hero: HeroProfile, item_id: StringName, current_slots: Dictionary) -> Dictionary:
	if hero == null or not hero.is_unlocked:
		return {"ok": false, "reason": "Herói bloqueado ou indisponível."}
	var item := Catalog.get_item(item_id)
	if item == null or item.category != "equipment":
		return {"ok": false, "reason": "Selecione um equipamento."}
	if not Catalog.compatible_with(item_id, hero.id):
		return {"ok": false, "reason": "Equipamento incompatível com este herói."}
	var after_slots := current_slots.duplicate(true)
	var displaced: Array[StringName] = []
	var old_in_slot := StringName(after_slots.get(item.equipment_slot, &""))
	if old_in_slot != &"":
		displaced.append(old_in_slot)
		after_slots.erase(item.equipment_slot)
	if item.equipment_slot == &"weapon" and Catalog.is_two_handed(item_id):
		var offhand := StringName(after_slots.get(&"offhand", &""))
		if offhand != &"":
			displaced.append(offhand)
			after_slots.erase(&"offhand")
	if item.equipment_slot == &"offhand" and Catalog.is_two_handed(StringName(after_slots.get(&"weapon", &""))):
		return {"ok": false, "reason": "A arma principal ocupa as duas mãos."}
	after_slots[item.equipment_slot] = item_id
	var before := hero.effective_attributes()
	var after := _resolve_slots(hero, after_slots)
	var delta := {}
	for key in after:
		var old_value := float(before.get(key, 0.0))
		var new_value := float(after[key])
		if not is_equal_approx(old_value, new_value):
			delta[key] = new_value - old_value
	return {
		"ok": true,
		"hero_id": hero.id,
		"item_id": item_id,
		"slot": item.equipment_slot,
		"current_item_id": old_in_slot,
		"displaced_item_ids": displaced,
		"before": before,
		"after": after,
		"delta": delta,
		"compatible": true,
	}

static func preview_transfer(source: HeroProfile, destination: HeroProfile, item_id: StringName, source_slots: Dictionary, destination_slots: Dictionary) -> Dictionary:
	if source == null or destination == null or not source.is_unlocked or not destination.is_unlocked:
		return {"ok": false, "reason": "Os dois heróis precisam estar desbloqueados."}
	var item := Catalog.get_item(item_id)
	if item == null or not Catalog.compatible_with(item_id, destination.id):
		return {"ok": false, "reason": "Equipamento incompatível com o herói de destino."}
	if StringName(source_slots.get(item.equipment_slot, &"")) != item_id:
		return {"ok": false, "reason": "O equipamento não está equipado no herói de origem."}
	var destination_projection := preview(destination, item_id, destination_slots)
	if not bool(destination_projection.get("ok", false)):
		return destination_projection
	var source_after_slots := source_slots.duplicate(true)
	source_after_slots.erase(item.equipment_slot)
	return {
		"ok": true,
		"item_id": item_id,
		"source_hero_id": source.id,
		"destination_hero_id": destination.id,
		"source_before": source.effective_attributes(),
		"source_after": _resolve_slots(source, source_after_slots),
		"destination_before": destination_projection["before"],
		"destination_after": destination_projection["after"],
		"destination_delta": destination_projection["delta"],
		"displaced_item_ids": destination_projection["displaced_item_ids"],
	}

static func _resolve_slots(hero: HeroProfile, slots: Dictionary) -> Dictionary:
	var modifiers := hero.attribute_modifiers.duplicate(true)
	var equipment_modifiers := {}
	for equipped_id_variant in slots.values():
		var equipped_item := Catalog.get_item(StringName(equipped_id_variant))
		if equipped_item == null:
			continue
		for key in equipped_item.modifiers:
			equipment_modifiers[key] = float(equipment_modifiers.get(key, 0.0)) + float(equipped_item.modifiers[key])
	modifiers["equipment"] = equipment_modifiers
	var base := CombatAttributes.base_values(hero.id, hero.max_hp, hero.attack, hero.defense, hero.attack_speed)
	return CombatAttributes.resolve(base, modifiers)
