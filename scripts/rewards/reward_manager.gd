extends Node

signal enemy_rewards_awarded(enemy_id: StringName, rewards: Dictionary)
signal wave_summary_ready(summary: Dictionary)
signal currency_changed(balance: int)
signal energy_changed(balance: int)
signal chests_changed

const MAX_ENERGY := 100
const ENERGY_REGEN_SECONDS := 300
var _next_energy_at: int = 0
var _energy_poll_elapsed := 0.0
const FINAL_CHEST_COST := 10
const RANDOM_CHEST_CHANCE := 0.02
const MAX_RANDOM_CHESTS := 2
signal chest_claimed(rewards: Dictionary)
signal missions_changed
const MissionCatalog = preload("res://scripts/missions/mission_catalog.gd")
var _missions = preload("res://scripts/missions/mission_state.gd").new()
var _random_chests_offered := 0
var _energy := MAX_ENERGY
var _chests: Dictionary = {}
var _final_offered := false
var _gear_serial := 0
signal inventory_changed(item_id: StringName, quantity: int)
signal item_lock_changed(item_id: StringName, is_locked: bool)
signal equipment_changed(hero_id: StringName)
signal campaign_progress_changed(event: Dictionary)

const STARTING_CURRENCY := 300
const INVENTORY_CAPACITY := 40
const EnemyRewardCatalogScript = preload("res://scripts/rewards/enemy_reward_catalog.gd")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")
const CampaignRewardCatalogScript = preload("res://scripts/rewards/campaign_reward_catalog.gd")

@onready var _hero_roster: Node = get_node("/root/HeroRoster")

var _rng := RandomNumberGenerator.new()
var _currency_balance := STARTING_CURRENCY
var _inventory: Dictionary = {}
var _locked_items: Dictionary = {}
var _equipped: Dictionary = {}
var _loading_equipment := false
var _processed_enemy_rewards: Dictionary = {}
var _finalized_waves: Dictionary = {}
var _run_id := 0
var _active_wave := 0
var _active_wave_open := false
var _wave_coin_total := 0
var _wave_experience_by_hero: Dictionary = {}
var _wave_items: Dictionary = {}
var _wave_participants: Array[StringName] = []
var _last_wave_summary: Dictionary = {}
var _campaign_reward_receipts: Dictionary = {}

func _ready() -> void:
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled():
		persistence_test_path = "user://economy_talent_test.cfg"
	_rng.randomize()
	_load_economy()
	_missions.refresh(_mission_now())
	call_deferred("refresh_mission_journey")
	call_deferred("_connect_campaign_progression")
	_hero_roster.connect("hero_progress_changed", _on_mission_hero_changed)
	refresh_energy()
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled() and OS.get_cmdline_user_args().has("--reforge-test"):
		_seed_reforge_test_items()
	if preload("res://scripts/heroes/talent_test_mode.gd").enabled() and OS.get_cmdline_user_args().has("--enhancement-test"):
		_seed_enhancement_test_items()

func begin_run() -> void:
	_run_id += 1
	_chests.clear()
	_final_offered = false
	_random_chests_offered = 0
	chests_changed.emit()
	_active_wave = 0
	_active_wave_open = false
	_reset_wave_totals()

func begin_wave(wave_number: int, participant_ids: Array) -> void:
	if wave_number <= 0:
		return
	if _active_wave == wave_number and _active_wave_open:
		return
	_active_wave = wave_number
	_active_wave_open = true
	_reset_wave_totals()
	for participant_variant in participant_ids:
		var hero_id := StringName(participant_variant)
		if not _wave_participants.has(hero_id) and _hero_roster.call("get_profile", hero_id) != null:
			_wave_participants.append(hero_id)

func roll_enemy_rewards(
	enemy_id: StringName,
	_wave_number: int,
	_random_source: RandomNumberGenerator = null
) -> Dictionary:
	var definition := EnemyRewardCatalogScript.get_reward_definition(enemy_id)
	if definition.is_empty():
		return {}
	return {"enemy_id": enemy_id, "coins": 0, "experience": int(definition.get("experience", 0)), "items": [], "duplicate": false}

func get_energy() -> int:
	return _energy

func get_energy_seconds_left() -> int:
	if _energy >= MAX_ENERGY:
		return 0
	return maxi(0, _next_energy_at - _energy_now())

func _process(delta: float) -> void:
	_energy_poll_elapsed += delta
	if _energy_poll_elapsed >= 1.0:
		_energy_poll_elapsed = 0.0
		refresh_energy()
		if _missions.refresh(_mission_now()):
			_save_economy()
			missions_changed.emit()

func refresh_energy(now: int = -1) -> void:
	if now < 0:
		now = _energy_now()
	if _energy >= MAX_ENERGY:
		_next_energy_at = 0
		return
	if _next_energy_at <= 0 or _next_energy_at > now + ENERGY_REGEN_SECONDS:
		_next_energy_at = now + ENERGY_REGEN_SECONDS
		_save_economy()
		return
	if now < _next_energy_at:
		return
	var recovered := mini(MAX_ENERGY - _energy, 1 + floori(float(now - _next_energy_at) / ENERGY_REGEN_SECONDS))
	_energy += recovered
	_next_energy_at = 0 if _energy >= MAX_ENERGY else _next_energy_at + recovered * ENERGY_REGEN_SECONDS
	_save_economy()
	energy_changed.emit(_energy)


func get_chests() -> Dictionary:
	return _chests.duplicate(true)

func offer_final_chest(level: int = 1) -> void:
	if _final_offered:
		return
	_final_offered = true
	_offer_chest("final", true, level)

