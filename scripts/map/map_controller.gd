extends Node

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Premium = preload("res://scripts/ui/emerald_premium.gd")

const ADVENTURE_SCENE_PATH := "res://Gameplay_Mobile_1080x1920.tscn"
const PHASE_MARKER_ROOT := "res://map_assets/phase_markers/"
const BIOME_ROOT := "res://map_assets/biomes/"
const CHAPTER_CARD_NAMES := [
	"Capitulo_1_Floresta_Esmeralda",
	"Capitulo_2_Cavernas_de_Cristal",
	"Capitulo_3_Vale_das_Cinzas",
	"Capitulo_4_Montanhas_Congeladas",
]
const PHASE_MARKER_NAMES := [
	"1_1", "1_2", "1_3", "1_4", "1_5",
	"1_6", "1_7", "1_8", "1_9", "1_10",
]
const PRESS_SCALE := Vector2(0.97, 0.97)
const CHAPTER_CARD_SCALE := 0.92

var _progression: Node
var _manager: Node
var _press_feedback: Node
var _chapter_cards: Array[Control] = []
var _phase_markers: Array[Control] = []
var _selected_chapter_id := 1
var _display_chapter_id := 1
var _selected_phase_id: StringName = &"1-3"
var _locked_chapter_view := false
var _phase_button_enabled := false
var _pending_phase_id: StringName = &""
var _pending_difficulty_id: StringName = &""
var _pressed_by_pointer: Dictionary = {}
var _confirmation: ConfirmationDialog
var _current_phase_button: Control
var _back_combat_button: Control
var _region_backdrop: TextureRect
const COMPLETED_COLOR := Design.COMPLETED
const BOSS_COLOR := Design.BOSS

@onready var _content: Control = get_node("../Conteudo") as Control
@onready var _chapter_rail: Control = get_node("../Conteudo/Capitulos") as Control
@onready var _trail: Control = get_node("../Conteudo/Trilha") as Control
@onready var _terrain: TextureRect = get_node("../Conteudo/Trilha/forest_terrain") as TextureRect
@onready var _forest_details: TextureRect = get_node("../Conteudo/Trilha/forest_details") as TextureRect
@onready var _chapter_title: Label = get_node("../Conteudo/Trilha/Floresta_Esmeralda") as Label
@onready var _chapter_number: Label = get_node("../Conteudo/Trilha/CAPITULO_01") as Label
@onready var _chapter_completion: Label = get_node("../Conteudo/Trilha/2_10_concluidas") as Label
@onready var _panel: Control = get_node("../Conteudo/Painel_Fase") as Control
@onready var _panel_type: Label = get_node("../Conteudo/Painel_Fase/FASE") as Label
@onready var _panel_id: Label = get_node("../Conteudo/Painel_Fase/1_3") as Label
@onready var _panel_title: Label = get_node("../Conteudo/Painel_Fase/Fase_atual") as Label
@onready var _panel_status: Label = get_node("../Conteudo/Painel_Fase/Progresso_em_andamento") as Label
@onready var _panel_waves: Label = get_node("../Conteudo/Painel_Fase/15_ondas") as Label
@onready var _panel_badge: TextureRect = get_node("../Conteudo/Painel_Fase/heroes_diamond") as TextureRect
@onready var _start_icon: Control = get_node("../Conteudo/Painel_Fase/heroes_action_add") as Control
@onready var _start_label: Label = get_node("../Conteudo/Painel_Fase/CONTINUAR_FASE") as Label
@onready var _difficulty: Control = get_node("../Conteudo/Painel_Fase/Dificuldade") as Control

func _ready() -> void:
	_progression = get_node("/root/MapProgression")
	_manager = get_node("/root/GameManager")
	_press_feedback = get_parent().get_node_or_null("PressFeedback")
	_selected_phase_id = StringName(_progression.call("get_current_phase_id_for", _active_difficulty()))
	if _selected_phase_id.is_empty():
		_selected_phase_id = _last_available_phase(_active_difficulty())
	var current_parts := String(_selected_phase_id).split("-")
	if current_parts.size() == 2:
		_selected_chapter_id = int(current_parts[0])
		_display_chapter_id = _selected_chapter_id
	_setup_chapter_cards()
	_cache_phase_markers()
	_apply_modern_map()
	_reflow_modern_map()
	_confirmation = ConfirmationDialog.new()
	_confirmation.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	_confirmation.title = "Iniciar outra fase?"
	_confirmation.dialog_text = "A batalha atual será encerrada antes de iniciar a fase selecionada."
	_confirmation.ok_button_text = "Substituir batalha"
	_confirmation.cancel_button_text = "Cancelar"
	_confirmation.exclusive = true
	var dialog_theme := Theme.new()
	dialog_theme.default_font = Type.FONT_BODY
	dialog_theme.default_font_size = 24
	dialog_theme.set_color("font_color", "Label", Design.TEXT)
	dialog_theme.set_stylebox("normal", "Button", RoyalArt.adapted_style("button"))
	dialog_theme.set_stylebox("hover", "Button", RoyalArt.adapted_style("button", true))
	dialog_theme.set_stylebox("pressed", "Button", RoyalArt.adapted_style("button", false, Color("#9ebca8")))
	_confirmation.theme = dialog_theme
	_confirmation.confirmed.connect(_confirm_start_phase)
	_confirmation.canceled.connect(func():
		_pending_phase_id = &""
		_pending_difficulty_id = &""
	)
	get_parent().call_deferred("add_child", _confirmation)
	_progression.connect("progression_changed", Callable(self, "_on_progression_changed"))
	var difficulty_selected := Callable(self, "_on_difficulty_selected")
	if not _difficulty.is_connected("difficulty_selected", difficulty_selected):
		_difficulty.connect("difficulty_selected", difficulty_selected)
	_update_screen()

