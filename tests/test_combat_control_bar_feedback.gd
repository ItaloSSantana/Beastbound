extends SceneTree

const ADVENTURE_SCENE_PATH := "res://Gameplay_Mobile_1080x1920.tscn"
const CAPTURE_DIR := "res://work"
const PRESS_SCALE := Vector2(0.93, 0.93)
const PRESS_DURATION := 0.07
const RELEASE_DURATION := 0.13

var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := root.get_node("GameManager") as Node
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	var adventure := await _switch_scene(ADVENTURE_SCENE_PATH)
	_check(adventure != null, "Aventura instancia a barra de controles de combate")
	if adventure == null:
		_finish(manager)
		return

	var bar := adventure.get_node("Combate/Indicadores_do_Combate/Controles") as Control
	var pause_button := bar.get_node("ContentMargin/ButtonRow/Pausa") as Button
	var repeat_button := bar.get_node("ContentMargin/ButtonRow/RepetirCombate") as Button
	var pause_chip := bar.get_node("ContentMargin/ButtonRow/Pausa/PauseSelectedChip") as TextureRect
	var repeat_chip := bar.get_node("ContentMargin/ButtonRow/RepetirCombate/RepeatSelectedChip") as TextureRect
	var pause_icon := bar.get_node("ContentMargin/ButtonRow/Pausa/Content/PauseRow/PauseIcon") as TextureRect
	var pause_label := bar.get_node("ContentMargin/ButtonRow/Pausa/Content/PauseRow/PauseLabel") as Label
	var repeat_icon := bar.get_node("ContentMargin/ButtonRow/RepetirCombate/Content/RepeatRow/RepeatIcon") as TextureRect
	var repeat_label := bar.get_node("ContentMargin/ButtonRow/RepetirCombate/Content/RepeatRow/RepeatLabel") as Label

	_check(pause_label.text == "PAUSE" and not pause_chip.visible, "pausa começa no estado normal")
	_check(repeat_label.text == "REPETIR" and not repeat_chip.visible, "repetição começa desligada")
	_check(repeat_icon.visible and repeat_icon.texture != null, "ícone de loop aparece com a repetição desligada")
	_capture("normal")

	_send_mouse_button(pause_button, true)
	await create_timer(PRESS_DURATION).timeout
	_check(pause_button.scale.x < 1.0 and pause_button.scale.y < 1.0, "PAUSE encolhe suavemente enquanto é pressionado")
	_check(pause_button.scale.distance_to(PRESS_SCALE) < 0.015, "PAUSE completa a escala curta de pressão")
	_capture("pause_pressed")
	_send_mouse_button(pause_button, false)
	await create_timer(RELEASE_DURATION + 0.06).timeout
	_check(pause_button.scale.distance_to(Vector2.ONE) < 0.01, "PAUSE retorna à escala original ao soltar")
	_check(bool(manager.call("is_paused")), "toque pausa o combate pelo fluxo existente")
	_check(pause_chip.visible, "estado pausado mantém o fundo de destaque ativo")
	_check(pause_label.text == "RETOMAR" and pause_icon.texture.resource_path.ends_with("icon_resume.svg"), "estado pausado mostra RETOMAR e o ícone correspondente")
	await process_frame
	_capture("paused")

	_send_screen_touch(pause_button, true)
	await create_timer(PRESS_DURATION).timeout
	_check(pause_button.scale.x < 1.0, "RETOMAR usa a mesma animação de pressão")
	_send_screen_touch(pause_button, false)
	await create_timer(RELEASE_DURATION + 0.06).timeout
	_check(not bool(manager.call("is_paused")), "segundo toque retoma o combate")
	_check(pause_button.scale.distance_to(Vector2.ONE) < 0.01, "RETOMAR também restaura o tamanho do botão")
	_check(not pause_chip.visible and pause_label.text == "PAUSE", "combate em execução restaura a aparência normal")

	_send_mouse_button(repeat_button, true)
	await create_timer(PRESS_DURATION).timeout
	_check(repeat_button.scale.x < 1.0 and repeat_button.scale.y < 1.0, "REPETIR encolhe ao receber o toque")
	_capture("repeat_pressed")
	_send_mouse_button(repeat_button, false)
	await create_timer(RELEASE_DURATION + 0.06).timeout
	_check(repeat_button.scale.distance_to(Vector2.ONE) < 0.01, "REPETIR retorna à escala original ao soltar")
	_check(bool(manager.call("is_repeat_enabled")), "toque ativa repetição pelo fluxo existente")
	_check(repeat_chip.visible and repeat_label.text == "REPETIR - ON", "repetição ligada mantém texto e destaque")
	_check(repeat_icon.visible and repeat_icon.texture != null, "ícone de loop continua visível quando ligado")
	_check(repeat_button.get_global_rect().encloses(repeat_icon.get_global_rect()), "ícone de loop permanece dentro do botão")
	_check(_label_text_fits(repeat_label), "texto REPETIR - ON cabe completamente no botão")
	await process_frame
	_capture("repeat_on")

	_send_mouse_button(repeat_button, true)
	await create_timer(PRESS_DURATION).timeout
	_check(repeat_button.scale.x < 1.0, "desativar repetição usa a mesma animação de pressão")
	_send_mouse_button(repeat_button, false)
	await create_timer(RELEASE_DURATION + 0.06).timeout
	_check(not bool(manager.call("is_repeat_enabled")), "segundo toque desativa repetição")
	_check(repeat_button.scale.distance_to(Vector2.ONE) < 0.01, "REPETIR desligado restaura o tamanho original")
	_check(not repeat_chip.visible and repeat_label.text == "REPETIR", "repetição desligada restaura a aparência normal")
	_check(repeat_icon.visible, "ícone de loop permanece visível quando desligado")
	await process_frame
	_capture("repeat_off")

	_finish(manager)

func _send_mouse_button(button: Control, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = button.get_global_rect().get_center()
	event.global_position = event.position
	root.push_input(event, true)

func _send_screen_touch(button: Control, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = pressed
	event.position = button.get_global_rect().get_center()
	root.push_input(event, true)

func _switch_scene(path: String) -> Node:
	if current_scene != null and is_instance_valid(current_scene):
		var previous_scene := current_scene
		root.remove_child(previous_scene)
		previous_scene.queue_free()
		current_scene = null
	await process_frame
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var scene_instance := packed.instantiate()
	root.add_child(scene_instance)
	current_scene = scene_instance
	await process_frame
	await process_frame
	return current_scene

func _label_text_fits(label: Label) -> bool:
	var font := label.get_theme_font("font")
	if font == null:
		return false
	var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
	return width <= label.size.x + 1.0

func _capture(state_name: String) -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		print("SKIP captura visual de %s: renderer headless." % state_name)
		return
	var texture := get_root().get_texture()
	if texture == null:
		print("SKIP captura visual de %s: renderer headless sem textura." % state_name)
		return
	var image := texture.get_image()
	if image == null or image.is_empty():
		print("SKIP captura visual de %s: imagem indisponível." % state_name)
		return
	var directory := ProjectSettings.globalize_path(CAPTURE_DIR)
	DirAccess.make_dir_recursive_absolute(directory)
	var path := ProjectSettings.globalize_path("%s/combat_control_bar_%s.png" % [CAPTURE_DIR, state_name])
	_check(image.save_png(path) == OK, "captura visual do estado %s" % state_name)

func _check(passed: bool, label: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
		push_error("Teste falhou: " + label)

func _finish(manager: Node) -> void:
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	print("Resumo feedback da barra de combate: %d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)
