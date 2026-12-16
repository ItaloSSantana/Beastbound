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
	var heading := preview.get("_detail_heading") as Label
	var actions := preview.get("_actions") as HBoxContainer
	check(str(preview.get("_selected")).is_empty(), "Sem seleção inicial")
	check(heading.text == "DETALHES DO TALENTO" and actions.get_child_count() == 0, "Painel inicial orienta seleção")
	check(UI.select(preview, "force"), "Seleciona passiva")
	check(heading.text == str(preview.call("_name_for", "force")), "Painel apresenta nome atual")
	check(actions.get_child_count() > 0, "Ações aparecem ao selecionar")
	var profile := preview.get("_profile") as HeroProfile
	var ranks := profile.talent_ranks.duplicate(true)
	preview.call("_invest")
	check(profile.talent_ranks == ranks, "Nível um não permite investir sem pontos")
	quit(1 if failures else 0)