func _setup_chapter_cards() -> void:
	_chapter_cards.clear()
	var chapter_children := _chapter_rail.get_children()
	if chapter_children.is_empty():
		return
	var scaled_width := 0.0
	for child_variant in chapter_children:
		var child := child_variant as Control
		scaled_width += child.size.x * CHAPTER_CARD_SCALE
	var gap := maxf(
		0.0,
		(_chapter_rail.size.x - scaled_width) / float(chapter_children.size() + 1)
	)
	var next_x := gap
	for child_variant in chapter_children:
		var child := child_variant as Control
		child.scale = Vector2(CHAPTER_CARD_SCALE, CHAPTER_CARD_SCALE)
		child.position = Vector2(
			next_x,
			maxf(0.0, (_chapter_rail.size.y - child.size.y * CHAPTER_CARD_SCALE) * 0.5)
		)
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_chapter_cards.append(child)
		next_x += child.size.x * CHAPTER_CARD_SCALE + gap

func _cache_phase_markers() -> void:
	for marker_name in PHASE_MARKER_NAMES:
		_phase_markers.append(_trail.get_node(marker_name) as Control)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_handle_drag("mouse", event.position, event.relative)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_handle_drag("touch_%d" % event.index, event.position, event.relative)

func _handle_pointer(pointer_id: String, point: Vector2, pressed: bool) -> void:
	if pressed:
		if _pressed_by_pointer.has(pointer_id):
			_release_pointer(pointer_id, Vector2(-INF, -INF))
		if _difficulty.visible and bool(_difficulty.call("is_menu_open")):
			var popup_rect: Rect2 = _difficulty.call("get_popup_rect")
			var trigger := _difficulty.call("get_trigger_control") as Control
			if not popup_rect.has_point(point) and not trigger.get_global_rect().has_point(point):
				_difficulty.call("close_menu")
				get_viewport().set_input_as_handled()
				return
		if _chapter_rail.get_global_rect().has_point(point):
			var chapter_target := _chapter_at(point)
			var chapter_rect := chapter_target.get_global_rect() if chapter_target != null else Rect2()
			_pressed_by_pointer[pointer_id] = {
				"target": chapter_target,
				"rect": chapter_rect,
				"start": point,
				"dragged": false,
				"chapter_strip": true,
			}
			if chapter_target != null:
				_press(chapter_target, pointer_id)
			get_viewport().set_input_as_handled()
			return
		var target := _target_at(point)
		if target == null:
			return
		_pressed_by_pointer[pointer_id] = {
			"target": target,
			"rect": _target_rect(target),
			"chapter_strip": false,
		}
		_press(target, pointer_id)
		get_viewport().set_input_as_handled()
		return

	if _pressed_by_pointer.has(pointer_id):
		# Consume the event before activating a target: navigation can detach this scene.
		var viewport := get_viewport()
		if is_instance_valid(viewport):
			viewport.set_input_as_handled()
		_release_pointer(pointer_id, point)

func _handle_drag(pointer_id: String, point: Vector2, _relative: Vector2) -> void:
	if not _pressed_by_pointer.has(pointer_id):
		return
	var state: Dictionary = _pressed_by_pointer[pointer_id]
	if not bool(state.get("chapter_strip", false)):
		return
	var start: Vector2 = state.get("start", point)
	if absf(point.x - start.x) > 8.0:
		state["dragged"] = true
		var target := state.get("target") as Control
		if target != null:
			_release_feedback(target, pointer_id)
	_pressed_by_pointer[pointer_id] = state
	get_viewport().set_input_as_handled()

