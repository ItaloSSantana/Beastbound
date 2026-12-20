extends Control
## Account management is a settings overlay; gameplay remains owned by AuthBootstrap.
signal close_requested
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Feedback = preload("res://scripts/ui/press_feedback.gd")
const VM = preload("res://scripts/auth/account_management_view_model.gd")
var _vm := VM.new()
var _feedback := Feedback.new()
var _body: VBoxContainer
var _notice: Label
var _status_panel: Panel
var _mode := "overview"
var _fields: Dictionary = {}
var _scroll: ScrollContainer
var _previous_focus: Control
var _close_button: Button

func configure(bootstrap: Node, profile: Node = null) -> void:
	_vm.configure(bootstrap, profile)

func _ready() -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_previous_focus):
		_previous_focus.release_focus()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	add_child(_feedback)
	_vm.message_requested.connect(_message)
	var shade := ColorRect.new()
	shade.color = Color("#09181b")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := Panel.new()
	frame.position = Vector2(28, 76)
	frame.size = Vector2(1024, 1768)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Royal.decorate(frame, 158, Royal.icon("person"))
	add_child(frame)
	var title := _label(frame, "GERENCIAR CONTA", Rect2(130, 10, 764, 92), 48, Type.GOLD_INK)
	Type.label(title, Type.FONT_DISPLAY, 48, Type.GOLD_INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := _label(frame, "Identidade e acesso local", Rect2(80, 110, 864, 42), 26, Type.SECONDARY)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var close := Button.new()
	_close_button = close
	close.name = "CloseAccountManagement"
	close.position = Vector2(909, 12)
	close.pressed.connect(_close)
	Royal.close_button(close)
	frame.add_child(close)
	_bind_feedback(close)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(62, 256)
	_scroll.size = Vector2(956, 1412)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	Royal.scroll_skin(_scroll)
	add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 22)
	_scroll.add_child(_body)
	_status_panel = Panel.new()
	_status_panel.position = Vector2(62, 1696)
	_status_panel.size = Vector2(956, 80)
	_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_panel.add_theme_stylebox_override("panel", Royal.surface(Royal.TILE, 20))
	add_child(_status_panel)
	_notice = _label(_status_panel, "", Rect2(18, 4, 920, 72), 23, Type.SECONDARY)
	_status_panel.hide()
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_render()
	close.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close.grab_focus()

