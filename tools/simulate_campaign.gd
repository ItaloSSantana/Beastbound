extends SceneTree

const HEROES: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
var manager: Node
var roster: Node
var rewards: Node
var finished := false
var result_phase := ""
var result_wave := 0
var victory := false
var damage := 0
var damage_received := 0
var elapsed_game := 0.0
var final_hp: Array[int] = []
var difficulty: StringName = &"normal"
var timeouts := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	manager = root.get_node("GameManager")
	roster = root.get_node("HeroRoster")
	rewards = root.get_node("RewardManager")
	manager.automatic_restart_started.connect(_on_restart)
	manager.phase_completed_notice.connect(_on_phase_complete)
	manager.attack_resolved.connect(_on_attack)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		difficulty = StringName(args[0])
	if difficulty not in [&"normal", &"hard", &"extreme"]:
		printerr("Dificuldade inválida")
		quit(1)
		return
	Engine.time_scale = 4.0
	var run_count := 0
	for i in HEROES.size():
		for j in range(i + 1, HEROES.size()):
			for equipped in [false, true]:
				for random_seed in [11, 29]:
					await _simulate([HEROES[i], HEROES[j]], equipped, random_seed)
					run_count += 1
	Engine.time_scale = 1.0
	print("SIMULAÇÕES CONCLUÍDAS: %d; timeouts: %d" % [run_count, timeouts])
	quit(1 if timeouts > 0 else 0)

func _simulate(team: Array, equipped: bool, random_seed: int) -> void:
	manager.call("set_paused", true)
	root.get_node("MapProgression").call("reset_session")
	root.get_node("MapProgression").call("unlock_difficulty", difficulty)
	var profiles := {}
	for profile in CharacterCatalog.create_roster():
		profiles[profile.id] = profile
	roster.set("_profiles", profiles)
	var team_ids: Array[StringName] = []
	team_ids.assign(team)
	roster.set("_team_ids", team_ids)
	rewards.set("_inventory", {})
	rewards.set("_equipped", {})
	if equipped:
		rewards.call("grant_item", &"training_sword", 2)
		rewards.call("grant_item", &"training_staff", 2)
		rewards.call("grant_item", &"training_armor", 2)
		for id in team_ids:
			rewards.call("equip_item", id, &"training_staff" if id in [&"fyra", &"luma"] else &"training_sword")
			rewards.call("equip_item", id, &"training_armor")
	seed(random_seed)
	var rng := rewards.get("_rng") as RandomNumberGenerator
	rng.seed = random_seed
	manager.set("_active_phase_id", &"1-1")
	manager.set("_active_difficulty_id", difficulty)
	manager.call("set_repeat_enabled", false)
	finished = false
	victory = false
	damage = 0
	damage_received = 0
	elapsed_game = 0.0
	final_hp.clear()
	result_phase = "1-1"
	result_wave = 0
	manager.call("_start_new_battle", true)
	manager.call("set_paused", false)
	var started := Time.get_ticks_msec()
	while not finished and Time.get_ticks_msec() - started < 90000:
		await process_frame
		elapsed_game += root.get_process_delta_time()
	manager.call("set_paused", true)
	if not finished:
		timeouts += 1
	var levels: Array[int] = []
	for id in team_ids:
		levels.append((roster.call("get_profile", id) as HeroProfile).level)
	print("SIM dificuldade=%s equipe=%s equipamento=%s semente=%d fase=%s onda=%d niveis=%s hp=%s dano=%d recebido=%d segundos=%.1f resultado=%s" % [difficulty, team_ids, equipped, random_seed, result_phase, result_wave, levels, final_hp, damage, damage_received, elapsed_game, "vitória" if victory else ("derrota" if finished else "timeout")])

func _on_restart(reason: StringName) -> void:
	if reason == &"defeat":
		result_phase = str(manager.call("get_active_phase_id"))
		result_wave = int(manager.call("get_current_wave"))
		for unit in manager.call("get_party"):
			final_hp.append((unit as CombatantData).current_hp)
		finished = true

func _on_phase_complete(completed: StringName, _next: StringName, _reason: StringName) -> void:
	if completed == &"1-10":
		result_phase = "1-10"
		result_wave = int(manager.call("get_current_wave"))
		for unit in manager.call("get_party"):
			final_hp.append((unit as CombatantData).current_hp)
		victory = true
		finished = true

func _on_attack(attacker_id: StringName, _target_id: StringName, amount: int, _defeated: bool) -> void:
	if attacker_id in HEROES:
		damage += amount
	else:
		damage_received += amount
