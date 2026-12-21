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
	"field": preload("res://ui/emerald/auth/variants/field_dark.svg"),
	"glow": preload("res://ui/auth/native/glow.png"),
	"google": preload("res://ui/auth/native/google.png"),
	"guest": preload("res://ui/emerald/auth/guest_button.png"),
	"lock": preload("res://ui/auth/native/lock.png"),
	"mail": preload("res://ui/auth/native/mail.png"),
	"primary": preload("res://ui/emerald/auth/primary_button_simple.png"),
	"social": preload("res://ui/emerald/auth/social_button.png"),
	"tab": preload("res://ui/emerald/auth/tab.png"),
	"secondary": preload("res://ui/emerald/auth/secondary_button.png"),
	"divider": preload("res://ui/emerald/auth/divider.png"),
	"user": preload("res://ui/auth/native/user.png"),
}
const TOP_LIGHT := preload("res://scripts/auth/auth_top_light.gdshader")
const ROYAL_MARBLE := preload("res://ui/emerald/auth/field.png")
const ROYAL_INNER_DIAMOND := preload("res://ui/emerald/auth/variants/inner_gold_diamond.svg")
const ROYAL_PRIMARY := preload("res://ui/emerald/auth/variants/primary_thin_frame.svg")
const ROYAL_INACTIVE_TAB := preload("res://ui/emerald/auth/variants/tab_inactive_chamfer.svg")
const ROYAL_ACTIVE_TAB := preload("res://ui/emerald/auth/variants/tab_active_chamfer.svg")
const ROYAL_SOCIAL := preload("res://ui/emerald/auth/variants/social_cut.svg")
const ROYAL_GUEST := preload("res://ui/emerald/auth/variants/guest_field_gold.svg")
const ROYAL_MUTED := Color("#a9beb3")
const ROYAL_TEXT := Color("#fff3c5")
const LOGIN_LEAVES_LEFT := preload("res://ui/emerald/auth/variants/login_leaves_left.png")
const LOGIN_LEAVES_RIGHT := preload("res://ui/emerald/auth/variants/login_leaves_right.png")
const ROYAL_BUTTONS := ["LoginTab", "RegisterTab", "EnterButton", "CreateAccount", "GoogleButton", "FacebookButton", "GuestButton"]
const PressFeedback = preload("res://scripts/ui/press_feedback.gd")
const ButtonFeedback = preload("res://scripts/auth/auth_button_feedback.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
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
var _fields: Dictionary = {}
var _entering := false
var _transition: Tween
var _keyboard_shift := 0.0
var _glow: TextureRect
var _focus_before_modal: Control
var _press_feedback := PressFeedback.new()

func _ready() -> void:
	add_child(_press_feedback)
	_view_model.mode_changed.connect(func(_mode: String): _rebuild_form(true))
	_view_model.notice_requested.connect(_notice)
	_view_model.entry_requested.connect(_on_entry_requested)
	_auth_bootstrap = get_node_or_null("/root/AuthBootstrap")
	if _scoped_enabled():
		_view_model.configure(_auth_bootstrap.get("auth") if bool(_auth_bootstrap.get("login_available")) else null, false)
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
	_enter_tab = _button(_canvas, "LoginTab", "ENTRAR", Rect2(169, 414, 289.5, 64), "tab", 32, func(): _set_mode("login"))
	_register_tab = _button(_canvas, "RegisterTab", "REGISTRAR", Rect2(470.5, 414, 289.5, 64), "tab", 32, func(): _set_mode("register"))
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
	var keyboard_height := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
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
	if ART_TEXTURES.size() != 16:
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
		var skin: StyleBox = StyleBoxEmpty.new()
		if not key.is_empty():
			var texture_style := _style(key)
			if state == "disabled":
				texture_style.modulate_color = Color(0.58, 0.61, 0.58)
			skin = texture_style
		button.add_theme_stylebox_override(state, skin)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new() if not key.is_empty() else _outline(Color(0.72, 1.0, 0.78, 0.72)))

