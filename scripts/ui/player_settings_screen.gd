extends Control

signal back_requested

const Design = preload("res://scripts/ui/modern_design.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Services = preload("res://scripts/core/service_access.gd")
const FigmaUI = preload("res://scripts/ui/figma_adventure_ui.gd")
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")

const ViewModel = preload("res://scripts/settings/settings_view_model.gd")
var _vm := ViewModel.new()
var _volume_slider: HSlider
var _volume_value: Label
var _fps_selector: OptionButton
var _live_stats_toggle: CheckButton
var _status: Label
var _save_timer: Timer
var _restore_path := ""
var _file_dialog: FileDialog
var _restore_confirm: ConfirmationDialog

func _ready() -> void:
	_vm.configure(Services.resolve(self, &"SettingsManager"))
	_build()
	_vm.state_changed.connect(_sync_from_manager)
	_vm.message_requested.connect(_on_operation_message)
	_sync_from_manager(_vm.snapshot())

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.name = "SettingsBackdrop"
	shade.color = Color("#081E28")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := Control.new()
	frame.name = "SettingsFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(frame)
	var layout := FigmaUI.metrics(get_viewport_rect().size)
	frame.position = Vector2(layout.x, 0)
	frame.scale = Vector2(layout.y, layout.y * FigmaUI.VERTICAL_RATIO)
	frame.size = Vector2(390, 884.5)
	var title_card := PanelContainer.new()
	title_card.name = "SettingsTitle"
	title_card.position = Vector2(14, 14)
	title_card.size = Vector2(362, 60)
	title_card.add_theme_stylebox_override("panel", FigmaSkin.compact_surface("panel"))
	frame.add_child(title_card)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_card.add_child(title_row)
	var gear := TextureRect.new()
	gear.custom_minimum_size = Vector2(34, 34)
	gear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gear.texture = FigmaSkin.icon("gear", Royal.icon("gear"))
	title_row.add_child(gear)
	var title_copy := VBoxContainer.new()
	title_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_copy.add_theme_constant_override("separation", 0)
	title_row.add_child(title_copy)
	var title := _label("Configurações", 16, Type.GOLD_INK)
	title_copy.add_child(title)
	var subtitle := _label("Personalize sua jornada", 10, Type.SECONDARY)
	subtitle.custom_minimum_size.y = 0
	title_copy.add_child(subtitle)
	var back := Button.new()
	back.name = "CloseSettings"
	back.text = "×"
	back.custom_minimum_size = Vector2(36, 36)
	FigmaSkin.apply_compact_button(back)
	back.text = ""
	back.add_theme_stylebox_override("normal", FigmaSkin.compact_surface("tile"))
	back.add_theme_stylebox_override("hover", FigmaSkin.compact_surface("tile"))
	var close_icon := TextureRect.new()
	close_icon.name = "SettingsCloseIcon"
	close_icon.texture = FigmaSkin.icon("close", Royal.icon("close"))
	close_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	close_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	close_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_icon.position = Vector2(10, 10)
	close_icon.size = Vector2(16, 16)
	back.add_child(close_icon)
	back.add_theme_font_size_override("font_size", 22)
	back.pressed.connect(func() -> void: back_requested.emit())
	title_row.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.position = Vector2(14, 84)
	scroll.size = Vector2(362, 782)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(scroll)
	Royal.scroll_skin(scroll)
	var column := VBoxContainer.new()
	column.name = "SettingsSections"
	column.custom_minimum_size = Vector2(362, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)
	_status = _label("", 10, Type.SECONDARY)
	_status.name = "SettingsStatus"
	_status.custom_minimum_size.y = 0
	_build_audio_section(column)
	_build_performance_section(column)
	_build_data_section(column)
	_build_account_section(column)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.35
	_save_timer.timeout.connect(_save_pending_volume)
	add_child(_save_timer)
	_setup_file_dialogs()

func _build_account_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "CONTA", "Identidade e acesso à conta local.")
	var manage := _button("Gerenciar conta", false)
	manage.pressed.connect(_open_account_management)
	panel.add_child(manage)

func _open_account_management() -> void:
	if is_instance_valid(get_node_or_null("AccountManagement")):
		return
	if is_instance_valid(_save_timer) and _save_timer.time_left > 0.0:
		_save_timer.stop()
		if not _vm.save_pending():
			return
	var packed := preload("res://scenes/auth/account_management.tscn")
	var screen := packed.instantiate() as Control
	screen.call("configure", Services.resolve(self, &"AuthBootstrap"), Services.resolve(self, &"PlayerProfile"))
	screen.connect("close_requested", func():
		remove_child(screen)
		screen.queue_free()
	)
	add_child(screen)


