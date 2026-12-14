extends Node

@onready var _manager: Node = get_node("/root/GameManager")
@onready var _combat_ui: Node = get_parent().get_node("CombatUI")
@onready var _journey: Node = get_parent().get_node("JourneyController")

var _manager_connections: Dictionary = {}

func _ready() -> void:
	_connect_manager_signal(&"battle_reset", Callable(self, "_on_battle_reset"))
	_connect_manager_signal(&"unit_updated", Callable(self, "_on_unit_updated"))
	_connect_manager_signal(&"attack_resolved", Callable(self, "_on_attack_resolved"))
	_connect_manager_signal(&"wave_changed", Callable(self, "_on_wave_changed"))
	_connect_manager_signal(&"wave_started", Callable(self, "_on_wave_started"))
	_connect_manager_signal(&"wave_completed", Callable(self, "_on_wave_completed"))
	_connect_manager_signal(&"battle_status_changed", Callable(self, "_on_battle_status_changed"))
	_connect_manager_signal(&"battle_ended", Callable(self, "_on_battle_ended"))
	_connect_manager_signal(&"pause_changed", Callable(self, "_on_pause_changed"))
	_connect_manager_signal(&"repeat_changed", Callable(self, "_on_repeat_changed"))
	_connect_manager_signal(&"automatic_restart_started", Callable(self, "_on_automatic_restart_started"))
	_connect_manager_signal(&"phase_completed_notice", Callable(self, "_on_phase_completed_notice"))
	_connect_manager_signal(&"enemy_ability_telegraph", Callable(self, "_on_enemy_ability_telegraph"))
	_connect_manager_signal(&"boss_phase_changed", Callable(self, "_on_boss_phase_changed"))
	if not bool(_manager.call("apply_pending_team_formation")):
		_synchronize_from_manager()

func _connect_manager_signal(signal_name: StringName, callback: Callable) -> void:
	if not _manager.is_connected(signal_name, callback):
		_manager.connect(signal_name, callback)
	_manager_connections[signal_name] = callback

func _exit_tree() -> void:
	# The global battle continues while a detached scene awaits queue_free().
	if is_instance_valid(_manager):
		for signal_name in _manager_connections:
			var callback: Callable = _manager_connections[signal_name]
			if _manager.is_connected(signal_name, callback):
				_manager.disconnect(signal_name, callback)
	_manager_connections.clear()

func _synchronize_from_manager() -> void:
	var state: Dictionary = _manager.call("get_battle_state")
	var party: Array = state.get("party", [])
	var enemies: Array = state.get("enemies", [])
	var party_ids: Array = state.get("party_ids", [])
	var enemy_ids: Array = state.get("enemy_ids", [])
	var wave_number := int(state.get("wave_number", 0))
	var total_waves := int(state.get("total_waves", 15))
	var status := StringName(state.get("battle_status", &"walking"))

	_combat_ui.call("reset_for_new_battle")
	_combat_ui.call("configure_party", party)
	_combat_ui.call("prepare_enemy_views", enemies)
	for unit_variant in party + enemies:
		var unit := unit_variant as CombatantData
		if unit != null:
			_combat_ui.call("restore_unit", unit)
	_combat_ui.call("update_wave", wave_number, total_waves)
	_combat_ui.call("set_battle_status", status)
	_combat_ui.call(
		"set_global_control_state",
		bool(state.get("is_paused", false)),
		bool(state.get("repeat_enabled", false))
	)
	_journey.call(
		"restore_state",
		{
			"journey_state": status,
			"global_motion": true,
		},
		party_ids,
		enemy_ids
	)
	_journey.call("set_paused", bool(state.get("is_paused", false)))
	if not bool(state.get("battle_active", false)) and status in [&"defeat", &"victory"]:
		_combat_ui.call("show_battle_end", status == &"victory", wave_number)

func _on_battle_reset(party: Array) -> void:
	_combat_ui.call("reset_for_new_battle")
	_combat_ui.call("configure_party", party)
	for unit_variant in party:
		var unit := unit_variant as CombatantData
		if unit != null:
			_combat_ui.call("restore_unit", unit)
	_journey.call("start_journey", _unit_ids(party))
	_combat_ui.call("update_wave", 0, int(_manager.call("get_total_waves")))
	_sync_control_state()
	_journey.call("set_paused", bool(_manager.call("is_paused")))

func _on_unit_updated(unit: CombatantData) -> void:
	_combat_ui.call("update_unit", unit)

func _on_attack_resolved(
	attacker_id: StringName,
	target_id: StringName,
	damage: int,
	target_defeated: bool
) -> void:
	_combat_ui.call("show_attack_feedback", attacker_id, target_id, damage, target_defeated)
	_journey.call("play_attack", attacker_id, target_id)

func _on_wave_changed(wave_number: int, total_waves: int) -> void:
	_combat_ui.call("update_wave", wave_number, total_waves)

func _on_wave_started(wave_number: int, total_waves: int, _enemies: Array) -> void:
	_combat_ui.call("prepare_enemy_views", _enemies)
	_combat_ui.call("update_wave", wave_number, total_waves)

func _on_wave_completed(_wave_number: int, _summary: Dictionary, enemy_ids: Array) -> void:
	for enemy_id_variant in enemy_ids:
		_journey.call("reset_enemy", StringName(enemy_id_variant))

func _on_battle_status_changed(status: StringName) -> void:
	_combat_ui.call("set_battle_status", status)
	match status:
		&"walking":
			if StringName(_journey.get("current_state")) != &"walking":
				_journey.call("resume_walking")
		&"encounter":
			_journey.call("begin_encounter", _manager.call("get_enemy_ids"))
		&"combat":
			_journey.call("enter_combat")
		&"victory":
			_journey.call("play_victory_exit")
		&"defeat":
			_journey.call("set_defeat")

func _on_battle_ended(victory: bool, wave_number: int) -> void:
	_combat_ui.call("show_battle_end", victory, wave_number)

func _on_enemy_ability_telegraph(enemy_id: StringName, ability_id: StringName, duration: float) -> void:
	_combat_ui.call("show_enemy_ability_feedback", enemy_id, ability_id, duration)

func _on_boss_phase_changed(enemy_id: StringName, phase_id: StringName, duration: float) -> void:
	_combat_ui.call("show_boss_phase_feedback", enemy_id, phase_id, duration)

func _on_pause_changed(is_paused: bool) -> void:
	_combat_ui.call("set_global_control_state", is_paused, bool(_manager.call("is_repeat_enabled")))
	_journey.call("set_paused", is_paused)

func _on_repeat_changed(is_enabled: bool) -> void:
	_combat_ui.call("set_global_control_state", bool(_manager.call("is_paused")), is_enabled)

func _sync_control_state() -> void:
	_combat_ui.call(
		"set_global_control_state",
		bool(_manager.call("is_paused")),
		bool(_manager.call("is_repeat_enabled"))
	)

func _unit_ids(units: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for unit_variant in units:
		var unit := unit_variant as CombatantData
		if unit != null:
			ids.append(unit.id)
	return ids


func _on_automatic_restart_started(reason: StringName) -> void:
	if reason == &"defeat":
		_combat_ui.call("show_defeat_notice")

func _on_phase_completed_notice(completed_id: StringName, next_id: StringName, reason: StringName, first_clear: bool) -> void:
	_combat_ui.call("show_phase_notice", completed_id, next_id, reason, first_clear)
