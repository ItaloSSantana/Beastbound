extends SceneTree

const UI = preload("res://tests/talent_ui_fixture.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _run() -> void:
	var preview := await UI.open(self)
	check(preview != null, "Tela de progressão abre")
	if preview == null:
		quit(1)
		return
	var manager := root.get_node("GameManager")
	var phase := StringName(manager.call("get_active_phase_id"))
	var wave := int(manager.call("get_current_wave"))
	var rows := preview.get("_rows") as VBoxContainer
	var equipped_host := preview.get("_equipped_host") as Control
	check(preview.get_script().resource_path == "res://skill_tree_ui/skill_progression.gd", "Cena usa a progressão atual")
	check(rows != null and rows.get_child_count() == 11, "Onze linhas de nível da interface atual")
	var equipped_slots := equipped_host.find_children("*", "Button", false, false) if equipped_host != null else []
	check(equipped_slots.size() == 2, "Dois slots de habilidade equipável na interface")
	check(UI.select(preview, "force"), "Botão de talento seleciona a passiva")
	check(UI.select(preview, "blood"), "Botão de talento seleciona a ativa")
	var back_button := preview.find_child("Back", true, false) as Button
	check(back_button != null, "Botão Voltar está disponível")
	if back_button != null:
		back_button.pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.get_node_or_null("SkillTreePreview") == null, "Overlay removido")
	check(current_scene.get("active_tab") == &"heroes", "Retorno mantém Heróis")
	check(manager.call("is_paused") and manager.call("get_active_phase_id") == phase and manager.call("get_current_wave") == wave, "Combate preservado")
	quit(1 if failures else 0)
