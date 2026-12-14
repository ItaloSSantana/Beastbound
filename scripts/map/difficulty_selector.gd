extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")

signal difficulty_selected(difficulty_id: StringName)

const MapProgressionPath := "/root/MapProgression"
const POPUP_WIDTH := 620.0
const POPUP_HEIGHT := 208.0
const POPUP_GAP := 8.0
const ORIGINAL_MENU_TOP := 69.109375
const OPTION_ROW_RECTS := [
	Rect2(8.0, 8.0, 604.0, 61.0),
	Rect2(8.0, 73.0, 604.0, 61.0),
	Rect2(8.0, 138.0, 604.0, 61.0),
]
const POPUP_NODE_NAMES := [
	"menu",
	"option_selected",
	"normal_2",
	"NORMAL_2",
	"Disponivel_desde_o_inicio",
	"heroes_check",
	"option_locked",
	"hard",
	"DIFICIL",
	"Desbloqueia_com_a_progressao",
	"heroes_lock",
	"option_locked_2",
	"extreme",
	"EXTREMO",
	"Continue_avancando_para_desbloquear",
	"heroes_lock_2",
]

var _progression: Node
var _phase_id: StringName = &""
var _menu_open := false
var _opens_upward := false
var _popup_layer: CanvasLayer
var _popup_root: Control
var _popup_controls: Array[Control] = []

@onready var _trigger: TextureRect = get_node("trigger") as TextureRect
@onready var _trigger_icon: TextureRect = get_node("normal") as TextureRect
@onready var _trigger_label: Label = get_node("NORMAL") as Label
@onready var _menu: TextureRect = get_node("menu") as TextureRect
@onready var _selected_row: TextureRect = get_node("option_selected") as TextureRect
@onready var _normal_row: TextureRect = get_node("normal_2") as TextureRect
@onready var _hard_row: TextureRect = get_node("option_locked") as TextureRect
@onready var _extreme_row: TextureRect = get_node("option_locked_2") as TextureRect
@onready var _hard_icon: TextureRect = get_node("hard") as TextureRect
@onready var _extreme_icon: TextureRect = get_node("extreme") as TextureRect
@onready var _normal_check: TextureRect = get_node("heroes_check") as TextureRect
@onready var _hard_lock: TextureRect = get_node("heroes_lock") as TextureRect
@onready var _extreme_lock: TextureRect = get_node("heroes_lock_2") as TextureRect
@onready var _normal_description: Label = get_node("Disponivel_desde_o_inicio") as Label
@onready var _hard_description: Label = get_node("Desbloqueia_com_a_progressao") as Label
@onready var _extreme_description: Label = get_node("Continue_avancando_para_desbloquear") as Label

func _ready() -> void:
	_progression = get_node(MapProgressionPath)
	_style_texture_surface(_trigger, Design.ELEVATED, Design.ACTION_OUTLINE)
	Type.label(_trigger_label, Type.FONT_BODY, 27, Type.INK)
	_set_menu_open(false)
	_update_visuals()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	call_deferred("_create_popup_overlay")

func set_phase_id(phase_id: StringName) -> void:
	_phase_id = phase_id
	_set_menu_open(false)
	_update_visuals()

func get_phase_id() -> StringName:
	return _phase_id

func get_selected_difficulty() -> StringName:
	if _progression == null:
		return &"normal"
	return StringName(_progression.call("get_active_difficulty"))

func is_menu_open() -> bool:
	return _menu_open

func get_trigger_control() -> Control:
	return _trigger

func get_option_controls() -> Array[Control]:
	return [_normal_row, _hard_row, _extreme_row]

func get_option_index_for_control(control: Control) -> int:
	return get_option_controls().find(control)

func get_option_index_at(point: Vector2) -> int:
	if not _menu_open:
		return -1
	for index in range(OPTION_ROW_RECTS.size()):
		if get_option_rect(index).has_point(point):
			return index
	return -1

func get_option_rect(option_index: int) -> Rect2:
	if _popup_root == null or option_index < 0 or option_index >= OPTION_ROW_RECTS.size():
		return Rect2()
	var popup_rect := _popup_root.get_global_rect()
	var row_rect: Rect2 = OPTION_ROW_RECTS[option_index]
	return Rect2(popup_rect.position + row_rect.position, row_rect.size)

func get_popup_rect() -> Rect2:
	return _popup_root.get_global_rect() if _popup_root != null else Rect2()

func get_popup_control() -> Control:
	return _popup_root

func is_opening_upward() -> bool:
	return _opens_upward

