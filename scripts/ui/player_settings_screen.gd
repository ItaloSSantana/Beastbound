extends Control

signal back_requested

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Art = preload("res://scripts/profile/profile_reference_art.gd")

var _manager: Node
var _volume_slider: HSlider
var _volume_value: Label
var _fps_selector: OptionButton
var _live_stats_toggle: CheckBox
var _status: Label
var _save_timer: Timer
var _restore_path := ""
var _file_dialog: FileDialog
var _restore_confirm: ConfirmationDialog

func _ready() -> void:
	_manager = get_node_or_null("/root/SettingsManager")
	_build()
	if _manager != null:
		_manager.settings_changed.connect(_sync_from_manager)
		_manager.operation_message.connect(_on_operation_message)
		_sync_from_manager(_manager.call("get_settings"))

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.name = "SettingsBackdrop"
	shade.color = Color("#09181b")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := Panel.new()
	frame.name = "SettingsFrame"
	frame.position = Vector2(28, 76)
	frame.size = Vector2(1024, 1768)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.secondary_header(frame, "gear", Royal.icon("gear"), 158)
	add_child(frame)
	var back := Button.new()
	back.name = "CloseSettings"
	back.text = "×"
	back.position = Vector2(909, 12)
	back.size = Vector2(92, 92)
	back.pressed.connect(func() -> void: back_requested.emit())
	Royal.close_button(back)
	Art.close_button(back)
	frame.add_child(back)
	var title := Emerald.label(frame, "CONFIGURAÇÕES", Art.secondary_title_rect(), 48, Type.GOLD_INK)
	Type.label(title, Type.FONT_DISPLAY, 52, Type.GOLD_INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.clip_text = true
	Type.fit_width(title, title.size.x - 16.0, 52, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := Emerald.label(frame, "Personalize sua jornada", Rect2(40, 112, 944, 42), 26, Type.SECONDARY)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.position = Vector2(62, 256)
	scroll.size = Vector2(956, 1412)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	Royal.scroll_skin(scroll)
	var column := VBoxContainer.new()
	column.name = "SettingsSections"
	column.custom_minimum_size = Vector2.ZERO
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)
	scroll.add_child(column)
	_build_audio_section(column)
	_build_performance_section(column)
	_build_data_section(column)
	_build_account_section(column)
	_status = Emerald.label(self, "", Rect2(36, 1738, 1008, 48), 22, Type.SECONDARY)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var footer_panel := Panel.new()
	footer_panel.name = "SettingsStatusPanel"
	footer_panel.add_theme_stylebox_override("panel", Royal.surface(Royal.TILE, 20.0))
	Art.panel(footer_panel, "stat_tile", 15.0)
	footer_panel.position = Vector2(62, 1696)
	footer_panel.size = Vector2(956, 80)
	footer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer_panel)
	_status.position = Vector2(78, 1704)
	_status.size = Vector2(924, 64)
	_status.z_index = 2
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.35
	_save_timer.timeout.connect(_save_pending_volume)
	add_child(_save_timer)
	_setup_file_dialogs()

func _build_account_section(parent: VBoxContainer) -> void:
	var bootstrap := get_node_or_null("/root/AuthBootstrap")
	if bootstrap == null or not bool(bootstrap.get("enabled")) or bootstrap.call("active_account").is_empty():
		return
	var live_switch := bool(bootstrap.call("live_switch_enabled"))
	var panel := _section(parent, "CONTA", "Sessão local de desenvolvimento. Sair retorna ao login." if live_switch else "Sessão local de desenvolvimento. Sair encerra o jogo com segurança.")
	var logout_button := _button("Sair da conta", false)
	logout_button.pressed.connect(func():
		if _manager != null and not bool(_manager.call("save_settings")):
			_status.text = str(_manager.get("last_error"))
			return
		if is_instance_valid(_save_timer):
			_save_timer.stop()
		var method := "request_logout_to_login" if live_switch else "logout_and_close"
		if not bool(bootstrap.call(method)):
			_status.text = "Não foi possível encerrar a sessão com segurança."
	)
	panel.add_child(logout_button)

