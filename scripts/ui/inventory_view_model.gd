extends RefCounted
## Presentation queries; RewardManager remains the transaction authority.
var _rewards: Node
func configure(rewards: Node) -> void:
	_rewards = rewards
func inventory(reserve: bool) -> Dictionary:
	return _rewards.call("get_reserved_inventory" if reserve else "get_inventory")
func quantity(item_id: StringName, reserve: bool) -> int:
	return int(_rewards.call("get_reserved_item_quantity" if reserve else "get_item_quantity", item_id))
func eligible(item_id: StringName) -> bool:
	return not bool(_rewards.call("is_item_locked", item_id)) and int(_rewards.call("equipped_count", item_id)) == 0
func eligible_ids(ids: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for value in ids:
		var id := StringName(value)
		if eligible(id):
			result.append(id)
	return result
func can_withdraw(ids: Array[StringName]) -> bool:
	if ids.is_empty():
		return false
	var current := inventory(false)
	var needed := 0
	for id in ids:
		if not current.has(id):
			needed += 1
	return needed <= int(_rewards.call("get_inventory_capacity")) - int(_rewards.call("get_inventory_used_slots"))
func toggle_lock(item_id: StringName) -> bool:
	if item_id.is_empty():
		return false
	return bool(_rewards.call("set_item_locked", item_id, not is_locked(item_id)))
func is_locked(item_id: StringName) -> bool:
	return not item_id.is_empty() and bool(_rewards.call("is_item_locked", item_id))

func discard_preview(ids: Array[StringName], reserve: bool) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for id in ids:
		var amount := quantity(id, reserve)
		if amount <= 0 or is_locked(id):
			continue
		var definition := preload("res://scripts/rewards/item_catalog.gd").get_item(id) as ItemDefinition
		if definition != null:
			entries.append({"id": id, "name": definition.display_name, "quantity": amount, "reserve": reserve})
	return entries

func confirm_discard(entries: Array, reserve: bool, multiple: bool) -> bool:
	if entries.is_empty() or (not multiple and entries.size() != 1):
		return false
	var ids: Array[StringName] = []
	for entry in entries:
		var id := StringName(entry["id"])
		var amount := int(entry["quantity"])
		var current := quantity(id, reserve)
		if bool(entry.get("reserve", false)) != reserve or amount <= 0 or is_locked(id) or current < amount or (multiple and current != amount) or ids.has(id):
			return false
		ids.append(id)
	if multiple:
		return bool(_rewards.call("discard_reserved_items" if reserve else "discard_items", ids))
	return bool(_rewards.call("discard_reserved_item" if reserve else "discard_item", ids[0], int(entries[0]["quantity"])))

func withdraw(ids: Array[StringName], multiple: bool) -> bool:
	if ids.is_empty():
		return false
	if multiple:
		return bool(_rewards.call("withdraw_reserved_items", ids))
	return ids.size() == 1 and bool(_rewards.call("withdraw_reserved_item", ids[0]))

func expand() -> bool:
	return bool(_rewards.call("expand_inventory_capacity"))

func toggle_equipment(hero_id: StringName, item_id: StringName) -> bool:
	var definition := preload("res://scripts/rewards/item_catalog.gd").get_item(item_id)
	if definition == null or definition.equipment_slot.is_empty():
		return false
	var slots: Dictionary = _rewards.call("get_equipment", hero_id)
	if StringName(slots.get(definition.equipment_slot, &"")) == item_id:
		return bool(_rewards.call("unequip_item", hero_id, definition.equipment_slot))
	return bool(_rewards.call("equip_item", hero_id, item_id))

func equipment_owner(item_id: StringName) -> StringName:
	return StringName(_rewards.call("get_equipment_owner", item_id))
