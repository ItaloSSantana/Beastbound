extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_test")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func run_test() -> void:
	var preview := (load("res://skill_tree_ui/skill_tree_preview.tscn") as PackedScene).instantiate()
	root.add_child(preview)
	current_scene = preview
	await process_frame
	await process_frame
	var interactions := preview.get_node("Interactions")
	check(preview.get("estado") == 0, "abre com painel recolhido")
	check(not interactions.get("sheet_open") and interactions.get("selected_id") == "brutal", "primeira ativa disponível pré-selecionada no painel recolhido")
	interactions.call("toggle_sheet")
	await process_frame
	await process_frame
	check(preview.get("estado") == 3 and interactions.get("sheet_open"), "expandir primeira ativa abre detalhes")
	check(interactions.get("sheet_scroll") != null, "conteúdo expandido permanece acessível")
	check(preview.call("_first_active_skill", []) == "", "sem habilidades ativas retorna seleção vazia")
	check(preview.call("_first_active_skill", [{"id": "locked", "kind": "active", "state": "locked"}]) == "", "ativa bloqueada não é exibida como disponível")
	var sample := [{"id": "second", "kind": "active", "state": "learned", "equipped": "2"}, {"id": "first", "kind": "active", "state": "learned", "equipped": "1"}]
	check(preview.call("_first_active_skill", sample) == "first", "primeiro espaço equipado tem prioridade")
	interactions.call("select_node", "force")
	await process_frame
	await process_frame
	check(interactions.get("selected_id") == "force" and interactions.get("sheet_open"), "seleção manual mantém painel aberto")
	interactions.call("toggle_sheet")
	await process_frame
	await process_frame
	check(not interactions.get("sheet_open"), "painel continua recolhível")
	interactions.call("toggle_sheet")
	await process_frame
	await process_frame
	check(interactions.get("sheet_open") and interactions.get("selected_id") == "force", "reabertura preserva a seleção")
	interactions.set("selected_id", "")
	interactions.set("sheet_open", false)
	preview.set("estado", 0)
	await process_frame
	await process_frame
	var labels := (interactions.get("sheet") as Control).find_children("*", "Label", true, false)
	check(labels.any(func(label: Node) -> bool: return (label as Label).text == "Nenhuma habilidade ativa"), "painel recolhido não apresenta habilidade inexistente")
	quit(1 if failures else 0)
