extends Control

## Emerald login view. Legacy preview remains available for existing regression tests.
## Scoped development mode delegates identity operations to AuthManager.
# Explicit dependencies ensure Godot imports and exports every graphic.
# A missing texture is a load error, never a silently transparent control.
const ART_TEXTURES := {
	"backdrop": preload("res://ui/auth/native/backdrop.png"),
	"eye_off": preload("res://ui/auth/native/eye_off.png"),
	"eye_on": preload("res://ui/auth/native/eye_on.png"),
	"facebook": preload("res://ui/auth/native/facebook.png"),
	"field": preload("res://ui/auth/native/field.png"),
	"glow": preload("res://ui/auth/native/glow.png"),
	"google": preload("res://ui/auth/native/google.png"),
	"guest": preload("res://ui/auth/native/guest.png"),
	"lock": preload("res://ui/auth/native/lock.png"),
	"mail": preload("res://ui/auth/native/mail.png"),
	"primary": preload("res://ui/auth/native/primary.png"),
	"social": preload("res://ui/auth/native/social.png"),
	"tab_active": preload("res://ui/auth/native/tab_active.png"),
	"tab_idle": preload("res://ui/auth/native/tab_idle.png"),
	"user": preload("res://ui/auth/native/user.png"),
}
const MAIN_SCENE := "res://Main.tscn"
const DESIGN_SIZE := Vector2(928.0, 1648.0)
const Type = preload("res://scripts/ui/emerald_typography.gd")
const SERIF = preload("res://fonts/emerald/Lora.ttf")
const GOLD := Color("#f6dfa0")
const WHITE := Color("#f3f0df")
const MUTED := Color("#d4dfd2")
var _canvas: Control
var _form: Control
var _enter_tab: Button
var _register_tab: Button
var _modal: Control
const LoginViewModel = preload("res://scripts/auth/login_view_model.gd")
var _view_model := LoginViewModel.new()
var _auth_bootstrap: Node
var _close_after_notice := false
var _fields: Dictionary = {}
var _entering := false
var _transition: Tween
var _keyboard_shift := 0.0
var _glow: TextureRect
var _focus_before_modal: Control

func _ready() -> void:
	_view_model.mode_changed.connect(func(_mode: String): _rebuild_form(true))
	_view_model.notice_requested.connect(_notice)
	_view_model.entry_requested.connect(_on_entry_requested)
	_auth_bootstrap = get_node_or_null("/root/AuthBootstrap")
	if _scoped_enabled() and bool(_auth_bootstrap.get("login_available")):
		_view_model.configure(_auth_bootstrap.get("auth"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas = Control.new()
	_canvas.name = "DesignCanvas"
	_canvas.size = DESIGN_SIZE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_canvas)
	print("Auth UI: %d graphical resources loaded." % ART_TEXTURES.size())
	_image(_canvas, "Backdrop", "backdrop", Rect2(Vector2.ZERO, DESIGN_SIZE))
	_glow = _image(_canvas, "AmbientGlow", "glow", Rect2(364, 1260, 200, 200))
	_glow.modulate.a = 0.30
	var pulse := create_tween().set_loops()
	pulse.tween_property(_glow, "modulate:a", 0.85, 2.0).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_glow, "modulate:a", 0.30, 2.0).set_trans(Tween.TRANS_SINE)
	_enter_tab = _button(_canvas, "LoginTab", "ENTRAR", Rect2(145, 397, 319, 93), "tab_active", 34, func(): _set_mode("login"))
	_register_tab = _button(_canvas, "RegisterTab", "REGISTRAR", Rect2(464, 397, 315, 93), "tab_idle", 32, func(): _set_mode("register"))
	_link(_canvas, "Privacy", "Política de Privacidade", Rect2(184, 1545, 240, 53), func(): _notice("Privacidade", "A política de privacidade será disponibilizada antes do lançamento. Nenhum dado é enviado nesta versão."), 23)
	_label(_canvas, "FooterDivider1", "|", Rect2(426, 1545, 36, 53), 24, GOLD)
	_link(_canvas, "Terms", "Termos de Uso", Rect2(470, 1545, 180, 53), func(): _notice("Termos de Uso", "Os termos serão adicionados antes do lançamento."), 23)
	_label(_canvas, "FooterDivider2", "|", Rect2(650, 1545, 28, 53), 24, GOLD)
	_label(_canvas, "Version", "v0.1", Rect2(682, 1545, 72, 53), 23, GOLD)
	resized.connect(_layout)
	_layout()
	_rebuild_form(false)
	if _scoped_enabled():
		call_deferred("_resume_scoped_session")