func _build_audio_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "ÁUDIO", "Volume geral atua no barramento Master do Godot.")
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 90
	panel.add_child(row)
	var label := _label("Volume geral", 28, Design.TEXT)
	label.custom_minimum_size.x = 265
	row.add_child(label)
	_volume_slider = HSlider.new()
	_volume_slider.name = "MasterVolume"
	_volume_slider.min_value = 0
	_volume_slider.max_value = 100
	_volume_slider.step = 1
	_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_slider.value_changed.connect(_on_volume_changed)
	row.add_child(_volume_slider)
	_volume_value = _label("80%", 26, Type.GOLD_INK)
	_volume_value.custom_minimum_size.x = 90
	_volume_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_volume_value)
	var buses: Array = _manager.call("get_available_audio_buses") if _manager != null else ["Master"]
	var music_available := buses.has("Music")
	var sfx_available := buses.has("SFX") or buses.has("Effects")
	var note := _label("Música e efeitos: indisponíveis (o projeto não possui barramentos separados).", 21, Type.SECONDARY)
	if music_available and sfx_available:
		note.text = "Buses de música e efeitos encontrados; controles específicos podem ser adicionados quando o jogo os utilizar."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)

func _on_live_stats_toggled(enabled: bool) -> void:
	if _manager == null:
		return
	if bool(_manager.call("set_combat_live_stats_enabled", enabled)):
		_status.text = "Preferência de estatísticas de combate salva."
	else:
		_status.text = str(_manager.get("last_error"))