func _offer_chest(id: String, final: bool, level: int = 1) -> void:
	var materials: Array[StringName] = [&"slime_jelly", &"mushroom_spore"]
	var items := {}
	items[materials[_rng.randi_range(0, materials.size() - 1)]] = _rng.randi_range(2, 4) if final else _rng.randi_range(1, 2)
	if final and _rng.randf() < 0.8:
		_gear_serial += 1
		items[ItemCatalogScript.generate(_rng, level, _gear_serial, _hero_roster.call("get_team_ids"))] = 1
	var coins := 0
	if final or _rng.randf() < 0.2:
		coins = _rng.randi_range(40, 80) if final else _rng.randi_range(8, 20)
	_chests[id] = {"final": final, "coins": coins, "items": items}
	chests_changed.emit()

func claim_chest(id: String) -> bool:
	refresh_energy()
	if not _chests.has(id):
		return false
	var chest: Dictionary = _chests[id]
	var cost := FINAL_CHEST_COST if bool(chest["final"]) else 0
	if _energy < cost:
		return false
	var items: Dictionary = chest["items"]
	var new_slots := 0
	for key in items:
		if not ItemCatalogScript.has_item(StringName(key)):
			return false
		if get_item_quantity(StringName(key)) == 0:
			new_slots += 1
	if get_inventory_used_slots() + new_slots > INVENTORY_CAPACITY:
		return false
	_chests.erase(id)
	if cost > 0 and _energy == MAX_ENERGY:
		_next_energy_at = _energy_now() + ENERGY_REGEN_SECONDS
	_energy -= cost
	_currency_balance += int(chest["coins"])
	var awarded: Array[Dictionary] = []
	for key in items:
		var item_id := StringName(key)
		var quantity := int(items[key])
		_inventory[item_id] = get_item_quantity(item_id) + quantity
		var item := ItemCatalogScript.get_item(item_id)
		awarded.append({"item_id": item_id, "display_name": item.display_name, "quantity": quantity})
	var mission_changed: bool = _missions.record("chests", 1, _mission_now())
	_save_economy()
	if mission_changed:
		missions_changed.emit()
	for key in items:
		inventory_changed.emit(StringName(key), get_item_quantity(StringName(key)))
	energy_changed.emit(_energy)
	currency_changed.emit(_currency_balance)
	chests_changed.emit()
	chest_claimed.emit({"final": chest["final"], "coins": chest["coins"], "items": awarded})
	return true

func skip_final_chest() -> void:
	_chests.erase("final")
	chests_changed.emit()

func resolve_drop_rolls(
	drop_definition: Dictionary,
	drop_roll_percent: float,
	critical_roll_percent: float
) -> Dictionary:
	var item_id := StringName(drop_definition.get("item_id", &""))
	var quantity_base := maxi(0, int(drop_definition.get("quantity_base", 0)))
	var drop_chance := clampf(float(drop_definition.get("drop_chance_percent", 0.0)), 0.0, 100.0)
	if quantity_base <= 0 or drop_roll_percent >= drop_chance:
		return {"item_id": item_id, "quantity": 0, "critical": false}
	var critical_chance := clampf(float(drop_definition.get("critical_chance_percent", 0.0)), 0.0, 100.0)
	var is_critical := critical_roll_percent < critical_chance
	return {
		"item_id": item_id,
		"quantity": quantity_base * (2 if is_critical else 1),
		"critical": is_critical,
	}

func register_enemy_defeat(
	enemy_id: StringName,
	wave_number: int,
	enemy_instance_key: Variant,
	participant_ids: Array,
	random_source: RandomNumberGenerator = null,
	visual_enemy_id: StringName = &""
) -> Dictionary:
	var reward_key := str(enemy_instance_key)
	if reward_key.is_empty():
		return {"duplicate": true}
	if _processed_enemy_rewards.has(reward_key):
		var previous: Dictionary = _processed_enemy_rewards[reward_key].duplicate(true)
		previous["duplicate"] = true
		return previous
	if not _active_wave_open or _active_wave != wave_number:
		begin_wave(wave_number, participant_ids)
	var rewards := roll_enemy_rewards(enemy_id, wave_number, random_source)
	if rewards.is_empty():
		return {"duplicate": false, "enemy_id": enemy_id, "coins": 0, "experience": 0, "items": []}
	_processed_enemy_rewards[reward_key] = rewards.duplicate(true)
	_wave_coin_total += int(rewards.get("coins", 0))
	_currency_balance += int(rewards.get("coins", 0))
	currency_changed.emit(_currency_balance)

	for item_variant in rewards.get("items", []):
		var item_reward: Dictionary = item_variant
		var item_id := StringName(item_reward.get("item_id", &""))
		var quantity := int(item_reward.get("quantity", 0))
		if quantity <= 0 or not ItemCatalogScript.has_item(item_id):
			continue
		_inventory[item_id] = int(_inventory.get(item_id, 0)) + quantity
		inventory_changed.emit(item_id, int(_inventory[item_id]))
		var wave_item: Dictionary = _wave_items.get(item_id, {
			"display_name": str(item_reward.get("display_name", item_id)),
			"quantity": 0,
			"critical_count": 0,
		})
		wave_item["quantity"] = int(wave_item.get("quantity", 0)) + quantity
		if bool(item_reward.get("critical", false)):
			wave_item["critical_count"] = int(wave_item.get("critical_count", 0)) + 1
		_wave_items[item_id] = wave_item

	var experience_amount := int(rewards.get("experience", 0))
	var experience_awards: Array[Dictionary] = []
	var unique_participants: Array[StringName] = []
	for participant_variant in participant_ids:
		var hero_id := StringName(participant_variant)
		if unique_participants.has(hero_id) or _hero_roster.call("get_profile", hero_id) == null:
			continue
		unique_participants.append(hero_id)
		if not _wave_participants.has(hero_id):
			_wave_participants.append(hero_id)
		if experience_amount <= 0:
			continue
		_wave_experience_by_hero[hero_id] = int(_wave_experience_by_hero.get(hero_id, 0)) + experience_amount
		experience_awards.append({
			"hero_id": hero_id,
			"display_name": str((_hero_roster.call("get_profile", hero_id) as HeroProfile).display_name),
			"experience": experience_amount,
		})
	rewards["experience_by_hero"] = experience_awards
	_processed_enemy_rewards[reward_key] = rewards.duplicate(true)
	var mission_changed: bool = _missions.record("kills", 1, _mission_now())
	_save_economy()
	if mission_changed:
		missions_changed.emit()
	enemy_rewards_awarded.emit(enemy_id if visual_enemy_id.is_empty() else visual_enemy_id, rewards.duplicate(true))
	return rewards

