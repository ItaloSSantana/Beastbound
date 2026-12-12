extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Policy = preload("res://tools/balance_policy.gd")
const FarmPolicy = preload("res://tools/farm_policy.gd")
const VirtualClock = preload("res://tools/virtual_combat_clock.gd")
const HEROES: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const EPOCH := 1700438400 # Monday 00:00 UTC
var manager: Node
var rewards: Node
var roster: Node
var bonds: Node
var team: Array[StringName] = []
var wins := 0
var defeats := 0
var paid := 0
var free := 0
var skipped := 0
var best := 0
var policy := 0
var rng := RandomNumberGenerator.new()
var metrics := {"talents_spent": 0, "loadout_changes": 0, "equips": 0, "enhancements": 0, "reforges": 0, "reforge_upgrades": 0, "daily_claims": 0, "weekly_claims": 0, "journey_claims": 0, "skill_uses": 0, "waves_won": 0, "forge_coins": 0, "mission_coins": 0, "mission_energy": 0, "discarded_gear": 0, "healing_passive": 0, "healing_skill": 0, "healing_regeneration": 0, "healing_lifesteal": 0, "damage_taken": 0, "chest_coins": 0}
var timeline: Array[Dictionary] = []
var phase_stats: Dictionary = {}
var skill_counts: Dictionary = {}
var gear_mode := "On"
var bond_mode := "On"
var active_seconds := 0.0
var phase_entered_seconds := 0.0
var tracked_phase := "1-1"
var talent_mode := "Auto"
var minutes_override := 0
var energy_min := 100
var session_min := 100
var low_energy_seconds := 0.0
var session_low_seconds := 0.0
var defeat_details: Dictionary = {}
var last_hits: Dictionary = {}
var first_equip_phase := ""
var first_defeat_phase := ""
var reforge_peak := 0
var reforge_checks := 0
var reforge_no_triple := 0
var reforge_unaffordable := 0
var reforge_failed := 0
var skipped_energy := 0
var skipped_other := 0
var gear_received := 0
var optimized_polling := true
var _last_clock := -1
var _has_pending_chests := true
var stop_at_campaign_clear := false
var campaign_clear_day := 0
var campaign_clear_seconds := -1.0
var campaign_clear_calendar_seconds := -1.0
var session_day := 1
var session_start_seconds := 0.0
var farm := FarmPolicy.new()
var farm_seconds := 0.0
var farm_transitions: Array[Dictionary] = []
var reference_attributes := false
var lab_frames := 0
var _farm_decision_pending := false
var fast_ticks := false
var profile_engine := false
var profile_lab_usec := 0
var profile_frame_wait_usec := 0
var profile_maintenance_usec := 0
var profile_snapshot_usec := 0
var clock_mode := "Native"
var fast_diagnostics := false
var fast_unbatched_reasons: Dictionary = {}
var fast_batched_ticks := 0
var fast_batches := 0
var fast_victory_ticks := 0
var fast_journey_ticks := 0
var fast_combat_ticks := 0
var fast_status_combat_ticks := 0
var clock_trace_enabled := false
var clock_trace: Array[Dictionary] = []
var virtual_clock: VirtualClock

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3, 7, 8, 9, 10, 12, 14, 15, 16]:
		quit(2)
		return
	var player_seed := int(args[0])
	var days := int(args[1])
	policy = Policy.NAMES.find(args[2])
	if args.size() >= 7:
		gear_mode = args[4]
		talent_mode = args[5]
		minutes_override = int(args[6])
	if args.size() >= 8:
		bond_mode = args[7]
	if args.size() >= 9:
		if args[8] not in ["Reference", "Optimized"]:
			quit(2)
			return
		optimized_polling = args[8] == "Optimized"
	if args.size() >= 10:
		if args[9] not in ["FixedDuration", "CampaignClear"]:
			quit(2)
			return
		stop_at_campaign_clear = args[9] == "CampaignClear"
	if args.size() >= 12:
		if args[10] not in ["Off", "Adaptive"] or args[11] not in ["Reference", "Cached"]:
			quit(2)
			return
		farm.enabled = args[10] == "Adaptive"
		reference_attributes = args[11] == "Reference"
	else:
		reference_attributes = true
	if args.size() >= 14:
		if args[12] not in ["Reference", "Optimized"] or args[13] not in ["Off", "Profile"]:
			quit(2)
			return
		fast_ticks = args[12] == "Optimized"
		profile_engine = args[13] == "Profile"
	if args.size() >= 15:
		clock_mode = args[14]
		if clock_mode not in ["Native", "Virtual", "Fast"]:
			quit(2)
			return
	if args.size() == 16:
		if args[15] not in ["Off", "Trace"]:
			quit(2)
			return
		clock_trace_enabled = args[15] == "Trace"
	fast_diagnostics = clock_mode == "Fast" and OS.get_environment("BEASTBOUND_FAST_DIAGNOSTICS") == "1"
	CombatantData.lab_fast_ticks = fast_ticks
	CombatantData.lab_cache_enabled = not reference_attributes
	CombatantData.lab_cache_hits = 0
	CombatantData.lab_cache_misses = 0
	if policy < 0 or days < 1 or bond_mode not in ["On", "Off"] or gear_mode not in ["On", "Off"] or talent_mode not in ["Auto", "None", "Offense", "Defense", "Utility"] or minutes_override < 0 or minutes_override > 1440:
		quit(2)
		return
	manager = root.get_node("GameManager")
	manager.set("balance_lab_quiet", true)
	manager.set("balance_lab_fast_ticks", fast_ticks)
	manager.set("balance_lab_profile", profile_engine)
	manager.set("balance_lab_trace", clock_trace_enabled or clock_mode != "Native")
	rewards = root.get_node("RewardManager")
	roster = root.get_node("HeroRoster")
	bonds = root.get_node("BondManager")
	# Script mode disables normal persistence. Refuse debug save overrides.
	for node in [rewards, roster, bonds, root.get_node("MapProgression")]:
		if not str(node.get("persistence_test_path")).is_empty():
			push_error("Balance Lab requires ordinary isolated script mode.")
			quit(2)
			return
	manager.call("set_paused", true)
	# Preserve native initialization ticks. Godot's fixed-FPS startup deltas
	# can differ from 1/30 and the process_frame signal exposes the next delta.
	# Switch only after both observed deltas agree for consecutive ticks,
	# before the first wave begins. Transfer the running wave timer unchanged.
	const virtual_delta := 1.0 / 30.0
	var stable_ticks := 0
	_set_clock(EPOCH)
	root.get_node("MapProgression").call("reset_session")
	var profiles := {}
	# Use the same fresh profile factory as the actual game.
	for profile in CharacterCatalog.create_roster():
		profiles[profile.id] = profile
	roster.set("_profiles", profiles)
	rng.seed = player_seed
	seed(player_seed)
	team.assign([&"tigran", &"fyra"])
	if policy != 0:
		var first := rng.randi_range(0, 4)
		var second := (first + rng.randi_range(1, 4)) % 5
		team.assign([HEROES[first], HEROES[second]])
	if args.size() >= 7 and args[3] != "Random":
		var pair := String(args[3]).split("+")
		if pair.size() != 2 or pair[0] == pair[1] or StringName(pair[0]) not in HEROES or StringName(pair[1]) not in HEROES:
			push_error("Invalid team: " + args[3])
			quit(2)
			return
		team.assign([StringName(pair[0]), StringName(pair[1])])
	roster.set("_team_ids", team)
	rewards.set("_inventory", {})
	rewards.set("_equipped", {})
	rewards.set("_locked_items", {})
	rewards.set("_energy", 100)
	rewards.set("_next_energy_at", 0)
	rewards.set("_currency_balance", rewards.STARTING_CURRENCY)
	rewards.set("_gear_serial", 0)
	Catalog.instances.clear()
	rewards.get("_missions").restore({})
	rewards.get("_missions").refresh(EPOCH)
	bonds.set("_xp", {})
	bonds.call("set_simulation_effects_enabled", bond_mode == "On")
	bonds.call("begin_battle")
	var loot_rng := rewards.get("_rng") as RandomNumberGenerator
	loot_rng.seed = player_seed + 1
	manager.set("_active_phase_id", &"1-1")
	manager.set("_active_difficulty_id", &"normal")
	manager.call("set_repeat_enabled", false)
	manager.automatic_restart_started.connect(_restart)
	manager.phase_completed_notice.connect(_completed)
	manager.skill_used.connect(_skill)
	manager.wave_completed.connect(_wave)
	manager.attack_resolved.connect(_attack)
	manager.healing_resolved.connect(_healing)
	manager.battle_reset.connect(_clear_hits)
	rewards.chest_claimed.connect(_chest_claimed)
	if optimized_polling:
		rewards.chests_changed.connect(_update_pending_chests)
		_update_pending_chests()
	if clock_trace_enabled:
		_connect_clock_trace()
	_maintain()
	manager.call("_start_new_battle", true)
	var minutes := minutes_override if minutes_override > 0 else int(Policy.MINUTES[policy])
	var seconds := float(minutes * 60)
	for day in range(days):
		session_day = day + 1
		session_start_seconds = active_seconds
		var elapsed := 0.0
		var next_action := 0.0
		_set_clock(EPOCH + day * 86400)
		session_min = int(rewards.call("get_energy"))
		session_low_seconds = 0.0
		manager.call("set_paused", false)
		while elapsed < seconds and not _should_stop():
			var lab_started := Time.get_ticks_usec() if profile_engine else 0
			_set_clock(EPOCH + day * 86400 + int(elapsed))
			_handle_chests()
			if _should_stop():
				break
			_update_farm()
			if elapsed >= next_action:
				var maintain_started := Time.get_ticks_usec() if profile_engine else 0
				_maintain()
				if profile_engine:
					profile_maintenance_usec += Time.get_ticks_usec() - maintain_started
				next_action += float(Policy.CADENCE[policy])
			_sample_energy(0.0)
			var was_farming := not farm.farm_phase.is_empty()
			# The horizon excludes every timer callback. Combat has a stricter
			# guard than journey/victory and keeps all cooldown/healing ticks.
			# Trace/profile stay on the original logical-tick path.
			var quiet_kind := 0
			var block_reason: StringName = &"disabled"
			if fast_diagnostics:
				if virtual_clock == null:
					block_reason = &"startup"
				elif _has_pending_chests or _farm_decision_pending:
					block_reason = &"pending_decision"
			if clock_mode == "Fast" and virtual_clock != null and optimized_polling and not profile_engine and not clock_trace_enabled and not _has_pending_chests and not _farm_decision_pending:
				quiet_kind = int(manager.call("lab_quiet_batch_kind"))
				if fast_diagnostics and quiet_kind == 0:
					block_reason = StringName(manager.call("lab_quiet_block_reason"))
			if quiet_kind != 0:
				var horizon := virtual_clock.quiet_horizon(30, virtual_delta)
				block_reason = &"timer_horizon"
				if quiet_kind == 4 and horizon >= 4:
					var status_horizon := int(manager.call("lab_quiet_status_horizon", horizon, virtual_delta))
					if status_horizon < horizon:
						block_reason = &"status_horizon"
						horizon = status_horizon
				var poll_elapsed := float(rewards.get("_energy_poll_elapsed"))
				var candidate_elapsed := elapsed
				var candidate_poll := poll_elapsed
				var count := 0
				while count < horizon:
					if candidate_elapsed >= seconds or candidate_elapsed >= next_action or int(candidate_elapsed) != int(elapsed):
						block_reason = &"session_or_economy_boundary"
						break
					var next_poll := candidate_poll + virtual_delta
					if next_poll >= 1.0:
						block_reason = &"energy_poll"
						break
					candidate_poll = next_poll
					candidate_elapsed += virtual_delta
					count += 1
				# Combat guard costs more, so require at least four ticks.
				if count >= (4 if quiet_kind >= 3 else 2):
					if quiet_kind >= 3:
						manager.call("lab_advance_quiet_combat", count, virtual_delta)
						fast_combat_ticks += count
						if quiet_kind == 4:
							fast_status_combat_ticks += count
					elif quiet_kind == 2:
						manager.call("lab_advance_quiet_journey", count, virtual_delta)
						fast_journey_ticks += count
					else:
						fast_victory_ticks += count
					virtual_clock.advance_quiet(count, virtual_delta)
					rewards.set("_energy_poll_elapsed", candidate_poll)
					var low_energy := int(rewards.call("get_energy")) < int(rewards.FINAL_CHEST_COST)
					for step in range(count):
						active_seconds += virtual_delta
						if was_farming:
							farm_seconds += virtual_delta
						if low_energy:
							low_energy_seconds += virtual_delta
							session_low_seconds += virtual_delta
					elapsed = candidate_elapsed
					lab_frames += count
					fast_batched_ticks += count
					fast_batches += 1
					continue
			if fast_diagnostics:
				fast_unbatched_reasons[block_reason] = int(fast_unbatched_reasons.get(block_reason, 0)) + 1
			var frame_started := Time.get_ticks_usec() if profile_engine else 0
			if profile_engine:
				profile_lab_usec += frame_started - lab_started
			if clock_trace_enabled and lab_frames < 180:
				_trace_clock("before_tick", _clock_state())
			var delta: float
			if virtual_clock == null:
				await process_frame
				delta = root.get_process_delta_time()
			else:
				delta = virtual_delta
				# Mirror the autoload order and the native idle timer tick list.
				virtual_clock.begin_tick()
				rewards.call("_process", delta)
				manager.call("_process", delta)
				virtual_clock.dispatch(delta)
			if profile_engine:
				profile_frame_wait_usec += Time.get_ticks_usec() - frame_started
			if clock_trace_enabled and lab_frames < 180:
				_trace_clock("after_tick", {"delta": String.num(delta, 17), "state": _clock_state()})
			lab_frames += 1
			if was_farming:
				farm_seconds += delta
			_sample_energy(delta)
			elapsed += delta
			active_seconds += delta
			if clock_mode != "Native" and virtual_clock == null:
				if delta == virtual_delta and float(manager.get("lab_last_process_delta")) == virtual_delta:
					stable_ticks += 1
				else:
					stable_ticks = 0
				if stable_ticks >= 4:
					manager.call("set_paused", true)
					var scheduler := VirtualClock.new()
					if not manager.call("enable_lab_virtual_clock", scheduler):
						push_error("Virtual clock handoff requires initial walking state and a pending first wave.")
						quit(2)
						return
					virtual_clock = scheduler
					rewards.set_process(false)
					manager.set("balance_lab_trace", clock_trace_enabled)
					manager.call("set_paused", false)
				elif lab_frames >= 30:
					push_error("Native startup delta did not stabilize before virtual handoff.")
					quit(2)
					return
		manager.call("set_paused", true)
		_handle_chests()
		_maintain()
		_sample_energy(0.0)
		var snapshot_started := Time.get_ticks_usec() if profile_engine else 0
		timeline.append(_snapshot(day + 1))
		if profile_engine:
			profile_snapshot_usec += Time.get_ticks_usec() - snapshot_started
		if _should_stop():
			break
		if day + 1 < days:
			_set_clock(EPOCH + (day + 1) * 86400)
			rewards.call("refresh_energy")
	var result := _snapshot(session_day)
	result.merge({"schema": 7, "farm_mode": "Adaptive" if farm.enabled else "Off", "attribute_mode": "Reference" if reference_attributes else "Cached", "farm_transitions": farm_transitions, "farm_seconds": snappedf(farm_seconds, 0.1), "farm_cycles": farm.cycles, "farm_wins": farm.total_farm_wins, "farm_defeats": farm.total_farm_losses, "farm_retries": farm.retries, "farm_retreats": farm.retreats, "lab_frames": lab_frames, "attribute_cache_hits": CombatantData.lab_cache_hits, "attribute_cache_misses": CombatantData.lab_cache_misses, "run_mode": "CampaignClear" if stop_at_campaign_clear else "FixedDuration", "campaign_cleared": campaign_clear_day > 0, "campaign_clear_day": campaign_clear_day, "campaign_clear_seconds": campaign_clear_seconds, "campaign_clear_calendar_seconds": campaign_clear_calendar_seconds, "stop_reason": "campaign_cleared" if _should_stop() else "time_limit", "days_played": session_day, "seed": player_seed, "profile": Policy.NAMES[policy], "days": days, "minutes_per_day": minutes, "gear_mode": gear_mode, "talent_mode": talent_mode, "bond_mode": bond_mode, "active_seconds": snappedf(active_seconds, 0.1), "energy_end": rewards.call("get_energy"), "energy_min": energy_min, "low_energy_seconds": snappedf(low_energy_seconds, 0.1), "skipped_energy": skipped_energy, "skipped_other": skipped_other, "gear_received": gear_received, "first_equip_phase": first_equip_phase, "first_defeat_phase": first_defeat_phase, "reforge_checks": reforge_checks, "reforge_no_triple": reforge_no_triple, "reforge_unaffordable": reforge_unaffordable, "reforge_failed": reforge_failed, "reforge_peak_group": reforge_peak, "defeat_details": defeat_details, "team": team, "best_completed": best, "wins": wins, "defeats": defeats, "paid_chests": paid, "free_chests": free, "skipped": skipped, "timeline": timeline, "phase_stats": phase_stats, "skill_counts": skill_counts}, true)
	result.merge(metrics, true)
	result.merge({"tick_mode": "Optimized" if fast_ticks else "Reference", "profile_enabled": profile_engine, "profile_lab_usec": profile_lab_usec, "profile_frame_wait_usec": profile_frame_wait_usec, "profile_maintenance_usec": profile_maintenance_usec, "profile_snapshot_usec": profile_snapshot_usec, "profile_combat_usec": manager.get("lab_combat_usec"), "profile_combat_frames": manager.get("lab_combat_frames"), "profile_journey_usec": manager.get("lab_journey_usec"), "profile_journey_frames": manager.get("lab_journey_frames")}, true)
	result.merge({"clock_mode": clock_mode, "profile_attack_usec": manager.get("lab_attack_usec"), "profile_attack_callbacks": manager.get("lab_attack_callbacks"), "virtual_dispatches": virtual_clock.dispatched if virtual_clock != null else 0}, true)
	result["fast_batched_ticks"] = fast_batched_ticks
	result["fast_batches"] = fast_batches
	result["fast_victory_ticks"] = fast_victory_ticks
	result["fast_journey_ticks"] = fast_journey_ticks
	result["fast_combat_ticks"] = fast_combat_ticks
	result["fast_status_combat_ticks"] = fast_status_combat_ticks
	if fast_diagnostics:
		result["fast_unbatched_reasons"] = fast_unbatched_reasons
	if clock_trace_enabled:
		result["clock_trace"] = clock_trace
	print("LAB_RESULT " + JSON.stringify(result))
	quit(0)

