extends Control
## Native, reusable Adventure presentation. CombatManager owns all game state.

const Catalog = preload("res://scripts/combat/skill_catalog.gd")
const ICONS = {
	"brutal": preload("res://ui/adventure/illustrated_icons/flash.svg"),
	"rush": preload("res://ui/adventure/illustrated_icons/swords.svg"),
	"quake": preload("res://ui/adventure/illustrated_icons/spark.svg"),
	"blood": preload("res://ui/adventure/illustrated_icons/magic.svg"),
	"shield": preload("res://ui/adventure/illustrated_icons/armor.svg"),
	"wild": preload("res://ui/adventure/illustrated_icons/leaf.svg"),
}
const PLAY = preload("res://ui/adventure/illustrated_icons/play.svg")
const PAUSE = preload("res://ui/adventure/illustrated_icons/pause.svg")
const REPEAT = preload("res://ui/adventure/illustrated_icons/repeat.svg")
const EMPTY = preload("res://ui/adventure/illustrated_icons/plus.svg")

var _combat_ui: Node
var _manager: Node
var _slots: Array[Dictionary] = []
var _safe_top := 0.0
var _safe_bottom := 0.0
var _press_tweens: Dictionary = {}
var _status_key := ""
var _status_styles: Dictionary = {}

func bind_combat(combat_ui: Node) -> void:
	_combat_ui = combat_ui
	_manager = get_node("/root/GameManager")
	$Stage/Content/Actions/Pause.pressed.connect(func() -> void: _manager.call("toggle_pause"))
	$Stage/Content/Actions/Repeat.pressed.connect(func() -> void: _manager.call("toggle_repeat"))
	$Stage/Content/Actions/Map.pressed.connect(_open_map)
	$Bottom/Skills/Content/Heading/Forge.pressed.connect(_open_forge)
	# Guild has no destination in the current game.
	$Bottom/Skills/Content/Heading/Guild.disabled = true
	for button in [$Stage/Content/Actions/Pause, $Stage/Content/Actions/Repeat, $Stage/Content/Actions/Map, $Bottom/Skills/Content/Heading/Forge]:
		button.button_down.connect(_animate_press.bind(button, true))
		button.button_up.connect(_animate_press.bind(button, false))
	for i in range(4):
		var slot := get_node("Bottom/Skills/Content/Slots/Slot%d" % i)
		_slots.append({"button": slot.get_node("Input"), "caption": slot.get_node("Caption"), "hero": &"", "skill": &""})
		var button := slot.get_node("Input") as Button
		button.pressed.connect(_use_slot.bind(i))
		button.button_down.connect(_animate_press.bind(button, true))
		button.button_up.connect(_animate_press.bind(button, false))
	refresh()

func apply_safe_insets(top: float, bottom: float) -> void:
	_safe_top = maxf(0.0, top)
	_safe_bottom = maxf(0.0, bottom)
	$Stage.offset_top = 268.0 + _safe_top
	$Stage.offset_bottom = 513.0 + _safe_top
	$Bottom.offset_top = -682.0 - _safe_bottom
	$Bottom.offset_bottom = -203.0 - _safe_bottom

