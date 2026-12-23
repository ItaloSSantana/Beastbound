extends Control
## Figma-derived artwork and bounds, with native Godot input and actions.
const Layout = preload("res://scripts/auth/figma_auth_layout.gd")
const ViewModel = preload("res://scripts/auth/login_view_model.gd")
const FOREST = preload("res://ui/auth/illustrated/forest.webp")
const HEROES = preload("res://ui/auth/illustrated/heroes.webp")
const PANEL = preload("res://ui/auth/figma/stitch_panel.svg")
const NUNITO = preload("res://fonts/auth_illustrated/nunito-700.ttf")
const NUNITO_BOLD = preload("res://fonts/auth_illustrated/nunito-800.ttf")
const NUNITO_SEMI = preload("res://fonts/auth_illustrated/nunito-600.ttf")
const BALOO = preload("res://fonts/auth_illustrated/baloo-2-800.ttf")
const BALOO_BOLD = preload("res://fonts/auth_illustrated/baloo-2-700.ttf")
const DESIGN := Vector2(390, 884)
# Draw controls at higher resolution before fitting them to the viewport.
const DENSITY := 3.0
const MAIN_SCENE := "res://Main.tscn"
var _vm := ViewModel.new()
var _canvas: Control
var _form: Control
var _heroes: TextureRect
var _modal: Control
var _bootstrap: Node
var _fields: Dictionary = {}
var _entering := false
var _keyboard_shift := 0.0
var _focus_before_modal: Control
var _entrance_tween: Tween
var _form_tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vm.mode_changed.connect(func(_mode: String): _rebuild())
	_vm.notice_requested.connect(_notice)
	_vm.entry_requested.connect(_on_entry_requested)
	_bootstrap = get_node_or_null("/root/AuthBootstrap")
	if _scoped_enabled():
		_vm.configure(_bootstrap.get("auth") if bool(_bootstrap.get("login_available")) else null, false)
	var background := _image(FOREST)
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_canvas = Control.new()
	_canvas.name = "IllustratedCanvas"
	_canvas.size = DESIGN * DENSITY
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_canvas)
	# Shared layers stay in place when the ViewModel switches forms.
	var panel_group := Control.new()
	panel_group.name = "PanelGroup"
	panel_group.size = DESIGN * DENSITY
	panel_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_group.scale = Vector2.ONE * 1.07
	panel_group.position = Vector2(-195.0, -153.0) * DENSITY * 0.07
	_canvas.add_child(panel_group)
	var panel := _image(PANEL)
	panel.name = "PanelArtwork"
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_place(panel_group, panel, Rect2(12, 153, 366, 552))
	_form = Control.new()
	_form.name = "Form"
	_form.size = DESIGN * DENSITY
	_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_group.add_child(_form)
	_heroes = _image(HEROES)
	_heroes.name = "CharactersForeground"
	_place(_canvas, _heroes, Rect2(-81, 630, 402, 267))
	resized.connect(_layout)
	_layout()
	_rebuild()
	_play_entrance(panel_group)
	if _scoped_enabled():
		call_deferred("_resume_scoped_session")

func _play_entrance(panel_group: Control) -> void:
	panel_group.modulate.a = 0.0
	_heroes.modulate.a = 0.0
	_entrance_tween = create_tween().set_parallel(true)
	_entrance_tween.tween_property(panel_group, "modulate:a", 1.0, 0.28)
	_entrance_tween.tween_property(_heroes, "modulate:a", 1.0, 0.35).set_delay(0.10)

func _animate_form() -> void:
	if _form_tween != null and _form_tween.is_valid():
		_form_tween.kill()
	_form.modulate.a = 0.0
	_form_tween = _form.create_tween()
	_form_tween.tween_property(_form, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)

func _animate_feedback(visual: Control, target: float) -> void:
	if not is_instance_valid(visual):
		return
	var previous := visual.get_meta("feedback_tween") as Tween if visual.has_meta("feedback_tween") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var tween := visual.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	visual.set_meta("feedback_tween", tween)
	tween.tween_property(visual, "scale", Vector2.ONE * target, 0.10 if target < 1.0 else 0.16)

func _image(texture: Texture2D) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func _place(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position * DENSITY
	node.size = rect.size * DENSITY

func _rect(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))

func _font(family: String, style: String) -> Font:
	if family == "Baloo 2":
		return BALOO if style == "ExtraBold" else BALOO_BOLD
	if style == "ExtraBold":
		return NUNITO_BOLD
	if style == "SemiBold":
		return NUNITO_SEMI
	return NUNITO

