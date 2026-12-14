extends SceneTree

const Palette = preload("res://skill_tree_ui/royal_atlas_palette.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_test")

func check(condition: bool, message: String) -> void:
	print("%s %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		failures += 1

func run_test() -> void:
	for sample in ["#15121e", "#251b32", "#443951", "#dfb4ef", "#ceb8d6", "#fae9f0"]:
		var source := Color(sample)
		var mapped := Palette.from_legacy(source)
		check(mapped != source and mapped.h < 0.5 and is_equal_approx(mapped.a, source.a), "paleta antiga substituída: " + sample)
	for sample in ["#e49a79", "#82c8ed", "#9bd58a", "#e8c58f"]:
		check(Palette.from_legacy(Color(sample)) == Color(sample), "cor semântica preservada: " + sample)
	var svg := '<svg><path fill="#251b32" stroke="#dfb4ef"/><path stroke="#e8c58f"/></svg>'
	var converted := Palette.recolor_svg(svg)
	check(not converted.contains("#251b32") and not converted.contains("#dfb4ef") and converted.contains("#e8c58f"), "SVG legado convertido sem alterar dourado")
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	var heroes: Node = shell.get("screen")
	var controller := heroes.get_node("HeroSelectionController")
	var selected: StringName = root.get_node("HeroRoster").call("get_selected_hero_id")
	var manager := root.get_node("GameManager")
	var wave_manager: Node = manager.call("get_wave_manager")
	manager.call("set_paused", true)
	manager.call("set_repeat_enabled", true)
	controller.call("_open_skills")
	await process_frame
	var preview := shell.get_node_or_null("SkillTreePreview")
	check(preview != null, "árvore abre sobre Heróis")
	if preview == null:
		quit(1)
		return
	check(shell.call("navigation_blocked"), "navegação subjacente bloqueada")
	check(preview.get("nodes").size() == 28, "28 nós principais")
	check(preview.get("modifiers").size() == 12, "doze modificadores adicionais")
	var actions_initial := preview.get_node("Interactions")
	var rendered_nodes: Dictionary = actions_initial.get("interactive_nodes")
	check(rendered_nodes.size() == 40, "40 nos renderizados, incluindo os quatro novos modificadores")
	for id in ["bastion", "roots", "bastion-strength", "bastion-duration", "roots-power", "roots-quick"]:
		check(rendered_nodes.has(id), "no renderizado: %s" % id)
	var topology: Dictionary = preview.call("_read_json", "res://skill_tree_ui/figma/atlas-topology.json")
	var modifier_ids: Array[String] = []
	var active_counts := {}
	for mod in topology.get("modifiers", []):
		modifier_ids.append(mod.id)
		active_counts[mod.parent] = int(active_counts.get(mod.parent, 0)) + 1
	check(active_counts.size() == 6 and active_counts.values().all(func(count: int) -> bool: return count == 2), "seis ativas com dois modificadores cada")
	var main_has_modifier := false
	for edge in topology.get("connections", []):
		main_has_modifier = main_has_modifier or edge.from in modifier_ids or edge.to in modifier_ids
	check(not main_has_modifier, "modificadores fora das conexões principais")
	var terminal_edges: Array = topology.get("modifierConnections", [])
	var valid_terminals := terminal_edges.size() == 12
	for edge in terminal_edges:
		valid_terminals = valid_terminals and edge.from not in modifier_ids and edge.to in modifier_ids
	check(valid_terminals, "doze conexões de modificadores terminais")
	check(preview.get_script().get_script_constant_map().get("FILES", []).size() == 12, "12 estados disponíveis")
	for i in 12:
		preview.set("estado", i)
		await process_frame
		await process_frame
		check(preview.get("estado") == i, "seleção do estado %d" % i)
		check(not preview.get("elements").is_empty(), "componentes carregados para o estado %d" % i)
	preview.set("estado", 0)
	await process_frame
	await process_frame
	var actions := preview.get_node("Interactions")
	var center: Vector2 = actions.call("_map_center")
	actions.call("change_zoom", 100.0, center)
	check(is_equal_approx(actions.get("zoom"), 2.2), "limite máximo de zoom")
	actions.call("change_zoom", 0.01, center)
	check(is_equal_approx(actions.get("zoom"), 1.0), "limite mínimo de zoom")
	actions.call("_pointer", 1, center, true)
	actions.call("_move_pointer", 1, center + Vector2(100, 120))
	actions.call("_pointer", 1, center + Vector2(100, 120), false)
	check(actions.get("chart_position") != Vector2.ZERO, "arraste desloca a árvore")
	check(actions.get("selected_id") == "brutal", "arraste não seleciona um nó")
	actions.call("_pointer", 1, center - Vector2(100, 0), true)
	actions.call("_pointer", 2, center + Vector2(100, 0), true)
	actions.call("_move_pointer", 2, center + Vector2(180, 0))
	check(float(actions.get("zoom")) > 1.0, "pinça aumenta o zoom")
	actions.call("_pointer", 2, center + Vector2(180, 0), false)
	actions.call("_pointer", 1, center - Vector2(100, 0), false)
	check(actions.get("selected_id") == "brutal", "pinça não seleciona um nó")
	actions.call("center_map")
	await create_timer(0.25).timeout
	var expected_center: Vector2 = actions.call("_bounded_position", Vector2.ZERO, 1.0)
	check((actions.get("chart_position") as Vector2).is_equal_approx(expected_center) and is_equal_approx(actions.get("zoom"), 1.0), "centralização restaura enquadramento")
	actions.call("select_node", "brutal-force")
	check(actions.get("selected_id") == "brutal-force", "seleção de modificador")
	if actions.get("sheet_open"):
		actions.call("toggle_sheet")
	actions.call("toggle_sheet")
	await process_frame
	await process_frame
	check(actions.get("sheet_open"), "painel expandido")
	actions.call("select_node", "double")
	await process_frame
	await process_frame
	check(actions.get("selected_id") == "double", "troca rápida de modificador preserva painel")
	check(actions.get("sheet_open"), "painel permanece expandido após seleção")
	actions.call("_open_export_popup", 9)
	actions.call("_open_export_popup", 9)
	await process_frame
	await process_frame
	check(preview.get("estado") == 9, "popup de redefinição aberto")
	actions.call("_close_export_popup")
	actions.call("_close_export_popup")
	await create_timer(0.3).timeout
	await process_frame
	check(preview.get("estado") != 9, "popup fechado")
	actions.call("_open_info", true)
	check(is_instance_valid(actions.get("popup")), "legenda aberta")
	check((preview.get_node("BackButton") as Button).disabled, "retorno bloqueado com popup aberto")
	var popup: Control = actions.get("popup")
	var close_buttons := popup.find_children("*", "Button", true, false)
	check(not close_buttons.is_empty(), "controle de fechar legenda disponível")
	if not close_buttons.is_empty():
		(close_buttons[0] as Button).pressed.emit()
		await create_timer(0.25).timeout
		check(not is_instance_valid(actions.get("popup")), "legenda fechada")
	check(manager.call("get_wave_manager") == wave_manager, "combate global preservado")
	check(manager.call("is_paused") and manager.call("is_repeat_enabled"), "pausa e repetição preservadas")
	manager.call("set_paused", false)
	await create_timer(5.0).timeout
	check(int(manager.call("get_current_wave")) >= 1, "combate avança com a árvore aberta")
	(preview.get_node("BackButton") as Button).pressed.emit()
	await process_frame
	check(shell.get_node_or_null("SkillTreePreview") == null, "botão voltar fecha a prévia")
	check(shell.get("screen") == heroes, "tela de Heróis preservada")
	check(root.get_node("HeroRoster").call("get_selected_hero_id") == selected, "herói selecionado preservado")
	check(not shell.call("navigation_blocked"), "navegação liberada ao retornar")
	quit(1 if failures else 0)
