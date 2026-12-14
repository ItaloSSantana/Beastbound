extends SceneTree
var failures := 0
func check(value: bool, message: String) -> void:
	print("%s %s" % ["PASS" if value else "FAIL", message])
	if not value:
		failures += 1
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	shell.call("navigate", &"heroes")
	await process_frame
	var hero: Node = shell.get("screen")
	var controller := hero.get_node("HeroSelectionController")
	var selected: StringName = root.get_node("HeroRoster").call("get_selected_hero_id")
	controller.call("_open_details")
	await process_frame
	var modal := shell.get_node_or_null("HeroDetailsModal")
	check(modal != null, "modal aberto sobre Heróis")
	var profile := root.get_node("HeroRoster").call("get_profile", selected) as HeroProfile
	check(modal.get("selected_profile") == profile, "ficha usa perfil selecionado")
	var bond_rows := modal.find_child("BondRows", true, false) as VBoxContainer
	var bond_toggle := modal.find_child("ToggleBonds", true, false) as Button
	check(bond_rows != null and bond_rows.get_child_count() == 4, "quatro vinculos do heroi")
	check(bond_toggle != null and not bond_rows.visible, "vinculos inicialmente recolhidos")
	if bond_toggle != null and bond_rows != null:
		bond_toggle.pressed.emit()
		check(bond_rows.visible, "vinculos expandidos")
		bond_toggle.pressed.emit()
	var offense: Dictionary = modal.get("category_nodes")[0]
	var expected_physical := str(roundi(profile.effective_attributes()["physical"]))
	var matching_labels := 0
	for label in offense.section.find_children("*", "Label", true, false):
		if label.text == expected_physical:
			matching_labels += 1
	check(matching_labels > 0, "ficha apresenta dano físico efetivo")
	check(shell.call("navigation_blocked"), "TabBar bloqueada")
	controller.call("_open_details")
	check(shell.find_children("HeroDetailsModal", "", false, false).size() == 1, "apenas um modal")
	var category_state: Dictionary = modal.get("expanded_categories")
	check(category_state.size() == 6 and not category_state.values().has(true), "seis categorias recolhidas inicialmente")
	modal.call("_toggle_category", 0)
	check(modal.get("expanded_categories").get(0, false), "categoria expandida")
	modal.call("_toggle_category", 0)
	check(not modal.get("expanded_categories").get(0, true), "categoria recolhida")
	modal.call("_toggle_category", 0)
	check(modal.get("expanded_categories").get(0, false), "categoria expandida novamente")
	await create_timer(0.3).timeout
	var category: Dictionary = modal.get("category_nodes")[0]
	check(is_equal_approx(category.section.custom_minimum_size.y, category.full_height), "expansão rápida termina na altura correta")
	var original_scroll: int = modal.get("scroll_view").scroll_vertical
	modal.call("_open_popup")
	check(modal.get("popup_open"), "popup aberto")
	modal.call("_close_popup")
	check(not modal.get("popup_open"), "popup fechado")
	modal.call("_open_popup")
	check(modal.get("popup_open"), "popup reabre durante fechamento")
	modal.call("_close_popup")
	await create_timer(0.3).timeout
	check(modal.get("popup_panel") == null, "popup removido após transição")
	check(modal.get("scroll_view").scroll_vertical == original_scroll, "rolagem preservada pelo popup")
	modal.call("_toggle_category", 0)
	check(not modal.get("expanded_categories").get(0, true), "categoria recolhida")
	modal.call("_close_modal")
	modal.call("_close_modal")
	check(shell.call("navigation_blocked"), "navegação bloqueada durante fechamento")
	await create_timer(0.3).timeout
	check(shell.get_node_or_null("HeroDetailsModal") == null, "modal fechado")
	check(not shell.call("navigation_blocked"), "TabBar liberada")
	check(shell.get("screen") == hero and root.get_node("HeroRoster").call("get_selected_hero_id") == selected, "tela e seleção preservadas")
	for state in range(6):
		var preview := (load("res://scenes/hero_details/hero_details.tscn") as PackedScene).instantiate()
		preview.set("estado", state)
		root.add_child(preview)
		await process_frame
		check(preview.get("category_nodes").size() == 6, "estado demonstrativo %d carregado" % state)
		preview.queue_free()
		await process_frame
	quit(1 if failures else 0)