func _caption(parent: Control, data: Dictionary) -> void:
	var rect := _rect(data["rect"])
	var label := Label.new()
	label.text = data["text"]
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font(data["family"], data["style"]))
	label.add_theme_font_size_override("font_size", roundi(float(data["font"]) * DENSITY))
	label.add_theme_color_override("font_color", Color(data["color"]))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if data["align"] == "CENTER" else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if data["family"] == "Baloo 2" and int(data["font"]) > 26:
		label.add_theme_color_override("font_shadow_color", Color("#8b2b21"))
		label.add_theme_constant_override("shadow_offset_y", 6)
	_place(parent, label, rect)
	# Preserve the Figma text center if the font's minimum line height is larger.
	label.position.y = rect.position.y * DENSITY + (rect.size.y * DENSITY - label.size.y) * 0.5

func _hotspot(parent: Control, rect: Rect2, action: Callable, hint: String) -> Button:
	var button := Button.new()
	button.tooltip_text = hint
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(1)
	focus.border_color = Color("#a7e1cf")
	focus.set_corner_radius_all(16)
	button.add_theme_stylebox_override("focus", focus)
	_place(parent, button, rect)
	# Visual feedback does not move the button's input rectangle.
	var feedback := Panel.new()
	feedback.name = "Feedback"
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feedback.size = button.size
	feedback.modulate.a = 0.0
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(1.0, 0.86, 0.70, 0.18)
	glow.set_corner_radius_all(roundi(18 * DENSITY))
	feedback.add_theme_stylebox_override("panel", glow)
	button.add_child(feedback)
	var animate_overlay := func(amount: float):
		var old := feedback.get_meta("fade") as Tween if feedback.has_meta("fade") else null
		if old != null and old.is_valid():
			old.kill()
		var tween := feedback.create_tween()
		feedback.set_meta("fade", tween)
		tween.tween_property(feedback, "modulate:a", amount, 0.10)
	button.mouse_entered.connect(func(): animate_overlay.call(0.35))
	button.mouse_exited.connect(func(): animate_overlay.call(0.0))
	button.button_down.connect(func(): animate_overlay.call(0.9))
	button.button_up.connect(func(): animate_overlay.call(0.0))
	button.focus_entered.connect(func(): animate_overlay.call(0.35))
	button.focus_exited.connect(func(): animate_overlay.call(0.0))
	button.pressed.connect(action)
	return button

func _input_field(parent: Control, data: Dictionary, key: String) -> void:
	var caption: Dictionary = data["texts"][0]
	var text_rect := _rect(caption["rect"])
	var password := key in ["Password", "ConfirmPassword"]
	var input := LineEdit.new()
	input.name = key
	input.placeholder_text = caption["text"]
	input.secret = password
	input.max_length = 256
	input.virtual_keyboard_enabled = true
	if key == "Email":
		input.text = _vm.email_draft
		input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	elif password:
		input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	input.add_theme_font_override("font", _font(caption["family"], caption["style"]))
	input.add_theme_font_size_override("font_size", roundi(float(caption["font"]) * DENSITY))
	input.add_theme_color_override("font_color", Color("#fff1d6"))
	input.add_theme_color_override("font_placeholder_color", Color(caption["color"]))
	input.add_theme_color_override("caret_color", Color("#a7e1cf"))
	for state in ["normal", "focus", "read_only"]:
		input.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var field_size := parent.size / DENSITY
	var right := 45.0 if password else 18.0
	_place(parent, input, Rect2(text_rect.position.x, 0, field_size.x - text_rect.position.x - right, field_size.y))
	input.focus_entered.connect(func():
		var artwork := parent.get_node_or_null("Visual") as CanvasItem
		if is_instance_valid(artwork):
			artwork.create_tween().tween_property(artwork, "modulate", Color(1.15, 1.15, 1.15), 0.14))
	input.focus_exited.connect(func():
		var artwork := parent.get_node_or_null("Visual") as CanvasItem
		if is_instance_valid(artwork):
			artwork.create_tween().tween_property(artwork, "modulate", Color.WHITE, 0.14))
	_fields[key] = input
	if password:
		var slash := Line2D.new()
		slash.width = 1.5 * DENSITY
		slash.default_color = Color("#fff1d6")
		slash.add_point(Vector2(3, 15) * DENSITY)
		slash.add_point(Vector2(17, 5) * DENSITY)
		slash.visible = false
		slash.position = Vector2(field_size.x - 35, (field_size.y - 20) * 0.5) * DENSITY
		slash.z_index = 2
		parent.add_child(slash)
		_hotspot(parent, Rect2(field_size.x - 45, 0, 42, field_size.y), func():
			input.secret = not input.secret
			slash.visible = not input.secret
			input.grab_focus()
			input.caret_column = input.text.length(), "Mostrar ou ocultar senha")

