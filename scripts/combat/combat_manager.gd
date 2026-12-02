extends Node

signal unit_updated(unit: CombatantData)
signal attack_resolved(attacker_id: StringName, target_id: StringName, damage: int, target_defeated: bool)
signal wave_changed(wave_number: int, total_waves: int)
signal battle_status_changed(status: StringName)
signal battle_ended(victory: bool, wave_number: int)

@onready var _hero_roster: Node = get_node("/root/HeroRoster")
@onready var _combat_session: Node = get_node("/root/CombatSession")
@onready var _wave_manager: Node = get_parent().get_node("WaveManager")
@onready var _ui: Node = get_parent().get_node("CombatUI")

var _party: Array[CombatantData] = []
var _enemies: Array[CombatantData] = []
var _units_by_id: Dictionary = {}
var _attack_timers: Dictionary = {}
var _target_cursors: Dictionary = {&"party": 0, &"enemies": 0}
var _restored_attack_delays: Dictionary = {}
var _battle_active := false

func _ready() -> void:
	unit_updated.connect(Callable(_ui, "update_unit"))
	attack_resolved.connect(Callable(_ui, "show_attack_feedback"))
	wave_changed.connect(Callable(_ui, "update_wave"))
	battle_status_changed.connect(Callable(_ui, "set_battle_status"))
	battle_ended.connect(Callable(_ui, "show_battle_end"))
	_wave_manager.connect("wave_started", Callable(self, "_on_wave_started"))
	_wave_manager.connect("campaign_completed", Callable(self, "_on_campaign_completed"))
	_ui.connect("restart_requested", Callable(self, "restart_battle"))

	var snapshot: Dictionary = _combat_session.call(
		"take_battle_snapshot_for", _hero_roster.call("get_team_ids")
	)
	if snapshot.is_empty():
		_start_new_battle()
	else:
		_restore_battle(snapshot)

func _exit_tree() -> void:
	if _battle_active:
		_combat_session.call("store_battle_snapshot", _build_battle_snapshot())

func restart_battle() -> void:
	_stop_all_attack_timers()
	_wave_manager.call("stop")
	_combat_session.call("clear_battle_snapshot")
	_start_new_battle()

func get_party() -> Array[CombatantData]:
	return _party.duplicate()

func get_enemies() -> Array[CombatantData]:
	return _enemies.duplicate()

func is_battle_active() -> bool:
	return _battle_active

func _start_new_battle() -> void:
	_ui.call("reset_for_new_battle")
	_battle_active = true
	_party = _get_active_party()
	_enemies.clear()
	_units_by_id.clear()
	_target_cursors[&"party"] = 0
	_target_cursors[&"enemies"] = 0
	_restored_attack_delays.clear()
	_ui.call("configure_party", _party)
	for hero in _party:
		_units_by_id[hero.id] = hero
		unit_updated.emit(hero)
		_start_attack_timer(hero)
	battle_status_changed.emit(&"combat")
	_wave_manager.call("begin_run")
	if _party.is_empty():
		call_deferred("_finish_battle", false)

func _get_active_party() -> Array[CombatantData]:
	var party: Array[CombatantData] = []
	var roster_party: Array = _hero_roster.call("get_combat_party")
	for unit_variant in roster_party:
		var unit := unit_variant as CombatantData
		if unit != null:
			party.append(unit)
	return party

func _restore_battle(snapshot: Dictionary) -> void:
	_ui.call("reset_for_new_battle")
	_battle_active = true
	_party = _deserialize_units(snapshot.get("party", []))
	_enemies.clear()
	_units_by_id.clear()
	_target_cursors = snapshot.get("target_cursors", {&"party": 0, &"enemies": 0}).duplicate(true)
	var attack_time_left: Dictionary = snapshot.get("attack_time_left", {})
	_restored_attack_delays = attack_time_left.duplicate(true)
	_ui.call("configure_party", _party)
	for hero in _party:
		_units_by_id[hero.id] = hero
		unit_updated.emit(hero)
		_start_attack_timer(hero, float(attack_time_left.get(hero.id, -1.0)))
	battle_status_changed.emit(&"combat")

	var saved_enemies := _deserialize_units(snapshot.get("enemies", []))
	_wave_manager.call(
		"restore_run",
		int(snapshot.get("wave_number", 1)),
		saved_enemies,
		bool(snapshot.get("transition_pending", false)),
		float(snapshot.get("next_wave_time_left", 0.0))
	)
	_restored_attack_delays.clear()
	if _party.is_empty():
		call_deferred("_finish_battle", false)

func _build_battle_snapshot() -> Dictionary:
	var attack_time_left: Dictionary = {}
	for unit_id in _attack_timers:
		var timer := _attack_timers[unit_id] as Timer
		if is_instance_valid(timer):
			attack_time_left[unit_id] = timer.time_left
	return {
		"team_ids": _hero_roster.call("get_team_ids"),
		"party": _serialize_units(_party),
		"enemies": _serialize_units(_enemies),
		"wave_number": int(_wave_manager.get("current_wave")),
		"transition_pending": bool(_wave_manager.call("is_transition_pending")),
		"next_wave_time_left": float(_wave_manager.call("get_transition_time_left")),
		"target_cursors": _target_cursors.duplicate(true),
		"attack_time_left": attack_time_left,
	}

