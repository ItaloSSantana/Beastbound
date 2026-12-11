extends RefCounted
# Read-only equipment presentation; RewardManager remains the authority.
const Catalog = preload("res://scripts/rewards/item_catalog.gd")

static func title(item: ItemDefinition) -> String:
	var boost := Catalog.enhancement(item.id)
	return item.display_name + (" +%d" % boost if boost > 0 else "")

static func stat_value(key: String, value: float, signed: bool = false) -> String:
	var percent := key in Catalog.PERCENT_KEYS
	var number := value * (100.0 if percent else 1.0)
	var result := ("%.2f" % absf(number)).rstrip("0").rstrip(".").replace(".", ",")
	var prefix := "−" if number < -0.00001 else "+" if signed and number > 0.00001 else ""
	return prefix + result + ("%" if percent else "")

static func displaced_modifiers(item: ItemDefinition, slots: Dictionary) -> Dictionary:
	var previous: Dictionary = {}
	var replaced_slots: Array[StringName] = [item.equipment_slot]
	if item.equipment_slot == &"weapon" and Catalog.is_two_handed(item.id):
		replaced_slots.append(&"offhand")
	for slot in replaced_slots:
		var old := Catalog.get_item(StringName(slots.get(slot, &"")))
		if old != null:
			for key in old.modifiers:
				previous[key] = float(previous.get(key, 0.0)) + float(old.modifiers[key])
	return previous

static func stats_text(modifiers: Dictionary) -> String:
	var lines := PackedStringArray()
	for key in modifiers:
		lines.append("%s: %s" % [Catalog.STAT_LABELS.get(key, key), stat_value(str(key), float(modifiers[key]), true)])
	return "\n".join(lines)

static func equip_block_reason(item: ItemDefinition, hero: HeroProfile, rewards: Node, slots: Dictionary) -> String:
	if hero == null or not hero.is_unlocked:
		return "Selecione um herói recrutado."
	if not Catalog.compatible_with(item.id, hero.id):
		return "Incompatível com o herói selecionado."
	if StringName(slots.get(item.equipment_slot, &"")) == item.id:
		return ""
	if int(rewards.call("equipped_count", item.id)) >= int(rewards.call("get_item_quantity", item.id)):
		return "Equipamento em uso; não há outra unidade disponível."
	if item.equipment_slot == &"offhand" and Catalog.is_two_handed(StringName(slots.get(&"weapon", &""))):
		return "A arma principal ocupa as duas mãos."
	return ""
