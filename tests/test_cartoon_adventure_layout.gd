extends SceneTree
const Cartoon = preload("res://scripts/ui/cartoon_adventure_skin.gd")

func _initialize() -> void:
	call_deferred("_run")

func add_node(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node

func _run() -> void:
	var scene := Control.new()
	root.add_child(scene)
	scene.size = Vector2(1080, 1920)
	var region := add_node(scene, Control.new(), "Regiao")
	var panel := add_node(region, Control.new(), "Painel_Regiao")
	add_node(panel, Panel.new(), "CompactRegionTitlePlate")
	add_node(panel, TextureRect.new(), "forest_emblem")
	add_node(panel, Label.new(), "Floresta_Encantada")
	add_node(panel, Label.new(), "PhaseWaveText")
	var progress := add_node(panel, Control.new(), "Progresso")
	add_node(progress, Control.new(), "EmeraldWaveBar")
	add_node(progress, TextureRect.new(), "badge_boss")
	var map := add_node(panel, TextureRect.new(), "Botao_Mapa") as Control
	var area := add_node(scene, Control.new(), "Combate")
	add_node(area, ColorRect.new(), "Fundo")
	add_node(area, TextureRect.new(), "background_forest")
	var indicators := add_node(area, Control.new(), "Indicadores_do_Combate") as Control
	add_node(indicators, TextureRect.new(), "chip_combat")
	add_node(indicators, Label.new(), "EM_COMBATE")
	var controls := add_node(indicators, Control.new(), "Controles") as Control
	var section := add_node(scene, Control.new(), "Habilidades") as Control
	var skills := add_node(section, Control.new(), "Painel_Habilidades")
	add_node(skills, Label.new(), "HABILIDADES_EQUIPADAS")
	for key in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := add_node(skills, Control.new(), key)
		add_node(group, Label.new(), "TIGRAN" if key.ends_with("Tigran") else "FYRA")
		var holder := add_node(group, Control.new(), "Habilidade_Example")
		add_node(holder, Control.new(), "Espaco_da_Habilidade")
		add_node(holder, Label.new(), "Caption")
	add_node(section, Button.new(), "EmeraldForgeShortcut")
	Cartoon.prepare_layout(scene)
	var failures := check_scene_hierarchy()
	for insets in [Vector2.ZERO, Vector2(80, 70), Vector2(42, 30)]:
		Cartoon.apply_layout(scene, insets.x, insets.y)
		var r := (region as Control).get_global_rect()
		var a := (area as Control).get_global_rect()
		var buttons := controls.get_global_rect()
		var map_rect := map.get_global_rect()
		var cards := section.get_global_rect()
		if r.position.y < 170.0 + insets.x - 0.1 or a.position.y < r.end.y - 0.1:
			failures += 1
		if buttons.position.y < a.end.y - 0.1 or absf(buttons.position.y - map_rect.position.y) > 0.1:
			failures += 1
		if cards.position.y < buttons.end.y - 0.1 or cards.end.y > 1765.0 - insets.y:
			failures += 1
		if absf((map_rect.position.x - buttons.end.x) - 14.0) > 0.1:
			failures += 1
	Cartoon.update_party_row(scene, 0, 75, 100, 12)
	var bar := scene.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran/CartoonHP") as ProgressBar
	if not is_equal_approx(bar.value, 75.0) or not is_equal_approx(bar.max_value, 100.0):
		failures += 1
	scene.queue_free()
	await process_frame
	print("Cartoon layout checks: ", failures, " failures")
	quit(failures)

# Instantiate the actual scene without entering the tree, so its gameplay
# controllers do not start. Mirror the nodes created by CombatUI before layout.
func check_scene_hierarchy() -> int:
	var scene := load("res://Gameplay_Mobile_1080x1920.tscn").instantiate() as Control
	if scene == null:
		return 1
	var panel := scene.get_node("Regiao/Painel_Regiao") as Control
	var plate := Panel.new()
	plate.name = "CompactRegionTitlePlate"
	panel.add_child(plate)
	var phase := Label.new()
	phase.name = "PhaseWaveText"
	panel.add_child(phase)
	var wave := Control.new()
	wave.name = "EmeraldWaveBar"
	panel.get_node("Progresso").add_child(wave)
	var views: Array[Dictionary] = []
	Cartoon.apply_adventure(scene, views)
	Cartoon.prepare_layout(scene)
	Cartoon.apply_layout(scene, 42.0, 30.0)
	var failures := 0
	if phase.get_parent() != panel or phase.position.y < 72.0:
		failures += 1
	if (scene.get_node("Combate") as Control).position.y < 360.0:
		failures += 1
	scene.free()
	return failures
