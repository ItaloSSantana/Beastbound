extends RefCounted

const DEMO_ARGUMENT := "--beastbound-demo-inventory"

const DEMO_ENTRIES: Array[Dictionary] = [
	{
		"item_id": &"slime_jelly",
		"display_name": "Gelatina de Slime",
		"quantity": 2,
		"is_demo_data": true,
	},
	{
		"item_id": &"mushroom_spore",
		"display_name": "Esporo de Cogumelo",
		"quantity": 5,
		"is_demo_data": true,
	},
	{
		"item_id": &"demo_token",
		"display_name": "Token",
		"quantity": 1,
		"is_demo_data": true,
	},
	{
		"item_id": &"demo_moon_shard",
		"display_name": "Fragmento Lunar",
		"quantity": 10,
		"is_demo_data": true,
	},
	{
		"item_id": &"demo_forest_essence",
		"display_name": "Fragmentos do Coração da Floresta Eterna",
		"quantity": 12,
		"is_demo_data": true,
	},
]

static var _test_override_active := false
static var _test_override_enabled := false

static func is_enabled() -> bool:
	if _test_override_active:
		return _test_override_enabled
	return OS.get_cmdline_user_args().has(DEMO_ARGUMENT)

static func set_enabled_for_tests(enabled: bool) -> void:
	_test_override_active = true
	_test_override_enabled = enabled

static func clear_test_override() -> void:
	_test_override_active = false
	_test_override_enabled = false

static func get_entries() -> Array[Dictionary]:
	return DEMO_ENTRIES.duplicate(true)

static func get_entry(item_id: StringName) -> Dictionary:
	for entry_variant in DEMO_ENTRIES:
		var entry: Dictionary = entry_variant
		if StringName(entry.get("item_id", &"")) == item_id:
			return entry.duplicate(true)
	return {}

static func has_entry(item_id: StringName) -> bool:
	return not get_entry(item_id).is_empty()
