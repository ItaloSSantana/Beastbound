extends SceneTree

const AdventureSkin = preload("res://scripts/ui/cartoon_adventure_skin.gd")
var failures := 0

func check(condition: bool, description: String) -> void:
	print("%s %s" % ["PASS" if condition else "FAIL", description])
	if not condition:
		failures += 1

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	await process_frame
	var tutorial := root.get_node("TutorialManager")
	tutorial.call("start_onboarding", true)
	tutorial.call("skip_tutorial")
	var main := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var adventure := main.get("screen") as Control
	check(adventure != null and adventure.has_meta("cartoon_layout"), "Layout da aventura carregado")
	if adventure == null or not adventure.has_meta("cartoon_layout"):
		quit(1)
		return
	var first := adventure.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Tigran") as Control
	var second := adventure.get_node("Habilidades/Painel_Habilidades/Habilidades_do_Heroi_Fyra") as Control
	var nav := main.get("tab_bar") as Control
	var header := main.get("global_header") as Control
	check(header.has_node("AdventureWordmark"), "Marca no cabeçalho")
	check(is_equal_approx(first.position.y, second.position.y) and first.position.x + first.size.x <= second.position.x, "Cartões lado a lado")
	for inset in [[0.0, 0.0], [42.0, 42.0], [80.0, 100.0]]:
		main.call("apply_header_safe_inset", inset[0])
		main.call("apply_navigation_safe_inset", inset[1])
		var section := adventure.get_node("Habilidades") as Control
		check(section.position.y + section.size.y <= nav.position.y, "Área segura %s" % str(inset))
		var metrics: Dictionary = AdventureSkin.layout_metrics(inset[0], inset[1])
		check(float(metrics.field_height) > 0.0, "Campo visível %s" % str(inset))
	main.call("navigate", &"heroes")
	await process_frame
	check(not header.has_node("AdventureWordmark") or not (header.get_node("AdventureWordmark") as CanvasItem).visible, "Cabeçalho restaurado ao sair")
	main.call("navigate", &"adventure")
	await process_frame
	check((main.get("screen") as Control).has_meta("cartoon_layout"), "Aventura restaurada ao retornar")
	quit(1 if failures else 0)