func complete_wave(wave_number: int) -> Dictionary:
	var wave_key := "%d:%d" % [_run_id, wave_number]
	if _finalized_waves.has(wave_key):
		var previous: Dictionary = _finalized_waves[wave_key].duplicate(true)
		previous["duplicate"] = true
		return previous
	if not _active_wave_open or _active_wave != wave_number:
		return {"duplicate": true, "wave": wave_number}
	var item_summaries: Array[Dictionary] = []
	var item_ids: Array = _wave_items.keys()
	item_ids.sort()
	for item_id_variant in item_ids:
		var item_id := StringName(item_id_variant)
		var item_summary: Dictionary = _wave_items[item_id].duplicate(true)
		item_summary["item_id"] = item_id
		item_summaries.append(item_summary)
	var experience_summaries: Array[Dictionary] = []
	for hero_id in _wave_participants:
		var experience_amount := int(_wave_experience_by_hero.get(hero_id, 0))
		if experience_amount <= 0:
			continue
		var experience_result: Dictionary = _hero_roster.call("award_experience", hero_id, experience_amount)
		var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
		if profile == null:
			continue
		experience_summaries.append({
			"hero_id": hero_id,
			"display_name": profile.display_name,
			"experience": experience_amount,
			"levels_gained": int(experience_result.get("levels_gained", 0)),
			"level": profile.level,
			"current_experience": profile.experience,
			"experience_to_next_level": profile.experience_needed_for_next_level(),
		})
	var summary := {
		"wave": wave_number,
		"coins": _wave_coin_total,
		"experience_by_hero": experience_summaries,
		"items": item_summaries,
		"duplicate": false,
	}
	_finalized_waves[wave_key] = summary.duplicate(true)
	_last_wave_summary = summary.duplicate(true)
	_active_wave_open = false
	if _random_chests_offered < MAX_RANDOM_CHESTS and _rng.randf() < RANDOM_CHEST_CHANCE:
		_random_chests_offered += 1
		_offer_chest("wave:%d" % wave_number, false)
	wave_summary_ready.emit(summary.duplicate(true))
	return summary

func get_currency_balance() -> int:
	return _currency_balance

func spend_currency(amount: int) -> bool:
	if amount <= 0 or amount > _currency_balance:
		return false
	_currency_balance -= amount
	_save_economy()
	currency_changed.emit(_currency_balance)
	return true

func get_inventory() -> Dictionary:
	return _inventory.duplicate(true)

func get_item_quantity(item_id: StringName) -> int:
	return int(_inventory.get(item_id, 0))

func grant_item(item_id: StringName, quantity: int) -> bool:
	if quantity <= 0 or not ItemCatalogScript.has_item(item_id):
		return false
	if ItemCatalogScript.instances.has(item_id) and (quantity != 1 or get_item_quantity(item_id) > 0):
		return false
	if get_item_quantity(item_id) == 0 and get_inventory_used_slots() >= INVENTORY_CAPACITY:
		return false
	_inventory[item_id] = get_item_quantity(item_id) + quantity
	_save_economy()
	inventory_changed.emit(item_id, get_item_quantity(item_id))
	return true

func equipped_count(item_id: StringName) -> int:
	var count := 0
	for slots in _equipped.values():
		for equipped_id in (slots as Dictionary).values():
			if StringName(equipped_id) == item_id:
				count += 1
	return count

func get_equipment(hero_id: StringName) -> Dictionary:
	return (_equipped.get(hero_id, {}) as Dictionary).duplicate()

func equip_item(hero_id: StringName, item_id: StringName) -> bool:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	var item := ItemCatalogScript.get_item(item_id)
	if profile == null or not profile.is_unlocked or item == null or item.category != "equipment" or item.equipment_slot == &"":
		return false
	if not ItemCatalogScript.compatible_with(item_id, hero_id):
		return false
	var slots: Dictionary = _equipped.get(hero_id, {}).duplicate()
	if StringName(slots.get(item.equipment_slot, &"")) == item_id:
		return true
	if equipped_count(item_id) >= get_item_quantity(item_id):
		return false
	if item.equipment_slot == &"offhand" and ItemCatalogScript.is_two_handed(StringName(slots.get(&"weapon", &""))):
		return false
	if item.equipment_slot == &"weapon" and ItemCatalogScript.is_two_handed(item_id):
		slots.erase(&"offhand")
	slots[item.equipment_slot] = item_id
	_equipped[hero_id] = slots
	_refresh_equipment(hero_id)
	if not _loading_equipment:
		_save_economy()
	equipment_changed.emit(hero_id)
	return true

func unequip_item(hero_id: StringName, slot: StringName) -> bool:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null or not profile.is_unlocked:
		return false
	var slots: Dictionary = _equipped.get(hero_id, {})
	if not slots.has(slot):
		return false
	slots.erase(slot)
	_refresh_equipment(hero_id)
	_save_economy()
	equipment_changed.emit(hero_id)
	return true

