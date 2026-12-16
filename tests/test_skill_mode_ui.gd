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
	check(UI.select(preview, "brutal") and UI.press(preview, "Equipar 1"), "Equipa ativa para mudar modo")
	check(UI.press(preview, "Auto"), "Botão alterna para manual")
	check(not bool(profile.skill_modes.get(&"brutal", true)), "Modo manual no perfil")
	check(UI.press(preview, "Manual"), "Botão alterna para automático")
	check(bool(profile.skill_modes.get(&"brutal", false)), "Modo automático no perfil")
	quit(1 if failures else 0)