func _button(parent: Control, node_name: String, value: String, rect: Rect2, key: String, font_size: int, action: Callable, body: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	if not key.is_empty() and node_name not in ROYAL_BUTTONS:
		var art_size := _texture(key).get_size()
		rect.size.y = rect.size.x * art_size.y / art_size.x
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Type.FONT_BODY if body else Type.FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, WHITE if body else GOLD)
	button.add_theme_color_override("font_outline_color", Color(0.0, 0.07, 0.04, 0.85))
	button.add_theme_constant_override("outline_size", 2)
	_button_skin(button, key)
	_place(parent, button, node_name, rect)
	# Keep the native Button's event rectangle fixed. Only its presentation
	# child scales, with the original art below native text and icons.
	button.self_modulate.a = 0.0
	var visual := Control.new()
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(button, visual, "Visual", Rect2(Vector2.ZERO, button.size))
	var effect: ShaderMaterial
	if node_name == "EnterButton":
		_login_leaves(visual, LOGIN_LEAVES_LEFT, Rect2(-58, -19, 88, 150), false)
		_login_leaves(visual, LOGIN_LEAVES_RIGHT, Rect2(button.size.x - 30, -19, 88, 150), true)
	if not key.is_empty():
		var surface := _image(visual, "TopLight", key, Rect2(Vector2.ZERO, button.size))
		if node_name in ROYAL_BUTTONS:
			match node_name:
				"EnterButton", "CreateAccount":
					surface.texture = ROYAL_PRIMARY
				"GoogleButton", "FacebookButton":
					surface.texture = ROYAL_SOCIAL
				"GuestButton":
					surface.texture = ROYAL_GUEST
				_:
					surface.texture = ROYAL_INACTIVE_TAB
		effect = _set_up_light(surface)
		if node_name in ROYAL_BUTTONS:
			effect.set_shader_parameter("royal_surface", true)
			effect.set_shader_parameter("royal_gem", node_name in ["EnterButton", "CreateAccount"])
			effect.set_shader_parameter("royal_marble", ROYAL_MARBLE)
			effect.set_shader_parameter("royal_detail", 0.48 if node_name in ["EnterButton", "CreateAccount"] else 0.32)
			_add_royal_inner_diamonds(visual)
	else:
		var focus := Panel.new()
		focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus.add_theme_stylebox_override("panel", button.get_theme_stylebox("focus"))
		_place(visual, focus, "Focus", Rect2(Vector2.ZERO, button.size))
		focus.hide()
		button.focus_entered.connect(focus.show)
		button.focus_exited.connect(focus.hide)
	if not value.is_empty():
		var caption := Label.new()
		caption.text = value
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.add_theme_font_override("font", button.get_theme_font("font"))
		caption.add_theme_font_size_override("font_size", font_size)
		caption.add_theme_color_override("font_color", ROYAL_TEXT if node_name in ROYAL_BUTTONS else (WHITE if body else GOLD))
		caption.add_theme_color_override("font_outline_color", Color(0.0, 0.07, 0.04, 0.85))
		caption.add_theme_constant_override("outline_size", 2)
		_place(visual, caption, "Caption", Rect2(Vector2.ZERO, button.size))
	var driver := ButtonFeedback.new()
	driver.name = "Interaction"
	button.add_child(driver)
	driver.configure(button, visual, effect, _press_feedback, key)
	button.pressed.connect(func():
		if driver.allows_activation():
			action.call())
	return button

func _add_royal_inner_diamonds(visual: Control) -> void:
	var height := visual.size.y * 0.23
	var width := height * 0.75
	var inset := visual.size.y * 0.23
	for side in [0, 1]:
		var diamond := TextureRect.new()
		diamond.texture = ROYAL_INNER_DIAMOND
		diamond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		diamond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diamond.modulate.a = 0.84
		var center_x := inset if side == 0 else visual.size.x - inset
		_place(visual, diamond, "InnerDiamondLeft" if side == 0 else "InnerDiamondRight", Rect2(center_x - width * 0.5, (visual.size.y - height) * 0.5, width, height))

func _login_leaves(parent: Control, texture: Texture2D, bounds: Rect2, flip: bool) -> void:
	var leaves := TextureRect.new()
	leaves.texture = texture
	leaves.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	leaves.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	leaves.flip_h = flip
	leaves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(parent, leaves, "LeavesRight" if flip else "LeavesLeft", bounds)

