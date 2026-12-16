extends SceneTree

const ADVENTURE := preload("res://Gameplay_Mobile_1080x1920.tscn")
var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		_failures += 1

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var scene := ADVENTURE.instantiate() as Control
	root.add_child(scene)
	var journey := scene.get_node("CombatRuntime/JourneyController")
	journey.set_process(false)
	var area := scene.get_node("Combate") as Control
	var hud := scene.get_node("CombatRuntime/CombatUI")
	var wave_bar := scene.get_node("Regiao/Painel_Regiao/Progresso/EmeraldWaveBar") as Control
	var typography = preload("res://scripts/ui/emerald_typography.gd")
	var heading := scene.get_node("Regiao/Painel_Regiao/Floresta_Encantada") as Label
	_check(heading.get_theme_font("font") == typography.FONT_BODY, "nova tipografia do capítulo")
	hud.call("update_wave", 5, 12)
	var phase_wave := scene.get_node("Regiao/Painel_Regiao/PhaseWaveText") as Label
	_check(heading.text.ends_with(" · %s" % str(manager.call("get_active_phase_id"))) and phase_wave.text == "Onda 5/12", "fase no título e onda em linha própria no cabeçalho compacto")
	_check(not (scene.get_node("Regiao/Painel_Regiao/Onda") as Control).visible, "rótulos antigos não sobrepõem a linha")
	_check(is_equal_approx(float(wave_bar.get("target_progress")), 5.0 / 12.0), "barra representa fração real da onda")
	wave_bar.call("_set_displayed", 5.0 / 12.0)
	_check(is_equal_approx(float(wave_bar.call("fill_width")), (wave_bar.size.x - 8.0) * 5.0 / 12.0), "preenchimento contínuo proporcional")
	hud.call("update_wave", 12, 12)
	_check(phase_wave.text == "Onda 12/12" and phase_wave.text.count("Onda") == 1, "duas casas e atualização sem duplicação")
	wave_bar.call("_set_displayed", 1.0)
	_check(is_equal_approx(float(wave_bar.call("fill_width")), wave_bar.size.x - 8.0), "última onda preenche toda a barra")
	hud.call("update_wave", 0, 12)
	_check(is_zero_approx(float(wave_bar.get("target_progress"))) and is_zero_approx(float(wave_bar.get("displayed_progress"))), "barra reinicia sem progresso residual")
	var forest := area.get_node("background_forest") as TextureRect
	var terrain := area.get_node("background_decorations") as TextureRect
	var repeat_forest := area.get_node("background_forest_repeat") as TextureRect
	var independent := ResourceLoader.exists("res://scenario/emerald_forest/forest_parallax.webp", "Texture2D") and ResourceLoader.exists("res://scenario/emerald_forest/ground_parallax.webp", "Texture2D")
	_check(forest.texture.resource_path.ends_with("emerald_forest/forest_parallax.webp" if independent else "emerald_forest/forest.webp"), "arte da floresta importada")
	_check(terrain.texture.resource_path.ends_with("emerald_forest/ground_parallax.webp" if independent else "emerald_forest/terrain.webp"), "terreno correspondente importado")
	if independent:
		var geometry = preload("res://scripts/combat/battlefield_layout.gd")
		var feet_y := geometry.enemy_feet(&"slime").y + float(journey.get("_presentation_ground_offset"))
		_check(is_equal_approx(terrain.position.y + terrain.size.y * 0.48, feet_y), "pista de terra coincide com os pés existentes")
		_check(is_equal_approx(forest.size.x / forest.size.y, float(forest.texture.get_width()) / float(forest.texture.get_height())), "floresta mantém proporção")
		_check(is_equal_approx(terrain.size.x / terrain.size.y, float(terrain.texture.get_width()) / float(terrain.texture.get_height())), "chão mantém proporção independente")
	_check(forest.size.x >= area.size.x and is_equal_approx(forest.position.y + forest.size.y, area.size.y) and forest.position.y < 0.0, "panorama cobre capítulo e combate sem corte")
	_check(is_equal_approx(terrain.position.y + terrain.size.y, area.size.y + (float(journey.PARALLAX_SUBSOIL_EXTENSION) if independent else 0.0)), "terreno cobre a base e extensão prevista")
	_check(repeat_forest.flip_h != forest.flip_h, "repetição espelhada sem salto de borda")
	journey.call("start_journey", [])
	journey.call("set_paused", false)
	# The global manager now owns walking progress, including when the scene is closed.
	manager.call("_reset_journey_motion")
	manager.call("set_paused", false)
	manager.call("_process", 1.0)
	manager.call("set_paused", true)
	journey.call("set_paused", false)
	journey.call("_process", 1.0)
	var snapshot: Dictionary = journey.call("get_snapshot")
	var offsets: Dictionary = snapshot["background_offsets"]
	_check(is_equal_approx(float(offsets[&"background_forest"]), 36.0), "floresta se desloca para a esquerda")
	_check(is_equal_approx(float(offsets[&"background_decorations"]), 64.0), "terreno avança mais rápido")
	journey.call("set_paused", true)
	journey.call("_process", 1.0)
	_check(journey.call("get_snapshot") == snapshot, "pausa congela o cenário")
	journey.call("set_paused", false)
	journey.call("enter_combat")
	var combat_snapshot: Dictionary = journey.call("get_snapshot")
	journey.call("_process", 1.0)
	_check(journey.call("get_snapshot") == combat_snapshot, "combate mantém cenário parado")
	var layers: Array = journey.get("_background_layers")
	for layer_variant in layers:
		var layer: Dictionary = layer_variant
		var first := layer["first"] as TextureRect
		var second := layer["second"] as TextureRect
		var width := first.size.x
		for offset in [0.0, width - 0.1, width + 0.1, width * 2.0 + 0.1, width * 9.0 + 7.0]:
			journey.call("_set_layer_offset", layer, offset)
			var left := minf(first.position.x, second.position.x)
			var right := maxf(first.position.x, second.position.x)
			_check(left <= 0.01 and right + width >= area.size.x - 0.01 and is_equal_approx(right - left, width), "tiles contínuos: %s, offset %.1f" % [layer["key"], offset])
	journey.call("restore_state", snapshot, [], [])
	_check(journey.call("get_snapshot") == snapshot, "restauração mantém posição das camadas")
	root.remove_child(scene)
	scene.free()
	manager.call("set_paused", false)
	quit(1 if _failures else 0)
