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
	var profile := preview.get("_profile") as HeroProfile
	check(profile.equipped_skills.is_empty(), "Conta isolada começa sem ativas equipadas")
	check(UI.select(preview, "brutal") and UI.press(preview, "Equipar 1"), "Equipa primeira ativa")
	check(profile.equipped_skills == [&"brutal"], "Roster recebe primeira ativa")
	check(UI.select(preview, "quake") and UI.press(preview, "Equipar 2"), "Equipa segunda ativa")
	check(profile.equipped_skills == [&"brutal", &"quake"], "Dois slots preenchidos")
	check(UI.select(preview, "rush") and UI.press(preview, "Equipar 2"), "Substitui segunda ativa")
	check(profile.equipped_skills == [&"brutal", &"rush"], "Substituição respeita limite de dois")
	check(UI.select(preview, "blood"), "Consulta ativa avançada")
	check(not UI.press(preview, "Equipar 1"), "Ativa avançada não aprendida não pode equipar")
	check(UI.select(preview, "rush") and UI.press(preview, "Remover"), "Remove ativa")
	check(profile.equipped_skills == [&"brutal"], "Remoção atualiza roster")
	check(UI.press(preview, "‹ Voltar"), "Fecha a interface")
	await process_frame
	await process_frame
	preview = await UI.reopen(self)
	check(preview != null, "Reabre a interface")
	if preview != null:
		check((preview.get("_profile") as HeroProfile).equipped_skills == [&"brutal"], "Loadout permanece após reabrir")
		var slots := preview.get("_loadout") as HBoxContainer
		check(slots.get_child_count() == 2, "Dois espaços continuam presentes")
	quit(1 if failures else 0)
