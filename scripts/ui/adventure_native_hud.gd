extends Control
## Adventure HUD built from the source Figma frame. The session remains owned
## by GameManager and CombatUI.

const UI = preload("res://scripts/ui/figma_adventure_ui.gd")
const Catalog = preload("res://scripts/combat/skill_catalog.gd")
var _combat_ui: Node
var _manager: Node
var _top: Control
var _bottom: Control
var _labels: Dictionary = {}
var _cards: Array[Control] = []
var _hp: Array[TextureRect] = []
var _emblems: Array[TextureRect] = []
var _slots: Array[Dictionary] = []
var _wave_fill: TextureRect
var _pause_icon: TextureRect
var _pause: Button
var _repeat: Button
var _safe_top := 0.0
var _safe_bottom := 0.0

func bind_combat(combat_ui: Node) -> void:
	_combat_ui = combat_ui
	_manager = get_node("/root/GameManager")
	_top = UI.group(self, "Stage")
	_bottom = UI.group(self, "Bottom")
	UI.art(_top, "stage", Rect2(14, 123, 362, 114))
	_labels["title"] = UI.label(_top, "Title", "", Rect2(53, 138.5, 217, 16), 16)
	_labels["status"] = UI.label(_top, "Status", "", Rect2(280.6, 139, 69.4, 15), 10, Color("#4ade80"), UI.BODY, HORIZONTAL_ALIGNMENT_CENTER)
	_labels["wave"] = UI.label(_top, "Wave", "", Rect2(291, 167, 70, 17), 11, UI.MUTED, UI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
	_wave_fill = UI.art(_top, "wavefill", Rect2(30, 172.5, 86.9, 6))
	UI.label(_top, "MapCaption", "Mapa", Rect2(302.7, 201, 35, 16), 12)
	_pause_icon = UI.art(_top, "pause", Rect2(54, 202, 14, 14))
	UI.art(_top, "repeat", Rect2(166.1, 202, 14, 14))
	_labels["pause"] = UI.label(_top, "PauseCaption", "Pausar", Rect2(72, 201, 40, 16), 12)
	_labels["repeat"] = UI.label(_top, "RepeatCaption", "Repetir", Rect2(184.1, 201, 45, 16), 12)
	_pause = UI.hit(_top, "Pause", Rect2(29, 194, 105.3, 30), func(): _manager.call("toggle_pause"), "Pausar ou retomar")
	_repeat = UI.hit(_top, "Repeat", Rect2(142.3, 194, 105.3, 30), func(): _manager.call("toggle_repeat"), "Repetir")
	UI.hit(_top, "Map", Rect2(255.7, 194, 105.3, 30), _open_map, "Mapa")
	for i in range(2):
		var card := UI.group(_bottom, "Hero%d" % i)
		card.position = Vector2(UI.ARENA_HERO_X + UI.ARENA_HERO_STEP * i, UI.ARENA_HERO_Y)
		card.scale = Vector2(UI.ARENA_HERO_WIDTH / 176.0, UI.ARENA_HERO_HEIGHT / 76.0)
		UI.art(card, "hero" if i == 0 else "hero2", Rect2(0, 0, 176, 76))
		_emblems.append(UI.art(card, "astral" if i == 0 else "guard", Rect2(13, 12.5, 14, 14)))
		_labels["hero%d" % i] = UI.label(card, "Name", "", Rect2(33, 12, 90, 15), 15)
		_labels["level%d" % i] = UI.label(card, "Level", "", Rect2(130, 11, 33, 17), 11, UI.GOLD, UI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
		_hp.append(UI.art(card, "hpfill", Rect2(14, 35, 148, 6)))
		UI.label(card, "HP", "HP", Rect2(13, 48, 28, 17), 11, UI.MUTED, UI.MONO)
		_labels["hp%d" % i] = UI.label(card, "Amount", "", Rect2(70, 48, 93, 17), 11, UI.INK, UI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
		_cards.append(card)
	UI.art(_bottom, "skills", Rect2(14, 662.5, 362, 131))
	UI.hit(_bottom, "Forge", Rect2(307.2, 675.5, 65.8, 21), _open_forge, "Ferreiro")
	for i in range(4):
		var x := 29.0 + 85.5 * i
		var holder := UI.group(_bottom, "Slot%d" % i)
		holder.position = Vector2(x, 706.5)
		var plate := UI.art(holder, "skill%d" % i, Rect2(0, 0, 75.5, 56))
		var icon := UI.art(holder, "mask%d" % i, Rect2(23.75, 14, 28, 28))
		var index := UI.label(holder, "Index", str(i + 1), Rect2(7, 5, 22, 15), 10, Color.WHITE, UI.MONO)
		var caption := UI.label(holder, "Caption", "", Rect2(0, 60, 75.5, 15), 12, UI.INK, UI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
		var input := UI.hit(holder, "Input", Rect2(0, 0, 75.5, 56), _use_slot.bind(i))
		_slots.append({"plate": plate, "icon": icon, "index": index, "caption": caption, "input": input, "hero": &"", "skill": &""})
	resized.connect(_layout)
	_layout()
	refresh()

func apply_safe_insets(top: float, bottom: float) -> void:
	_safe_top = maxf(0, top)
	_safe_bottom = maxf(0, bottom)
	if is_instance_valid(_top):
		_layout()
	if is_instance_valid(_combat_ui):
		var journey := _combat_ui.get_parent().get_node_or_null("JourneyController")
		if journey != null and journey.has_method("apply_combat_safe_insets"):
			journey.call("apply_combat_safe_insets", _safe_top, _safe_bottom)

func _layout() -> void:
	if not is_instance_valid(_top) or size.x <= 0 or size.y <= 0:
		return
	var m := UI.metrics(size, _safe_top, _safe_bottom)
	_top.scale = Vector2(m.y, m.y * UI.VERTICAL_RATIO)
	_top.position = Vector2(m.x, _safe_top)
	_bottom.scale = Vector2(m.y, m.y * UI.VERTICAL_RATIO)
	_bottom.position = Vector2(m.x, size.y - _safe_bottom - 884.5 * m.y * UI.VERTICAL_RATIO)

func refresh() -> void:
	if not is_instance_valid(_combat_ui) or not is_instance_valid(_manager) or _slots.size() != 4:
		return
	var title := _combat_ui.get("_region_heading") as Label
	var status := _combat_ui.get("_combat_status_label") as Label
	if title != null:
		_labels["title"].text = title.text
	if status != null:
		_labels["status"].text = status.text.to_upper()
	var current := int(_manager.call("get_current_wave"))
	var total := maxi(1, int(_manager.call("get_total_waves")))
	_labels["wave"].text = "Onda %d/%d" % [current, total]
	_wave_fill.size.x = 260.6 * clampf(float(current) / total, 0.0, 1.0)
	var paused := bool(_manager.call("is_paused"))
	var repeating := bool(_manager.call("is_repeat_enabled"))
	_labels["pause"].text = "Retomar" if paused else "Pausar"
	_labels["repeat"].text = "Loop ativo" if repeating else "Repetir"
	# Keep the original Figma glyph at the same size in both states.
	if paused != bool(_pause_icon.get_meta("paused", false)):
		_pause_icon.set_meta("paused", paused)
		_pause_icon.texture = preload("res://ui/adventure/illustrated_icons/play.svg") if paused else load(UI.ROOT + "pause.png")
	var party: Array = _manager.call("get_party")
	for i in range(2):
		_cards[i].visible = i < party.size() and party[i] != null
		if not _cards[i].visible:
			continue
		var unit: CombatantData = party[party.size() - 1 - i]
		_labels["hero%d" % i].text = unit.display_name
		_labels["level%d" % i].text = "NV. %d" % unit.level
		_labels["hp%d" % i].text = "%d / %d" % [unit.current_hp, unit.max_hp]
		_hp[i].size.x = 148.0 * clampf(float(unit.current_hp) / maxi(1, unit.max_hp), 0, 1)
		var astral := unit.species_id in [&"fyra", &"niko"]
		_emblems[i].texture = load(UI.ROOT + ("astral.png" if astral else "guard.png"))
	for i in range(4):
		var slot := _slots[i]
		var unit: CombatantData = party[i / 2] if i / 2 < party.size() else null
		var skill: StringName = unit.equipped_skills[i % 2] if unit != null and i % 2 < unit.equipped_skills.size() else &""
		var definition := Catalog.get_skill(skill, unit.species_id, unit.talent_ranks) if unit != null else {}
		var remaining := float(unit.skill_cooldowns.get(skill, 0.0)) if unit != null else 0.0
		var available := not definition.is_empty()
		slot["hero"] = unit.id if unit != null else &""
		slot["skill"] = skill if available else &""
		slot["input"].disabled = not available or remaining > 0
		var plate_id := (0 if i == 0 else 1 if i == 1 else 2) if available else 3
		var kind := str(definition.get("icon", ""))
		var icon_id: int = {"rush": 0, "brutal": 0, "shield": 1, "quake": 2, "blood": 2, "wild": 3}.get(kind, 3)
		slot["plate"].texture = load(UI.ROOT + "skill%d.png" % plate_id)
		slot["icon"].texture = load(UI.ROOT + "mask%d.png" % (icon_id if available else 3))
		slot["icon"].modulate = [Color.WHITE, UI.GOLD, Color("#7dd3fc"), Color("#9bb5bf")][i] if available else Color("#9bb5bf")
		var caption := slot["caption"] as Label
		caption.text = str(definition.get("name", "Vazio"))
		var points := 48
		var font := caption.get_theme_font("font")
		while points > 36 and font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 288.0 / UI.VERTICAL_RATIO:
			points -= 1
		caption.add_theme_font_size_override("font_size", points)
		slot["index"].visible = available
		slot["index"].text = "%ds" % ceili(remaining) if remaining > 0 else str(i + 1)

func _use_slot(index: int) -> void:
	if index < _slots.size() and _slots[index]["skill"] != &"" and is_instance_valid(_combat_ui):
		_combat_ui.call("_activate_manual_skill", _slots[index]["hero"], _slots[index]["skill"])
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
