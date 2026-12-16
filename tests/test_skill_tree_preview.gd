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
	var loadout := preview.get("_loadout") as HBoxContainer
	check(preview.get_script().resource_path == "res://skill_tree_ui/skill_progression.gd", "Cena usa a progressão atual")
	check(rows != null and rows.get_child_count() == 22, "Onze níveis com separadores")
	check(loadout != null and loadout.get_child_count() == 2, "Dois slots na interface")
	check(UI.select(preview, "force"), "Botão de talento seleciona a passiva")
	check(UI.select(preview, "blood"), "Botão de talento seleciona a ativa")
	check(UI.press(preview, "‹ Voltar"), "Voltar fecha a tela")
	await process_frame
	await process_frame
	check(current_scene.get_node_or_null("SkillTreePreview") == null, "Overlay removido")
	check(current_scene.get("active_tab") == &"heroes", "Retorno mantém Heróis")
	check(manager.call("is_paused") and manager.call("get_active_phase_id") == phase and manager.call("get_current_wave") == wave, "Combate preservado")
	quit(1 if failures else 0)