func get_safe_area_rect() -> Rect2:
	var viewport_rect := get_viewport().get_visible_rect()
	var map_root := _get_map_root()
	var content := map_root.get_node_or_null("Conteudo") as Control
	if content == null:
		return viewport_rect
	var content_rect := content.get_global_rect()
	var safe_left := maxf(viewport_rect.position.x, content_rect.position.x)
	var safe_top := maxf(viewport_rect.position.y, content_rect.position.y)
	var safe_right := minf(viewport_rect.end.x, content_rect.end.x)
	var safe_bottom := minf(viewport_rect.end.y, content_rect.end.y)
	return Rect2(
		Vector2(safe_left, safe_top),
		Vector2(maxf(0.0, safe_right - safe_left), maxf(0.0, safe_bottom - safe_top))
	)

func toggle_menu() -> bool:
	if _phase_id.is_empty():
		return false
	_set_menu_open(not _menu_open)
	return true

func close_menu() -> void:
	_set_menu_open(false)

func choose_difficulty(difficulty_id: StringName) -> bool:
	if not bool(_progression.call("is_difficulty_unlocked", difficulty_id)):
		return false
	if not bool(_progression.call("set_active_difficulty", difficulty_id)):
		return false
	_update_visuals()
	_set_menu_open(false)
	difficulty_selected.emit(difficulty_id)
	return true

func _set_menu_open(open: bool) -> void:
	_menu_open = open
	if _popup_root != null:
		_popup_root.visible = open
	for control in _popup_controls:
		control.visible = open
	if open:
		_position_popup()
	_update_visuals()

func _update_visuals() -> void:
	if _progression == null:
		return
	var selected := get_selected_difficulty()
	match selected:
		&"hard":
			_trigger_icon.texture = _hard_icon.texture
		&"extreme":
			_trigger_icon.texture = _extreme_icon.texture
		_:
			_trigger_icon.texture = _normal_row.texture
	_trigger_label.text = String(selected).to_upper().replace("HARD", "DIFÍCIL").replace("EXTREME", "EXTREMO")
	var selected_index := [&"normal", &"hard", &"extreme"].find(selected)
	if selected_index < 0:
		selected_index = 0
	_selected_row.position = OPTION_ROW_RECTS[selected_index].position
	_selected_row.size = OPTION_ROW_RECTS[selected_index].size
	_selected_row.visible = _menu_open
	_normal_row.visible = _menu_open
	_hard_row.visible = _menu_open and selected != &"hard"
	_extreme_row.visible = _menu_open and selected != &"extreme"
	_normal_check.position = Vector2(570.0, 22.0 + 65.0 * selected_index)
	_normal_check.visible = _menu_open and bool(_progression.call("is_difficulty_unlocked", selected))
	_hard_lock.visible = _menu_open and not bool(_progression.call("is_difficulty_unlocked", &"hard"))
	_extreme_lock.visible = _menu_open and not bool(_progression.call("is_difficulty_unlocked", &"extreme"))
	var normal_summary: Dictionary = _progression.call("get_difficulty_summary", &"normal")
	var hard_summary: Dictionary = _progression.call("get_difficulty_summary", &"hard")
	var extreme_summary: Dictionary = _progression.call("get_difficulty_summary", &"extreme")
	_normal_description.text = "Disponível · %d/%d fases" % [normal_summary.get("completed_phases", 0), normal_summary.get("total_phases", 0)]
	_hard_description.text = _progress_text(&"hard", hard_summary)
	_extreme_description.text = _progress_text(&"extreme", extreme_summary)
	_hard_icon.modulate = Color.WHITE if bool(hard_summary.get("unlocked", false)) else Color(1, 1, 1, 0.7)
	_extreme_icon.modulate = Color.WHITE if bool(extreme_summary.get("unlocked", false)) else Color(1, 1, 1, 0.7)
	_trigger.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _progress_text(difficulty_id: StringName, summary: Dictionary) -> String:
	var completed := int(summary.get("completed_phases", 0))
	var total := int(summary.get("total_phases", 0))
	if bool(summary.get("unlocked", false)):
		return "%d/%d fases concluídas" % [completed, total]
	var previous := &"normal" if difficulty_id == &"hard" else &"hard"
	var previous_summary: Dictionary = _progression.call("get_difficulty_summary", previous)
	var chapters: Array = _progression.call("get_chapter_ids")
	var requirement_phase := "4-10"
	if not chapters.is_empty():
		var final_chapter: Variant = _progression.call("get_chapter", int(chapters.back()))
		if final_chapter != null and not final_chapter.phases.is_empty():
			requirement_phase = String(final_chapter.phases.back().phase_id)
	var previous_name := "NORMAL" if previous == &"normal" else "DIFÍCIL"
	return "Conclua %s %s · %d/%d" % [previous_name, requirement_phase, int(previous_summary.get("completed_phases", 0)), int(previous_summary.get("total_phases", 0))]

