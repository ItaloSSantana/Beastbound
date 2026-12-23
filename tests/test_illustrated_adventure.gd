extends SceneTree

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	var screen := shell.get("screen") as Control
	check(screen.has_node("Fundo_Base/IllustratedAdventureBackdrop"), "Fundo ilustrado ativo")
	var controls := screen.get_node("Combate/Indicadores_do_Combate/Controles") as Control
	var map := screen.get_node("Regiao/Painel_Regiao/Botao_Mapa") as Control
	check(absf(controls.get_global_rect().position.y - map.get_global_rect().position.y) < 2, "Controles e mapa alinhados")
	check(controls.get_global_rect().end.x <= map.get_global_rect().position.x, "Controles não se sobrepõem")
	var skills := screen.get_node("Habilidades/Painel_Habilidades") as Control
	check(skills.has_node("IllustratedSkillSurface"), "Painel de habilidades ilustrado")
	var skill_surface := skills.get_node("IllustratedSkillSurface") as Panel
	var skill_style := skill_surface.get_theme_stylebox("panel") as StyleBoxTexture
	check(skill_style != null and skill_style.texture.resource_path.ends_with("stitch/skills.png"), "Superfície renderizada do Stitch")
	var region_surface := screen.get_node("Regiao/Painel_Regiao") as Control
	check(region_surface.size.y == 245, "Altura do painel de fase")
	check(controls.get_global_rect().end.y <= region_surface.get_global_rect().end.y, "Controles dentro do painel")
	for group_name in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := skills.get_node(group_name) as Control
		for child in group.get_children():
			if String(child.name).begins_with("Habilidade_"):
				check(child.has_node("Espaco_da_Habilidade/IllustratedGlyph"), "Ícone do espaço de habilidade")
	var header := shell.get("global_header") as Control
	var resources := shell.get("_compact_resources") as Control
	for name_key in ["GoldAmount", "CrystalAmount", "EnergyAmount"]:
		check(resources.get_rect().encloses((header.get_node(name_key) as Control).get_rect()), "Recurso dentro da faixa: " + name_key)
	var nav := shell.get("tab_bar") as Control
	var original_header := header.get_instance_id()
	var original_nav := nav.get_instance_id()
	var first_slot := skills.get_node("Habilidades_do_Heroi_Tigran/Habilidade_Rasgar/Espaco_da_Habilidade") as Control

	check(first_slot.has_node("IllustratedCaption"), "Legenda de habilidade independente")
	check((nav.get_node("NavTab1") as Control).position.x == 40, "Navegação ilustrada")
	shell.call("navigate", &"heroes")
	await process_frame
	check((nav.get_node("NavTab1") as Control).position.x == 40, "Navegação ilustrada compartilhada")
	for route in [&"equipment", &"missions", &"map", &"adventure"]:
		shell.call("navigate", route)
		await process_frame
		check((shell.get("global_header") as Control).get_instance_id() == original_header, "Cabeçalho persistente")
		check((shell.get("tab_bar") as Control).get_instance_id() == original_nav, "Navegação persistente")
		check((nav.get_node("NavTab1") as Control).position.x == 40, "Geometria global preservada")

	check((shell.get("screen") as Node).has_node("Fundo_Base/IllustratedAdventureBackdrop"), "Aventura reabre com fundo")
	print("Aventura ilustrada: ", "OK" if failures == 0 else "FALHOU")
	quit(1 if failures else 0)
