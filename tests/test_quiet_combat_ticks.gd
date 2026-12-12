extends SceneTree

const ManagerScript = preload("res://scripts/combat/combat_manager.gd")
const BondScript = preload("res://scripts/heroes/bond_manager.gd")
const Scheduler = preload("res://tools/virtual_combat_clock.gd")
const Layout = preload("res://scripts/combat/battlefield_layout.gd")
const DELTA := 1.0 / 30.0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

# Detached manager fixtures avoid persistence, autoload startup and native
# Timer side effects. Only the real combat-frame methods are exercised.
func _fixture() -> Dictionary:
	var manager = ManagerScript.new()
	var bond = BondScript.new()
	var scheduler := Scheduler.new()
	var hero := CombatantData.new(&"tigran", "Maeron", false, 100, 10, 2, 1.0, 1, 74)
	var healer := CombatantData.new(&"luma", "Serenna", false, 100, 10, 2, 1.0, 1, 80)
	var enemy := CombatantData.new(&"slime", "Slime", true, 100, 10, 2, 1.0, 1, 75)
	var party: Array[CombatantData] = [hero, healer]
	var enemies: Array[CombatantData] = [enemy]
	var ids: Array[StringName] = [&"tigran", &"luma"]
	var events: Array = []
	manager._lab_clock = scheduler
	manager._bond_manager = bond
	manager._encounter_timer = scheduler.create_clock(func(): pass)
	manager._victory_exit_timer = scheduler.create_clock(func(): pass)
	manager._battle_active = true
	manager._battle_status = &"combat"
	manager.balance_lab_fast_ticks = true
	manager._party = party
	manager._enemies = enemies
	manager._active_team_ids = ids
	manager._hero_positions = {hero.id: Layout.melee_goal(hero.id, 0, enemy.id), healer.id: Layout.formation(1)}
	manager._combat_origin_positions = {hero.id: Layout.formation(0), healer.id: Layout.formation(1)}
	manager._melee_recovery = {hero.id: 0.23}
	bond._timed = {"mark:a": 0.16, "mark:b": 0.9}
	for unit in party + enemies:
		unit.living_ally = not unit.is_enemy
		unit.attack_rate_revision = unit.status_effects.revision
		unit.regeneration_rate = 13.0
		unit.regeneration_remainder = 0.19
		unit.guard_remaining = 0.25
		unit.guard_reduction = 0.15
		unit.skill_cooldowns = {&"skill_a": 0.23, &"skill_b": 0.0, &"skill_c": 0.9}
		var timer := scheduler.create_clock(func(): pass, false)
		timer.start(2.0)
		manager._attack_timers[unit.id] = timer
	manager.healing_resolved.connect(func(caster: StringName, target: StringName, amount: int, source: StringName): events.append([caster, target, amount, source]))
	manager.unit_updated.connect(func(unit: CombatantData): events.append([unit.id, unit.current_hp]))
	return {"manager": manager, "bond": bond, "events": events, "clock": scheduler}

func _snapshot(fixture: Dictionary) -> Dictionary:
	var manager = fixture["manager"]
	var units: Array = []
	for unit: CombatantData in manager._party + manager._enemies:
		units.append([unit.current_hp, unit.regeneration_remainder, unit.guard_remaining, unit.skill_cooldowns.duplicate(), unit.attack_rate_revision, unit.living_ally, unit.status_effects.effects.duplicate(true), unit.status_effects.revision])
	var timers := {}
	for id in manager._attack_timers:
		timers[id] = manager._attack_timers[id].remaining
	return {"units": units, "bond": fixture["bond"]._timed.duplicate(), "recovery": manager._melee_recovery.duplicate(), "positions": manager._hero_positions.duplicate(), "camera": manager._combat_camera_offset, "events": fixture["events"].duplicate(true), "timers": timers}