func _layout() -> void:
	if not is_instance_valid(_canvas):
		return
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	if factor <= 0.0:
		return
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - DESIGN_SIZE * factor) * 0.5 - Vector2(0.0, _keyboard_shift)

func _process(delta: float) -> void:
	# When Android opens its native keyboard, keep the focused editor visible.
	var wanted := 0.0
	var keyboard_height := DisplayServer.virtual_keyboard_get_height()
	var focus := get_viewport().gui_get_focus_owner()
	if keyboard_height > 0 and focus is LineEdit and is_ancestor_of(focus):
		var window_height := maxf(1.0, float(DisplayServer.window_get_size().y))
		var available := size.y * (1.0 - clampf(float(keyboard_height) / window_height, 0.0, 0.95))
		var bottom := focus.get_global_rect().end.y + _keyboard_shift
		wanted = clampf(bottom + 24.0 - available, 0.0, size.y * 0.60)
	var next := lerpf(_keyboard_shift, wanted, minf(1.0, delta * 14.0))
	if absf(next - _keyboard_shift) > 0.1:
		_keyboard_shift = next
		_layout()

func _texture(key: String) -> Texture2D:
	var texture := ART_TEXTURES.get(key) as Texture2D
	assert(texture != null and texture.get_width() > 0 and texture.get_height() > 0, "Invalid auth art: " + key)
	return texture

func verify_art() -> bool:
	if ART_TEXTURES.size() != 15:
		return false
	for key in ART_TEXTURES:
		var texture := ART_TEXTURES[key] as Texture2D
		if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
			return false
	return true

func _place(parent: Control, node: Control, node_name: String, rect: Rect2) -> void:
	node.name = node_name
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