func _build_audio_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "ÁUDIO", "Volume geral atua no barramento Master do Godot.")
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 36
	panel.add_child(row)
	var label := _label("Volume geral", 12, Design.TEXT)
	label.custom_minimum_size.x = 92
	row.add_child(label)
	_volume_slider = HSlider.new()
	_volume_slider.name = "MasterVolume"
	_volume_slider.min_value = 0
	_volume_slider.max_value = 100
	_volume_slider.step = 1
	_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_slider.value_changed.connect(_on_volume_changed)
	row.add_child(_volume_slider)
	_volume_value = _label("80%", 11, Type.GOLD_INK)
	_volume_value.custom_minimum_size.x = 32
	_volume_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_volume_value)
	var buses := _vm.audio_buses()
	var music_available := buses.has("Music")
	var sfx_available := buses.has("SFX") or buses.has("Effects")
	var note := _label("Música e efeitos: indisponíveis (o projeto não possui barramentos separados).", 9, Type.SECONDARY)
	if music_available and sfx_available:
		note.text = "Buses de música e efeitos encontrados; controles específicos podem ser adicionados quando o jogo os utilizar."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)

func _on_live_stats_toggled(enabled: bool) -> void:
	_vm.set_live_stats(enabled)


func _build_performance_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "DESEMPENHO", "O limite modifica Engine.max_fps durante a execução.")
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 36
	var label := _label("Limite de quadros por segundo", 11, Design.TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_fps_selector = OptionButton.new()
	_fps_selector.name = "FpsLimit"
	for fps in [30, 60, 90, 120, 0]:
		_fps_selector.add_item("Sem limite" if fps == 0 else "%d FPS" % fps, int(fps))
	_fps_selector.item_selected.connect(_on_fps_selected)
	_fps_selector.custom_minimum_size = Vector2(106, 34)
	FigmaSkin.apply_compact_button(_fps_selector)
	_fps_selector.add_theme_font_override("font", FigmaUI.BODY)
	_fps_selector.add_theme_font_size_override("font_size", 10)
	row.add_child(_fps_selector)
	panel.add_child(row)
	var note := _label("Intensidade de efeitos, partículas e tremor ficam fora desta tela enquanto não houver controles globais funcionais correspondentes.", 9, Type.SECONDARY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)
	_live_stats_toggle = CheckButton.new()
	_live_stats_toggle.name = "CombatLiveStats"
	_live_stats_toggle.text = "Resumo compacto de combate ao vivo"
	_live_stats_toggle.custom_minimum_size.y = 34
	_live_stats_toggle.add_theme_font_override("font", FigmaUI.BODY)
	_live_stats_toggle.add_theme_font_size_override("font_size", 10)
	_live_stats_toggle.add_theme_color_override("font_color", Design.TEXT)
	_live_stats_toggle.toggled.connect(_on_live_stats_toggled)
	panel.add_child(_live_stats_toggle)

func _build_data_section(parent: VBoxContainer) -> void:
	var panel := _section(parent, "DADOS E BACKUPS", "Exporta arquivos locais do jogo em um arquivo .bbbackup validado.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var export_button := _button("Exportar", false)
	export_button.pressed.connect(_open_export_dialog)
	row.add_child(export_button)
	var import_button := _button("Importar", false)
	import_button.pressed.connect(_open_import_dialog)
	row.add_child(import_button)
	panel.add_child(row)
	var warning := _label("Salvar ou restaurar progresso com segurança. A importação cria uma cópia automática antes de substituir os dados.", 9, Type.SECONDARY)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(warning)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(_status)
	var details := _label("Versão das configurações: 1  ·  Save coordenado pelo SaveManager", 8, Design.MUTED)
	panel.add_child(details)

func _section(parent: VBoxContainer, heading: String, caption: String) -> VBoxContainer:
	var container := VBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.add_theme_constant_override("separation", 5)
	parent.add_child(container)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", FigmaSkin.compact_surface("panel"))
	container.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 9)
	margin.add_theme_constant_override("margin_bottom", 9)
	panel.add_child(margin)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	margin.add_child(inner)
	var title := _label(heading, 12, Type.GOLD_INK)
	Type.label(title, FigmaUI.BODY, 12, Type.GOLD_INK, true)
	inner.add_child(title)
	var caption_label := _label(caption, 9, Type.SECONDARY)
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(caption_label)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	inner.add_child(body)
	return body

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", FigmaUI.BODY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = size + 4
	return label

func _button(text_value: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 36)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FigmaSkin.apply_compact_button(button, primary)
	button.add_theme_font_override("font", FigmaUI.BODY)
	button.add_theme_font_size_override("font_size", 10)
	return button

func _on_volume_changed(value: float) -> void:
	if not _vm.available():
		return
	_vm.preview_volume(value)
	_volume_value.text = "%d%%" % roundi(value)
	_save_timer.start()


func _save_pending_volume() -> void:
	_vm.save_pending()


func _on_fps_selected(index: int) -> void:
	_vm.set_fps(int(_fps_selector.get_item_id(index)))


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
	if not _vm.available():
		return
	if _file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		_vm.export_backup(path)
	else:
		_restore_path = _vm.backup_path(path)
		_restore_confirm.popup_centered(Vector2i(760, 320))


func _confirm_restore() -> void:
	_vm.import_backup(_restore_path)