func _run() -> void:
	CombatantData.lab_fast_ticks = true
	var a := _fixture()
	var b := _fixture()
	var reference = a["manager"]
	var candidate = b["manager"]
	var reference_clock = a["clock"]
	var candidate_clock = b["clock"]
	_check(candidate.lab_quiet_batch_kind() == 3, "Stationary combat is eligible")
	for step in range(17):
		reference_clock.begin_tick()
		reference._advance_combat_frame(DELTA)
		reference_clock.dispatch(DELTA)
	_check(candidate_clock.quiet_horizon(17, DELTA) == 17, "No attack due within test horizon")
	candidate.lab_advance_quiet_combat(17, DELTA)
	candidate_clock.advance_quiet(17, DELTA)
	_check(_snapshot(a) == _snapshot(b), "Exact combat state and healing event equivalence")
	var hero: CombatantData = candidate._party[0]
	hero.status_effects.apply(&"burn", 2.0, 1.0, &"slime", 0.0, 0.5)
	_check(candidate.lab_quiet_batch_kind() == 0, "Dirty status revision requires original ticks")
	_check(candidate.lab_quiet_block_reason() == &"attack_rate", "Diagnostic identifies dirty status revision")
	hero.status_effects.clear()
	hero.attack_rate_revision = -1
	_check(candidate.lab_quiet_batch_kind() == 0, "Dirty attack rate requires original ticks")
	_check(candidate.lab_quiet_block_reason() == &"attack_rate", "Diagnostic identifies dirty rate")
	hero.attack_rate_revision = hero.status_effects.revision
	candidate._hero_positions[hero.id] = Layout.formation(0)
	_check(candidate.lab_quiet_batch_kind() == 0, "Moving melee hero requires original ticks")
	_check(candidate.lab_quiet_block_reason() == &"melee_position", "Diagnostic identifies moving melee")
	candidate._hero_positions[hero.id] = Layout.melee_goal(hero.id, 0, &"slime")
	hero.living_ally = false
	_check(candidate.lab_quiet_batch_kind() == 0, "Ally state refresh requires original ticks")
	_check(candidate.lab_quiet_block_reason() == &"ally_state", "Diagnostic identifies ally refresh")
	for fixture in [a, b]:
		fixture["manager"].free()
		fixture["bond"].free()
	_test_status_batch()
	_test_status_horizon()
	CombatantData.lab_fast_ticks = false
	print("Quiet combat tick failures: ", failed)
	quit(0 if failed == 0 else 1)

# Stable effects may batch, but their first damage or expiry tick may not.
func _test_status_batch() -> void:
	var a := _fixture()
	var b := _fixture()
	for fixture in [a, b]:
		var manager = fixture["manager"]
		var hero: CombatantData = manager._party[0]
		var enemy: CombatantData = manager._enemies[0]
		hero.status_effects.apply(&"slow", 2.0, 0.2, &"slime", 0.0, 0.5)
		enemy.status_effects.apply(&"burn", 2.0, 3.0, &"tigran", 0.0, 0.5)
		enemy.status_effects.apply(&"bleed", 2.0, 2.0, &"tigran", 0.0, 0.5)
		enemy.status_effects.effects[&"burn"]["elapsed"] = 0.4
		for unit in [hero, enemy]:
			unit.attack_rate_revision = unit.status_effects.revision
	var reference = a["manager"]
	var candidate = b["manager"]
	var reference_clock = a["clock"]
	var candidate_clock = b["clock"]
	_check(candidate.lab_quiet_batch_kind() == 4, "Stable effects use bounded combat batches")
	var count: int = candidate.lab_quiet_status_horizon(30, DELTA)
	_check(count >= 4 and count < 30, "Periodic damage bounds horizon")
	for step in range(count):
		reference_clock.begin_tick()
		reference._advance_combat_frame(DELTA)
		reference_clock.dispatch(DELTA)
	candidate.lab_advance_quiet_combat(count, DELTA)
	candidate_clock.advance_quiet(count, DELTA)
	_check(_snapshot(a) == _snapshot(b), "Status combat state and events match exactly")
	_check(candidate.lab_quiet_status_horizon(30, DELTA) == 0, "Next damage tick remains unbatched")
	for fixture in [a, b]:
		fixture["manager"].free()
		fixture["bond"].free()

func _test_status_horizon() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 356
	for trial in range(128):
		var status := StatusEffects.new()
		for kind in [&"slow", &"burn", &"bleed", &"root"]:
			if rng.randi_range(0, 3) == 0:
				continue
			status.apply(kind, float(rng.randi_range(1, 60)) * DELTA, 1.0, &"source", 0.0, 0.5)
			status.effects[kind]["elapsed"] = float(rng.randi_range(0, 29)) * DELTA
		var before := status.effects.duplicate(true)
		var revision := status.revision
		var predicted := status.lab_quiet_horizon(30, DELTA)
		_check(status.effects == before and status.revision == revision, "Status horizon is non-mutating")
		var expected := 0
		for step in range(30):
			var ticks := status.advance(DELTA)
			if not ticks.is_empty() or status.revision != revision:
				break
			expected += 1
		_check(predicted == expected, "Status horizon equals ordinary advances trial %d" % trial)