func _serialize_units(units: Array) -> Array[Dictionary]:
	var serialized: Array[Dictionary] = []
	for unit_variant in units:
		var unit := unit_variant as CombatantData
		if unit == null:
			continue
		serialized.append({
			"id": unit.id,
			"display_name": unit.display_name,
			"is_enemy": unit.is_enemy,
			"max_hp": unit.max_hp,
			"current_hp": unit.current_hp,
			"attack": unit.attack,
			"defense": unit.defense,
			"attack_speed": unit.attack_speed,
			"level": unit.level,
		})
	return serialized

func _deserialize_units(serialized: Array) -> Array[CombatantData]:
	var units: Array[CombatantData] = []
	for entry_variant in serialized:
		var entry: Dictionary = entry_variant
		units.append(CombatantData.new(
			entry["id"],
			str(entry["display_name"]),
			bool(entry["is_enemy"]),
			int(entry["max_hp"]),
			int(entry["attack"]),
			int(entry["defense"]),
			float(entry["attack_speed"]),
			int(entry["level"]),
			int(entry["current_hp"])
		))
	return units

func _on_wave_started(wave_number: int, total_waves: int, wave_enemies: Array) -> void:
	if not _battle_active:
		return
	for old_enemy in _enemies:
		_stop_attack_timer(old_enemy.id)
		_units_by_id.erase(old_enemy.id)
	_enemies.clear()
	for unit_variant in wave_enemies:
		var enemy := unit_variant as CombatantData
		if enemy == null:
			continue
		_enemies.append(enemy)
		_units_by_id[enemy.id] = enemy
		unit_updated.emit(enemy)
		_start_attack_timer(enemy, float(_restored_attack_delays.get(enemy.id, -1.0)))
	wave_changed.emit(wave_number, total_waves)

func _start_attack_timer(unit: CombatantData, first_delay: float = -1.0) -> void:
	if not _battle_active or not unit.is_alive():
		return
	_stop_attack_timer(unit.id)
	var timer := Timer.new()
	timer.name = "AttackTimer_%s" % String(unit.id)
	timer.one_shot = first_delay >= 0.0
	timer.wait_time = 1.0 / unit.attack_speed
	_attack_timers[unit.id] = timer
	add_child(timer)
	timer.timeout.connect(_on_attack_timer_timeout.bind(unit.id))
	if timer.one_shot:
		timer.start(maxf(0.001, first_delay))
	else:
		timer.start()

func _stop_attack_timer(unit_id: StringName) -> void:
	if not _attack_timers.has(unit_id):
		return
	var timer := _attack_timers[unit_id] as Timer
	_attack_timers.erase(unit_id)
	if is_instance_valid(timer):
		timer.stop()
		timer.queue_free()

func _stop_all_attack_timers() -> void:
	for unit_id in _attack_timers.keys():
		_stop_attack_timer(unit_id)

func _on_attack_timer_timeout(unit_id: StringName) -> void:
	var timer := _attack_timers.get(unit_id) as Timer
	var is_restored_first_attack := is_instance_valid(timer) and timer.one_shot
	if is_restored_first_attack:
		_stop_attack_timer(unit_id)
	if not _battle_active:
		return
	var attacker := _units_by_id.get(unit_id) as CombatantData
	if attacker == null or not attacker.is_alive():
		_stop_attack_timer(unit_id)
		return
	var target := _choose_target(attacker)
	if target == null:
		if is_restored_first_attack:
			_start_attack_timer(attacker)
		return
	var damage := attacker.damage_against(target)
	var applied_damage := target.receive_damage(damage)
	if applied_damage <= 0:
		if is_restored_first_attack:
			_start_attack_timer(attacker)
		return
	unit_updated.emit(target)
	var defeated := not target.is_alive()
	attack_resolved.emit(attacker.id, target.id, applied_damage, defeated)
	if defeated:
		_stop_attack_timer(target.id)
		if target.is_enemy and _are_all_defeated(_enemies):
			_wave_manager.call("complete_current_wave")
		elif not target.is_enemy and _are_all_defeated(_party):
			_finish_battle(false)
	if is_restored_first_attack and _battle_active and attacker.is_alive():
		_start_attack_timer(attacker)

func _choose_target(attacker: CombatantData) -> CombatantData:
	var candidates: Array[CombatantData] = _party if attacker.is_enemy else _enemies
	var living_candidates: Array[CombatantData] = []
	for candidate in candidates:
		if candidate.is_alive():
			living_candidates.append(candidate)
	if living_candidates.is_empty():
		return null
	var side: StringName = &"party" if attacker.is_enemy else &"enemies"
	var cursor := int(_target_cursors.get(side, 0))
	var target := living_candidates[cursor % living_candidates.size()]
	_target_cursors[side] = cursor + 1
	return target

func _are_all_defeated(units: Array[CombatantData]) -> bool:
	if units.is_empty():
		return true
	for unit in units:
		if unit.is_alive():
			return false
	return true

func _finish_battle(victory: bool) -> void:
	if not _battle_active:
		return
	_battle_active = false
	_wave_manager.call("stop")
	_stop_all_attack_timers()
	battle_status_changed.emit(&"victory" if victory else &"defeat")
	battle_ended.emit(victory, int(_wave_manager.get("current_wave")))

func _on_campaign_completed() -> void:
	_finish_battle(true)