func _release_pointer(pointer_id: String, point: Vector2) -> void:
	var state: Dictionary = _pressed_by_pointer[pointer_id]
	_pressed_by_pointer.erase(pointer_id)
	var target := state.get("target") as Control
	if target != null:
		_release_feedback(target, pointer_id)
	if bool(state.get("chapter_strip", false)):
		if not bool(state.get("dragged", false)) and target != null:
			var pressed_rect: Rect2 = state.get("rect", Rect2())
			if pressed_rect.has_point(point):
				_select_chapter(_chapter_cards.find(target) + 1)
		return
	var target_rect: Rect2 = state.get("rect", Rect2())
	if target == null or not target_rect.has_point(point):
		return
	if _chapter_cards.has(target):
		_select_chapter(_chapter_cards.find(target) + 1)
	elif _phase_markers.has(target):
		_select_phase(_phase_markers.find(target) + 1)
	elif _difficulty.call("get_trigger_control") == target:
		_difficulty.call("toggle_menu")
	elif _difficulty.call("get_option_controls").has(target):
		var option_index: int = _difficulty.call("get_option_controls").find(target)
		var difficulty_id: StringName = [&"normal", &"hard", &"extreme"][option_index]
		_difficulty.call("choose_difficulty", difficulty_id)
	elif target == _back_combat_button:
		_return_to_combat()
	elif target == _current_phase_button:
		_focus_active_phase()
	elif target == _start_label or target == _start_icon:
		_request_start_phase()

func _target_at(point: Vector2) -> Control:
	if _difficulty.visible:
		if bool(_difficulty.call("is_menu_open")):
			var popup_rect: Rect2 = _difficulty.call("get_popup_rect")
			if popup_rect.has_point(point):
				var option_index := int(_difficulty.call("get_option_index_at", point))
				if option_index < 0:
					return null
				var options: Array = _difficulty.call("get_option_controls")
				return options[option_index] as Control
		var trigger := _difficulty.call("get_trigger_control") as Control
		if trigger.get_global_rect().has_point(point):
			return trigger
	if is_instance_valid(_back_combat_button) and _back_combat_button.get_global_rect().has_point(point):
		return _back_combat_button
	if is_instance_valid(_current_phase_button) and _current_phase_button.get_global_rect().has_point(point):
		return _current_phase_button
	if _start_label.visible and _phase_button_enabled:
		if _start_icon.get_global_rect().has_point(point):
			return _start_icon
		if _start_label.get_global_rect().has_point(point):
			return _start_label
	for marker in _phase_markers:
		if marker.get_global_rect().has_point(point):
			return marker
	return null

func _target_rect(target: Control) -> Rect2:
	if _difficulty.visible:
		var option_index := int(_difficulty.call("get_option_index_for_control", target))
		if option_index >= 0:
			return _difficulty.call("get_option_rect", option_index)
	return target.get_global_rect()

func _chapter_at(point: Vector2) -> Control:
	for card in _chapter_cards:
		if card.visible and card.get_global_rect().has_point(point):
			return card
	return null

func _press(target: Control, pointer_id: String) -> void:
	if _press_feedback != null:
		_press_feedback.call("press", target, pointer_id, PRESS_SCALE)

func _release_feedback(target: Control, pointer_id: String) -> void:
	if _press_feedback != null:
		_press_feedback.call("release", target, pointer_id)

func _focus_active_phase() -> void:
	var phase_id := StringName(_manager.call("get_active_phase_id"))
	var difficulty_id := StringName(_manager.call("get_active_difficulty_id"))
	if bool(_progression.call("is_difficulty_unlocked", difficulty_id)):
		_progression.call("set_active_difficulty", difficulty_id)
	if not bool(_progression.call("can_start_phase", phase_id, difficulty_id)):
		phase_id = StringName(_progression.call("get_current_phase_id_for", difficulty_id))
	if phase_id.is_empty():
		phase_id = _last_available_phase(difficulty_id)
	var parts := String(phase_id).split("-")
	if parts.size() != 2:
		return
	_difficulty.call("close_menu")
	_selected_chapter_id = int(parts[0])
	_display_chapter_id = _selected_chapter_id
	_selected_phase_id = phase_id
	_locked_chapter_view = false
	_update_screen()

func _select_chapter(chapter_id: int) -> void:
	if _progression.call("get_chapter", chapter_id) == null:
		return
	_selected_chapter_id = chapter_id
	_locked_chapter_view = not bool(_progression.call("is_chapter_unlocked", chapter_id, _active_difficulty()))
	if _locked_chapter_view:
		_update_screen()
		return
	_display_chapter_id = chapter_id
	_selected_phase_id = _phase_to_display(chapter_id)
	_update_screen()

func _phase_to_display(chapter_id: int) -> StringName:
	var chapter: Variant = _progression.call("get_chapter", chapter_id)
	if chapter == null:
		return StringName("%d-1" % chapter_id)
	var phase_to_show := StringName("%d-1" % chapter_id)
	for phase in chapter.phases:
		var phase_state: StringName = _progression.call("get_phase_state", phase.phase_id, _active_difficulty())
		if phase_state == &"current":
			return phase.phase_id
		if phase_state == &"completed":
			phase_to_show = phase.phase_id
	return phase_to_show

