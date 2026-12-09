extends SceneTree

const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1

func wait_for(manager: Node, predicate: StringName, expected: bool, seconds: float, hero_id: StringName = &"") -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		var value: bool = bool(manager.call(predicate, hero_id)) if not hero_id.is_empty() else bool(manager.call(predicate))
		if value == expected:
			return true
		await process_frame
	return false

func run_checks() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	var scene := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	var ui := scene.get_node("CombatRuntime/CombatUI")
	manager.call("set_paused", false)
	var deadline := Time.get_ticks_msec() + 6000
	while manager.call("get_battle_status") != &"combat" and Time.get_ticks_msec() < deadline:
		await process_frame
	if manager.call("get_battle_status") != &"combat":
		check(false, "combate iniciado")
		quit(1)
		return
	check(float(manager.call("get_hero_attack_range", &"tigran")) > float(manager.call("get_hero_attack_range", &"niko")), "lança tem alcance maior que lâminas")
	check(float(manager.call("get_hero_attack_range", &"brutus")) > 0.0, "Bramor melee")
	check(float(manager.call("get_hero_attack_range", &"fyra")) == 0.0 and float(manager.call("get_hero_attack_range", &"luma")) == 0.0, "retaguarda sem aproximação")
	var melee := ui.call("get_actor_root", &"tigran") as Control
	var ranged := ui.call("get_actor_root", &"fyra") as Control
	var ranged_start := ranged.position
	var melee_start := melee.position
	var enemies: Array = manager.call("get_enemies")
	var first := enemies[0] as CombatantData
	var second := enemies[1] as CombatantData
	first.current_hp = 10000
	second.current_hp = 10000
	check(bool(manager.call("is_hero_approaching", &"tigran")), "Maeron inicia aproximação")
	check(not (manager.get("_attack_timers") as Dictionary).has(&"tigran"), "temporizador melee aguarda alcance")
	check((manager.get("_attack_timers") as Dictionary).has(&"fyra"), "Nyrelle pode atacar da retaguarda")
	var hp := first.current_hp
	manager.call("_on_attack_timer_timeout", &"tigran")
	check(first.current_hp == hp, "golpe fora do alcance não causa dano")
	var journey := scene.get_node("CombatRuntime/JourneyController")
	var snapshot: Dictionary = journey.call("get_snapshot")
	await create_timer(0.12).timeout
	check(melee.position.x > melee_start.x, "herói e painel avançam juntos")
	var animated := Visuals.animation(ui.call("get_actor_sprite", &"tigran") as TextureRect)
	if animated != null:
		check(animated.animation == &"walk", "atlas de caminhada durante aproximação")
	else:
		print("INFO atlas local ausente; teste de posição continua")
	manager.call("set_paused", true)
	var frozen: Vector2 = manager.call("get_hero_combat_offset", &"tigran")
	await create_timer(0.15).timeout
	check(manager.call("get_hero_combat_offset", &"tigran") == frozen, "pausa congela deslocamento global")
	manager.call("set_paused", false)
	check(await wait_for(manager, &"is_hero_approaching", false, 2.5, &"tigran"), "Maeron alcança o primeiro alvo")
	check((manager.get("_attack_timers") as Dictionary).has(&"tigran"), "ataques começam ao chegar")
	check(ranged.position.is_equal_approx(ranged_start), "Nyrelle mantém posição")
	var after: Dictionary = journey.call("get_snapshot")
	check(after["background_offsets"] == snapshot["background_offsets"], "cenário não rola durante aproximação")
	var old_offset: Vector2 = manager.call("get_hero_combat_offset", &"tigran")
	first.current_hp = 0
	manager.call("_stop_attack_timer", first.id)
	var second_hp := second.current_hp
	manager.call("_on_attack_timer_timeout", &"tigran")
	check(second.current_hp == second_hp, "novo alvo distante exige aproximação")
	check(bool(manager.call("is_hero_approaching", &"tigran")), "Maeron busca o próximo alvo")
	check(await wait_for(manager, &"is_hero_approaching", false, 2.5, &"tigran"), "alcança o segundo inimigo")
	var new_offset: Vector2 = manager.call("get_hero_combat_offset", &"tigran")
	check(new_offset.x > old_offset.x + 100.0, "avanço acompanha o novo alvo")
	manager.call("set_paused", true)
	var old_position := melee.position
	root.remove_child(scene)
	scene.queue_free()
	current_scene = null
	await process_frame
	var restored := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	current_scene = restored
	await process_frame
	var restored_ui := restored.get_node("CombatRuntime/CombatUI")
	var restored_melee := restored_ui.call("get_actor_root", &"tigran") as Control
	check(restored_melee.position.distance_to(old_position) < 12.0, "retorno à Aventura preserva posição melee")
	print("Resumo aproximação: %d falha(s)" % failures)
	quit(1 if failures else 0)
