extends RefCounted
## Pure storage planning. No persistence, signals, or manager-owned state.
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

static func used_slots(storage: Dictionary) -> int:
	var used := 0
	for quantity in storage.values():
		if int(quantity) > 0:
			used += 1
	return used

static func can_add_quantity_to(storage: Dictionary, capacity: int, item_id: StringName, quantity: int) -> bool:
	if quantity <= 0 or not ItemCatalogScript.has_item(item_id):
		return false
	if ItemCatalogScript.instances.has(item_id) and (quantity != 1 or storage.has(item_id)):
		return false
	return storage.has(item_id) or used_slots(storage) < capacity

static func set_quantity(storage: Dictionary, item_id: StringName, quantity: int) -> void:
	if quantity <= 0:
		storage.erase(item_id)
	else:
		storage[item_id] = quantity

static func string_name_keys(dictionary: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = []
	for raw_id in dictionary:
		result.append(StringName(raw_id))
	return result

static func storage_failure(reason: StringName) -> Dictionary:
	return {"success": false, "reason": reason, "storage_full": reason == &"storage_full" or reason == &"inventory_full" or reason == &"reserve_full"}

static func plan_additions(current_inventory: Dictionary, current_reserve: Dictionary, inventory_capacity: int, reserve_capacity: int, additions: Dictionary, preferred_destinations: Dictionary = {}) -> Dictionary:
	var inventory := current_inventory.duplicate(true)
	var reserved := _reservedcurrent_inventory.duplicate(true)
	var destinations := {}
	for raw_id in additions:
		var item_id := StringName(raw_id)
		var quantity_variant: Variant = additions[raw_id]
		if not ItemCatalogScript.has_item(item_id) or not quantity_variant is int or int(quantity_variant) <= 0:
			return storage_failure(&"invalid_item")
		var quantity := int(quantity_variant)
		if ItemCatalogScript.instances.has(item_id):
			if quantity != 1 or inventory.has(item_id) or reserved.has(item_id):
				return storage_failure(&"duplicate_unique_item")
		if inventory.has(item_id):
			inventory[item_id] = int(inventory[item_id]) + quantity
			destinations[item_id] = &"inventory"
		elif reserved.has(item_id):
			reserved[item_id] = int(reserved[item_id]) + quantity
			destinations[item_id] = &"reserve"
		elif StringName(preferred_destinations.get(item_id, &"")) == &"inventory" and used_slots(inventory) < inventory_capacity:
			inventory[item_id] = quantity
			destinations[item_id] = &"inventory"
		elif StringName(preferred_destinations.get(item_id, &"")) == &"reserve" and used_slots(reserved) < reserve_capacity:
			reserved[item_id] = quantity
			destinations[item_id] = &"reserve"
		elif used_slots(inventory) < inventory_capacity:
			inventory[item_id] = quantity
			destinations[item_id] = &"inventory"
		elif used_slots(reserved) < reserve_capacity:
			reserved[item_id] = quantity
			destinations[item_id] = &"reserve"
		else:
			return storage_failure(&"storage_full")
	return {"success": true, "inventory": inventory, "reserve": reserved, "destinations": destinations}