func _select_phase(phase_number: int) -> void:
	var chapter: Variant = _progression.call("get_chapter", _display_chapter_id)
	if _locked_chapter_view or chapter == null or phase_number < 1 or phase_number > chapter.phases.size():
		return
	_selected_phase_id = StringName("%d-%d" % [_display_chapter_id, phase_number])
	_update_phase_panel()
	_update_markers()

func _update_screen() -> void:
	_update_chapter_cards()
	if _locked_chapter_view:
		_show_locked_chapter()
	else:
		_update_chapter_map()
		_update_markers()
		_update_phase_panel()

func _update_chapter_cards() -> void:
	for index in range(_chapter_cards.size()):
		var chapter_id := index + 1
		var card := _chapter_cards[index]
		var locked := not bool(_progression.call("is_chapter_unlocked", chapter_id, _active_difficulty()))
		var selected := chapter_id == _selected_chapter_id
		var chapter: Variant = _progression.call("get_chapter", chapter_id)
		var background := card.get_node_or_null("heroes_portrait_selected") as TextureRect
		if background == null:
			background = card.get_node_or_null("heroes_portrait_locked") as TextureRect
		if background != null:
			var background_asset := "heroes_portrait_locked.svg"
			if not locked:
				background_asset = "heroes_portrait_selected.svg" if selected else "heroes_portrait_available.svg"
			background.texture = load("res://map_assets/ui/" + background_asset)
			background.visible = true
			background.modulate = Color.WHITE
			background.self_modulate.a = 0.0
			var modern := card.get_node_or_null("ModernChapterSurface") as Panel
			if modern != null:
				modern.add_theme_stylebox_override("panel", Emerald.glass_style("selected" if selected and not locked else "slot" if locked else "panel"))
		var lock_icon := card.get_node_or_null("heroes_lock") as TextureRect
		if lock_icon != null:
			lock_icon.visible = locked
		var emblem := card.get_node_or_null("chapter_esmeralda") as TextureRect
		if emblem == null:
			emblem = card.get_node_or_null("chapter_cristal") as TextureRect
		if emblem == null:
			emblem = card.get_node_or_null("chapter_cinzas") as TextureRect
		if emblem == null:
			emblem = card.get_node_or_null("chapter_gelo") as TextureRect
		if emblem != null and chapter != null:
			emblem.position = Vector2((card.size.x - 90.0) * 0.5, 5)
			emblem.size = Vector2(90, 56)
			emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			emblem.modulate = Color(0.47, 0.47, 0.52, 1.0) if locked else Color.WHITE
		var badge := card.get_node_or_null("heroes_diamond") as TextureRect
		if badge == null and not locked:
			badge = TextureRect.new()
			badge.name = "heroes_diamond"
			badge.position = Vector2(card.size.x - 41.0, 8.0)
			badge.size = Vector2(33.0, 33.0)
			badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(badge)
		if badge != null:
			var complete := StringName(_progression.call("get_chapter_state", chapter_id, _active_difficulty())) == &"completed"
			badge.texture = load("res://map_assets/icons/heroes_check.svg") if complete else load("res://map_assets/icons/heroes_diamond.svg")
			badge.visible = not locked and (selected or complete)

func _update_chapter_map() -> void:
	var chapter: Variant = _progression.call("get_chapter", _display_chapter_id)
	if chapter == null:
		return
	_chapter_number.text = "CAPÍTULO %02d" % _display_chapter_id
	_chapter_title.text = chapter.display_name
	Type.fit_width(_chapter_title, 364.0, 32, 22)
	var completed := int(_progression.call("get_completed_phase_count", _display_chapter_id, _active_difficulty()))
	_chapter_completion.text = "%d / %d concluídas" % [completed, chapter.phases.size()]
	var progress := _trail.get_node_or_null("ModernChapterProgress") as ProgressBar
	if progress != null:
		progress.value = completed
	_terrain.texture = load(BIOME_ROOT + chapter.biome_asset)
	if is_instance_valid(_region_backdrop):
		_region_backdrop.texture = _terrain.texture
	_forest_details.visible = _display_chapter_id == 1
	var chapter_count_background := _trail.get_node_or_null("chip_combat_2") as Control
	if chapter_count_background != null:
		chapter_count_background.visible = false

