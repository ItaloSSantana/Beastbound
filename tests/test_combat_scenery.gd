extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	await process_frame
	var screen := shell.get("screen") as Control
	var journey := screen.get_node("CombatRuntime/JourneyController")
	var scene := screen.get_node_or_null("Combate/CombatScenery") as Control
	check(scene != null, "Cenário de combate instalado")
	if scene == null:
		quit(1)
		return
	check(scene.clip_contents, "Cenário limitado à área de combate")
	var ground := scene.get_node("ArenaMask/Ground0") as TextureRect
	var backdrop := screen.get_node("Fundo_Base/IllustratedAdventureBackdrop") as TextureRect
	var forest := backdrop
	check(ground.visible and ground.texture != null and forest.texture != null, "Camadas visíveis")
	check(backdrop.size.is_equal_approx(screen.size), "Fundo ocupa a tela inteira")
	check(not scene.has_node("Forest0"), "Floresta independente da área de combate")
	check(not (screen.get_node("Combate/Fundo") as Control).visible, "Placa antiga não cobre o fundo")
	var boundary := scene.get_node("CombatBoundary") as Control
	check(boundary.visible and boundary.size.x > 0 and boundary.size.y > 0, "Borda da área de combate")
	var ui = preload("res://scripts/ui/figma_adventure_ui.gd")
	var metrics: Vector2 = ui.metrics(screen.size)
	var sy: float = metrics.y * ui.VERTICAL_RATIO
	check(is_equal_approx(scene.position.x, metrics.x + 12.0 * metrics.y), "Margem horizontal do Figma")
	check(is_equal_approx(scene.size.x, 366.0 * metrics.y), "Largura do Figma")
	check(is_equal_approx(scene.size.y, 407.0 * sy), "Altura do Figma")
	var mask := scene.get_node("ArenaMask") as Panel
	var panorama := mask.get_node("Panorama0") as TextureRect
	check(panorama.texture != null and panorama.size.y == scene.size.y, "Panorama cobre a altura da arena")
	check(mask.get_child(0) == panorama, "Panorama atrás do chão e dos atores")
	var feet := preload("res://scripts/combat/battlefield_layout.gd").enemy_feet(&"slime").y
	feet += float(journey.get("_presentation_ground_offset"))
	var contact := scene.position.y + ground.position.y + ground.size.y * 0.22
	check(is_equal_approx(contact, feet), "Pés alinhados à pista")
	for prefix in ["Panorama", "Foliage", "Ground"]:
		var layer: Control = mask
		var a := layer.get_node(prefix + "0") as TextureRect
		var b := layer.get_node(prefix + "1") as TextureRect
		check(a.flip_h != b.flip_h, "Repetição espelhada " + prefix)
		for distance in [0.0, 0.5, 100.0, 9999.0]:
			scene.call("set_motion", distance, 0.0, 0.0)
			check(minf(a.position.x, b.position.x) <= 0.01 and maxf(a.position.x, b.position.x) + a.size.x >= layer.size.x - 0.01, "Cobertura contínua " + prefix)
			check(is_equal_approx(absf(a.position.x - b.position.x), a.size.x), "Sem lacuna " + prefix)
	scene.call("set_motion", 0.0, 0.0, 0.0)
	var panorama_x := panorama.position.x
	var foliage := mask.get_node("Foliage0") as TextureRect
	var foliage_x := foliage.position.x
	var ground_x := ground.position.x
	scene.call("set_motion", 1.0, 0.0, 0.0)
	check(absf(ground.position.x - ground_x) > absf(foliage.position.x - foliage_x), "Chão mais rápido que vegetação")
	check(absf(foliage.position.x - foliage_x) > absf(panorama.position.x - panorama_x), "Vegetação mais rápida que panorama")
	var tall_view := Vector2(1080, 2200)
	var safe_top := 60.0
	var safe_bottom := 80.0
	var contact_tall := float(scene.call("layout", tall_view, (screen.get_node("Combate") as Control).position.y, safe_top, safe_bottom))
	var tall_metrics: Vector2 = ui.metrics(tall_view, safe_top, safe_bottom)
	var tall_sy: float = tall_metrics.y * ui.VERTICAL_RATIO
	check(is_equal_approx(scene.position.y + (screen.get_node("Combate") as Control).position.y, safe_top + 247.0 * tall_sy), "Topo acompanha a área segura")
	check(is_equal_approx(scene.size.y + scene.position.y + (screen.get_node("Combate") as Control).position.y, tall_view.y - safe_bottom - 230.5 * tall_sy), "Base acompanha o HUD em telas altas")
	check(contact_tall > 0 and contact_tall < tall_view.y - safe_bottom, "Contato permanece dentro da arena")
	print("Parallax de combate: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
