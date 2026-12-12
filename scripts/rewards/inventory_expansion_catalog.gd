class_name InventoryExpansionCatalog
extends RefCounted

## Provisional in-game prices. These are configuration values, not approved economy balance.
const CAPACITY := 40
const MAX_CAPACITY := 100
const EXPANSIONS: Array[Dictionary] = [
	{"capacity": 50, "cost": 500, "provisional": true},
	{"capacity": 60, "cost": 1000, "provisional": true},
	{"capacity": 70, "cost": 2000, "provisional": true},
	{"capacity": 80, "cost": 4000, "provisional": true},
	{"capacity": 90, "cost": 6000, "provisional": true},
	{"capacity": 100, "cost": 9000, "provisional": true},
]

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in EXPANSIONS:
		result.append(entry.duplicate(true))
	return result