func _update_markers() -> void:
	for index in range(_phase_markers.size()):
		var phase_number := index + 1
		var marker := _phase_markers[index]
		var phase_id := StringName("%d-%d" % [_display_chapter_id, phase_number])
		var state: StringName = _progression.call("get_phase_state", phase_id, _active_difficulty())
		for child in marker.get_children():
			if child is Label:
				child.text = String(phase_id)
		var is_boss := phase_number == 10
		var selected := phase_id == _selected_phase_id and not _locked_chapter_view
		var modern_marker := marker.get_node_or_null("ModernPhaseSurface") as Panel
		if modern_marker != null:
			var fill := Color("#203f38")
			var outline := Emerald.EDGE
			if state == &"completed":
				fill = Color("#205e49")
				outline = Color("#9bd9ab")
			elif state == &"current":
				fill = Color("#786033")
				outline = Design.GOLD
			elif is_boss:
				fill = Color("#603b31")
				outline = Color("#e9aa6a")
			modern_marker.add_theme_stylebox_override("panel", Design.rpg_surface(fill, outline))
			var marker_style := modern_marker.get_theme_stylebox("panel") as StyleBoxFlat
			marker_style.set_border_width_all(6 if selected else 3)
			marker_style.set_corner_radius_all(18)
			marker_style.shadow_size = 12 if selected else 4
			marker_style.shadow_color = Color("#bd9c50") if selected else Color(0.02, 0.08, 0.08, 0.7)
			if selected:
				marker_style.border_color = Design.GOLD
			var trim := modern_marker.get_child(0) as Panel
			if trim != null:
				var trim_style := Design.surface(Color.TRANSPARENT, Color(outline, 0.55))
				trim_style.set_corner_radius_all(8)
				trim.add_theme_stylebox_override("panel", trim_style)
				trim.visible = selected or state == &"current" or is_boss
			modern_marker.modulate = Color(0.68, 0.75, 0.72) if state == &"locked" else Color.WHITE
			_update_phase_glow(modern_marker, state == &"current")
		for marker_state in [&"done", &"current", &"locked", &"boss"]:
			var marker_node := marker.get_node_or_null(String(marker_state)) as TextureRect
			if marker_node != null:
				marker_node.visible = marker_state == &"boss" if is_boss else marker_state == (&"done" if state == &"completed" else state)
				if marker_node.visible and marker_state in [&"done", &"current", &"locked", &"boss"]:
					marker_node.texture = load(PHASE_MARKER_ROOT + String(marker_state) + ".svg")
				marker_node.self_modulate.a = 0.0
		var completed_check := marker.get_node_or_null("heroes_check") as TextureRect
		if completed_check != null:
			completed_check.visible = state == &"completed"
			completed_check.modulate = COMPLETED_COLOR
		var current_diamond := marker.get_node_or_null("heroes_diamond") as TextureRect
		if current_diamond != null:
			current_diamond.visible = state == &"current" and not is_boss
		var boss_icon := marker.get_node_or_null("map_boss") as TextureRect
		if boss_icon != null:
			boss_icon.visible = is_boss
			boss_icon.modulate = COMPLETED_COLOR if state == &"completed" else BOSS_COLOR
		var lock_icon := marker.get_node_or_null("heroes_lock") as TextureRect
		if lock_icon != null:
			lock_icon.visible = state == &"locked"

func _update_phase_panel() -> void:
	var phase: Variant = _progression.call("get_phase", _selected_phase_id)
	if phase == null:
		return
	var phase_state: StringName = _progression.call("get_phase_state", _selected_phase_id, _active_difficulty())
	_panel_type.text = "FASE"
	_panel_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_panel_id.text = String(_selected_phase_id)
	_panel_badge.texture = load("res://map_assets/icons/heroes_diamond.svg")
	_panel_badge.visible = true
	_panel_waves.text = "1 onda" if int(phase.wave_count) == 1 else "%d ondas" % int(phase.wave_count)
	_panel_title.add_theme_color_override("font_color", COMPLETED_COLOR if phase_state == &"completed" else (Design.MUTED if phase_state == &"locked" else Design.TEXT))
	_difficulty.visible = phase_state != &"locked"
	_difficulty.call("set_phase_id", _selected_phase_id)
	_phase_button_enabled = phase_state != &"locked"
	_start_icon.visible = true
	_start_icon.modulate = Color.WHITE if _phase_button_enabled else Color(0.55, 0.55, 0.62)
	_start_label.add_theme_color_override("font_color", Type.GOLD_INK if _phase_button_enabled else Type.SECONDARY)
	_start_label.visible = true
	match phase_state:
		&"completed":
			_panel_title.text = "Fase concluída"
			_panel_status.text = "Disponível para revisitar."
			_start_label.text = "REVISITAR FASE"
		&"current":
			_panel_title.text = "Fase atual"
			_panel_status.text = "Progresso em andamento."
			_start_label.text = "CONTINUAR FASE" if _manager.call("get_active_phase_id") == _selected_phase_id and bool(_manager.call("is_battle_active")) else "INICIAR FASE"
		_:
			_panel_title.text = "Fase bloqueada"
			_panel_status.text = "Conclua a fase anterior para desbloquear."
			_start_label.text = "BLOQUEADA"
	if bool(phase.is_boss):
		if phase_state == &"current":
			_panel_title.text = "Batalha contra o chefe"
		_panel_badge.texture = load("res://map_assets/icons/map_boss.svg")
		if phase_state == &"current":
			_panel_status.text = "Fase de chefe do capítulo."
		if phase_state == &"current":
			_start_label.text = "INICIAR CHEFE"