func _build_performance_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "DESEMPENHO", "O limite modifica Engine.max_fps durante a execução.")
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 80
	var label := _label("Limite de quadros por segundo", 27, Design.TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_fps_selector = OptionButton.new()
	_fps_selector.name = "FpsLimit"
	for fps in [30, 60, 90, 120, 0]:
		_fps_selector.add_item("Sem limite" if fps == 0 else "%d FPS" % fps, int(fps))
	_fps_selector.item_selected.connect(_on_fps_selected)
	_fps_selector.custom_minimum_size = Vector2(280, 62)
	Art.secondary_button(_fps_selector)
	_fps_selector.add_theme_font_size_override("font_size", 26)
	row.add_child(_fps_selector)
	panel.add_child(row)
	var note := _label("Intensidade de efeitos, partículas e tremor ficam fora desta tela enquanto não houver controles globais funcionais correspondentes.", 21, Type.SECONDARY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)
	_live_stats_toggle = CheckBox.new()
	_live_stats_toggle.name = "CombatLiveStats"
	_live_stats_toggle.text = "Mostrar resumo compacto de combate ao vivo"
	_live_stats_toggle.custom_minimum_size.y = 66
	_live_stats_toggle.add_theme_font_override("font", Type.FONT_BODY)
	_live_stats_toggle.add_theme_font_size_override("font_size", 24)
	_live_stats_toggle.add_theme_color_override("font_color", Design.TEXT)
	_live_stats_toggle.toggled.connect(_on_live_stats_toggled)
	panel.add_child(_live_stats_toggle)

func _build_data_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "DADOS E BACKUPS", "Exporta arquivos locais do jogo em um arquivo .bbbackup validado.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var export_button := _button("Exportar backup", true)
	export_button.pressed.connect(_open_export_dialog)
	row.add_child(export_button)
	var import_button := _button("Importar backup", false)
	import_button.pressed.connect(_open_import_dialog)
	row.add_child(import_button)
	panel.add_child(row)
	var warning := _label("A restauração cria um backup de segurança antes de substituir os dados. Após restaurar, reinicie o jogo para recarregar os sistemas ativos.", 21, Type.SECONDARY)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(warning)
	var details := _label("Versão das configurações: 1  ·  Save coordenado pelo SaveManager", 19, Design.MUTED)
	panel.add_child(details)

func _section(parent: VBoxContainer, heading: String, caption: String) -> VBoxContainer:
	var container := VBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_theme_constant_override("separation", 12)
	parent.add_child(container)
	var panel := PanelContainer.new()
	Art.secondary_card(panel)
	container.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	margin.add_child(inner)
	var title := _label(heading, 31, Type.GOLD_INK)
	Type.label(title, Type.FONT_TITLE, 31, Type.GOLD_INK, true)
	inner.add_child(title)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	inner.add_child(body)
	var caption_label := _label(caption, 20, Type.SECONDARY)
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(caption_label)
	return body

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Type.FONT_BODY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = size + 16
	return label

func _button(text_value: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(390, 72)
	Art.secondary_button(button, primary)
	button.add_theme_font_size_override("font_size", 28)
	return button

func _on_volume_changed(value: float) -> void:
	if _manager == null:
		return
	_manager.call("preview_master_volume", value / 100.0)
	_volume_value.text = "%d%%" % roundi(value)
	_save_timer.start()

func _save_pending_volume() -> void:
	if _manager != null and not bool(_manager.call("save_settings")):
		_status.text = str(_manager.get("last_error"))

func _on_fps_selected(index: int) -> void:
	if _manager == null:
		return
	var fps := int(_fps_selector.get_item_id(index))
	if bool(_manager.call("set_fps_limit", fps)):
		_status.text = "Limite de quadros atualizado e salvo."
	else:
		_status.text = str(_manager.get("last_error"))

func _sync_from_manager(value: Dictionary) -> void:
	if not is_instance_valid(_volume_slider) or not is_instance_valid(_fps_selector):
		return
	_volume_slider.set_value_no_signal(roundi(float(value.get("master_volume", 0.8)) * 100.0))
	_volume_value.text = "%d%%" % roundi(_volume_slider.value)
	var selected := _fps_selector.get_item_index(int(value.get("fps_limit", 60)))
	if selected >= 0:
		_fps_selector.select(selected)
	if is_instance_valid(_live_stats_toggle):
		_live_stats_toggle.set_pressed_no_signal(bool(value.get("combat_live_stats_enabled", false)))

func _on_operation_message(message: String, is_error: bool) -> void:
	if not is_instance_valid(_status):
		return
	_status.text = message
	_status.add_theme_color_override("font_color", Design.DESTRUCTIVE_TEXT if is_error else Design.SUCCESS_TEXT)

func _open_export_dialog() -> void:
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_file_dialog.current_file = "beastbound_backup.bbbackup"
	_file_dialog.popup_centered_ratio(0.8)

func _open_import_dialog() -> void:
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.current_file = ""
	_file_dialog.popup_centered_ratio(0.8)

func _setup_file_dialogs() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_USERDATA
	_file_dialog.current_dir = "user://"
	_file_dialog.add_filter("*.bbbackup ; Backup do Beastbound")
	_file_dialog.file_selected.connect(_on_backup_path_selected)
	add_child(_file_dialog)
	_restore_confirm = ConfirmationDialog.new()
	_restore_confirm.title = "Restaurar backup"
	_restore_confirm.dialog_text = "Os dados atuais serão substituídos após criar um backup de segurança. Continuar?"
	_restore_confirm.confirmed.connect(_confirm_restore)
	add_child(_restore_confirm)

func _on_backup_path_selected(path: String) -> void:
	if _manager == null:
		return
	if path.get_extension().to_lower() != "bbbackup":
		path += ".bbbackup"
	if _file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var result: Dictionary = _manager.call("export_backup", path)
		_on_operation_message("Backup exportado: %s" % path if bool(result.get("ok", false)) else str(result.get("error", "Falha no backup.")), not bool(result.get("ok", false)))
	else:
		_restore_path = path
		_restore_confirm.popup_centered(Vector2i(760, 320))

func _confirm_restore() -> void:
	if _manager == null:
		return
	var result: Dictionary = _manager.call("import_backup", _restore_path)
	_on_operation_message("Backup restaurado. Reinicie o jogo para recarregar os dados." if bool(result.get("ok", false)) else str(result.get("error", "Falha na restauração.")), not bool(result.get("ok", false)))
