extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var rewards := root.get_node("RewardManager")
	rewards.call("grant_item", &"training_sword", 1)
	var screen := (load("res://Equipment.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	var visual := screen.get_node("VisualFeedback")
	if not visual.call("select_item", &"training_sword"):
		_fail("seleção do item")
		return
	visual.call("_open_item_sheet")
	visual.call("_activate_target", {"kind": "inline_equip"})
	if rewards.call("equipped_count", &"training_sword") != 1:
		_fail("equipar pelo painel")
		return
	var heroes := (load("res://Heroes.tscn") as PackedScene).instantiate()
	root.add_child(heroes)
	await process_frame
	var slot := heroes.get_node("Conteudo/HeroScroll/ScrollContent/Destaque/Santuario/Slot_Arma_principal")
	var has_item_name := false
	for label in slot.find_children("*", "Label", true, false):
		if label.text == "Espada de treino":
			has_item_name = true
	if not has_item_name:
		_fail("equipamento ausente na tela de heróis")
		return
	var hero := root.get_node("HeroRoster").call("get_profile", &"tigran") as HeroProfile
	var attack_label := heroes.get_node("Conteudo/HeroScroll/ScrollContent/Atributos/Ataque/24") as Label
	if attack_label.text != str(roundi(float(hero.effective_attributes()["physical"]) + float(hero.effective_attributes()["magic"]))):
		_fail("atributo equipado ausente na tela de heróis")
		return
	heroes.queue_free()
	await process_frame
	visual.call("toggle_multi_select")
	if visual.call("select_item", &"training_sword"):
		_fail("seleção de item equipado para descarte")
		return
	visual.call("toggle_multi_select")
	visual.call("select_item", &"training_sword")
	visual.call("_open_item_sheet")
	visual.call("_activate_target", {"kind": "inline_equip"})
	if rewards.call("equipped_count", &"training_sword") != 0:
		_fail("desequipar pelo painel")
		return
	print("PASS: equipar, proteger e desequipar pelo inventário")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