func _show_locked_chapter() -> void:
	var chapter: Variant = _progression.call("get_chapter", _selected_chapter_id)
	if chapter == null:
		return
	_panel_type.text = "CAPÍTULO"
	_panel_id.text = "%02d" % _selected_chapter_id
	_panel_title.text = chapter.display_name
	_panel_title.add_theme_color_override("font_color", Design.MUTED)
	_panel_status.text = _progression.call("get_chapter_requirement", _selected_chapter_id)
	_panel_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_waves.text = "BLOQUEADO"
	_panel_badge.texture = load("res://map_assets/chapters/" + chapter.emblem_asset)
	_panel_badge.visible = true
	_difficulty.visible = false
	_start_icon.visible = true
	_start_icon.modulate = Color(0.55, 0.55, 0.62)
	_start_label.add_theme_color_override("font_color", Design.TEXT)
	_start_label.visible = true
	_start_label.text = "CAPÍTULO BLOQUEADO"
	_phase_button_enabled = false

func _request_start_phase() -> void:
	if _locked_chapter_view or not _phase_button_enabled:
		return
	var difficulty_id: StringName = _difficulty.call("get_selected_difficulty")
	if not bool(_progression.call("can_start_phase", _selected_phase_id, difficulty_id)):
		return
	if not bool(_progression.call("is_difficulty_unlocked", difficulty_id)):
		return
	var active_phase_id := StringName(_manager.call("get_active_phase_id"))
	var active_difficulty_id := StringName(_manager.call("get_active_difficulty_id"))
	if bool(_manager.call("is_battle_active")) and (
		active_phase_id != _selected_phase_id or active_difficulty_id != difficulty_id
	):
		_pending_phase_id = _selected_phase_id
		_pending_difficulty_id = difficulty_id
		_confirmation.dialog_text = "A batalha atual será encerrada antes de iniciar %s. Os itens e a experiência já ganhos serão mantidos." % String(_selected_phase_id)
		_confirmation.popup_centered(Vector2i(760, 320))
		return
	_start_phase(_selected_phase_id, difficulty_id)

func _confirm_start_phase() -> void:
	if _pending_phase_id.is_empty():
		return
	_start_phase(_pending_phase_id, _pending_difficulty_id, true)
	_pending_phase_id = &""
	_pending_difficulty_id = &""

func _start_phase(phase_id: StringName, difficulty_id: StringName, replacement_confirmed: bool = false) -> void:
	if not bool(_manager.call("start_phase", phase_id, difficulty_id, replacement_confirmed)):
		return
	_return_to_combat()

func _return_to_combat() -> void:
	_difficulty.call("close_menu")
	if get_tree().current_scene != null and get_tree().current_scene.has_method("navigate"):
		get_tree().current_scene.call("navigate", &"adventure")
	else:
		get_tree().change_scene_to_file(ADVENTURE_SCENE_PATH)


func _active_difficulty() -> StringName:
	return StringName(_progression.call("get_active_difficulty"))

func _last_available_phase(difficulty_id: StringName) -> StringName:
	var latest := &""
	for chapter_id in _progression.call("get_chapter_ids"):
		if not bool(_progression.call("is_chapter_unlocked", int(chapter_id), difficulty_id)):
			continue
		var chapter: Variant = _progression.call("get_chapter", int(chapter_id))
		for phase in chapter.phases:
			if StringName(_progression.call("get_phase_state", phase.phase_id, difficulty_id)) == &"completed":
				latest = phase.phase_id
	return latest

func _on_difficulty_selected(difficulty_id: StringName) -> void:
	if not bool(_progression.call("set_active_difficulty", difficulty_id)):
		return
	var current := StringName(_progression.call("get_current_phase_id_for", difficulty_id))
	if current.is_empty():
		current = _last_available_phase(difficulty_id)
	if current.is_empty():
		return
	var parts := String(current).split("-")
	if parts.size() == 2:
		_selected_chapter_id = int(parts[0])
		_display_chapter_id = _selected_chapter_id
		_selected_phase_id = current
		_locked_chapter_view = false
	_update_phase_panel()
	_update_screen()

func _on_progression_changed() -> void:
	_update_screen()