# Trace only for the single-player diagnostic. Do not call RNG or attributes.
func _trace_clock(kind: String, payload: Dictionary) -> void:
	clock_trace.append({"kind": kind, "tick": lab_frames, "active_seconds_raw": String.num(active_seconds, 17), "phase": str(manager.call("get_active_phase_id")), "wave": manager.call("get_current_wave"), "payload": payload})

func _timer_state(timer) -> Dictionary:
	if not is_instance_valid(timer):
		return {}
	return {"left": String.num(float(timer.time_left), 17), "wait": String.num(float(timer.wait_time), 17), "paused": timer.paused, "stopped": timer.is_stopped()}

func _clock_state() -> Dictionary:
	var attacks := {}
	var timers: Dictionary = manager.get("_attack_timers")
	for id in timers:
		attacks[str(id)] = _timer_state(timers[id])
	var units := {}
	for unit: CombatantData in manager.call("get_party") + manager.call("get_enemies"):
		units[str(unit.id)] = {"hp": unit.current_hp, "max_hp": unit.max_hp}
	var wave_manager: Node = manager.call("get_wave_manager")
	return {"status": str(manager.call("get_battle_status")), "engine_delta": String.num(float(manager.get("lab_last_process_delta")), 17), "reward_poll": String.num(float(rewards.get("_energy_poll_elapsed")), 17), "energy": rewards.call("get_energy"), "wave_timer": _timer_state(wave_manager.get("_next_wave_timer")), "encounter": _timer_state(manager.get("_encounter_timer")), "victory": _timer_state(manager.get("_victory_exit_timer")), "attacks": attacks, "units": units}