func _image(parent: Control, node_name: String, key: String, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = _texture(key)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(parent, image, node_name, rect)
	return image

func _label(parent: Control, node_name: String, value: String, rect: Rect2, font_size: int, color: Color = GOLD, body: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Type.label(label, Type.FONT_BODY if body else SERIF, font_size, color, true)
	_place(parent, label, node_name, rect)
	return label

func _style(key: String) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = _texture(key)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 0.0)
	return style

func _outline(color: Color, thickness: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.set_border_width_all(thickness)
	style.border_color = color
	style.set_corner_radius_all(10)
	return style

func _button_skin(button: Button, key: String) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var skin: StyleBox = StyleBoxEmpty.new() if key.is_empty() else _style(key)
		button.add_theme_stylebox_override(state, skin)
	button.add_theme_stylebox_override("focus", _outline(Color(0.72, 1.0, 0.78, 0.72)))

func _button(parent: Control, node_name: String, value: String, rect: Rect2, key: String, font_size: int, action: Callable, body: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Type.FONT_BODY if body else Type.FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, WHITE if body else GOLD)
	button.add_theme_color_override("font_outline_color", Color(0.0, 0.07, 0.04, 0.85))
	button.add_theme_constant_override("outline_size", 2)
	_button_skin(button, key)
	_place(parent, button, node_name, rect)
	button.pivot_offset = rect.size * 0.5
	button.pressed.connect(action)
	button.mouse_entered.connect(func(): _animate_button(button, 1.012, 1.10))
	button.mouse_exited.connect(func(): _animate_button(button, 1.0, 1.0))
	button.button_down.connect(func(): _animate_button(button, 0.975, 0.90))
	button.button_up.connect(func(): _animate_button(button, 1.0, 1.0))
	return button

func _animate_button(button: Button, factor: float, brightness: float) -> void:
	if not is_instance_valid(button) or button.disabled:
		return
	var previous: Tween = button.get_meta("motion") as Tween if button.has_meta("motion") else null
	if previous != null and previous.is_valid():
		previous.kill()
	if button == _enter_tab or button == _register_tab:
		factor = 1.0 # Do not overlap the adjacent tab during hover.
	var tween := button.create_tween().set_parallel(true)
	button.set_meta("motion", tween)
	tween.tween_property(button, "scale", Vector2.ONE * factor, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "modulate", Color(brightness, brightness, brightness, 1.0), 0.13)

func _link(parent: Control, node_name: String, value: String, rect: Rect2, action: Callable, font_size: int = 25) -> Button:
	var button := _button(parent, node_name, value, rect, "", font_size, action)
	button.add_theme_font_override("font", SERIF)
	var underline := ColorRect.new()
	underline.name = "Underline"
	underline.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.8)
	underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_width := SERIF.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_place(button, underline, "Underline", Rect2((rect.size.x - text_width) * 0.5, rect.size.y * 0.5 + float(font_size) * 0.55, text_width, 1.5))
	return button

func _scoped_enabled() -> bool:
	return is_instance_valid(_auth_bootstrap) and bool(_auth_bootstrap.get("enabled"))

func _resume_scoped_session() -> void:
	var account: Dictionary = _auth_bootstrap.call("active_account")
	if not account.is_empty():
		_on_entry_requested(account)
	elif not bool(_auth_bootstrap.get("login_available")):
		_notice("Acesso indisponível", "Não foi possível preparar os dados desta sessão. Feche o jogo e confira o armazenamento local.")

func _on_entry_requested(account: Dictionary) -> void:
	if not _scoped_enabled():
		_open_game()
		return
	if bool(_auth_bootstrap.call("can_enter", account)):
		_open_game()
		return
	if account.is_empty():
		_notice("Acesso indisponível", "A autenticação não está disponível nesta sessão.")
		return
	# The identity was persisted, but autoloads are still in quarantine.
	# Close and reopen rather than change paths under live gameplay objects.
	_notice("Sessão criada", "Feche e abra novamente o jogo no mesmo modo experimental para carregar os dados da sua conta.")
	if is_instance_valid(_modal):
		_close_after_notice = true

func _set_mode(mode: String) -> void:
	if _entering or is_instance_valid(_modal):
		return
	_view_model.select_mode(mode, _field_text("Email"))

func _field_text(key: String) -> String:
	var field := _fields.get(key) as LineEdit
	return field.text if is_instance_valid(field) else ""

func _rebuild_form(animate: bool) -> void:
	if _transition != null and _transition.is_valid():
		_transition.kill()
	if is_instance_valid(_form):
		_canvas.remove_child(_form)
		_form.queue_free()
	_fields.clear()
	_form = Control.new()
	_form.name = "Form"
	_form.size = DESIGN_SIZE
	_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_form)
	_button_skin(_enter_tab, "tab_active" if _view_model.mode != "register" else "tab_idle")
	_button_skin(_register_tab, "tab_active" if _view_model.mode == "register" else "tab_idle")
	match _view_model.mode:
		"register": _build_register()
		"recovery": _build_recovery()
		_: _build_login()
	if animate:
		_form.modulate.a = 0.0
		_form.position.y = 9.0
		_transition = _form.create_tween().set_parallel(true)
		_transition.tween_property(_form, "modulate:a", 1.0, 0.20)
		_transition.tween_property(_form, "position:y", 0.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _field(node_name: String, hint: String, icon: String, y: float, height: float = 84.0, password: bool = false) -> LineEdit:
	var rect := Rect2(169, y, 591, height)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_form, holder, node_name + "Field", rect)
	_image(holder, "Frame", "field", Rect2(0, 0, rect.size.x, height))
	if not icon.is_empty():
		_image(holder, "Icon", icon, Rect2(29, (height - 42) * 0.5, 45, 42))
	var focus_border := Panel.new()
	focus_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_border.add_theme_stylebox_override("panel", _outline(Color("#7cffe1"), 3))
	_place(holder, focus_border, "FocusBorder", Rect2(3, 3, rect.size.x - 6, height - 6))
	focus_border.modulate.a = 0.0
	var input := LineEdit.new()
	input.placeholder_text = hint
	input.secret = password
	input.max_length = 256
	input.virtual_keyboard_enabled = true
	if node_name == "Email":
		input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
		input.text = _view_model.email_draft
	elif password:
		input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	input.add_theme_font_override("font", SERIF)
	input.add_theme_font_size_override("font_size", 34 if height >= 80.0 else 30)
	input.add_theme_color_override("font_color", WHITE)
	input.add_theme_color_override("font_placeholder_color", MUTED)
	input.add_theme_color_override("caret_color", Color("#9effd9"))
	input.add_theme_color_override("selection_color", Color("#226d55"))
	for state in ["normal", "focus", "read_only"]:
		input.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_place(holder, input, node_name, Rect2(99, 5, 406 if password else 473, height - 10))
	input.focus_entered.connect(func(): _animate_focus(focus_border, 1.0))
	input.focus_exited.connect(func(): _animate_focus(focus_border, 0.0))
	_fields[node_name] = input
	if password:
		var toggle := _button(holder, "ShowPassword", "", Rect2(511, 5, 73, height - 10), "", 24, func(): _toggle_secret(input))
		var eye := _image(toggle, "Eye", "eye_off", Rect2(14, (height - 10 - 40) * 0.5, 45, 40))
		input.set_meta("eye", eye)
		toggle.tooltip_text = "Mostrar ou ocultar senha"
	return input