func _apply_modern_map() -> void:
	var background := _content.get_node("heroes_screen") as TextureRect
	background.self_modulate.a = 0.0
	var page := Design.backdrop(_content, Design.BACKGROUND, Design.BACKGROUND)
	page.name = "ModernMapSurface"
	page.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var chrome := RoyalArt.page_chrome(page, Rect2(14, 0, 1052, 1576), "", "target", preload("res://ui/emerald/map_button.svg"), false, 100.0)
	# The map retains its navigation buttons and landscape rather than
	# placing an opaque full-width title over the active phase shortcut.
	chrome.get_node("RoyalTitlePlate").hide()
	chrome.get_node("RoyalPageTitle").hide()
	var top_gem := chrome.get_node("RoyalTopGem") as TextureRect
	top_gem.texture = RoyalArt.matching_gem_texture()
	top_gem.size = (chrome.get_node("RoyalBottomGem") as TextureRect).size
	top_gem.position = Vector2((1024.0 - top_gem.size.x) * 0.5, -12)
	top_gem.show()
	_region_backdrop = ScreenBackdrop.mount(page, ScreenBackdrop.FOREST, 0.54, 1)
	_region_backdrop.offset_left = 27
	_region_backdrop.offset_right = -27
	_region_backdrop.offset_top = 108
	_region_backdrop.offset_bottom = -72
	var root_bg := get_parent().get_node_or_null("Fundo_Base") as ColorRect
	if root_bg != null:
		root_bg.color = Emerald.DARK
	var title := _content.get_node("Titulo/MAPA") as Label
	Type.label(title, Type.FONT_DISPLAY, 52, Type.INK, true)
	title.clip_text = true
	title.size.x = minf(title.size.x, 330.0)
	title.hide()
	var old_icon := _content.get_node("Titulo/button_map") as Control
	old_icon.hide()
	RoyalArt.adapted_heading(_content.get_node("Titulo") as Control, "MAPA", Rect2(0, 0, 390, 76), RoyalArt.icon("target", preload("res://ui/emerald/map_button.svg")), 46)
	_current_phase_button = Control.new()
	_current_phase_button.name = "CurrentPhaseShortcut"
	_current_phase_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.get_node("Titulo").add_child(_current_phase_button)
	Emerald.rect(_current_phase_button, Rect2(410, 5, 248, 68))
	var shortcut_surface := Design.backdrop(_current_phase_button)
	shortcut_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("button"))
	var shortcut_text := Emerald.label(_current_phase_button, "Fase ativa", Rect2(6, 0, 236, 68), 28, Type.GOLD_INK)
	shortcut_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_back_combat_button = Control.new()
	_back_combat_button.name = "BackToCombat"
	_back_combat_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.get_node("Titulo").add_child(_back_combat_button)
	Emerald.rect(_back_combat_button, Rect2(670, 5, 334, 68))
	Premium.plate(_back_combat_button, Rect2(0, 0, 334, 68), "selected")
	var back_text := Premium.text(_back_combat_button, "‹ Voltar ao combate", Rect2(8, 0, 318, 68), 28, Type.GOLD_INK, true)
	back_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.get_node("Titulo/heroes_heading_rule").hide()
	var header := get_parent().get_node_or_null("Cabecalho") as Control
	if header != null:
		var header_texture := header.get_node("panel_player_info") as TextureRect
		header_texture.self_modulate.a = 0.0
		Design.backdrop(header, Design.SURFACE, Design.BORDER)
	for card in _chapter_cards:
		var surface := Design.backdrop(card, Design.SURFACE, Design.BORDER)
		surface.name = "ModernChapterSurface"
		surface.add_theme_stylebox_override("panel", Emerald.glass_style())
	_panel.get_node("heroes_small_panel").hide()
	var phase_surface := Design.backdrop(_panel, Design.SURFACE, Design.ACTION_OUTLINE)
	phase_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("card"))
	Type.label(_panel_type, Type.FONT_BODY, 32, Type.GOLD_INK)
	_panel_type.size.x = 110
	Type.label(_panel_id, Type.FONT_NUMERIC, 40, Type.INK, true)
	Type.label(_panel_title, Type.FONT_TITLE, 30, Type.INK, true)
	_panel_title.position = Vector2(390, 22)
	_panel_title.size = Vector2(589, 48)
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel_badge.position.x = 350
	_panel_status.size.x = 760
	_panel_waves.position.x = 790
	_panel_waves.size.x = 189
	_panel_waves.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Type.label(_panel_status, Type.FONT_BODY, 26, Type.SECONDARY)
	Type.label(_panel_waves, Type.FONT_NUMERIC, 28, Type.GOLD_INK)
	Type.label(_start_label, Type.FONT_TITLE, 30, Type.INK)
	_start_label.position.x = 25.375
	_start_label.size.x = 953.65625
	_start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_icon.self_modulate.a = 0.0
	var action := Design.backdrop(_start_icon)
	action.add_theme_stylebox_override("panel", Emerald.glass_style("selected"))
	Design.label_style(_chapter_title, Design.display_heavy(), 38, Design.TEXT)
	Type.label(_chapter_number, Type.FONT_BODY, 24, Type.GOLD_INK)
	Type.label(_chapter_completion, Type.FONT_NUMERIC, 24, Type.INK)
	for card in _chapter_cards:
		for child in card.get_children():
			if child is Label:
				var label := child as Label
				var is_number := String(label.name).begins_with("CAPITULO")
				label.position = Vector2(8, 65 if is_number else 89)
				label.size = Vector2(card.size.x - 16, 24 if is_number else 60)
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label.autowrap_mode = TextServer.AUTOWRAP_OFF if is_number else TextServer.AUTOWRAP_WORD_SMART
				Type.label(label, Type.FONT_SMALL, 21 if is_number else 23, Type.SECONDARY if is_number else Type.INK)
	for marker in _phase_markers:
		for child in marker.get_children():
			if child is Label:
				var label := child as Label
				Type.label(label, Type.FONT_NUMERIC, label.get_theme_font_size("font_size"), Type.INK, true)


