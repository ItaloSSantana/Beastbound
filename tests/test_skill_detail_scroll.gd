extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_test")

func check(value: bool, message: String) -> void:
	print("%s %s" % ["PASS" if value else "FAIL", message])
	if not value:
		failures += 1

func run_test() -> void:
	var preview := (load("res://skill_tree_ui/skill_tree_preview.tscn") as PackedScene).instantiate()
	preview.name = "SkillTreePreview"
	root.add_child(preview)
	current_scene = preview
	await process_frame
	preview.set("estado", 3)
	await process_frame
	await process_frame
	await process_frame
	var actions := preview.get_node("Interactions")
	var scroll := actions.get("sheet_scroll") as ScrollContainer
	check(scroll != null, "painel expandido possui área de rolagem")
	if scroll == null:
		quit(1)
		return
	var bar := scroll.get_v_scroll_bar()
	var label := actions.get("sheet_description_label") as Label
	var original := label.text
	var sheet: Control = actions.get("sheet")
	var header: Control
	var buttons: Control
	for child in sheet.get_children():
		if child is Control:
			var name := str(child.get_meta("figma_name", ""))
			if name == "atlas-sheet-heading": header = child
			if name == "atlas-sheet-actions": buttons = child
	check(header != null and buttons != null, "cabeçalho e ações fora do conteúdo rolável")
	var header_position := header.global_position
	var buttons_position := buttons.global_position
	var original_scroll_size := scroll.size
	var body := actions.get("sheet_body") as Control
	check(body != null, "conteúdo rolável disponível")
	if body == null:
		quit(1)
		return
	var original_overflow := bar.max_value > bar.page + 1.0
	check(bar.visible == original_overflow, "barra inicial acompanha o espaço disponível")
	# Test the fit case independently of the artwork and font metrics.
	scroll.size.y = maxf(original_scroll_size.y, body.get_combined_minimum_size().y + 32.0)
	for i in 5:
		await process_frame
	check(not bar.visible, "sem barra quando conteúdo cabe")
	scroll.size = original_scroll_size
	for i in 5:
		await process_frame
	label.text = ("Uma descrição temporária extensa para testar a quebra de linha e a rolagem interna do painel. ").repeat(20)
	for i in 5:
		await process_frame
	actions.call("_refresh_sheet_content")
	for i in 5:
		await process_frame
	check(bar.max_value > bar.page and bar.visible, "conteúdo extenso mostra barra de rolagem")
	var chart_pos: Vector2 = actions.get("chart_position")
	var zoom: float = actions.get("zoom")
	var point := scroll.get_global_transform_with_canvas() * (scroll.size * 0.5)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = point
	wheel.global_position = point
	actions.call("_input", wheel)
	await process_frame
	await process_frame
	check(scroll.scroll_vertical > 0, "evento de roda rola o painel")
	var touch := InputEventScreenTouch.new()
	touch.index = 7
	touch.position = point
	touch.pressed = true
	actions.call("_input", touch)
	var second_touch := InputEventScreenTouch.new()
	second_touch.index = 8
	second_touch.position = Vector2(400, 900)
	second_touch.pressed = true
	actions.call("_input", second_touch)
	check(actions.get("pointers").is_empty(), "outro toque não inicia gesto na árvore enquanto o painel rola")
	var before_touch := scroll.scroll_vertical
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = point - Vector2(0, 80)
	actions.call("_input", drag)
	touch.position = drag.position
	touch.pressed = false
	actions.call("_input", touch)
	check(scroll.scroll_vertical > before_touch, "gesto de toque rola o painel")
	check(header.global_position == header_position and buttons.global_position == buttons_position, "cabeçalho e ações permanecem fixos")
	check(actions.get("chart_position") == chart_pos and is_equal_approx(actions.get("zoom"), zoom), "roda no painel não altera a árvore")
	label.text = original
	for i in 5:
		await process_frame
	actions.call("_refresh_sheet_content")
	for i in 5:
		await process_frame
	check(bar.visible == original_overflow, "restaurar descrição recupera estado original da barra")
	scroll.size.y = maxf(original_scroll_size.y, body.get_combined_minimum_size().y + 32.0)
	for i in 5:
		await process_frame
	check(not bar.visible, "barra removida quando conteúdo restaurado cabe")
	quit(1 if failures else 0)
