extends RefCounted
const Rules = preload("res://scripts/rewards/auto_loot_rules.gd")
var _model: RefCounted

func configure(model: RefCounted) -> void:
	_model = model

func rules() -> Array[Dictionary]:
	return _model.call("get_rules")

func destruction_enabled() -> bool:
	return bool(_model.get("destruction_enabled"))

func can_add(count: int) -> bool:
	return count < Rules.MAX_RULES

func new_rule() -> Dictionary:
	var serial := Time.get_ticks_usec()
	return {
		"id": "loot_%d" % serial,
		"enabled": true,
		"priority": 0,
		"category": "any",
		"item_type": "any",
		"destination": "reserve",
		"rarity_min": -1,
		"rarity_max": 5,
		"level_min": 0,
		"level_max": 0,
		"inventory_space": "any",
		"reserve_space": "any",
		"slot": "",
		"weapon_family": "",
		"material_id": "",
		"material_family": "",
		"allow_destructive": false,
	}

func save(candidate: Array[Dictionary], destructive: bool) -> StringName:
	var previous := rules()
	var previous_destructive := destruction_enabled()
	if not bool(_model.call("set_rules", candidate)):
		return &"invalid"
	_model.call("set_destruction_enabled", destructive)
	if not bool(_model.call("save_rules")):
		_model.call("set_rules", previous)
		_model.call("set_destruction_enabled", previous_destructive)
		return &"save_failed"
	return &"ok"