func _animate_focus(border: Control, alpha: float) -> void:
	if not is_instance_valid(border):
		return
	var previous: Tween = border.get_meta("motion") as Tween if border.has_meta("motion") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var tween := border.create_tween()
	border.set_meta("motion", tween)
	tween.tween_property(border, "modulate:a", alpha, 0.15)

func _toggle_secret(input: LineEdit) -> void:
	input.secret = not input.secret
	var eye: TextureRect = input.get_meta("eye") as TextureRect if input.has_meta("eye") else null
	if is_instance_valid(eye):
		eye.texture = _texture("eye_off" if input.secret else "eye_on")
	input.grab_focus()
	input.caret_column = input.text.length()

func _build_login() -> void:
	_field("Email", "E-mail", "mail", 523)
	var password := _field("Password", "Senha", "lock", 630, 84, true)
	password.text_submitted.connect(func(_value: String): _submit_login())
	_button(_form, "EnterButton", "ENTRAR", Rect2(155, 736, 618, 133), "primary", 43, _submit_login)
	_link(_form, "ForgotPassword", "Esqueci minha senha", Rect2(300, 867, 328, 54), func(): _set_mode("recovery"), 30)
	_social_and_guest(930, 997, 1094, 1212)

func _build_register() -> void:
	_field("PlayerName", "Nome de jogador", "user", 505, 70)
	_field("Email", "E-mail", "mail", 586, 70)
	_field("Password", "Senha", "lock", 667, 70, true)
	var confirm := _field("ConfirmPassword", "Confirmar senha", "lock", 748, 70, true)
	confirm.text_submitted.connect(func(_value: String): _preview_registration())
	_button(_form, "CreateAccount", "CRIAR CONTA", Rect2(155, 833, 618, 111), "primary", 36, _preview_registration)
	_social_and_guest(951, 1002, 1092, 1212)