func _set_up_light(control: Control) -> ShaderMaterial:
	var effect := ShaderMaterial.new()
	effect.shader = TOP_LIGHT
	effect.set_shader_parameter("strength", 0.0)
	effect.set_shader_parameter("hover_amount", 0.0)
	effect.set_shader_parameter("pressed_amount", 0.0)
	effect.set_shader_parameter("ripple_progress", 1.0)
	effect.set_shader_parameter("sweep_progress", 1.0)
	effect.set_shader_parameter("sweep_amount", 0.0)
	effect.set_shader_parameter("aspect", control.size.x / maxf(1.0, control.size.y))
	control.material = effect
	return effect

func _animate_light(control: Control, effect: ShaderMaterial, strength: float) -> void:
	var previous := control.get_meta("light_tween", null) as Tween if control.has_meta("light_tween") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var tween := Design.motion(control)
	control.set_meta("light_tween", tween)
	var current := float(effect.get_shader_parameter("strength"))
	var apply_strength := func(value: float): effect.set_shader_parameter("strength", value)
	tween.tween_method(apply_strength, current, strength, 0.15 if strength > 0.0 else 0.18).set_trans(Tween.TRANS_SINE)

func _link(parent: Control, node_name: String, value: String, rect: Rect2, action: Callable, font_size: int = 25) -> Button:
	var button := _button(parent, node_name, value, rect, "", font_size, action)
	button.add_theme_font_override("font", SERIF)
	var visual := button.get_node("Visual") as Control
	var caption := visual.get_node("Caption") as Label
	caption.add_theme_font_override("font", SERIF)
	var underline := ColorRect.new()
	underline.name = "Underline"
	underline.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.8)
	underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_width := SERIF.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_place(visual, underline, "Underline", Rect2((rect.size.x - text_width) * 0.5, rect.size.y * 0.5 + float(font_size) * 0.55, text_width, 1.5))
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
	if bool(_auth_bootstrap.call("activate_authenticated_account", account)):
		_open_game()
	else:
		_notice("Acesso indisponível", "Não foi possível preparar os dados da conta. Confira o armazenamento e tente novamente.")

func _update_tab_art(tab: Button, selected: bool) -> void:
	var surface := tab.get_node("Visual/TopLight") as TextureRect
	var caption := tab.get_node("Visual/Caption") as Label
	surface.texture = ROYAL_ACTIVE_TAB if selected else ROYAL_INACTIVE_TAB
	var effect := surface.material as ShaderMaterial
	effect.set_shader_parameter("inactive_tab", not selected)
	caption.add_theme_color_override("font_color", ROYAL_TEXT if selected else ROYAL_MUTED)
	tab.get_node("Interaction").set_selected(selected)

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
	_update_tab_art(_enter_tab, _view_model.mode != "register")
	_update_tab_art(_register_tab, _view_model.mode == "register")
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
	# Use the same Royal SVG and aspect-preserving shader as the social buttons.
	var frame := _image(holder, "Frame", "field", Rect2(Vector2.ZERO, rect.size))
	var effect := _set_up_light(frame)
	effect.set_shader_parameter("royal_surface", true)
	if not icon.is_empty():
		_image(holder, "Icon", icon, Rect2(45, (height - 36) * 0.5, 38, 36))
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
	_place(holder, input, node_name, Rect2(105, 5, 376 if password else 416, height - 10))
	input.focus_entered.connect(func(): _animate_light(frame, effect, 0.62))
	input.focus_exited.connect(func(): _animate_light(frame, effect, 0.0))
	var reset_focus_light := func(): _animate_light(frame, effect, 0.0)
	get_tree().root.focus_exited.connect(reset_focus_light)
	frame.tree_exiting.connect(func():
		get_tree().root.focus_exited.disconnect(reset_focus_light))
	_fields[node_name] = input
	if password:
		var toggle := _button(holder, "ShowPassword", "", Rect2(482, 5, 63, height - 10), "", 24, func(): _toggle_secret(input))
		var eye := _image(toggle.get_node("Visual") as Control, "Eye", "eye_off", Rect2(13, (height - 10 - 32) * 0.5, 37, 32))
		input.set_meta("eye", eye)
		toggle.tooltip_text = "Mostrar ou ocultar senha"
	return input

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
	_button(_form, "EnterButton", "ENTRAR", Rect2(189, 755, 550, 112), "primary", 43, _submit_login)
	_link(_form, "ForgotPassword", "Esqueci minha senha", Rect2(300, 877, 328, 46), func(): _set_mode("recovery"), 28)
	_social_and_guest(930, 997, 1094, 1212)