func _label(parent: Control, value: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	Type.label(label, Type.FONT_BODY, font_size, color)
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label

func _bind_feedback(button: Button) -> void:
	button.button_down.connect(func():
		if not button.disabled:
			_feedback.press(button, "account")
	)
	button.button_up.connect(func(): _feedback.release(button, "account"))
	button.visibility_changed.connect(func():
		if not button.is_visible_in_tree():
			_feedback.cancel(button)
	)
	button.tree_exiting.connect(func(): _feedback.cancel(button))

func _action(caption: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 78)
	Royal.button(button, primary)
	button.add_theme_font_size_override("font_size", 28)
	_body.add_child(button)
	button.pressed.connect(action)
	_bind_feedback(button)
	return button

func _heading(value: String) -> void:
	var label := Label.new()
	label.text = value
	Type.label(label, Type.FONT_TITLE, 32, Type.GOLD_INK, true)
	_body.add_child(label)

func _line(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Type.label(label, Type.FONT_BODY, 27, Type.INK)
	_body.add_child(label)

func _field(key: String, hint: String, secret: bool = false) -> void:
	var caption := Label.new()
	caption.text = hint
	Type.label(caption, Type.FONT_BODY, 24, Type.SECONDARY)
	_body.add_child(caption)
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.secret = secret
	edit.custom_minimum_size = Vector2(0, 76)
	for state in ["normal", "focus"]:
		var style := Royal.surface(Royal.TILE, 20, Color("#d5ffc8") if state == "focus" else Color.WHITE)
		style.set_content_margin(SIDE_LEFT, 22)
		style.set_content_margin(SIDE_RIGHT, 22)
		edit.add_theme_stylebox_override(state, style)
	edit.add_theme_font_override("font", Type.FONT_BODY)
	edit.add_theme_font_size_override("font_size", 28)
	_body.add_child(edit)
	_fields[key] = edit

func _value(key: String) -> String:
	var edit := _fields.get(key) as LineEdit
	return edit.text if is_instance_valid(edit) else ""

func _render() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_fields.clear()
	_scroll.scroll_vertical = 0
	var account := _vm.snapshot()
	var caps := _vm.capabilities()
	if _mode == "overview":
		_heading("DADOS DA CONTA")
		if account.is_empty():
			_line("Gerenciamento indisponível nesta sessão. Inicie o modo de autenticação local para acessar uma conta.")
			_bind_focus_cycle()
			return
		var kind := str(account.get("kind", ""))
		_identity_card(account, kind)
		_heading("ACESSO")
		if caps.get("link", false):
			_action("Vincular conta", func(): _go("link"), true)
		if caps.get("password", false):
			_action("Alterar senha", func(): _go("password"))
			_action("Recuperação de senha", func(): _go("recovery"))
		if caps.get("switch", false):
			_action("Trocar conta", func(): _go("switch"))
			_action("Sair da conta", func(): _go("logout"))
		else:
			_line("Vincule a conta de visitante antes de sair para manter o acesso ao progresso.")
		_action("Excluir conta", func(): _go("delete"))
	else:
		match _mode:
			"link":
				_heading("VINCULAR VISITANTE")
				_line("O identificador e o progresso atuais serão mantidos. Um e-mail já cadastrado não recebe este progresso.")
				_field("name", "Nome do jogador")
				_field("email", "E-mail")
				_field("password", "Nova senha (mínimo 8 caracteres)", true)
				_field("confirm", "Confirme a senha", true)
				_action("Vincular conta", _submit_link, true)
			"password":
				_heading("ALTERAR SENHA")
				_field("old", "Senha atual", true)
				_field("password", "Nova senha", true)
				_field("confirm", "Confirme a nova senha", true)
				_action("Alterar senha", _submit_password, true)
			"recovery":
				_heading("RECUPERAÇÃO DE SENHA")
				_line("A recuperação local é simulada. Nenhum e-mail será enviado e a senha não será alterada.")
				_action("Simular solicitação", _recover, true)
			"switch", "logout":
				_heading("TROCAR CONTA" if _mode == "switch" else "SAIR DA CONTA")
				_line("O progresso será salvo antes de voltar ao login. " + ("Entre na outra conta na tela seguinte." if _mode == "switch" else "Você poderá entrar novamente com a mesma conta."))
				_action("Confirmar", _leave, true)
			"delete":
				_heading("EXCLUIR CONTA")
				_line("Esta operação remove a conta local e seu progresso neste dispositivo. Digite EXCLUIR para confirmar.")
				_field("confirmation", "EXCLUIR")
				if _vm.capabilities().get("password", false):
					_field("password", "Senha atual", true)
				_action("Excluir definitivamente", _delete, true)
		_action("Cancelar", func(): _go("overview"))
	_bind_focus_cycle()

func _bind_focus_cycle() -> void:
	var controls: Array[Control] = [_close_button]
	for child in _body.get_children():
		if child is Button or child is LineEdit:
			controls.append(child as Control)
	for index in range(controls.size()):
		var current := controls[index]
		var next := controls[(index + 1) % controls.size()]
		var previous := controls[(index + controls.size() - 1) % controls.size()]
		current.focus_next = current.get_path_to(next)
		current.focus_previous = current.get_path_to(previous)
		current.focus_neighbor_bottom = current.get_path_to(next)
		current.focus_neighbor_right = current.get_path_to(next)
		current.focus_neighbor_top = current.get_path_to(previous)
		current.focus_neighbor_left = current.get_path_to(previous)

func _identity_card(account: Dictionary, kind: String) -> void:
	var card := PanelContainer.new()
	Royal.card(card)
	_body.add_child(card)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	card.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)
	var values := [
		"Jogador  ·  " + _vm.player_name(),
		"Identificador  ·  " + str(account.get("id", "—")),
		"E-mail  ·  " + (str(account["email"]) if not str(account.get("email", "")).is_empty() else "Não informado"),
		"Tipo  ·  " + str({"guest": "Visitante", "registered": "Registrada", "social": "Social local"}.get(kind, kind)),
		"Vinculação  ·  " + ("Não vinculada" if kind == "guest" else "Vinculada")
	]
	for value in values:
		var label := Label.new()
		label.text = value
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Type.label(label, Type.FONT_BODY, 27, Type.INK)
		content.add_child(label)

func _go(mode: String) -> void:
	_mode = mode
	_notice.text = ""
	_status_panel.hide()
	_render()

func _message(message: String, error: bool) -> void:
	_notice.text = message
	_status_panel.show()
	_notice.add_theme_color_override("font_color", Color("#ffb5a3") if error else Type.GOLD_INK)

func _submit_link() -> void:
	if _value("password") != _value("confirm"):
		_message("As senhas não coincidem.", true)
	elif _vm.link(_value("email"), _value("password"), _value("name")):
		_mode = "overview"
		_render()

func _submit_password() -> void:
	if _value("password") != _value("confirm"):
		_message("As senhas não coincidem.", true)
	elif _vm.change_password(_value("old"), _value("password")):
		_mode = "overview"
		_render()

func _recover() -> void:
	if _vm.recover():
		_mode = "overview"
		_render()

func _leave() -> void:
	_vm.leave()

func _delete() -> void:
	_vm.delete_account(_value("confirmation"), _value("password"))

func _close() -> void:
	if is_instance_valid(_previous_focus):
		_previous_focus.grab_focus()
	close_requested.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_visible_in_tree():
		if _mode != "overview":
			_go("overview")
		else:
			_close()
		get_viewport().set_input_as_handled()