func _refresh_equipment(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	var bonuses := {}
	for item_id in (_equipped.get(hero_id, {}) as Dictionary).values():
		var item := ItemCatalogScript.get_item(StringName(item_id))
		if item != null:
			for key in item.modifiers:
				bonuses[key] = float(bonuses.get(key, 0.0)) + float(item.modifiers[key])
	profile.attribute_modifiers["equipment"] = bonuses
	_hero_roster.hero_progress_changed.emit(hero_id)

func get_inventory_capacity() -> int:
	return INVENTORY_CAPACITY

func get_inventory_used_slots() -> int:
	var used_slots := 0
	for quantity_variant in _inventory.values():
		if int(quantity_variant) > 0:
			used_slots += 1
	return used_slots

func is_item_locked(item_id: StringName) -> bool:
	return bool(_locked_items.get(item_id, false))

func set_item_locked(item_id: StringName, is_locked: bool) -> bool:
	if get_item_quantity(item_id) <= 0 or not ItemCatalogScript.has_item(item_id):
		return false
	if is_item_locked(item_id) == is_locked:
		return true
	_locked_items[item_id] = is_locked
	_save_economy()
	item_lock_changed.emit(item_id, is_locked)
	return true

func toggle_item_lock(item_id: StringName) -> bool:
	if get_item_quantity(item_id) <= 0:
		return false
	return set_item_locked(item_id, not is_item_locked(item_id))

func discard_item(item_id: StringName, quantity: int = 1) -> bool:
	if quantity <= 0 or is_item_locked(item_id) or not ItemCatalogScript.has_item(item_id):
		return false
	var current_quantity := get_item_quantity(item_id)
	if current_quantity - quantity < equipped_count(item_id):
		return false
	var remaining_quantity := current_quantity - quantity
	if remaining_quantity == 0:
		_inventory.erase(item_id)
	else:
		_inventory[item_id] = remaining_quantity
	if remaining_quantity == 0:
		_locked_items.erase(item_id)
	_save_economy()
	inventory_changed.emit(item_id, remaining_quantity)
	return true

func discard_items(item_ids: Array) -> bool:
	if item_ids.is_empty():
		return false
	var quantities_by_id: Dictionary = {}
	for item_variant in item_ids:
		var item_id := StringName(item_variant)
		if quantities_by_id.has(item_id):
			return false
		var quantity := get_item_quantity(item_id)
		if quantity <= 0 or equipped_count(item_id) > 0 or is_item_locked(item_id) or not ItemCatalogScript.has_item(item_id):
			return false
		quantities_by_id[item_id] = quantity
	for item_id_variant in quantities_by_id.keys():
		var item_id := StringName(item_id_variant)
		_inventory.erase(item_id)
		_locked_items.erase(item_id)
		inventory_changed.emit(item_id, 0)
	_save_economy()
	return true

# Only called by explicit debug flags; never replaces or deletes existing gear.
func _seed_reforge_test_items() -> void:
	var template: Array = ItemCatalogScript.TEMPLATES[0]
	var count := 0
	for raw_id in _inventory:
		var id := StringName(raw_id)
		if reforge_eligible(id) and ItemCatalogScript.template_for(id) == template:
			if int(ItemCatalogScript.instances[id].get("rarity", -1)) == 2 and "crit" in ItemCatalogScript.secondary_keys(id):
				count += 1
	while count < 3 and get_inventory_used_slots() < INVENTORY_CAPACITY:
		_gear_serial += 1
		while ItemCatalogScript.has_item(StringName("gear_%d" % _gear_serial)):
			_gear_serial += 1
		var id := ItemCatalogScript.generate_reforged(_rng, 10, _gear_serial, template, 2, "crit")
		if id == &"" or not grant_item(id, 1):
			break
		count += 1
	if count < 3:
		print("Reforge test: free inventory slots before relaunching.")

func _seed_enhancement_test_items() -> void:
	_seed_reforge_test_items()
	for material in [&"slime_jelly", &"mushroom_spore"]:
		var missing := maxi(0, 250 - get_item_quantity(material))
		if missing > 0:
			grant_item(material, missing)
	if _currency_balance < 100000:
		_currency_balance = 100000
		_save_economy()
		currency_changed.emit(_currency_balance)

func enhancement_eligible(item_id: StringName) -> bool:
	# Unique generated gear only; equipped and locked gear can be improved in place.
	return get_item_quantity(item_id) == 1 and not ItemCatalogScript.template_for(item_id).is_empty()

func preview_enhancement(item_id: StringName) -> Dictionary:
	if not enhancement_eligible(item_id):
		return {"ok": false, "error": "Selecione um equipamento gerado."}
	var data: Dictionary = ItemCatalogScript.instances[item_id]
	var current := ItemCatalogScript.enhancement(item_id)
	if current >= ItemCatalogScript.MAX_ENHANCEMENT:
		return {"ok": false, "error": "Aprimoramento máximo (+15)."}
	var next := current + 1
	var rarity := clampi(int(data.get("rarity", 0)), 0, 5)
	var cost := 50 * (rarity + 1) * next
	var materials := {&"slime_jelly": next * 2}
	if next >= 6:
		materials[&"mushroom_spore"] = next
	var affordable := _currency_balance >= cost
	for material in materials:
		if is_item_locked(material) or get_item_quantity(material) < int(materials[material]):
			affordable = false
	return {"ok": true, "current": current, "next": next, "cost": cost, "materials": materials, "affordable": affordable, "before": data["modifiers"].duplicate(true), "after": ItemCatalogScript.enhanced_modifiers(item_id, next)}

func enhance_item(item_id: StringName, expected_level: int = -1) -> Dictionary:
	var preview := preview_enhancement(item_id)
	if not bool(preview.get("ok", false)):
		return preview
	if expected_level >= 0 and int(preview["current"]) != expected_level:
		return {"ok": false, "error": "O equipamento mudou. Confira novamente."}
	if not bool(preview["affordable"]):
		return {"ok": false, "error": "Moedas ou materiais insuficientes ou bloqueados."}
	var previous_data: Dictionary = ItemCatalogScript.instances[item_id].duplicate(true)
	var previous_inventory := _inventory.duplicate(true)
	var previous_coins := _currency_balance
	var materials: Dictionary = preview["materials"]
	ItemCatalogScript.instances[item_id] = ItemCatalogScript.enhanced_data(item_id, int(preview["next"]))
	_currency_balance -= int(preview["cost"])
	for material in materials:
		var remaining := get_item_quantity(material) - int(materials[material])
		if remaining == 0:
			_inventory.erase(material)
		else:
			_inventory[material] = remaining
	var mission_before: Dictionary = _missions.data.duplicate(true)
	var mission_changed: bool = _missions.record("enhancements", 1, _mission_now())
	if not _save_economy():
		_missions.restore(mission_before)
		ItemCatalogScript.instances[item_id] = previous_data
		_inventory = previous_inventory
		_currency_balance = previous_coins
		return {"ok": false, "error": "Falha ao salvar o aprimoramento."}
	for hero_id in _equipped:
		var slots: Dictionary = _equipped[hero_id]
		if item_id in slots.values():
			_refresh_equipment(StringName(hero_id))
			equipment_changed.emit(StringName(hero_id))
	for material in materials:
		inventory_changed.emit(material, get_item_quantity(material))
	inventory_changed.emit(item_id, 1)
	currency_changed.emit(_currency_balance)
	if mission_changed:
		missions_changed.emit()
	return {"ok": true, "item_id": item_id, "enhancement": int(preview["next"])}

# Reforge preview is side-effect free and is revalidated immediately before commit.
func reforge_eligible(item_id: StringName) -> bool:
	return get_item_quantity(item_id) == 1 and not is_item_locked(item_id) and equipped_count(item_id) == 0 and ItemCatalogScript.enhancement(item_id) == 0 and not ItemCatalogScript.template_for(item_id).is_empty()

func preview_reforge(ids: Array, guaranteed: String = "") -> Dictionary:
	if ids.size() != 3:
		return {"ok": false, "error": "Selecione três equipamentos."}
	var seen := {}
	var template: Array = []
	var rank := -1
	var level := 2147483647
	for raw_id in ids:
		var id := StringName(raw_id)
		if seen.has(id) or not reforge_eligible(id):
			return {"ok": false, "error": "Item inválido, equipado, bloqueado, aprimorado ou repetido."}
		seen[id] = true
		var candidate := ItemCatalogScript.template_for(id)
		var data: Dictionary = ItemCatalogScript.instances[id]
		var rarity := int(data.get("rarity", -1))
		if rarity < 0 or rarity >= ItemCatalogScript.RARITIES.size():
			return {"ok": false, "error": "Raridade inválida."}
		if template.is_empty():
			template = candidate
			rank = rarity
		elif candidate != template or rarity != rank:
			return {"ok": false, "error": "Use itens do mesmo tipo e raridade."}
		level = mini(level, maxi(1, int(data.get("level", 1))))
	var options := ItemCatalogScript.guaranteed_options(ids, template, rank, level)
	if not guaranteed.is_empty() and guaranteed not in options:
		return {"ok": false, "error": "O atributo não é elegível nas raridades possíveis."}
	var cost := 100 * (rank + 1)
	return {"ok": true, "template": template, "rank": rank, "level": level, "options": options, "cost": cost, "affordable": _currency_balance >= cost, "chance": float(ItemCatalogScript.UPGRADE_CHANCES[rank])}

func reforge_items(ids: Array, guaranteed: String = "") -> Dictionary:
	var preview := preview_reforge(ids, guaranteed)
	if not bool(preview.get("ok", false)):
		return preview
	if not bool(preview["affordable"]):
		return {"ok": false, "error": "Moedas insuficientes."}
	var rank := int(preview["rank"])
	var result_rank := mini(rank + 1, 5) if _rng.randf() < float(preview["chance"]) else rank
	var previous_serial := _gear_serial
	var previous_coins := _currency_balance
	_gear_serial += 1
	while ItemCatalogScript.has_item(StringName("gear_%d" % _gear_serial)):
		_gear_serial += 1
	var result_id := ItemCatalogScript.generate_reforged(_rng, int(preview["level"]), _gear_serial, preview["template"], result_rank, guaranteed)
	if result_id == &"":
		_gear_serial = previous_serial
		return {"ok": false, "error": "Não foi possível gerar o equipamento."}
	for raw_id in ids:
		_inventory.erase(StringName(raw_id))
	_inventory[result_id] = 1
	_currency_balance -= int(preview["cost"])
	# One economy save, before emitting any notifications. Roll back memory on failure.
	var mission_before: Dictionary = _missions.data.duplicate(true)
	var mission_changed: bool = _missions.record("reforges", 1, _mission_now())
	if not _save_economy():
		_missions.restore(mission_before)
		_inventory.erase(result_id)
		ItemCatalogScript.instances.erase(result_id)
		for raw_id in ids:
			_inventory[StringName(raw_id)] = 1
		_currency_balance = previous_coins
		_gear_serial = previous_serial
		return {"ok": false, "error": "Falha ao salvar a reforja."}
	for raw_id in ids:
		var id := StringName(raw_id)
		_locked_items.erase(id)
		ItemCatalogScript.instances.erase(id)
		inventory_changed.emit(id, 0)
	inventory_changed.emit(result_id, 1)
	currency_changed.emit(_currency_balance)
	if mission_changed:
		missions_changed.emit()
	return {"ok": true, "item_id": result_id, "upgraded": result_rank > rank, "rarity": result_rank}

# Mission rewards and claim markers share the economy save.
var mission_test_time: int = -1

func _mission_now() -> int:
	return mission_test_time if mission_test_time >= 0 else int(Time.get_unix_time_from_system())

func record_mission_event(metric: String, amount: int = 1) -> void:
	var previous: Dictionary = _missions.data.duplicate(true)
	if not _missions.record(metric, amount, _mission_now()):
		return
	if not _save_economy():
		_missions.restore(previous)
		return
	missions_changed.emit()

func _connect_campaign_progression() -> void:
	var map := get_node_or_null("/root/MapProgression")
	if map == null or not map.has_signal("phase_completed"):
		return
	var callback := Callable(self, "_on_campaign_phase_completed")
	if not map.is_connected("phase_completed", callback):
		map.connect("phase_completed", callback)

func _on_campaign_phase_completed(
	difficulty_id: StringName,
	phase_id: StringName,
	first_clear: bool,
	chapter_complete: bool,
	difficulty_complete: bool
) -> void:
	var parts := String(phase_id).split("-")
	var chapter_id := int(parts[0]) if parts.size() == 2 and parts[0].is_valid_int() else 0
	var phase_reward := {}
	var chapter_reward := {}
	var difficulty_reward := {}
	if first_clear:
		phase_reward = _claim_campaign_reward(
			CampaignRewardCatalogScript.first_clear_key(difficulty_id, phase_id),
			&"first_clear", difficulty_id, phase_id, chapter_id
		)
	if chapter_complete:
		chapter_reward = _claim_campaign_reward(
			CampaignRewardCatalogScript.chapter_clear_key(difficulty_id, chapter_id),
			&"chapter_clear", difficulty_id, phase_id, chapter_id
		)
	if difficulty_complete:
		difficulty_reward = _claim_campaign_reward(
			CampaignRewardCatalogScript.difficulty_clear_key(difficulty_id),
			&"difficulty_clear", difficulty_id, phase_id, chapter_id
		)
	refresh_mission_journey()
	campaign_progress_changed.emit({
		"difficulty_id": difficulty_id,
		"phase_id": phase_id,
		"first_clear": first_clear,
		"chapter_complete": chapter_complete,
		"difficulty_complete": difficulty_complete,
		"phase_reward": phase_reward,
		"chapter_reward": chapter_reward,
		"difficulty_reward": difficulty_reward,
	})

func _claim_campaign_reward(
	receipt_id: String,
	kind: StringName,
	difficulty_id: StringName,
	phase_id: StringName,
	chapter_id: int
) -> Dictionary:
	if _campaign_reward_receipts.has(receipt_id):
		return {"claimed": true, "duplicate": true, "items": {}}
	var reward := CampaignRewardCatalogScript.get_reward(kind, difficulty_id, phase_id, chapter_id)
	if reward.is_empty():
		return {"claimed": false, "disabled": true, "items": {}}
	var coins := int(reward.get("coins", 0))
	var energy := int(reward.get("energy", 0))
	var items: Variant = reward.get("items", {})
	if coins < 0 or energy < 0 or not items is Dictionary or _energy + energy > MAX_ENERGY:
		return {"claimed": false, "error": "invalid_reward"}
	var additional_slots := 0
	for raw_id in items:
		var id := StringName(raw_id)
		var quantity: Variant = items[raw_id]
		if not ItemCatalogScript.has_item(id) or not quantity is int or quantity <= 0:
			return {"claimed": false, "error": "invalid_reward_item"}
		if get_item_quantity(id) == 0:
			additional_slots += 1
	if get_inventory_used_slots() + additional_slots > INVENTORY_CAPACITY:
		return {"claimed": false, "error": "inventory_full"}
	var coins_before := _currency_balance
	var energy_before := _energy
	var inventory_before := _inventory.duplicate(true)
	var next_energy_before := _next_energy_at
	_currency_balance += coins
	_energy += energy
	for raw_id in items:
		var id := StringName(raw_id)
		_inventory[id] = get_item_quantity(id) + int(items[raw_id])
	_campaign_reward_receipts[receipt_id] = true
	if not _save_economy():
		_currency_balance = coins_before
		_energy = energy_before
		_inventory = inventory_before
		_next_energy_at = next_energy_before
		_campaign_reward_receipts.erase(receipt_id)
		return {"claimed": false, "error": "save_failed"}
	var map := get_node_or_null("/root/MapProgression")
	if map != null and kind == &"first_clear" and map.has_method("mark_first_clear_reward_claimed"):
		map.call("mark_first_clear_reward_claimed", difficulty_id, phase_id)
	for raw_id in items:
		inventory_changed.emit(StringName(raw_id), get_item_quantity(StringName(raw_id)))
	if coins > 0:
		currency_changed.emit(_currency_balance)
	if energy > 0:
		energy_changed.emit(_energy)
	return {"claimed": true, "coins": coins, "energy": energy, "items": items.duplicate(true)}

func _on_mission_hero_changed(_hero_id: StringName) -> void:
	if not _loading_equipment:
		refresh_mission_journey()

func refresh_mission_journey() -> void:
	var now := _mission_now()
	var changed: bool = _missions.refresh(now)
	var map := get_node_or_null("/root/MapProgression")
	if map != null:
		var phases := 0
		var chapters := 0
		var difficulties: Array = map.call("get_difficulty_ids") if map.has_method("get_difficulty_ids") else [&"normal"]
		for chapter in map.call("get_chapter_ids"):
			for difficulty_variant in difficulties:
				var difficulty := StringName(difficulty_variant)
				if map.has_method("get_completed_phase_count"):
					phases += int(map.call("get_completed_phase_count", chapter, difficulty))
				else:
					phases += int(map.call("get_completed_phase_count", chapter))
				var state: StringName = StringName(map.call("get_chapter_state", chapter, difficulty)) if map.has_method("get_chapter_state") else StringName(map.call("get_chapter_state", chapter))
				if state == &"completed":
					chapters += 1
		changed = _missions.record_peak("unique_phases", phases, now) or changed
		changed = _missions.record_peak("chapters", chapters, now) or changed
	var highest_level := 0
	var highest_talents := 0
	for profile in _hero_roster.call("get_roster"):
		highest_level = maxi(highest_level, int(profile.level))
		var invested := 0
		for rank in profile.talent_ranks.values():
			invested += int(rank)
		highest_talents = maxi(highest_talents, invested)
	changed = _missions.record_peak("hero_level", highest_level, now) or changed
	changed = _missions.record_peak("talents", highest_talents, now) or changed
	var bonds := get_node_or_null("/root/BondManager")
	if bonds != null:
		var catalog = preload("res://scripts/heroes/bond_catalog.gd")
		var highest_bond := 1
		for key in catalog.DEFINITIONS:
			highest_bond = maxi(highest_bond, catalog.level_for_xp(int(bonds.call("get_xp", key))))
		changed = _missions.record_peak("bond_level", highest_bond, now) or changed
	if changed:
		_save_economy()
		missions_changed.emit()

func _refresh_mission_periods() -> void:
	if _missions.refresh(_mission_now()):
		_save_economy()

func get_missions(category: String) -> Array[Dictionary]:
	_refresh_mission_periods()
	return _missions.entries(category)

func mission_reset_seconds(category: String) -> int:
	_refresh_mission_periods()
	if category == "journey" or category not in MissionCatalog.PERIODS:
		return 0
	return maxi(0, MissionCatalog.reset_at(category, int(_missions.data[category]["key"])) - _mission_now())

func mission_claim_error(id: String) -> String:
	_refresh_mission_periods()
	var entry: Dictionary = _missions.claimable(id)
	if entry.is_empty():
		return "Missão incompleta ou já resgatada."
	if _energy + int(entry["energy"]) > MAX_ENERGY:
		return "Libere espaço na energia para resgatar."
	var slots := 0
	for key in entry["items"]:
		if get_item_quantity(StringName(key)) == 0:
			slots += 1
	if slots > 0 and get_inventory_used_slots() + slots > INVENTORY_CAPACITY:
		return "Inventário cheio. Libere espaço."
	return ""

func claim_mission(id: String) -> Dictionary:
	var error := mission_claim_error(id)
	if not error.is_empty():
		return {"ok": false, "error": error}
	var entry: Dictionary = _missions.claimable(id)
	var previous: Dictionary = _missions.data.duplicate(true)
	var inventory_before := _inventory.duplicate(true)
	var coins_before := _currency_balance
	var energy_before := _energy
	var timer_before := _next_energy_at
	_missions.mark_claimed(entry)
	_currency_balance += int(entry["coins"])
	_energy += int(entry["energy"])
	if _energy >= MAX_ENERGY:
		_next_energy_at = 0
	elif _next_energy_at <= 0:
		_next_energy_at = _energy_now() + ENERGY_REGEN_SECONDS
	for key in entry["items"]:
		var material := StringName(key)
		_inventory[material] = get_item_quantity(material) + int(entry["items"][key])
	if not _save_economy():
		_missions.restore(previous)
		_inventory = inventory_before
		_currency_balance = coins_before
		_energy = energy_before
		_next_energy_at = timer_before
		return {"ok": false, "error": "Não foi possível salvar o resgate."}
	for key in entry["items"]:
		inventory_changed.emit(StringName(key), get_item_quantity(StringName(key)))
	currency_changed.emit(_currency_balance)
	energy_changed.emit(_energy)
	missions_changed.emit()
	return {"ok": true}

func get_last_wave_summary() -> Dictionary:
	return _last_wave_summary.duplicate(true)

func get_active_wave() -> int:
	return _active_wave if _active_wave_open else 0

func get_processed_enemy_count() -> int:
	return _processed_enemy_rewards.size()

func format_currency(value: int) -> String:
	var digits := str(maxi(0, value))
	var formatted := ""
	for index in range(digits.length()):
		if index > 0 and (digits.length() - index) % 3 == 0:
			formatted += "."
		formatted += digits.substr(index, 1)
	return formatted

func _roll_drop(drop_definition: Dictionary, source: RandomNumberGenerator) -> Dictionary:
	var drop_chance := clampf(float(drop_definition.get("drop_chance_percent", 0.0)), 0.0, 100.0)
	var drop_roll := source.randf_range(0.0, 100.0)
	if drop_roll >= drop_chance:
		return {
			"item_id": StringName(drop_definition.get("item_id", &"")),
			"quantity": 0,
			"critical": false,
		}
	var critical_roll := source.randf_range(0.0, 100.0)
	return resolve_drop_rolls(drop_definition, drop_roll, critical_roll)

func _reset_wave_totals() -> void:
	_wave_coin_total = 0
	_wave_experience_by_hero.clear()
	_wave_items.clear()
	_wave_participants.clear()

const ECONOMY_SAVE_PATH := "user://economy.cfg"
var persistence_test_path := ""

func _economy_persistence_enabled() -> bool:
	return not persistence_test_path.is_empty() or (not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s"))

func _save_economy() -> bool:
	if not _economy_persistence_enabled():
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("economy", "version", 1)
	cfg.set_value("economy", "gear_serial", _gear_serial)
	var owned_gear := {}
	for id in _inventory:
		if ItemCatalogScript.instances.has(id):
			owned_gear[id] = ItemCatalogScript.instances[id]
	cfg.set_value("economy", "gear_instances", owned_gear)
	cfg.set_value("economy", "coins", _currency_balance)
	cfg.set_value("economy", "energy", _energy)
	cfg.set_value("economy", "next_energy_at", _next_energy_at)
	cfg.set_value("economy", "inventory", _inventory)
	cfg.set_value("economy", "locked", _locked_items)
	cfg.set_value("economy", "equipped", _equipped)
	cfg.set_value("economy", "campaign_reward_receipts", _campaign_reward_receipts)
	cfg.set_value("missions", "state", _missions.data)
	var err := cfg.save(ECONOMY_SAVE_PATH if persistence_test_path.is_empty() else persistence_test_path)
	if err != OK:
		push_warning("Economy save failed: %s" % err)
	return err == OK

func _load_economy() -> void:
	if not _economy_persistence_enabled():
		return
	var cfg := ConfigFile.new()
	if cfg.load(ECONOMY_SAVE_PATH if persistence_test_path.is_empty() else persistence_test_path) != OK or cfg.get_value("economy", "version", 0) != 1:
		return
	var coins: Variant = cfg.get_value("economy", "coins", STARTING_CURRENCY)
	var items: Variant = cfg.get_value("economy", "inventory", {})
	var locks: Variant = cfg.get_value("economy", "locked", {})
	if not coins is int or coins < 0 or not items is Dictionary or not locks is Dictionary:
		return
	var receipts: Variant = cfg.get_value("economy", "campaign_reward_receipts", {})
	if receipts is Dictionary:
		for receipt in receipts:
			if (receipt is String or receipt is StringName) and receipts[receipt] == true:
				_campaign_reward_receipts[str(receipt)] = true
	_missions.restore(cfg.get_value("missions", "state", {}))
	_missions.refresh(_mission_now())
	_gear_serial = maxi(0, int(cfg.get_value("economy", "gear_serial", 0)))
	var saved_gear: Variant = cfg.get_value("economy", "gear_instances", {})
	if saved_gear is Dictionary:
		for id in saved_gear:
			if str(id).begins_with("gear_") and saved_gear[id] is Dictionary and saved_gear[id].has("name") and saved_gear[id].get("modifiers") is Dictionary:
				ItemCatalogScript.instances[StringName(id)] = saved_gear[id]
				_gear_serial = maxi(_gear_serial, int(str(id).trim_prefix("gear_")))
	var valid := {}
	var valid_locks := {}
	for id in items:
		if not (id is String or id is StringName):
			continue
		var item_id := StringName(id)
		if ItemCatalogScript.has_item(item_id) and items[id] is int and items[id] > 0:
			valid[item_id] = items[id]
			if locks.get(id, false) == true:
				valid_locks[item_id] = true
	_currency_balance = coins
	_energy = clampi(int(cfg.get_value("economy", "energy", MAX_ENERGY)), 0, MAX_ENERGY)
	_next_energy_at = maxi(0, int(cfg.get_value("economy", "next_energy_at", 0)))
	var migrated := {}
	for old_id in valid.keys():
		var old_item := ItemCatalogScript.get_item(old_id)
		if old_item.category != "equipment" or ItemCatalogScript.instances.has(old_id):
			continue
		var ids: Array[StringName] = []
		for index in range(int(valid[old_id])):
			_gear_serial += 1
			var new_id := StringName("gear_%d" % _gear_serial)
			var data: Dictionary = ItemCatalogScript.ITEM_DEFINITIONS[old_id].duplicate(true)
			data["slot"] = old_item.equipment_slot
			data["rarity"] = 0
			data["level"] = 1
			ItemCatalogScript.instances[new_id] = data
			valid[new_id] = 1
			ids.append(new_id)
			if valid_locks.has(old_id):
				valid_locks[new_id] = true
		migrated[old_id] = ids
		valid.erase(old_id)
		valid_locks.erase(old_id)
	_inventory = valid
	_locked_items = valid_locks
	_equipped.clear()
	var saved_equipment: Variant = cfg.get_value("economy", "equipped", {})
	_loading_equipment = true
	if saved_equipment is Dictionary:
		for raw_hero in saved_equipment:
			if not (raw_hero is String or raw_hero is StringName) or not saved_equipment[raw_hero] is Dictionary:
				continue
			var hero_id := StringName(raw_hero)
			for raw_slot in saved_equipment[raw_hero]:
				var raw_item: Variant = saved_equipment[raw_hero][raw_slot]
				if (raw_item is String or raw_item is StringName) and (raw_slot is String or raw_slot is StringName):
					var restored_id := StringName(raw_item)
					if migrated.has(restored_id):
						var candidates: Array = migrated[restored_id]
						if candidates.is_empty():
							continue
						restored_id = candidates.pop_front()
					var item := ItemCatalogScript.get_item(restored_id)
					if item != null and item.equipment_slot == ItemCatalogScript.canonical_slot(StringName(raw_slot)):
						equip_item(hero_id, item.id)
	_loading_equipment = false
	if not migrated.is_empty():
		_save_economy()

# Optional clock override for isolated headless simulations.
var simulation_unix_time: int = -1
func _energy_now() -> int:
	return simulation_unix_time if simulation_unix_time >= 0 else int(Time.get_unix_time_from_system())