func _connect_clock_trace() -> void:
	manager.battle_status_changed.connect(func(status: StringName): _trace_clock("status", {"status": str(status)}))
	manager.wave_started.connect(func(number: int, _total: int, _enemies: Array): _trace_clock("wave_started", {"number": number}))
	manager.wave_completed.connect(func(number: int, _summary: Dictionary, _ids: Array): _trace_clock("wave_completed", {"number": number}))
	manager.attack_resolved.connect(func(attacker: StringName, target: StringName, damage: int, defeated: bool): _trace_clock("attack", {"attacker": str(attacker), "target": str(target), "damage": damage, "defeated": defeated}))
	manager.healing_resolved.connect(func(caster: StringName, target: StringName, amount: int, source: StringName): _trace_clock("heal", {"caster": str(caster), "target": str(target), "amount": amount, "source": str(source)}))
	manager.skill_used.connect(func(hero: StringName, skill: StringName): _trace_clock("skill", {"hero": str(hero), "skill": str(skill)}))
	manager.phase_completed_notice.connect(func(completed: StringName, next: StringName, reason: StringName): _trace_clock("phase", {"completed": str(completed), "next": str(next), "reason": str(reason)}))
	manager.automatic_restart_started.connect(func(reason: StringName): _trace_clock("restart", {"reason": str(reason)}))
	rewards.chest_claimed.connect(func(payload: Dictionary): _trace_clock("chest", {"final": payload.get("final", false), "coins": payload.get("coins", 0)}))

