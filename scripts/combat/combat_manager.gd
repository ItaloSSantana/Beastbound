extends Node

signal unit_updated(unit: CombatantData)
signal attack_resolved(attacker_id: StringName, target_id: StringName, damage: int, target_defeated: bool)
signal wave_changed(wave_number: int, total_waves: int)
signal battle_status_changed(status: StringName)
signal battle_ended(victory: bool, wave_number: int)

const CharacterCatalogScript = preload("res://scripts/combat/character_catalog.gd")

@onready var _wave_manager: Node = get_parent().get_node("WaveManager")
@onready var _ui: Node = get_parent().get_node("CombatUI")

var _party: Array[CombatantData] = []
var _enemies: Array[CombatantData] = []
var _units_by_id: Dictionary = {}
var _attack_timers: Dictionary = {}
var _target_cursors: Dictionary = {&"party": 0, &"enemies": 0}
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
	_start_new_battle()

func restart_battle() -> void:
	_stop_all_attack_timers()
	_wave_manager.call("stop")
	_ui.call("reset_for_new_battle")
	_start_new_battle()

func get_party() -> Array[CombatantData]:
	return _party.duplicate()

func get_enemies() -> Array[CombatantData]:
	return _enemies.duplicate()

func is_battle_active() -> bool:
	return _battle_active

func _start_new_battle() -> void:
	_battle_active = true
	_party = CharacterCatalogScript.create_party()
	_enemies.clear()
	_units_by_id.clear()
	_target_cursors[&"party"] = 0
	_target_cursors[&"enemies"] = 0
	for hero in _party:
		_units_by_id[hero.id] = hero
		unit_updated.emit(hero)
		_start_attack_timer(hero)
	battle_status_changed.emit(&"combat")
	_wave_manager.call("begin_run")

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
		_start_attack_timer(enemy)
	wave_changed.emit(wave_number, total_waves)

func _start_attack_timer(unit: CombatantData) -> void:
	if not _battle_active or not unit.is_alive():
		return
	_stop_attack_timer(unit.id)
	var timer := Timer.new()
	timer.name = "AttackTimer_%s" % String(unit.id)
	timer.one_shot = false
	timer.wait_time = 1.0 / unit.attack_speed
	_attack_timers[unit.id] = timer
	add_child(timer)
	timer.timeout.connect(_on_attack_timer_timeout.bind(unit.id))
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
	if not _battle_active:
		return
	var attacker := _units_by_id.get(unit_id) as CombatantData
	if attacker == null or not attacker.is_alive():
		_stop_attack_timer(unit_id)
		return
	var target := _choose_target(attacker)
	if target == null:
		return
	var damage := attacker.damage_against(target)
	var applied_damage := target.receive_damage(damage)
	if applied_damage <= 0:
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
