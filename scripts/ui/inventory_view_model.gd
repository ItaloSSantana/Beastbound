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