func _update_farm() -> void:
	if not farm.enabled:
		return
	# Decisions depend only on wins/defeats, not intermediate frames.
	# Reference polling still checks every frame for equivalence testing.
	if optimized_polling and not _farm_decision_pending:
		return
	_farm_decision_pending = false
	var current := str(manager.call("get_active_phase_id"))
	var transition := farm.decision(current, phase_stats, policy)
	if transition.is_empty():
		return
	var target := str(transition["phase"])
	var map := root.get_node("MapProgression")
	if not bool(map.call("can_start_phase", StringName(target))):
		push_error("Farm policy selected a locked phase: " + target)
		quit(2)
		return
	# Signals from victory/defeat are synchronous; switch only here, after the
	# manager has restarted and normal chest resolution is complete.
	var previous_repeat := bool(manager.call("is_repeat_enabled"))
	manager.call("set_repeat_enabled", str(transition["kind"]) != "retry")
	if not bool(manager.call("start_phase", StringName(target), &"normal", true)):
		manager.call("set_repeat_enabled", previous_repeat)
		push_error("Farm phase transition failed: " + target)
		quit(2)
		return
	farm.commit(transition, policy)
	farm_transitions.append({"day": session_day, "seconds": snappedf(active_seconds, 0.1), "kind": transition["kind"], "from": current, "to": target, "required_wins": farm.required_wins})
	tracked_phase = target
	phase_entered_seconds = active_seconds