func _rebuild() -> void:
	for child in _form.get_children():
		_form.remove_child(child)
		child.queue_free()
	_fields.clear()
	var mode: String = "register" if _vm.mode == "register" else "login"
	var groups: Array = Layout.MODES[mode]
	for data in groups:
		var group := Control.new()
		group.name = "Figma_%s" % str(data["id"])
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(_form, group, _rect(data["rect"]))
		var visual := Control.new()
		visual.name = "Visual"
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.size = group.size
		visual.pivot_offset = group.size * 0.5
		group.add_child(visual)
		_place(visual, _image(data["texture"]), Rect2(Vector2.ZERO, group.size / DENSITY))
		var id: int = data["id"]
		var field_key := ""
		match id:
			36, 157: field_key = "Email"
			43, 164: field_key = "Password"
			150: field_key = "PlayerName"
			174: field_key = "ConfirmPassword"
		if not field_key.is_empty():
			_input_field(group, data, field_key)
			continue
		for caption in data["texts"]:
			_caption(visual, caption)
		match id:
			19, 133:
				_hotspot(group, Rect2(0, 0, 119, 40), func(): _set_mode("login"), "Entrar")
				_hotspot(group, Rect2(119, 0, 119, 40), func(): _set_mode("register"), "Registrar")
			53:
				var primary := _hotspot(group, Rect2(34, 2, 202, 64), _submit_login, "Entrar")
				primary.button_down.connect(func(): _animate_feedback(visual, 0.97))
				primary.button_up.connect(func(): _animate_feedback(visual, 1.0))
				primary.mouse_exited.connect(func(): _animate_feedback(visual, 1.0))
			184:
				var primary := _hotspot(group, Rect2(34, 2, 202, 64), _submit_register, "Criar conta")
				primary.button_down.connect(func(): _animate_feedback(visual, 0.97))
				primary.button_up.connect(func(): _animate_feedback(visual, 1.0))
				primary.mouse_exited.connect(func(): _animate_feedback(visual, 1.0))
			73: _hotspot(group, Rect2(Vector2.ZERO, group.size / DENSITY), func(): _set_mode("recovery"), "Esqueci minha senha")
			85, 213:
				_hotspot(group, Rect2(16, 0, 115, 40), func(): _vm.submit_social("google"), "Google")
				_hotspot(group, Rect2(139, 0, 115, 40), func(): _vm.submit_social("facebook"), "Facebook")
			100: _hotspot(group, Rect2(16, 2, 238, 36), func(): _vm.submit_guest(), "Entrar como visitante")
			228: _hotspot(group, Rect2(16, 0, 238, 38), func(): _set_mode("login"), "Voltar para entrar")
			109, 236:
				_hotspot(group, Rect2(22, 0, 130, 15), func(): _notice("Privacidade", "A política de privacidade será disponibilizada antes do lançamento."), "Política de Privacidade")
				_hotspot(group, Rect2(160, 0, 105, 15), func(): _notice("Termos de Uso", "Os termos serão adicionados antes do lançamento."), "Termos de Uso")
	if _vm.mode == "recovery":
		_recovery()
	_animate_form()

func _recovery() -> void:
	# Reuse the email field and the same illustrated action surfaces.
	for child in _form.get_children():
		if child.name in ["Figma_43", "Figma_53", "Figma_73", "Figma_76", "Figma_85", "Figma_100"]:
			_form.remove_child(child)
			child.queue_free()
	var email_group := _form.get_node("Figma_36") as Control
	email_group.position.y = 310 * DENSITY
	var action := Button.new()
	action.text = "Recuperar senha"
	action.add_theme_font_override("font", BALOO)
	action.add_theme_font_size_override("font_size", roundi(20 * DENSITY))
	_place(_form, action, Rect2(85, 380, 220, 48))
	action.pressed.connect(func(): _vm.submit_recovery(_text("Email")))
	var back := Button.new()
	back.text = "Voltar para entrar"
	back.add_theme_font_override("font", NUNITO)
	_place(_form, back, Rect2(95, 450, 200, 40))
	back.pressed.connect(func(): _set_mode("login"))

func _text(key: String) -> String:
	var field := _fields.get(key) as LineEdit
	return field.text if is_instance_valid(field) else ""

func _set_mode(mode: String) -> void:
	if not _entering and not is_instance_valid(_modal):
		_vm.select_mode(mode, _text("Email"))

func _submit_login() -> void:
	_vm.submit_login(_text("Email"), _text("Password"))

func _submit_register() -> void:
	_vm.submit_registration(_text("PlayerName"), _text("Email"), _text("Password"), _text("ConfirmPassword"))

