extends RefCounted

const Catalog = preload("res://scripts/missions/mission_catalog.gd")
var data: Dictionary = {}

func restore(saved: Variant) -> void:
	data.clear()
	if not saved is Dictionary:
		return
	for category in Catalog.PERIODS:
		var entry: Variant = saved.get(category, null)
		if not entry is Dictionary or not entry.get("counts", {}) is Dictionary or not entry.get("claimed", {}) is Dictionary:
			continue
		var counts := {}
		for metric in entry.get("counts", {}):
			if entry["counts"][metric] is int:
				counts[str(metric)] = maxi(0, int(entry["counts"][metric]))
		var claimed := {}
		for id in entry.get("claimed", {}):
			if entry["claimed"][id] == true:
				claimed[str(id)] = true
		data[category] = {"key": int(entry.get("key", 0)), "counts": counts, "claimed": claimed}

func refresh(now: int) -> bool:
	var changed := false
	for category in Catalog.PERIODS:
		var key := Catalog.period_key(category, now)
		# Never reopen an expired period when the local clock moves backwards.
		if not data.has(category) or key > int(data[category]["key"]):
			data[category] = {"key": key, "counts": {}, "claimed": {}}
			changed = true
	return changed

func record(metric: String, amount: int, now: int) -> bool:
	var changed := refresh(now)
	if metric not in Catalog.EVENTS or amount <= 0:
		return changed
	for category in Catalog.PERIODS:
		var counts: Dictionary = data[category]["counts"]
		var cap := 0
		for definition in Catalog.DEFINITIONS:
			if definition["category"] == category and definition["metric"] == metric:
				cap = maxi(cap, int(definition["goal"]))
		var previous := int(counts.get(metric, 0))
		if cap > previous:
			counts[metric] = mini(cap, previous + amount)
			changed = true
	return changed

func record_peak(metric: String, value: int, now: int) -> bool:
	var changed := refresh(now)
	var counts: Dictionary = data["journey"]["counts"]
	if value > int(counts.get(metric, 0)):
		counts[metric] = value
		changed = true
	return changed

func entries(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not data.has(category):
		return result
	var saved: Dictionary = data[category]
	for definition in Catalog.DEFINITIONS:
		if definition["category"] != category:
			continue
		var entry: Dictionary = definition.duplicate(true)
		entry["progress"] = mini(int(entry["goal"]), int(saved["counts"].get(entry["metric"], 0)))
		entry["claimed"] = bool(saved["claimed"].get(entry["id"], false))
		entry["ready"] = not entry["claimed"] and int(entry["progress"]) >= int(entry["goal"])
		result.append(entry)
	return result

func claimable(id: String) -> Dictionary:
	var definition := Catalog.definition(id)
	if definition.is_empty():
		return {}
	for entry in entries(str(definition["category"])):
		if entry["id"] == id and entry["ready"]:
			return entry
	return {}

func mark_claimed(entry: Dictionary) -> void:
	data[entry["category"]]["claimed"][entry["id"]] = true