func _should_stop() -> bool:
	return stop_at_campaign_clear and campaign_clear_day > 0

func _set_clock(now: int) -> void:
	# The economy clock is integer seconds; the original loop assigned the same
	# value roughly 30 times each second. Preserve every actual clock transition.
	if optimized_polling and now == _last_clock:
		return
	_last_clock = now
	rewards.set("simulation_unix_time", now)
	rewards.set("mission_test_time", now)

func _snapshot(day: int) -> Dictionary:
	var levels: Array[int] = []
	var builds := {}
	for id in team:
		var profile := roster.call("get_profile", id) as HeroProfile
		levels.append(profile.level)
		var equipment: Dictionary = rewards.call("get_equipment", id)
		var build := {"level": profile.level, "talents": profile.talent_ranks.duplicate(), "skills": profile.equipped_skills.duplicate(), "equipment": equipment, "unspent": profile.talent_points(), "effective_attributes": profile.effective_attributes()}
		if stop_at_campaign_clear:
			var details := {}
			for slot in equipment:
				var item_id := StringName(equipment[slot])
				var data: Dictionary = Catalog.instances.get(item_id, {})
				details[str(slot)] = {"id": str(item_id), "name": str(data.get("name", item_id)), "level": int(data.get("level", 1)), "rarity": int(data.get("rarity", 0)), "enhancement": Catalog.enhancement(item_id), "modifiers": data.get("modifiers", {}).duplicate(true)}
			build["equipment_details"] = details
		builds[str(id)] = build
	var bond: Dictionary = bonds.call("describe", team[0], team[1])
	return {"day": day, "phase": str(manager.call("get_active_phase_id")), "wave": manager.call("get_current_wave"), "levels": levels, "best_completed": best, "wins": wins, "defeats": defeats, "energy": rewards.call("get_energy"), "coins": rewards.call("get_currency_balance"), "inventory_slots": rewards.call("get_inventory_used_slots"), "bond_level": int(bond.get("level", 0)), "bond_xp": int(bond.get("xp", 0)), "builds": builds, "actions": metrics.duplicate(), "active_seconds": snappedf(active_seconds, 0.1), "paid_chests": paid, "free_chests": free, "skipped": skipped, "gear_received": gear_received, "farm_cycles": farm.cycles, "farm_wins": farm.total_farm_wins, "farm_defeats": farm.total_farm_losses, "farm_seconds": snappedf(farm_seconds, 0.1), "session_energy_min": session_min, "session_low_energy_seconds": snappedf(session_low_seconds, 0.1)}