func _build_register() -> void:
	_field("PlayerName", "Nome de jogador", "user", 503, 70)
	_field("Email", "E-mail", "mail", 591, 70)
	_field("Password", "Senha", "lock", 679, 70, true)
	var confirm := _field("ConfirmPassword", "Confirmar senha", "lock", 767, 70, true)
	confirm.text_submitted.connect(func(_value: String): _preview_registration())
	_button(_form, "CreateAccount", "CRIAR CONTA", Rect2(169, 855, 591, 104), "primary", 36, _preview_registration)
	_social_and_guest(971, 1022, 1112, 1212)

func _build_recovery() -> void:
	_label(_form, "RecoveryTitle", "RECUPERAR SENHA", Rect2(169, 522, 591, 72), 36)
	var explanation := _label(_form, "RecoveryDescription", "Informe seu e-mail para recuperar o acesso à conta.", Rect2(187, 610, 554, 96), 27, WHITE, true)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var email := _field("Email", "E-mail", "mail", 738)
	email.text_submitted.connect(func(_value: String): _preview_recovery())
	_button(_form, "SendRecovery", "RECUPERAR SENHA", Rect2(199, 839, 530, 0), "secondary", 30, _preview_recovery)
	_link(_form, "BackToLogin", "Voltar para entrar", Rect2(220, 992, 488, 70), func(): _set_mode("login"), 28)
	_label(_form, "RecoveryNote", "Interface de demonstração • nenhum e-mail será enviado.", Rect2(185, 1100, 558, 100), 25, MUTED, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _social_and_guest(divider_y: float, google_y: float, facebook_y: float, guest_y: float) -> void:
	var divider := _texture("divider")
	var source_size := divider.get_size()
	for side in [0, 1]:
		var end_piece := AtlasTexture.new()
		end_piece.atlas = divider
		var end_width := floorf(source_size.x * 0.26)
		end_piece.region = Rect2(0.0 if side == 0 else source_size.x - end_width, 105, end_width, 105)
		end_piece.filter_clip = true
		var line := TextureRect.new()
		line.texture = end_piece
		line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		line.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(_form, line, "Divider" + str(side), Rect2(175 if side == 0 else 590, divider_y + 8, 160, 34))
	_label(_form, "SocialCaption", "ou continue com", Rect2(339, divider_y, 250, 50), 27)
	_social_button("GoogleButton", "Continuar com Google", "google", google_y)
	_social_button("FacebookButton", "Continuar com Facebook", "facebook", facebook_y)
	_button(_form, "GuestButton", "Entrar como visitante", Rect2(222, guest_y, 484, 88), "guest", 30, func(): _view_model.submit_guest())
	_label(_form, "GuestNote", "Você poderá vincular sua conta depois.", Rect2(181, guest_y + 96, 566, 50), 25, WHITE)

func _social_button(node_name: String, caption: String, icon: String, y: float) -> void:
	var button := _button(_form, node_name, "", Rect2(169, y, 591, 84), "social", 28, func(): _view_model.submit_social(icon), true)
	var visual := button.get_node("Visual") as Control
	# Center the icon and measured caption as one group.
	var text_width := ceilf(SERIF.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x) + 4.0
	const ICON_SIZE := 44.0
	const ICON_GAP := 14.0
	var group_width := ICON_SIZE + ICON_GAP + text_width
	var left := (button.size.x - group_width) * 0.5
	var provider_icon := _image(visual, "ProviderIcon", icon, Rect2(left, (button.size.y - ICON_SIZE) * 0.5, ICON_SIZE, ICON_SIZE))
	provider_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_label(visual, "ProviderText", caption, Rect2(left + ICON_SIZE + ICON_GAP, 0, text_width, button.size.y), 27, ROYAL_TEXT)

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
	var close := _button(panel, "CloseDialog", "OK", Rect2(125, 300, 388, 0), "secondary", 28, _close_notice)
	_modal.modulate.a = 0.0
	_modal.create_tween().tween_property(_modal, "modulate:a", 1.0, 0.15)
	close.focus_next = NodePath(".")
	close.focus_previous = NodePath(".")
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
