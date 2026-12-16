extends SceneTree

const Layout = preload("res://scripts/combat/battlefield_layout.gd")
const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1

func run_checks() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	var roster := root.get_node("HeroRoster")
	var progression := root.get_node("MapProgression")
	progression.call("reset_session")
	for profile in roster.call("get_roster"):
		profile.is_unlocked = StringName(profile.id) in [&"tigran", &"fyra"]
	roster.set("_team_ids", [&"tigran", &"fyra"] as Array[StringName])
	roster.set("_pending_recruits", [] as Array[StringName])
	for phase_id in [&"1-1", &"1-2", &"1-3", &"1-4", &"1-5"]:
		if not progression.call("is_phase_completed", &"normal", phase_id):
			progression.call("complete_phase", phase_id, &"normal")
	manager.call("start_phase", &"1-3", &"normal", true)
	manager.call("set_paused", false)
	roster.call("remove_from_team", &"fyra")
	check(bool(roster.call("add_to_team", &"brutus")), "Maeron e Bramor na equipe")
	var scene := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	var ui := scene.get_node("CombatRuntime/CombatUI")
	var journey := scene.get_node("CombatRuntime/JourneyController")
	var deadline := Time.get_ticks_msec() + 6000
	while manager.call("get_battle_status") != &"combat" and Time.get_ticks_msec() < deadline:
		await process_frame
	if manager.call("get_battle_status") != &"combat":
		check(false, "combate iniciado")
		quit(1)
		return
	var first := ui.call("get_actor_root", &"tigran") as Control
	var second := ui.call("get_actor_root", &"brutus") as Control
	var slime := ui.call("get_actor_root", &"slime") as Control
	var mushroom := ui.call("get_actor_root", &"mushroom") as Control
	check(is_equal_approx(slime.position.y, mushroom.position.y) and mushroom.position.x - slime.position.x > 140.0, "inimigos lado a lado")
	check(first.position.y > second.position.y and first.z_index > second.z_index, "ordem por profundidade dos pés")
	check(absf(first.position.y - slime.position.y) <= 28.0 and absf(second.position.y - slime.position.y) <= 28.0, "todos os pés na mesma faixa de chão")
	check(first.position.x > second.position.x, "formação de exploração com dianteiro à direita")
	check(bool(manager.call("is_hero_approaching", &"tigran")), "Maeron começa aproximando")
	var enemies: Array = manager.call("get_enemies")
	for enemy in enemies:
		enemy.current_hp = 10000
	var initial_target := manager.call("_melee_target") as CombatantData
	var hp: int = initial_target.current_hp
	manager.call("_on_attack_timer_timeout", &"tigran")
	check(initial_target.current_hp == hp, "sem dano fora do alcance")
	var initial: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	await create_timer(0.1).timeout
	var moving: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	check(moving.x > initial.x and float(manager.call("get_battle_camera_offset")) > 0.0, "aproximação move câmera parallax")
	var animated := Visuals.animation(ui.call("get_actor_sprite", &"tigran") as TextureRect)
	if animated != null:
		check(animated.animation == &"walk", "caminhada durante aproximação")
	manager.call("set_paused", true)
	var frozen: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	var snapshot: Dictionary = journey.call("get_snapshot")
	await create_timer(0.15).timeout
	check(manager.call("get_hero_battle_position", &"tigran") == frozen and journey.call("get_snapshot") == snapshot, "pausa congela movimento e cenário")
	manager.call("set_paused", false)
	deadline = Time.get_ticks_msec() + 3000
	while (bool(manager.call("is_hero_approaching", &"tigran")) or bool(manager.call("is_hero_approaching", &"brutus"))) and Time.get_ticks_msec() < deadline:
		await process_frame
	await process_frame
	check(not bool(manager.call("is_hero_approaching", &"tigran")) and not bool(manager.call("is_hero_approaching", &"brutus")), "ambos alcançam o alvo")
	check((manager.get("_attack_timers") as Dictionary).has(&"tigran"), "ataque liberado no alcance")
	var front_bar := ui.call("get_actor_health", &"tigran") as Control
	var rear_bar := ui.call("get_actor_health", &"brutus") as Control
	check(not front_bar.z_as_relative and front_bar.z_index > first.z_index and rear_bar.z_index > first.z_index, "barras independentes acima dos sprites")
	check(not front_bar.get_global_rect().intersects(rear_bar.get_global_rect()), "barras não se sobrepõem")
	var front_body: Rect2 = ui.call("get_actor_body_rect", &"tigran")
	var rear_body: Rect2 = ui.call("get_actor_body_rect", &"brutus")
	check(first.position.y + front_bar.position.y + front_bar.size.y * front_bar.scale.y <= front_body.position.y and second.position.y + rear_bar.position.y + rear_bar.size.y * rear_bar.scale.y <= rear_body.position.y, "ambos os painéis acima da cabeça")
	check(absf(first.position.x - second.position.x) >= Layout.MIN_MELEE_HORIZONTAL_GAP - 1.0, "melee escalonados horizontalmente por alcance")
	for hero_id in [&"tigran", &"brutus", &"niko"]:
		for partner_id in [&"tigran", &"brutus", &"niko"]:
			if hero_id == partner_id:
				continue
			var p := Layout.melee_goal(hero_id, 0, &"slime", partner_id)
			var q := Layout.melee_goal(partner_id, 1, &"slime", hero_id)
			check(absf(p.x - q.x) >= Layout.MIN_MELEE_HORIZONTAL_GAP - 0.1 and absf(p.y - q.y) <= 50.0, "espaçamento: %s + %s" % [hero_id, partner_id])
	var camera: float = manager.call("get_battle_camera_offset")
	check(camera > 0.0 and camera <= Layout.MAX_CAMERA_SHIFT, "câmera acompanha avanço com limite")
	check(not Layout.is_melee(&"fyra") and not Layout.is_melee(&"luma"), "magos e suporte não avançam")
	var still: Dictionary = journey.call("get_snapshot")
	await create_timer(0.12).timeout
	check(journey.call("get_snapshot") == still, "parallax estabiliza ao alcançar alvo")
	var target := manager.call("_melee_target") as CombatantData
	var attacker := (manager.get("_units_by_id") as Dictionary).get(&"tigran") as CombatantData
	check(target != null and attacker != null and bool(manager.call("_melee_ready", &"tigran", target)), "alvo real ao alcance")
	if target == null or attacker == null:
		quit(1)
		return
	attacker.skill_modes.clear()
	for skill_id in attacker.equipped_skills:
		attacker.skill_modes[skill_id] = false
	target.current_hp = 1
	manager.call("_on_attack_timer_timeout", &"tigran")
	check(target.current_hp == 0, "golpe no alcance causa dano")
	var defeated_bar := ui.call("get_actor_health", target.id) as Control
	check(defeated_bar != null and not defeated_bar.visible, "barra de inimigo derrotado oculta")
	var next_target := manager.call("_melee_target") as CombatantData
	check(next_target != null and next_target != target, "seleciona próximo alvo vivo")
	if next_target == null or next_target == target:
		quit(1)
		return
	var next_goal: Vector2 = manager.call("_melee_goal", &"tigran", next_target)
	var old: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	deadline = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		var feet: Vector2 = manager.call("get_hero_battle_position", &"tigran")
		if feet.distance_to(next_goal) <= Layout.POSITION_EPSILON:
			break
		await process_frame
	var next: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	check(next.distance_to(next_goal) <= Layout.POSITION_EPSILON and next.distance_to(old) > Layout.POSITION_EPSILON, "persegue próximo inimigo após recuperação")
	manager.call("set_paused", true)
	var screen_pos := first.position
	root.remove_child(scene)
	scene.queue_free()
	current_scene = null
	await process_frame
	var restored := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	current_scene = restored
	await process_frame
	var restored_ui := restored.get_node("CombatRuntime/CombatUI")
	var restored_actor := restored_ui.call("get_actor_root", &"tigran") as Control
	check(restored_actor.position.distance_to(screen_pos) < 2.0, "reabrir Aventura preserva posição e câmera")
	print("Resumo campo de batalha: %d falha(s)" % failures)
	quit(1 if failures else 0)
