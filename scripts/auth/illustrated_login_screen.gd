extends Control
## Illustrated authentication view. The ViewModel owns authentication state.
const ViewModel = preload("res://scripts/auth/login_view_model.gd")
const FOREST = preload("res://ui/auth/illustrated/forest.webp")
const HEROES = preload("res://ui/auth/illustrated/heroes.webp")
const PANEL = preload("res://ui/auth/illustrated/panel.svg")
const PRIMARY = preload("res://ui/auth/illustrated/primary.svg")
const FONT = preload("res://fonts/emerald/body.tres")
const ICONS := {
	"user": preload("res://ui/auth/native/user.png"),
	"mail": preload("res://ui/auth/native/mail.png"),
	"lock": preload("res://ui/auth/native/lock.png"),
	"eye_off": preload("res://ui/auth/native/eye_off.png"),
	"eye_on": preload("res://ui/auth/native/eye_on.png"),
	"google": preload("res://ui/auth/native/google.png"),
	"facebook": preload("res://ui/auth/native/facebook.png"),
}
const DESIGN := Vector2(928, 1648)
const MAIN_SCENE := "res://Main.tscn"
const CREAM := Color("#fff0d2")
const MUTED := Color("#c5dbd5")
const TEAL := Color("#10343e")
const RIM := Color("#59b8ae")
var _display_font := FontVariation.new()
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

func _ready() -> void:
	_display_font.base_font = FONT
	_display_font.variation_embolden = 0.65
	_vm.mode_changed.connect(func(_mode: String): _rebuild())
	_vm.notice_requested.connect(_notice)
	_vm.entry_requested.connect(_on_entry_requested)
	_bootstrap = get_node_or_null("/root/AuthBootstrap")
	if _scoped_enabled():
		_vm.configure(_bootstrap.get("auth") if bool(_bootstrap.get("login_available")) else null, false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas = Control.new()
	_canvas.name = "IllustratedCanvas"
	_canvas.size = DESIGN
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_image(_canvas, FOREST, Rect2(Vector2.ZERO, DESIGN), true)
	_image(_canvas, PANEL, _r(7, 156, 366, 552))
	var badge := Panel.new()
	badge.add_theme_stylebox_override("panel", _box(TEAL, RIM, 18))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_canvas, badge, _r(97, 44, 196, 58))
	_label(badge, "LOGOTIPO OFICIAL", _r(0, 5, 196, 17), 9, Color("#f6ce85"))
	_label(_canvas, "BEASTBOUND", _r(97, 62, 196, 35), 21, CREAM)
	_label(_canvas, "Sua jornada começa com um vínculo", _r(38, 108, 314, 26), 13, CREAM)
	_form = Control.new()
	_form.name = "Form"
	_form.size = DESIGN
	_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_form)
	_heroes = _image(_canvas, HEROES, _r(30, 665, 330, 219))
	_heroes.name = "CharactersForeground"
	resized.connect(_layout)
	_layout()
	_rebuild()
	if _scoped_enabled():
		call_deferred("_resume_scoped_session")

func _r(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(x * DESIGN.x / 390.0, y * DESIGN.y / 884.0, w * DESIGN.x / 390.0, h * DESIGN.y / 884.0)

func _place(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

func _image(parent: Control, texture: Texture2D, rect: Rect2, cover := false) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(parent, image, rect)
	return image

func _box(bg: Color, border: Color, radius: int = 18) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box

func _label(parent: Control, value: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _display_font if font_size >= 18 else FONT)
	label.add_theme_font_size_override("font_size", roundi(font_size * DESIGN.x / 390.0))
	label.add_theme_color_override("font_color", color)
	_place(parent, label, rect)
	return label

func _button(parent: Control, value: String, rect: Rect2, action: Callable, active := false, icon := "") -> Button:
	var button := Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _display_font)
	button.add_theme_font_size_override("font_size", 31)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, CREAM)
	var bg := Color("#ef503d") if active else Color("#12434b")
	button.add_theme_stylebox_override("normal", _box(bg, Color("#ff8462") if active else RIM, 30))
	button.add_theme_stylebox_override("hover", _box(bg.lightened(0.09), RIM, 30))
	button.add_theme_stylebox_override("pressed", _box(bg.darkened(0.10), RIM, 30))
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, CREAM, 30))
	_place(parent, button, rect)
	if not icon.is_empty():
		_image(button, ICONS[icon], Rect2(18, (rect.size.y - 33) * 0.5, 33, 33))
		button.add_theme_constant_override("h_separation", 0)
	button.pressed.connect(action)
	return button

func _primary(value: String, rect: Rect2, action: Callable) -> void:
	var button := Button.new()
	button.name = "PrimaryAction"
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(_form, button, rect)
	_image(button, PRIMARY, Rect2(Vector2.ZERO, rect.size))
	_label(button, value + "  →", Rect2(0, 0, rect.size.x, rect.size.y * 0.90), 24, CREAM)
	button.pressed.connect(action)
	button.mouse_entered.connect(func(): button.modulate = Color(1.05, 1.05, 1.05))
	button.mouse_exited.connect(func(): button.modulate = Color.WHITE)
	button.button_down.connect(func(): button.modulate = Color(0.88, 0.88, 0.88))
	button.button_up.connect(func(): button.modulate = Color.WHITE)

