extends Control

## Reports actual save validation and threaded scene loading; no fake progress.
const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const MAIN_SCENE_PATH := "res://Main.tscn"

var _status_label: Label
var _progress: ProgressBar
var _start_button: Button
var _error_label: Label
var _loaded_scene: PackedScene
var _load_failed := false

func _ready() -> void:
	_build()
	set_process(false)
	var saver := get_node_or_null("/root/SaveManager")
	if saver != null:
		var validation: Dictionary = saver.call("validate_all_domain_saves")
		_status_label.text = "Dados locais verificados." if bool(validation.get("ok", false)) else "Recuperação de dados necessária."
	var profile := get_node_or_null("/root/PlayerProfile")
	if profile != null:
		var data: Dictionary = profile.call("get_profile")
		_status_label.text = "Perfil de %s carregado." % str(data.get("display_name", "Aventureiro"))
	var request_error := ResourceLoader.load_threaded_request(MAIN_SCENE_PATH, "PackedScene", false)
	if request_error != OK:
		_load_failed = true
		_error_label.text = "Não foi possível iniciar a tela principal (%s)." % error_string(request_error)
		_start_button.text = "TENTAR NOVAMENTE"
		_start_button.disabled = false
		return
	_status_label.text = "Preparando o jogo…"
	_start_button.disabled = true
	set_process(true)

func _process(_delta: float) -> void:
	if _loaded_scene != null or _load_failed:
		return
	var progress_values: Array = []
	var status := ResourceLoader.load_threaded_get_status(MAIN_SCENE_PATH, progress_values)
	if not progress_values.is_empty():
		_progress.value = clampf(float(progress_values[0]) * 100.0, 0.0, 100.0)
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			_loaded_scene = ResourceLoader.load_threaded_get(MAIN_SCENE_PATH) as PackedScene
			if _loaded_scene == null:
				_fail_load("A tela principal não pôde ser validada.")
			else:
				_status_label.text = "Pronto para continuar."
				_progress.value = 100.0
				_start_button.disabled = false
				_start_button.text = "CONTINUAR"
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_fail_load("Falha ao carregar os recursos. Tente novamente.")

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := TextureRect.new()
	background.texture = load("res://ui/emerald/backgrounds/runic_hall.svg") as Texture2D
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.035, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(910, 1100)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", Design.surface(Emerald.DARK, Emerald.GOLD))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 60)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 30)
	margin.add_child(column)
	var crest := TextureRect.new()
	crest.texture = load("res://ui/emerald/hero_crest.svg") as Texture2D
	crest.custom_minimum_size = Vector2(132, 132)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(crest)
	var title := Label.new()
	title.text = "BICHOS & AVENTURAS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Type.label(title, Type.FONT_TITLE, 58, Type.GOLD_INK)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Uma aventura espera por você"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Type.label(subtitle, Type.FONT_BODY, 30, Type.SECONDARY)
	column.add_child(subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 110
	column.add_child(spacer)
	_status_label = Label.new()
	_status_label.text = "Verificando dados…"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Type.label(_status_label, Type.FONT_BODY, 25, Emerald.PALE)
	column.add_child(_status_label)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 24
	_progress.max_value = 100
	_progress.show_percentage = false
	column.add_child(_progress)
	_error_label = Label.new()
	_error_label.text = ""
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Type.label(_error_label, Type.FONT_BODY, 22, Type.GOLD_INK)
	column.add_child(_error_label)
	_start_button = Button.new()
	_start_button.text = "CARREGANDO"
	_start_button.custom_minimum_size = Vector2(0, 92)
	_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Emerald.glass_button(_start_button, true)
	_start_button.pressed.connect(_on_start_pressed)
	column.add_child(_start_button)
	var version := Label.new()
	version.text = "Versão %s" % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Type.label(version, Type.FONT_BODY, 19, Type.SECONDARY)
	column.add_child(version)

func _fail_load(message: String) -> void:
	_load_failed = true
	_error_label.text = message
	_start_button.text = "TENTAR NOVAMENTE"
	_start_button.disabled = false

func _on_start_pressed() -> void:
	if _load_failed:
		_load_failed = false
		_loaded_scene = null
		_error_label.text = ""
		_start_button.disabled = true
		_start_button.text = "CARREGANDO"
		_status_label.text = "Tentando novamente…"
		var error := ResourceLoader.load_threaded_request(MAIN_SCENE_PATH, "PackedScene", false)
		if error != OK:
			_fail_load("Não foi possível carregar a tela principal.")
		else:
			set_process(true)
		return
	if _loaded_scene != null:
		get_tree().change_scene_to_packed(_loaded_scene)