func _reflow_modern_map() -> void:
	# Keep the illustrated trail and all its hit targets in the same coordinate space.
	# Expand vertically as a unit, rather than moving markers independently.
	_trail.scale = Vector2.ONE
	var stretch := 1.30
	_trail.size.y *= stretch
	for child in _trail.get_children():
		if child in _phase_markers:
			var marker := child as Control
			marker.position.y = (marker.position.y + marker.size.y * 0.5) * stretch - marker.size.y * 0.5
			var surface := Design.rpg_frame(marker, Design.ELEVATED, Design.BORDER)
			surface.name = "ModernPhaseSurface"
		elif child.name in [&"Fundo", &"forest_terrain", &"forest_details", &"chapter_01_trail"]:
			var terrain := child as Control
			terrain.position.y *= stretch
			terrain.size.y *= stretch
		elif child.name == &"INICIO_DA_TRILHA":
			(child as Control).position.y *= stretch
	var chip := _trail.get_node("chip_combat") as TextureRect
	chip.self_modulate.a = 0.0
	chip.position = Vector2(20, 14)
	chip.size = Vector2(400, 82)
	var chapter_plate := Design.backdrop(chip, Design.SURFACE, Design.ACTION_OUTLINE)
	chapter_plate.add_theme_stylebox_override("panel", Emerald.glass_style("selected"))
	_chapter_number.position = Vector2(36, 17)
	_chapter_number.size = Vector2(368, 30)
	_chapter_title.position = Vector2(36, 42)
	_chapter_title.size = Vector2(368, 42)
	Type.label(_chapter_title, Type.FONT_TITLE, 32, Type.INK, true)
	_chapter_title.clip_text = true
	_chapter_completion.position = Vector2(650, 26)
	_chapter_completion.size = Vector2(325, 45)
	_chapter_completion.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var progress_bg := Panel.new()
	progress_bg.name = "ModernProgressSurface"
	progress_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_bg.add_theme_stylebox_override("panel", Emerald.glass_style("slot"))
	_trail.add_child(progress_bg)
	_trail.move_child(progress_bg, _chapter_completion.get_index())
	progress_bg.position = _chapter_completion.position
	progress_bg.size = _chapter_completion.size
	_chapter_completion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var progress := ProgressBar.new()
	progress.name = "ModernChapterProgress"
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.show_percentage = false
	progress.max_value = 10
	progress.add_theme_stylebox_override("background", Design.surface(Design.BACKGROUND, Design.BORDER))
	progress.add_theme_stylebox_override("fill", Emerald.panel_style(Color("#65b88a"), Color("#a9d9ad")))
	_trail.add_child(progress)
	progress.position = Vector2(650, 76)
	progress.size = Vector2(325, 12)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := Design.rpg_surface(Color.TRANSPARENT, Design.ACTION_OUTLINE, 12)
	frame_style.shadow_size = 0
	frame.add_theme_stylebox_override("panel", frame_style)
	_trail.add_child(frame)
	frame.size = _trail.size
	_panel.position.y = 1250.0
	_panel.size.y = 304.0
	_panel_type.position = Vector2(26, 19)
	_panel_id.position = Vector2(150, 10)
	_panel_title.position = Vector2(390, 12)
	_panel_badge.position = Vector2(350, 23)
	Premium.rule(_panel, Rect2(26, 110, 953, 2))
	Emerald.frame(_panel)
	_panel_status.position = Vector2(26, 65)
	_panel_waves.position.y = 65
	_difficulty.position.y = 116
	_start_icon.position.y = 207
	_start_icon.size.y = 76
	_start_label.position.y = 207
	_start_label.size.y = 76
	# The disabled action retains its surface; only its color changes.
	_start_icon.show()



func _update_phase_glow(panel: Panel, active: bool) -> void:
	if panel.has_meta("phase_glow"):
		var previous := panel.get_meta("phase_glow") as Tween
		if previous != null and previous.is_valid():
			previous.kill()
		panel.remove_meta("phase_glow")
	panel.self_modulate = Color.WHITE
	if not active:
		return
	var tween := Design.motion(self, panel)
	tween.set_loops()
	tween.tween_property(panel, "self_modulate", Color(1.18, 1.12, 1.04), 0.85)
	tween.tween_property(panel, "self_modulate", Color.WHITE, 0.85)
	panel.set_meta("phase_glow", tween)