func _field(key: String, hint: String, icon: String, y: float, password := false) -> LineEdit:
	var rect := _r(55, y, 280, 41)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_form, holder, rect)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", _box(Color("#092c33"), Color("#286269"), 27))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(holder, frame, Rect2(Vector2.ZERO, rect.size))
	var s := rect.size.y
	_image(holder, ICONS[icon], Rect2(23, (s - 34) * 0.5, 34, 34))
	var line := ColorRect.new()
	line.color = Color("#377078")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(holder, line, Rect2(69, 17, 2, s - 34))
	var input := LineEdit.new()
	input.name = key
	input.placeholder_text = hint
	input.secret = password
	input.max_length = 256
	input.virtual_keyboard_enabled = true
	if key == "Email":
		input.text = _vm.email_draft
		input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	elif password:
		input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	input.add_theme_font_override("font", FONT)
	input.add_theme_font_size_override("font_size", 32)
	input.add_theme_color_override("font_color", CREAM)
	input.add_theme_color_override("font_placeholder_color", MUTED)
	input.add_theme_color_override("caret_color", RIM)
	for state in ["normal", "focus", "read_only"]:
		input.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(holder, input, Rect2(88, 3, rect.size.x - (155 if password else 100), s - 6))
	input.focus_entered.connect(func(): frame.add_theme_stylebox_override("panel", _box(Color("#092c33"), RIM, 27)))
	input.focus_exited.connect(func(): frame.add_theme_stylebox_override("panel", _box(Color("#092c33"), Color("#286269"), 27)))
	if password:
		var eye := Button.new()
		for state in ["normal", "hover", "pressed", "focus"]:
			eye.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_place(holder, eye, Rect2(rect.size.x - 62, 0, 58, s))
		var icon_view := _image(eye, ICONS["eye_off"], Rect2(12, (s - 32) * 0.5, 34, 32))
		eye.tooltip_text = "Mostrar ou ocultar senha"
		eye.pressed.connect(func():
			input.secret = not input.secret
			icon_view.texture = ICONS["eye_off" if input.secret else "eye_on"])
	_fields[key] = input
	return input

func _rebuild() -> void:
	for child in _form.get_children():
		_form.remove_child(child)
		child.queue_free()
	_fields.clear()
	var registering := _vm.mode == "register"
	_button(_form, "Entrar", _r(55, 212, 140, 40), func(): _set_mode("login"), not registering and _vm.mode == "login")
	_button(_form, "Registrar", _r(195, 212, 140, 40), func(): _set_mode("register"), registering)
	match _vm.mode:
		"register":
			_field("PlayerName", "Nome de jogador", "user", 267)
			_field("Email", "E-mail", "mail", 314)
			_field("Password", "Senha", "lock", 361, true)
			var confirm := _field("ConfirmPassword", "Confirmar senha", "lock", 408, true)
			confirm.text_submitted.connect(func(_v: String): _submit_register())
			_primary("Criar conta", _r(75, 457, 240, 58), _submit_register)
			_social(522, 550)
			_button(_form, "Voltar para entrar", _r(75, 605, 240, 37), func(): _set_mode("login"))
			_footer(654)
		"recovery":
			_label(_form, "Recuperar senha", _r(55, 268, 280, 34), 18, CREAM)
			_field("Email", "E-mail", "mail", 315)
			_primary("Recuperar", _r(75, 376, 240, 58), func(): _vm.submit_recovery(_text("Email")))
			_button(_form, "Voltar para entrar", _r(75, 460, 240, 40), func(): _set_mode("login"))
			_footer(540)
		_:
			_field("Email", "E-mail", "mail", 267)
			var password := _field("Password", "Senha", "lock", 321, true)
			password.text_submitted.connect(func(_v: String): _submit_login())
			_primary("Entrar", _r(75, 378, 240, 60), _submit_login)
			_link(_form, "Esqueci minha senha", _r(95, 442, 200, 28), func(): _set_mode("recovery"))
			_social(481, 512)
			_button(_form, "Entrar como visitante", _r(75, 567, 240, 40), func(): _vm.submit_guest())
			_label(_form, "Você poderá vincular sua conta depois.", _r(58, 612, 274, 22), 11, MUTED)
			_footer(645)
	_canvas.move_child(_heroes, -1)

func _social(divider_y: float, buttons_y: float) -> void:
	_label(_form, "—   ou continue com   —", _r(70, divider_y, 250, 25), 12, CREAM)
	_button(_form, "     Google", _r(55, buttons_y, 135, 40), func(): _vm.submit_social("google"), false, "google")
	_button(_form, "     Facebook", _r(200, buttons_y, 135, 40), func(): _vm.submit_social("facebook"), false, "facebook")

func _link(parent: Control, value: String, rect: Rect2, action: Callable) -> Button:
	var link := Button.new()
	link.text = value
	link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	link.add_theme_font_override("font", FONT)
	link.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed", "focus"]:
		link.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		link.add_theme_color_override(state, CREAM)
	_place(parent, link, rect)
	link.pressed.connect(action)
	return link

func _footer(y: float) -> void:
	_link(_form, "Política de Privacidade", _r(48, y, 145, 23), func(): _notice("Privacidade", "A política de privacidade será disponibilizada antes do lançamento."))
	_link(_form, "Termos de Uso", _r(199, y, 120, 23), func(): _notice("Termos de Uso", "Os termos serão adicionados antes do lançamento."))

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
	_modal.size = DESIGN
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_modal)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	_place(_modal, shade, Rect2(Vector2.ZERO, DESIGN))
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(TEAL, RIM, 32))
	_place(_modal, panel, _r(35, 330, 320, 210))
	_label(panel, title, _r(12, 12, 296, 35), 18, CREAM)
	var body := _label(panel, message, _r(18, 48, 284, 100), 14, MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close := _button(panel, "OK", _r(90, 153, 140, 40), _close_notice, true)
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
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	if factor <= 0.0:
		return
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - DESIGN * factor) * 0.5 - Vector2(0, _keyboard_shift)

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