func _phase(id: String) -> Dictionary:
	if not phase_stats.has(id):
		phase_stats[id] = {"wins": 0, "defeats": 0, "waves": 0, "healing_passive": 0, "healing_skill": 0, "healing_regeneration": 0, "healing_lifesteal": 0, "damage_taken": 0}
	return phase_stats[id]

func _restart(reason: StringName) -> void:
	if reason == &"defeat":
		defeats += 1
		farm.on_defeat(str(manager.call("get_active_phase_id")))
		_farm_decision_pending = true
		var stats := _phase(str(manager.call("get_active_phase_id")))
		stats["defeats"] += 1
		var phase_id := str(manager.call("get_active_phase_id"))
		if first_defeat_phase.is_empty():
			first_defeat_phase = phase_id
		var key := "%s/%d" % [phase_id, manager.call("get_current_wave")]
		if not defeat_details.has(key):
			defeat_details[key] = {"count": 0, "last": {}}
		var enemies := []
		for unit: CombatantData in manager.call("get_enemies"):
			enemies.append({"species": str(unit.species_id), "hp": unit.current_hp, "max_hp": unit.max_hp})
		var heroes := []
		for unit: CombatantData in manager.call("get_party"):
			heroes.append({"hero": str(unit.id), "hp": unit.current_hp, "max_hp": unit.max_hp, "level": unit.level, "last_observed_hit": last_hits.get(str(unit.id), {})})
		defeat_details[key]["count"] += 1
		defeat_details[key]["last"] = {"heroes": heroes, "enemies": enemies}

func _completed(completed: StringName, next_phase: StringName, _reason: StringName) -> void:
	wins += 1
	farm.on_win(str(completed))
	_farm_decision_pending = true
	var stats := _phase(str(completed))
	stats["wins"] += 1
	if not stats.has("first_completed_seconds"):
		stats["first_completed_seconds"] = snappedf(active_seconds, 0.1)
		stats["first_completed_day"] = session_day
		stats["first_completed_calendar_seconds"] = snappedf(float((session_day - 1) * 86400) + active_seconds - session_start_seconds, 0.1)
		stats["first_clear_duration_seconds"] = snappedf(maxf(0.0, active_seconds - phase_entered_seconds), 0.1)
		var snapshot := _snapshot(0)
		stats["first_clear_builds"] = snapshot["builds"]
		stats["first_clear_bond_level"] = snapshot["bond_level"]
		stats["first_clear_energy"] = snapshot["energy"]
		stats["first_clear_bond_xp"] = snapshot["bond_xp"]
		stats["first_clear_coins"] = snapshot["coins"]
		if completed == &"4-10":
			campaign_clear_day = session_day
			campaign_clear_seconds = stats["first_completed_seconds"]
			campaign_clear_calendar_seconds = stats["first_completed_calendar_seconds"]
	if str(next_phase) != tracked_phase:
		tracked_phase = str(next_phase)
		phase_entered_seconds = active_seconds
	var parts := str(completed).split("-")
	if parts.size() == 2:
		best = maxi(best, (int(parts[0])-1)*10+int(parts[1]))