func _create_popup_overlay() -> void:
	var map_root := _get_map_root()
	_popup_layer = CanvasLayer.new()
	_popup_layer.name = "DifficultyOverlayLayer"
	_popup_layer.layer = 10
	map_root.add_child(_popup_layer)

	_popup_root = Control.new()
	_popup_root.name = "DifficultyPopup"
	_popup_root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_popup_root.size = Vector2(POPUP_WIDTH, POPUP_HEIGHT)
	_popup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_root.clip_contents = false
	_popup_layer.add_child(_popup_root)
	_popup_root.visible = false

	for node_name in POPUP_NODE_NAMES:
		var control := get_node_or_null(node_name) as Control
		if control == null:
			continue
		var original_position := control.position
		var original_size := control.size
		remove_child(control)
		_popup_root.add_child(control)
		control.position = original_position - Vector2(0.0, ORIGINAL_MENU_TOP)
		control.size = original_size
		_popup_controls.append(control)

	_menu.position = Vector2.ZERO
	_menu.size = Vector2(POPUP_WIDTH, POPUP_HEIGHT)
	_selected_row.position = OPTION_ROW_RECTS[0].position
	_selected_row.size = OPTION_ROW_RECTS[0].size
	_hard_row.position = OPTION_ROW_RECTS[1].position
	_hard_row.size = OPTION_ROW_RECTS[1].size
	_extreme_row.position = OPTION_ROW_RECTS[2].position
	_extreme_row.size = OPTION_ROW_RECTS[2].size
	_style_texture_surface(_menu, Design.SURFACE, Design.ACTION_OUTLINE)
	_style_texture_surface(_selected_row, Design.ELEVATED, Design.GOLD)
	_style_texture_surface(_hard_row, Design.BACKGROUND, Design.BORDER)
	_style_texture_surface(_extreme_row, Design.BACKGROUND, Design.BORDER)
	for control in _popup_controls:
		if control is Label:
			var label := control as Label
			var heading := label.name in [&"NORMAL_2", &"DIFICIL", &"EXTREMO"]
			Type.label(label, Type.FONT_BODY, 25 if heading else 20, Type.INK if heading else Type.SECONDARY)
	_set_popup_node_geometry("heroes_check", Vector2(570.0, 22.0))
	_set_popup_node_geometry("heroes_lock", Vector2(570.0, 87.0))
	_set_popup_node_geometry("heroes_lock_2", Vector2(570.0, 152.0))
	_set_menu_open(false)
	_update_visuals()

func _set_popup_node_geometry(node_name: String, new_position: Vector2) -> void:
	var control := _popup_root.get_node_or_null(node_name) as Control
	if control != null:
		control.position = new_position

func _position_popup() -> void:
	if _popup_root == null or _trigger == null:
		return
	var safe_rect := get_safe_area_rect()
	var trigger_rect := _trigger.get_global_rect()
	_opens_upward = safe_rect.end.y - trigger_rect.end.y < POPUP_HEIGHT + POPUP_GAP
	var popup_y := trigger_rect.end.y + POPUP_GAP
	if _opens_upward:
		popup_y = trigger_rect.position.y - POPUP_HEIGHT - POPUP_GAP
	var min_y := safe_rect.position.y
	var max_y := maxf(min_y, safe_rect.end.y - POPUP_HEIGHT)
	popup_y = clampf(popup_y, min_y, max_y)
	var popup_x := trigger_rect.end.x - POPUP_WIDTH
	var min_x := safe_rect.position.x
	var max_x := maxf(min_x, safe_rect.end.x - POPUP_WIDTH)
	popup_x = clampf(popup_x, min_x, max_x)
	_popup_root.position = Vector2(popup_x, popup_y)
	_popup_root.size = Vector2(POPUP_WIDTH, POPUP_HEIGHT)

func _get_map_root() -> Node:
	var map_root: Node = self
	while map_root.get_parent() != null and not map_root.has_node("Conteudo/Trilha") and not (map_root.get_parent() is Viewport):
		map_root = map_root.get_parent()
	return map_root

func _on_viewport_size_changed() -> void:
	if _menu_open:
		call_deferred("_position_popup")




func _style_texture_surface(target: TextureRect, fill: Color, outline: Color) -> void:
	target.self_modulate.a = 0.0
	var surface := Design.backdrop(target, fill, outline)
	surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile" if fill == Design.BACKGROUND else "card", outline == Design.GOLD))