func _build_recovery() -> void:
	_label(_form, "RecoveryTitle", "RECUPERAR SENHA", Rect2(169, 522, 591, 72), 36)
	var explanation := _label(_form, "RecoveryDescription", "Informe seu e-mail para recuperar o acesso à conta.", Rect2(187, 610, 554, 96), 27, WHITE, true)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var email := _field("Email", "E-mail", "mail", 738)
	email.text_submitted.connect(func(_value: String): _preview_recovery())
	_button(_form, "SendRecovery", "RECUPERAR SENHA", Rect2(155, 850, 618, 120), "primary", 30, _preview_recovery)
	_link(_form, "BackToLogin", "Voltar para entrar", Rect2(220, 992, 488, 70), func(): _set_mode("login"), 28)
	_label(_form, "RecoveryNote", "Interface de demonstração • nenhum e-mail será enviado.", Rect2(185, 1100, 558, 100), 25, MUTED, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _social_and_guest(divider_y: float, google_y: float, facebook_y: float, guest_y: float) -> void:
	for side in [0, 1]:
		var line := ColorRect.new()
		line.color = Color(0.90, 0.73, 0.39, 0.96)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(_form, line, "Divider" + str(side), Rect2(175 if side == 0 else 590, divider_y + 24, 160, 3))
	_label(_form, "SocialCaption", "ou continue com", Rect2(339, divider_y, 250, 50), 27)
	_social_button("GoogleButton", "Continuar com Google", "google", google_y)
	_social_button("FacebookButton", "Continuar com Facebook", "facebook", facebook_y)
	_button(_form, "GuestButton", "Entrar como visitante", Rect2(213, guest_y, 501, 69), "guest", 31, func(): _view_model.submit_guest())
	_label(_form, "GuestNote", "Você poderá vincular sua conta depois.", Rect2(181, guest_y + 75, 566, 50), 25, WHITE)

func _social_button(node_name: String, caption: String, icon: String, y: float) -> void:
	var button := _button(_form, node_name, "", Rect2(175, y, 578, 84), "social", 28, func(): _view_model.submit_social(icon), true)
	_image(button, "ProviderIcon", icon, Rect2(55, 15, 55, 55))
	_label(button, "ProviderText", caption, Rect2(135, 0, 410, 84), 32, WHITE, true)

func _submit_login() -> void:
	_view_model.submit_login(_field_text("Email"), _field_text("Password"))

func _preview_registration() -> void:
	_view_model.submit_registration(_field_text("PlayerName"), _field_text("Email"), _field_text("Password"), _field_text("ConfirmPassword"))

func _preview_recovery() -> void:
	_view_model.submit_recovery(_field_text("Email"))

func _notice(title: String, message: String) -> void:
	if _entering or is_instance_valid(_modal):
		return
	_focus_before_modal = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_focus_before_modal):
		_focus_before_modal.release_focus()
	_modal = Control.new()
	_modal.name = "PreviewDialog"
	_modal.size = DESIGN_SIZE
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_modal)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.76)
	_place(_modal, shade, "Shade", Rect2(Vector2.ZERO, DESIGN_SIZE))
	var panel := Panel.new()
	var style := _outline(Color("#d6b65d"), 3)
	style.bg_color = Color("#082a23")
	panel.add_theme_stylebox_override("panel", style)
	_place(_modal, panel, "DialogPanel", Rect2(145, 610, 638, 428))
	_label(panel, "DialogTitle", title, Rect2(22, 22, 594, 68), 32)
	var message_label := _label(panel, "DialogMessage", message, Rect2(38, 102, 562, 180), 26, WHITE, true)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close := _button(panel, "CloseDialog", "OK", Rect2(102, 300, 434, 90), "guest", 28, _close_notice)
	_modal.modulate.a = 0.0
	_modal.create_tween().tween_property(_modal, "modulate:a", 1.0, 0.15)
	close.focus_next = NodePath(".")
	close.focus_previous = NodePath(".")
	close.grab_focus()

func _close_notice() -> void:
	if _close_after_notice:
		_close_after_notice = false
		get_tree().quit()
		return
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
	if _scoped_enabled() and not bool(_auth_bootstrap.call("can_enter", _auth_bootstrap.call("active_account"))):
		return
	if _entering or is_instance_valid(_modal):
		return
	_entering = true
	var scene := load(MAIN_SCENE) as PackedScene
	if scene == null:
		_entering = false
		_notice("Não foi possível entrar", "Não foi possível carregar o jogo. Tente novamente.")
		return
	var focus := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focus):
		focus.release_focus()
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade := _canvas.create_tween()
	fade.tween_property(_canvas, "modulate:a", 0.0, 0.18)
	await fade.finished
	var result := get_tree().change_scene_to_packed(scene)
	if result != OK:
		_entering = false
		_canvas.modulate.a = 1.0
		_notice("Não foi possível entrar", "Não foi possível abrir o jogo. Tente novamente.")