func _wave(_number: int, _summary: Dictionary, _enemies: Array) -> void:
	metrics["waves_won"] += 1
	var stats := _phase(str(manager.call("get_active_phase_id")))
	stats["waves"] += 1

func _skill(hero_id: StringName, skill_id: StringName) -> void:
	metrics["skill_uses"] += 1
	var key := "%s/%s" % [hero_id, skill_id]
	skill_counts[key] = int(skill_counts.get(key, 0)) + 1

func _clear_hits(_party: Array) -> void:
	last_hits.clear()

func _attack(attacker_id: StringName, target_id: StringName, damage: int, target_defeated: bool) -> void:
	if target_id in team:
		metrics["damage_taken"] += damage
		_phase(str(manager.call("get_active_phase_id")))["damage_taken"] += damage
		last_hits[str(target_id)] = {"attacker": str(attacker_id), "damage": damage, "defeated": target_defeated}

func _healing(caster_id: StringName, target_id: StringName, amount: int, source: StringName) -> void:
	if caster_id not in team or target_id not in team:
		return
	var key := "healing_" + str(source)
	if not metrics.has(key):
		return
	metrics[key] += amount
	_phase(str(manager.call("get_active_phase_id")))[key] += amount

func _sample_energy(delta: float) -> void:
	var energy := int(rewards.call("get_energy"))
	energy_min = mini(energy_min, energy)
	session_min = mini(session_min, energy)
	if energy < int(rewards.FINAL_CHEST_COST):
		low_energy_seconds += delta
		session_low_seconds += delta

func _chest_claimed(payload: Dictionary) -> void:
	metrics["chest_coins"] += int(payload.get("coins", 0))
	if payload.get("final", false):
		paid += 1
	else:
		free += 1
	for entry in payload.get("items", []):
		var item := Catalog.get_item(StringName(entry["item_id"]))
		if item != null and item.category == "equipment":
			gear_received += int(entry["quantity"])
	_sample_energy(0.0)

func _update_pending_chests() -> void:
	# Every mutation of RewardManager._chests emits chests_changed. Do not claim
	# inside the signal: retain the original per-frame ordering and retry timing.
	var current: Dictionary = rewards.call("get_chests")
	_has_pending_chests = not current.is_empty()

func _handle_chests() -> void:
	if optimized_polling and not _has_pending_chests:
		return
	var chests: Dictionary = rewards.call("get_chests")
	for id in chests:
		if id != "final":
			rewards.call("claim_chest", str(id))
	if chests.has("final"):
		rewards.call("refresh_energy")
		var before := paid
		var insufficient := int(rewards.call("get_energy")) < int(rewards.FINAL_CHEST_COST)
		var resolved := bool(manager.call("resolve_final_chest", true))
		if not resolved:
			resolved = bool(manager.call("resolve_final_chest", false))
		if resolved:
			if paid > before:
				_equip()
			else:
				skipped += 1
				if insufficient:
					skipped_energy += 1
				else:
					skipped_other += 1

func _maintain() -> void:
	for hero in team:
		var profile := roster.call("get_profile", hero) as HeroProfile
		var budget := 0 if talent_mode == "None" else mini(profile.talent_points(), 1 if policy == 0 else 40)
		for index in range(budget):
			var talent := Policy.next_talent(profile, policy, talent_mode)
			if talent.is_empty() or not roster.call("invest_talent", hero, talent):
				break
			metrics["talents_spent"] += 1
		var skills := Policy.loadout(profile, policy)
		if skills != profile.equipped_skills and roster.call("set_equipped_skills", hero, skills):
			metrics["loadout_changes"] += 1
	_equip()
	if gear_mode == "On" and policy >= 2:
		_reforge()
		_equip()
	_enhance()
	for category in ["daily", "weekly", "journey"]:
		for mission in rewards.call("get_missions", category):
			if not bool(mission.get("ready", false)) or bool(mission.get("claimed", false)):
				continue
			var result: Dictionary = rewards.call("claim_mission", str(mission["id"]))
			if result.get("ok", false):
				metrics[category + "_claims"] += 1
				metrics["mission_coins"] += int(mission["coins"])
				metrics["mission_energy"] += int(mission["energy"])
	_cleanup()

