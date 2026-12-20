extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")
const Services = preload("res://scripts/core/service_access.gd")

## Persistent collection ledger. Enemy discovery is read from BestiaryManager,
## which remains the sole authority for that domain.
signal collection_changed(category: StringName, entry_id: StringName)

const SAVE_PATH := "user://collection_state.cfg"
const SAVE_VERSION := 1
const HeroCatalog = preload("res://scripts/combat/character_catalog.gd")
const RecruitmentCatalog = preload("res://scripts/heroes/recruitment_catalog.gd")
const ItemCatalog = preload("res://scripts/rewards/item_catalog.gd")
const BondCatalog = preload("res://scripts/heroes/bond_catalog.gd")

@export_range(100, 10000, 100) var processed_event_limit := 2048
@export_file("*.cfg") var persistence_test_path := ""

var _discovered: Dictionary = {}
var _obtained_counts: Dictionary = {}
var _processed_events: Dictionary = {}
var last_load_error := ""

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := Services.resolve(self, &"AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	_load_state()

func save_path() -> String:
	return persistence_test_path if not persistence_test_path.is_empty() else SavePaths.resolve(SAVE_PATH)

func _load_state() -> bool:
	_discovered.clear()
	_obtained_counts.clear()
	_processed_events.clear()
	last_load_error = ""
	var config := ConfigFile.new()
	var error := config.load(save_path())
	if error == ERR_FILE_NOT_FOUND:
		return true
	if error != OK or int(config.get_value("collections", "version", -1)) != SAVE_VERSION:
		last_load_error = "invalid_file_or_version"
		return false
	var discovered: Variant = config.get_value("collections", "discovered", {})
	var obtained: Variant = config.get_value("collections", "obtained", {})
	var events: Variant = config.get_value("collections", "processed_events", {})
	if not discovered is Dictionary or not obtained is Dictionary or not events is Dictionary:
		last_load_error = "invalid_schema"
		return false
	for raw_category in discovered:
		var category := StringName(raw_category)
		if not _valid_category(category):
			continue
		var rows: Variant = discovered[raw_category]
		if not rows is Dictionary:
			continue
		for raw_id in rows:
			var entry_id := StringName(raw_id)
			if _entry_exists(category, entry_id):
				_discovered[_key(category, entry_id)] = true
	for raw_category in obtained:
		var category := StringName(raw_category)
		if not _valid_category(category):
			continue
		var rows: Variant = obtained[raw_category]
		if not rows is Dictionary:
			continue
		for raw_id in rows:
			var entry_id := StringName(raw_id)
			if _entry_exists(category, entry_id):
				_obtained_counts[_key(category, entry_id)] = maxi(0, int(rows[raw_id]))
	_processed_events = events.duplicate(true)
	_trim_events()
	return true

## Record a real recruitment event after HeroRoster accepts it.
func record_hero_recruited(hero_id: StringName, event_id: String) -> bool:
	var roster := Services.resolve(self, &"HeroRoster")
	if roster == null or not roster.call("is_unlocked", hero_id):
		return false
	return _record_obtained(&"heroes", hero_id, 1, event_id)

## Record actual quantity accepted by RewardManager. Rolled equipment is
## aggregated into a permanent template family, not retained per random affix.
func record_item_obtained(item_id: StringName, quantity: int, event_id: String) -> bool:
	if quantity <= 0:
		return false
	var item := ItemCatalog.get_item(item_id)
	if item == null:
		return false
	var category := &"equipment" if item.category == "equipment" else (&"materials" if item.category == "materials" else &"")
	if category.is_empty():
		return false
	var collection_id := _equipment_collection_id(item_id) if category == &"equipment" else item_id
	if collection_id == &"":
		return false
	return _record_obtained(category, collection_id, quantity, event_id)

## Bond progress is recorded only after BondManager has persisted the award.
func record_bond_progress(bond_id: StringName, event_id: String) -> bool:
	if not BondCatalog.DEFINITIONS.has(String(bond_id)):
		return false
	var bonds := Services.resolve(self, &"BondManager")
	if bonds == null or int(bonds.call("get_xp", String(bond_id))) <= 0:
		return false
	return _record_obtained(&"bonds", bond_id, 1, event_id)

func _record_obtained(category: StringName, entry_id: StringName, amount: int, event_id: String) -> bool:
	if not _valid_category(category) or not _entry_exists(category, entry_id) or amount <= 0 or event_id.strip_edges().is_empty():
		return false
	if _processed_events.has(event_id):
		# Replayed deliveries are already durable and can be acknowledged.
		return true
	var key := _key(category, entry_id)
	var was_discovered := _discovered.has(key)
	var previous_count := int(_obtained_counts.get(key, 0))
	var previous_events := _processed_events.duplicate(true)
	_discovered[key] = true
	_obtained_counts[key] = previous_count + amount
	_processed_events[event_id] = true
	_trim_events()
	if not _save_state():
		if not was_discovered:
			_discovered.erase(key)
		if previous_count <= 0:
			_obtained_counts.erase(key)
		else:
			_obtained_counts[key] = previous_count
		_processed_events = previous_events
		return false
	collection_changed.emit(category, entry_id)
	return true

func get_catalog(category_filter: StringName = &"all") -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if category_filter in [&"all", &"heroes"]:
		_append_heroes(entries)
	if category_filter in [&"all", &"enemies"]:
		_append_enemies(entries)
	if category_filter in [&"all", &"equipment", &"materials"]:
		_append_items(entries, category_filter)
	if category_filter in [&"all", &"bonds"]:
		_append_bonds(entries)
	return entries

func get_entry(category: StringName, entry_id: StringName) -> Dictionary:
	for entry in get_catalog(category):
		if StringName(entry.get("id", &"")) == entry_id:
			return entry
	return {}

func get_overview() -> Dictionary:
	var catalog := get_catalog()
	var known := 0
	var owned := 0
	for entry in catalog:
		if bool(entry.get("discovered", false)):
			known += 1
		if bool(entry.get("currently_owned", false)):
			owned += 1
	return {"catalog_count": catalog.size(), "discovered_count": known, "currently_owned_count": owned}

func _append_heroes(target: Array[Dictionary]) -> void:
	var roster := Services.resolve(self, &"HeroRoster")
	for hero_id in RecruitmentCatalog.get_hero_ids():
		var base: Dictionary = HeroCatalog.HERO_DEFINITIONS.get(hero_id, {})
		var profile: Variant = roster.call("get_profile", hero_id) if roster != null else null
		var unlocked := bool(profile.is_unlocked) if profile != null else bool(base.get("unlocked", false))
		target.append(_entry(&"heroes", hero_id, str(profile.display_name if profile != null else base.get("name", hero_id)), unlocked, unlocked, 1 if unlocked else 0, {"hero_class": base.get("class", "")}))

func _append_enemies(target: Array[Dictionary]) -> void:
	var bestiary := Services.resolve(self, &"BestiaryManager")
	if bestiary == null:
		return
	var content := preload("res://scripts/combat/enemy_content_catalog.gd")
	var enemy_entries: Array[Dictionary] = bestiary.call("get_catalog_entries", &"all")
	for enemy_entry in enemy_entries:
		var enemy_id := StringName(enemy_entry.get("enemy_id", &""))
		var found := bool(enemy_entry.get("discovered", false))
		target.append(_entry(&"enemies", enemy_id, str(enemy_entry.get("display_name", "Inimigo desconhecido")), found, false, int(enemy_entry.get("defeats", 0)), {"role": enemy_entry.get("role", &"unknown"), "family": enemy_entry.get("family_id", &"")}))

func _append_items(target: Array[Dictionary], filter: StringName) -> void:
	var ids := ItemCatalog.get_item_ids()
	ids.sort()
	var rewards := Services.resolve(self, &"RewardManager")
	for item_id in ids:
		var definition := ItemCatalog.get_item(item_id)
		if definition == null:
			continue
		var category := &"equipment" if definition.category == "equipment" else (&"materials" if definition.category == "materials" else &"")
		if category.is_empty() or (filter != &"all" and category != filter):
			continue
		var inventory := int(rewards.call("get_item_quantity", item_id)) if rewards != null else 0
		var reserved := int(rewards.call("get_reserved_item_quantity", item_id)) if rewards != null else 0
		var equipped := int(rewards.call("equipped_count", item_id)) if rewards != null and category == &"equipment" else 0
		var quantity := inventory + reserved + equipped
		var key := _key(category, item_id)
		var discovered := _discovered.has(key) or quantity > 0
		target.append(_entry(category, item_id, definition.display_name if discovered else "Item desconhecido", discovered, quantity > 0, int(_obtained_counts.get(key, 0)), {"description": definition.description, "item_category": definition.category, "icon": definition.icon_path, "owned_quantity": quantity}))
	if filter not in [&"all", &"equipment"]:
		return
	# Random affix/rarity rolls share one permanent entry per equipment template.
	# The ledger therefore stays bounded even after long-running loot sessions.
	for template_index in range(ItemCatalog.TEMPLATES.size()):
		var family_id := _family_id_for_template(template_index)
		var owned_quantity := _family_owned_quantity(family_id, rewards)
		var key := _key(&"equipment", family_id)
		var discovered := _discovered.has(key) or owned_quantity > 0
		var template: Array = ItemCatalog.TEMPLATES[template_index]
		var family_name := str(template[0]) + " (família)"
		target.append(_entry(&"equipment", family_id, family_name if discovered else "Equipamento desconhecido", discovered, owned_quantity > 0, int(_obtained_counts.get(key, 0)), {"equipment_slot": StringName(template[1]), "owned_quantity": owned_quantity, "collection_family": true}))

func _family_id_for_template(template_index: int) -> StringName:
	var template: Array = ItemCatalog.TEMPLATES[template_index]
	var slug := str(template[0]).to_lower()
	for pair in [[" ", "_"], ["ã", "a"], ["á", "a"], ["â", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ç", "c"]]:
		slug = slug.replace(pair[0], pair[1])
	return StringName("gear_family:%s:%s:%s" % [str(template[1]), str(template[4]) if not str(template[4]).is_empty() else "any", slug])

func _equipment_collection_id(item_id: StringName) -> StringName:
	if ItemCatalog.ITEM_DEFINITIONS.has(item_id):
		return item_id
	var template := ItemCatalog.template_for(item_id)
	if template.is_empty():
		return &""
	for index in range(ItemCatalog.TEMPLATES.size()):
		if ItemCatalog.TEMPLATES[index] == template:
			return _family_id_for_template(index)
	return &""

func _family_owned_quantity(family_id: StringName, rewards: Node) -> int:
	if rewards == null:
		return 0
	var total := 0
	for raw_id in ItemCatalog.instances:
		var item_id := StringName(raw_id)
		if _equipment_collection_id(item_id) != family_id:
			continue
		total += int(rewards.call("get_item_quantity", item_id))
		total += int(rewards.call("get_reserved_item_quantity", item_id))
		total += int(rewards.call("equipped_count", item_id))
	return total

func _append_bonds(target: Array[Dictionary]) -> void:
	var bonds := Services.resolve(self, &"BondManager")
	var ids: Array[String] = []
	for raw_key in BondCatalog.DEFINITIONS:
		ids.append(String(raw_key))
	ids.sort()
	for raw_id in ids:
		var bond_id := StringName(raw_id)
		var definition: Dictionary = BondCatalog.DEFINITIONS[raw_id]
		var xp := int(bonds.call("get_xp", raw_id)) if bonds != null else 0
		var discovered := _discovered.has(_key(&"bonds", bond_id)) or xp > 0
		target.append(_entry(&"bonds", bond_id, str(definition.get("name", bond_id)) if discovered else "Vínculo desconhecido", discovered, xp > 0, int(_obtained_counts.get(_key(&"bonds", bond_id), 0)), {"xp": xp, "description": definition.get("description", "")}))

func _entry(category: StringName, entry_id: StringName, name: String, discovered: bool, owned: bool, obtained_count: int, details: Dictionary = {}) -> Dictionary:
	var result := {"category": category, "id": entry_id, "display_name": name, "discovered": discovered, "currently_owned": owned, "obtained_count": obtained_count}
	result.merge(details, true)
	return result

func _valid_category(category: StringName) -> bool:
	return category in [&"heroes", &"equipment", &"materials", &"bonds"]

func _entry_exists(category: StringName, entry_id: StringName) -> bool:
	match category:
		&"heroes": return RecruitmentCatalog.get_hero_ids().has(entry_id)
		&"equipment", &"materials":
			if category == &"equipment" and String(entry_id).begins_with("gear_family:"):
				for index in range(ItemCatalog.TEMPLATES.size()):
					if _family_id_for_template(index) == entry_id:
						return true
			var item := ItemCatalog.get_item(entry_id)
			return item != null and ((category == &"equipment" and item.category == "equipment") or (category == &"materials" and item.category == "materials"))
		&"bonds": return BondCatalog.DEFINITIONS.has(String(entry_id))
	return false

func _key(category: StringName, entry_id: StringName) -> String:
	return "%s:%s" % [String(category), String(entry_id)]

func _trim_events() -> void:
	while _processed_events.size() > maxi(100, processed_event_limit):
		_processed_events.erase(_processed_events.keys()[0])

func _save_state() -> bool:
	var discovered_by_category: Dictionary = {}
	var obtained_by_category: Dictionary = {}
	for key in _discovered:
		var parts := String(key).split(":", false, 1)
		if parts.size() == 2:
			if not discovered_by_category.has(parts[0]):
				discovered_by_category[parts[0]] = {}
			discovered_by_category[parts[0]][parts[1]] = true
	for key in _obtained_counts:
		var parts := String(key).split(":", false, 1)
		if parts.size() == 2:
			if not obtained_by_category.has(parts[0]):
				obtained_by_category[parts[0]] = {}
			obtained_by_category[parts[0]][parts[1]] = int(_obtained_counts[key])
	var config := ConfigFile.new()
	config.set_value("collections", "version", SAVE_VERSION)
	config.set_value("collections", "discovered", discovered_by_category)
	config.set_value("collections", "obtained", obtained_by_category)
	config.set_value("collections", "processed_events", _processed_events)
	var saver := Services.resolve(self, &"SaveManager")
	if saver != null and saver.has_method("save_config_atomic"):
		return bool(saver.call("save_config_atomic", config, save_path()))
	return config.save(save_path()) == OK