func _scoped_enabled() -> bool:
	return is_instance_valid(_bootstrap) and bool(_bootstrap.get("enabled"))

func _resume_scoped_session() -> void:
	var account: Dictionary = _bootstrap.call("active_account")
	if not account.is_empty():
		_on_entry_requested(account)
	elif not bool(_bootstrap.get("login_available")):
		_notice("Acesso indisponível", "Não foi possível preparar os dados desta sessão.")

func _on_entry_requested(account: Dictionary) -> void:
	if not _scoped_enabled() or bool(_bootstrap.call("can_enter", account)):
		_open_game()
	elif not account.is_empty() and bool(_bootstrap.call("activate_authenticated_account", account)):
		_open_game()
	else:
		_notice("Acesso indisponível", "Não foi possível preparar os dados da conta.")

func _notice(title: String, message: String) -> void:
	if _entering or is_instance_valid(_modal):
		return
	_focus_before_modal = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_focus_before_modal):
		_focus_before_modal.release_focus()
	_modal = Control.new()
	_modal.size = DESIGN * DENSITY
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_modal)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	_place(_modal, shade, Rect2(Vector2.ZERO, DESIGN))
	var panel := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#10343e")
	box.border_color = Color("#59b8ae")
	box.set_border_width_all(2)
	box.set_corner_radius_all(20)
	panel.add_theme_stylebox_override("panel", box)
	_place(_modal, panel, Rect2(35, 330, 320, 210))
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", BALOO)
	heading.add_theme_font_size_override("font_size", roundi(20 * DENSITY))
	_place(panel, heading, Rect2(12, 12, 296, 35))
	var body := Label.new()
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_theme_font_override("font", NUNITO)
	body.add_theme_font_size_override("font_size", roundi(14 * DENSITY))
	_place(panel, body, Rect2(18, 48, 284, 100))
	var close := Button.new()
	close.text = "OK"
	close.add_theme_font_override("font", NUNITO_BOLD)
	_place(panel, close, Rect2(90, 153, 140, 40))
	close.pressed.connect(_close_notice)
	_modal.modulate.a = 0.0
	_modal.create_tween().tween_property(_modal, "modulate:a", 1.0, 0.15)
	close.grab_focus()

func _close_notice() -> void:
	if is_instance_valid(_modal):
		_canvas.remove_child(_modal)
		_modal.queue_free()
		_modal = null
	if is_instance_valid(_focus_before_modal):
		_focus_before_modal.grab_focus()
	_focus_before_modal = null

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_modal):
		_close_notice()
		get_viewport().set_input_as_handled()

func _open_game() -> void:
	if _entering or is_instance_valid(_modal):
		return
	if _scoped_enabled() and not bool(_bootstrap.call("can_enter", _bootstrap.call("active_account"))):
		return
	var scene := load(MAIN_SCENE) as PackedScene
	if scene == null:
		_notice("Não foi possível entrar", "Não foi possível carregar o jogo.")
		return
	_entering = true
	var focus := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focus):
		focus.release_focus()
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade := _canvas.create_tween()
	fade.tween_property(_canvas, "modulate:a", 0.0, 0.18)
	await fade.finished
	if get_tree().change_scene_to_packed(scene) != OK:
		_entering = false
		_canvas.modulate.a = 1.0
		_notice("Não foi possível entrar", "Tente novamente.")

func _layout() -> void:
	if not is_instance_valid(_canvas):
		return
	var factor := minf(size.x / (DESIGN.x * DENSITY), size.y / (DESIGN.y * DENSITY))
	if factor <= 0:
		return
	# A wider viewport reveals extra scenery. Keep the spear cropped on 9:16.
	var gutter := maxf(0.0, (size.x / (factor * DENSITY) - DESIGN.x) * 0.5)
	_heroes.position.x = (-81.0 - minf(19.0, gutter * 0.35)) * DENSITY
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - DESIGN * DENSITY * factor) * 0.5 - Vector2(0, _keyboard_shift)

func _process(delta: float) -> void:
	if not is_instance_valid(_canvas):
		return
	var wanted := 0.0
	var keyboard_height := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	var focus := get_viewport().gui_get_focus_owner()
	if keyboard_height > 0 and focus is LineEdit and is_ancestor_of(focus):
		var available := size.y * (1.0 - clampf(float(keyboard_height) / maxf(1.0, DisplayServer.window_get_size().y), 0.0, 0.95))
		wanted = clampf(focus.get_global_rect().end.y + _keyboard_shift + 24 - available, 0, size.y * 0.60)
	var next := lerpf(_keyboard_shift, wanted, minf(1.0, delta * 14.0))
	if absf(next - _keyboard_shift) > 0.1:
		_keyboard_shift = next
		_layout()