func _equip() -> void:
	if gear_mode == "Off":
		return
	var inventory: Dictionary = rewards.call("get_inventory")
	for raw in inventory:
		var id := StringName(raw)
		var item := Catalog.get_item(id)
		if item == null or item.category != "equipment" or int(rewards.call("equipped_count", id)) > 0:
			continue
		var selected: StringName = &""
		var gain := 0.0
		for hero in team:
			if not Catalog.compatible_with(id, hero):
				continue
			var slots: Dictionary = rewards.call("get_equipment", hero)
			var old := StringName(slots.get(item.equipment_slot, &""))
			var difference := Policy.item_score(id, hero, policy) - Policy.item_score(old, hero, policy)
			if item.equipment_slot == &"weapon" and Catalog.is_two_handed(id):
				difference -= Policy.item_score(StringName(slots.get(&"offhand", &"")), hero, policy)
			if difference > gain:
				selected = hero
				gain = difference
		if selected != &"" and rewards.call("equip_item", selected, id):
			metrics["equips"] += 1
			if first_equip_phase.is_empty():
				first_equip_phase = str(manager.call("get_active_phase_id"))

func _reforge() -> void:
	reforge_checks += 1
	var groups := {}
	var triple_found := false
	for raw in rewards.call("get_inventory"):
		var id := StringName(raw)
		if not rewards.call("reforge_eligible", id):
			continue
		var data: Dictionary = Catalog.instances.get(id, {})
		var key := str(Catalog.template_for(id)) + ":" + str(data.get("rarity", 0))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(id)
		reforge_peak = maxi(reforge_peak, groups[key].size())
	for key in groups:
		var ids: Array = groups[key]
		if ids.size() < 3:
			continue
		triple_found = true
		var batch := ids.slice(0, 3)
		var preview: Dictionary = rewards.call("preview_reforge", batch)
		if not preview.get("ok", false):
			reforge_failed += 1
			continue
		if not preview.get("affordable", false) or int(rewards.call("get_currency_balance")) - int(preview["cost"]) < int(Policy.RESERVE[policy]):
			reforge_unaffordable += 1
			continue
		var result: Dictionary = rewards.call("reforge_items", batch)
		if result.get("ok", false):
			metrics["reforges"] += 1
			metrics["forge_coins"] += int(preview["cost"])
			if result.get("upgraded", false):
				metrics["reforge_upgrades"] += 1
			break
		else:
			reforge_failed += 1
	if not triple_found:
		reforge_no_triple += 1

func _enhance() -> void:
	if gear_mode == "Off":
		return
	for hero in team:
		var slots: Dictionary = rewards.call("get_equipment", hero)
		for raw in slots.values():
			var id := StringName(raw)
			if Catalog.enhancement(id) >= int(Policy.ENHANCE_LIMIT[policy]):
				continue
			var preview: Dictionary = rewards.call("preview_enhancement", id)
			if not preview.get("ok", false) or not preview.get("affordable", false) or int(rewards.call("get_currency_balance")) - int(preview["cost"]) < int(Policy.RESERVE[policy]):
				continue
			var result: Dictionary = rewards.call("enhance_item", id, int(preview["current"]))
			if result.get("ok", false):
				metrics["enhancements"] += 1
				metrics["forge_coins"] += int(preview["cost"])
				return

func _cleanup() -> void:
	var capacity := int(rewards.call("get_inventory_capacity"))
	var limit := capacity - (1 if policy == 4 else 6)
	if int(rewards.call("get_inventory_used_slots")) < limit:
		return
	var candidates: Array[StringName] = []
	for raw in rewards.call("get_inventory"):
		var id := StringName(raw)
		var item := Catalog.get_item(id)
		if item != null and item.category == "equipment" and int(rewards.call("equipped_count", id)) == 0 and not rewards.call("is_item_locked", id):
			candidates.append(id)
	var retention := {}
	if policy >= 2 and gear_mode == "On":
		for id in candidates:
			if rewards.call("reforge_eligible", id):
				var key := str(Catalog.template_for(id)) + ":" + str(Catalog.instances[id].get("rarity", 0))
				retention[key] = int(retention.get(key, 0)) + 1
	candidates.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ka := str(Catalog.template_for(a)) + ":" + str(Catalog.instances.get(a, {}).get("rarity", 0))
		var kb := str(Catalog.template_for(b)) + ":" + str(Catalog.instances.get(b, {}).get("rarity", 0))
		var sa := int(retention.get(ka, 0))
		var sb := int(retention.get(kb, 0))
		if sa != sb:
			return sa < sb
		return Policy.item_score(a, team[0], policy) < Policy.item_score(b, team[0], policy)
	)
	for id in candidates:
		if int(rewards.call("get_inventory_used_slots")) < limit:
			break
		if rewards.call("discard_item", id, int(rewards.call("get_item_quantity", id))):
			metrics["discarded_gear"] += 1
			Catalog.instances.erase(id)
