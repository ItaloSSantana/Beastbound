extends RefCounted
class_name RewardSettlementService

## Pure application planning for a reward settlement.
## It validates storage and computes the next currency balance without mutating
## RewardManager, emitting signals, or touching the SceneTree.
const StorageService = preload("res://scripts/rewards/storage_service.gd")

static func plan(current_currency: int, current_inventory: Dictionary, current_reserve: Dictionary, inventory_capacity: int, reserve_capacity: int, coin_delta: int, additions: Dictionary, preferred_destinations: Dictionary = {}) -> Dictionary:
	if current_currency < 0 or coin_delta < 0:
		return {"success": false, "reason": &"invalid_currency"}
	var storage := StorageService.plan_additions(current_inventory, current_reserve, inventory_capacity, reserve_capacity, additions, preferred_destinations)
	if not bool(storage.get("success", false)):
		return storage
	return {
		"success": true,
		"currency": current_currency + coin_delta,
		"inventory": storage["inventory"],
		"reserve": storage["reserve"],
		"destinations": storage["destinations"],
	}