func refresh() -> void:
	if not is_instance_valid(_combat_ui) or not is_instance_valid(_manager):
		return
	var title := _combat_ui.get("_region_heading") as Label
	var wave := _combat_ui.get("_phase_label") as Label
	var status := _combat_ui.get("_combat_status_label") as Label
	if title != null:
		$Stage/Content/Heading/Title.text = title.text
	if wave != null:
		$Stage/Content/Progress/Wave.text = wave.text
	if status != null:
		_update_status(status.text)
	var bar := $Stage/Content/Progress/Bar as ProgressBar
	bar.max_value = maxi(1, int(_manager.call("get_total_waves")))
	bar.value = clampi(int(_manager.call("get_current_wave")), 0, int(bar.max_value))
	var paused := bool(_manager.call("is_paused"))
	var repeating := bool(_manager.call("is_repeat_enabled"))
	var pause := $Stage/Content/Actions/Pause as Button
	($Stage/Content/Actions/Pause/Content/Caption as Label).text = "Retomar" if paused else "Pausar"
	($Stage/Content/Actions/Pause/Content/Icon as TextureRect).texture = PLAY if paused else PAUSE
	var repeat := $Stage/Content/Actions/Repeat as Button
	($Stage/Content/Actions/Repeat/Content/Caption as Label).text = "Loop ativo" if repeating else "Repetir"
	($Stage/Content/Actions/Repeat/Content/Icon as TextureRect).texture = REPEAT
	_set_active(pause, paused)
	_set_active(repeat, repeating)
	var party: Array = _manager.call("get_party")
	for i in range(2):
		var card := get_node("Bottom/Party/Hero%d" % i) as Control
		card.visible = i < party.size() and party[i] != null
		if not card.visible:
			continue
		var unit: CombatantData = party[party.size() - 1 - i]
		var content := card.get_node("Content")
		var emblem := content.get_node("Heading/Emblem") as TextureRect
		var astral := unit.species_id in [&"fyra", &"niko"]
		emblem.texture = ICONS["blood"] if astral else preload("res://ui/adventure/illustrated_icons/shield.svg")
		emblem.modulate = Color("#7dd3fc") if astral else Color("#ffd27d")
		(content.get_node("Heading/Name") as Label).text = unit.display_name
		(content.get_node("Heading/Level") as Label).text = "NV. %d" % unit.level
		var hp := content.get_node("HP") as ProgressBar
		hp.max_value = maxi(1, unit.max_hp)
		hp.value = clampi(unit.current_hp, 0, int(hp.max_value))
		(content.get_node("Values/Amount") as Label).text = "%d / %d" % [unit.current_hp, unit.max_hp]
	for i in range(_slots.size()):
		var slot := _slots[i]
		var button := slot["button"] as Button
		var caption := slot["caption"] as Label
		var unit: CombatantData = party[i / 2] if i / 2 < party.size() else null
		var skill: StringName = unit.equipped_skills[i % 2] if unit != null and i % 2 < unit.equipped_skills.size() else &""
		var definition := Catalog.get_skill(skill, unit.species_id, unit.talent_ranks) if unit != null else {}
		slot["hero"] = unit.id if unit != null else &""
		slot["skill"] = skill if not definition.is_empty() else &""
		var remaining := float(unit.skill_cooldowns.get(skill, 0.0)) if unit != null else 0.0
		var available := not definition.is_empty()
		button.disabled = not available or remaining > 0.0
		button.icon = ICONS.get(str(definition.get("icon", "")), EMPTY) if available else EMPTY
		var icon_color := Color("#ffd27d") if i == 1 and available else Color("#7dd3fc") if i == 2 and available else Color.WHITE
		var tint := icon_color if available else Color("#78949c")
		if button.get_meta("icon_tint", Color.TRANSPARENT) != tint:
			button.set_meta("icon_tint", tint)
			for color_name in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_disabled_color"]:
				button.add_theme_color_override(color_name, tint)
		var variation := &"AdventureSkillActive" if i == 0 and available else &"AdventureSkill"
		if button.theme_type_variation != variation:
			button.theme_type_variation = variation
		caption.text = str(definition.get("name", "Vazio"))
		caption.tooltip_text = caption.text
		button.tooltip_text = caption.text
		(button.get_node("Index") as Label).visible = available
		button.get_node("Index").set("text", "%ds" % ceili(remaining) if remaining > 0.0 else str(i + 1))

func _update_status(text: String) -> void:
	if text == _status_key:
		return
	_status_key = text
	var label := $Stage/Content/Heading/Status as Label
	label.text = text.to_upper()
	var combat := text in ["Em combate", "Explorando"]
	var defeat := text.to_upper() == "DERROTA"
	var key := "combat" if combat else "defeat" if defeat else "neutral"
	if not _status_styles.has(key):
		var box := label.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		box.bg_color = Color("#12382c") if combat else Color("#42252a") if defeat else Color("#392f19")
		box.border_color = Color("#27834a") if combat else Color("#a44c55") if defeat else Color("#8b6b2a")
		_status_styles[key] = box
	label.add_theme_stylebox_override("normal", _status_styles[key])
	label.add_theme_color_override("font_color", Color("#83e6a3") if combat else Color("#ff8f95") if defeat else Color("#ffd27d"))

func _set_active(button: Button, active: bool) -> void:
	var variation := &"AdventureActive" if active else &""
	if button.theme_type_variation != variation:
		button.theme_type_variation = variation

func _use_slot(index: int) -> void:
	if index >= _slots.size() or not is_instance_valid(_combat_ui):
		return
	var slot := _slots[index]
	if slot["skill"] != &"":
		_combat_ui.call("_activate_manual_skill", slot["hero"], slot["skill"])
		refresh()

func _open_map() -> void:
	var shell := get_tree().current_scene
	if shell != null and shell.has_method("navigate"):
		shell.call("navigate", &"map")
	else:
		get_tree().change_scene_to_file("res://scenes/map/Map.tscn")

func _open_forge() -> void:
	var shell := get_tree().current_scene
	if shell != null and shell.has_method("navigate"):
		shell.call("navigate", &"equipment")
		var screen: Node = shell.get("screen")
		var feedback := screen.get_node_or_null("VisualFeedback") if screen != null else null
		if feedback != null:
			feedback.call_deferred("_open_reforge")

func _animate_press(button: Button, pressed: bool) -> void:
	var previous := _press_tweens.get(button) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	button.pivot_offset = button.size * 0.5
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_press_tweens[button] = tween
	tween.tween_property(button, "scale", Vector2.ONE * 0.97 if pressed else Vector2.ONE, 0.08 if pressed else 0.14)
