extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_test")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func run_test() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	var controller := shell.get("screen").get_node("HeroSelectionController") as Node
	controller.call("_open_skills")
	await process_frame
	await process_frame
	var preview := shell.get_node("SkillTreePreview")
	var actions := preview.get_node("Interactions")
	check(actions.get("equipped_slots") == ["", ""], "dois espaços iniciam vazios")
	var empty_labels := preview.find_children("*", "Label", true, false).filter(func(label: Node) -> bool: return (label as Label).text == "Espaço vazio")
	check(empty_labels.size() == 2, "os dois espaços vazios são visíveis")
	actions.call("toggle_active_skill")
	check(actions.get("equipped_slots") == ["brutal", ""], "primeira habilidade é equipada")
	var visible_empty := preview.find_children("*", "Label", true, false).filter(func(label: Node) -> bool: return (label as Label).text == "Espaço vazio" and (label as Label).is_visible_in_tree())
	check(visible_empty.size() == 1, "espaço restante continua visível")
	actions.call("toggle_active_skill")
	check(actions.get("equipped_slots") == ["", ""], "habilidade é desequipada")
	actions.call("toggle_active_skill")
	actions.call("select_node", "quake")
	await process_frame
	await process_frame
	actions.call("toggle_active_skill")
	check(actions.get("equipped_slots") == ["brutal", "quake"], "segunda habilidade ocupa o outro espaço")
	actions.call("select_node", "rush")
	await process_frame
	await process_frame
	actions.call("toggle_active_skill")
	await process_frame
	await process_frame
	check(preview.get("estado") == 8 and actions.get("equipped_slots") == ["brutal", "quake"], "terceira ativa abre substituição sem alterar equipe")
	actions.call("_replace_slot", 0)
	await create_timer(0.25).timeout
	await process_frame
	check(actions.get("equipped_slots") == ["rush", "quake"], "substituição altera somente o espaço escolhido")
	actions.call("select_node", "blood")
	await process_frame
	await process_frame
	actions.call("toggle_active_skill")
	check(actions.get("equipped_slots") == ["rush", "quake"], "habilidade bloqueada não é equipada")
	preview.queue_free()
	await process_frame
	controller.call("_open_skills")
	await process_frame
	await process_frame
	preview = shell.get_node("SkillTreePreview")
	actions = preview.get_node("Interactions")
	check(actions.get("equipped_slots") == ["rush", "quake"], "reabertura preserva escolhas durante a sessão")
	preview.queue_free()
	await process_frame
	var roster := root.get_node("HeroRoster")
	check(roster.call("select_hero", &"fyra"), "seleção de outro herói disponível")
	controller.call("_open_skills")
	await process_frame
	await process_frame
	preview = shell.get_node("SkillTreePreview")
	actions = preview.get_node("Interactions")
	check(actions.get("equipped_slots") == ["", ""], "outro herói começa com espaços independentes")
	actions.call("toggle_active_skill")
	check(actions.get("equipped_slots") == ["brutal", ""], "outro herói possui escolha própria")
	preview.queue_free()
	await process_frame
	roster.call("select_hero", &"tigran")
	controller.call("_open_skills")
	await process_frame
	await process_frame
	preview = shell.get_node("SkillTreePreview")
	actions = preview.get_node("Interactions")
	check(actions.get("equipped_slots") == ["rush", "quake"], "retorno preserva espaços do primeiro herói")
	shell.queue_free()
	await process_frame
	var fresh_shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(fresh_shell)
	current_scene = fresh_shell
	await process_frame
	fresh_shell.call("navigate", &"heroes")
	await process_frame
	var fresh_controller := fresh_shell.get("screen").get_node("HeroSelectionController") as Node
	fresh_controller.call("_open_skills")
	await process_frame
	await process_frame
	var fresh_actions := fresh_shell.get_node("SkillTreePreview/Interactions")
	check(fresh_actions.get("equipped_slots") == ["rush", "quake"], "novo shell restaura a configuração do roster")
	quit(1 if failures else 0)
