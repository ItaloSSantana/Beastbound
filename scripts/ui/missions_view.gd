extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Categories := ["daily", "weekly", "journey"]
const Captions := ["Diárias", "Semanais", "Jornada"]
var category := "daily"
var _rewards: Node
var _scroll: ScrollContainer
var _stack: VBoxContainer
var _tabs: Array[Button] = []
var _summary: Label
var _page_title: Label
var _reset: Label
var _feedback: Label
var _rows: Dictionary = {}
var _elapsed := 0.0

func _ready() -> void:
	_rewards = get_node("/root/RewardManager")
	var background := ColorRect.new()
	background.color = Emerald.DARK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_title = _label(self, "Missões", Rect2(38, 192, 1004, 72), 54, Type.INK)
	Type.label(_page_title, Type.FONT_DISPLAY, 54, Type.INK, true)
	_summary = _label(self, "", Rect2(38, 274, 1004, 48), 30, Design.MODAL_GOLD)
	_reset = _label(self, "", Rect2(38, 326, 1004, 44), 28, Design.MUTED)
	for index in range(3):
		var button := _button(self, Rect2(38 + index * 338, 385, 328, 78), Captions[index], select_category.bind(Categories[index]))
		button.name = "MissionTab_" + Categories[index]
		_tabs.append(button)
	_scroll = ScrollContainer.new()
	_scroll.name = "MissionScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll.position = Vector2(38, 488)
	_scroll.size = Vector2(1004, 1050)
	_stack = VBoxContainer.new()
	_stack.custom_minimum_size.x = 976
	_stack.add_theme_constant_override("separation", 16)
	_scroll.add_child(_stack)
	_feedback = _label(self, "", Rect2(38, 1550, 1004, 96), 29, Design.MUTED, true)
	_rewards.connect("missions_changed", _refresh)
	_rewards.connect("inventory_changed", _on_inventory)
	_rewards.connect("energy_changed", _on_energy)
	_rewards.call("refresh_mission_journey")
	select_category("daily")
	if has_meta("emerald_shared_header"):
		apply_shared_header_layout(0.0, 0.0)

func apply_shared_header_layout(top: float, bottom: float) -> void:
	if not is_instance_valid(_scroll):
		return
	var start := Emerald.COMPACT_HEADER_HEIGHT + 18.0 + maxf(0.0, top)
	var end := Emerald.NAV_TOP - maxf(0.0, bottom)
	_page_title.position.y = start
	_summary.position.y = start + 76.0
	_reset.position.y = start + 128.0
	for tab in _tabs:
		tab.position.y = start + 181.0
	_scroll.position.y = start + 274.0
	_feedback.position.y = end - 100.0
	_scroll.size.y = maxf(1.0, _feedback.position.y - _scroll.position.y - 12.0)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 1.0:
		_elapsed = 0.0
		_refresh()

func _on_inventory(_id: StringName, _quantity: int) -> void:
	_refresh()

func _on_energy(_value: int) -> void:
	_refresh()

func _label(parent: Control, text_value: String, rect: Rect2, size_value: int, ink: Color, wrap: bool = false) -> Label:
	var label := Design.make_label(text_value, Type.FONT_BODY, size_value, ink)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable) -> Button:
	var button := preload("res://ui/components/modern/ModernButton.tscn").instantiate() as Button
	button.custom_minimum_size = Vector2.ZERO
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.text = caption
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 30)
	Emerald.glass_button(button)
	button.pressed.connect(callback)
	return button

func select_category(next: String) -> void:
	if next not in Categories:
		return
	category = next
	_feedback.text = ""
	for row in _stack.get_children():
		_stack.remove_child(row)
		row.queue_free()
	_rows.clear()
	for index in range(_tabs.size()):
		_tabs[index].set("variant", 0 if Categories[index] == category else 1)
		Emerald.glass_button(_tabs[index], Categories[index] == category)
	_scroll.scroll_vertical = 0
	var entries: Array = _rewards.call("get_missions", category)
	for entry in entries:
		_build_row(entry)
	_refresh()

func _build_row(entry: Dictionary) -> void:
	var card := Panel.new()
	card.name = "Mission_" + str(entry["id"])
	card.custom_minimum_size = Vector2(976, 242)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Emerald.glass_style())
	_stack.add_child(card)
	var heading := _label(card, str(entry["title"]), Rect2(22, 12, 930, 52), 34, Type.INK)
	Type.label(heading, Type.FONT_TITLE, 34, Type.INK, true)
	heading.clip_text = true
	Type.fit_width(heading, 930, 34, 24)
	var description := _label(card, str(entry["description"]), Rect2(22, 65, 930, 42), 29, Type.SECONDARY)
	description.clip_text = true
	Type.fit_width(description, 930, 29, 22)
	var bar := ProgressBar.new()
	bar.name = "Progress"
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Design.surface(Design.BACKGROUND, Design.BORDER))
	bar.add_theme_stylebox_override("fill", Emerald.panel_style(Color("#65b88a"), Color("#a9d9ad")))
	card.add_child(bar)
	bar.position = Vector2(22, 119)
	bar.size = Vector2(680, 22)
	bar.max_value = int(entry["goal"])
	var counter := _label(card, "", Rect2(719, 105, 234, 50), 29, Design.MODAL_GOLD)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var reward_text := PackedStringArray(["%d moedas" % int(entry["coins"])])
	if int(entry["energy"]) > 0:
		reward_text.append("+%d energia" % int(entry["energy"]))
	for key in entry["items"]:
		var name := "gelatina" if key == "slime_jelly" else "esporo"
		reward_text.append("%d %s(s)" % [int(entry["items"][key]), name])
	_label(card, "  ·  ".join(reward_text), Rect2(22, 157, 620, 76), 26, Design.TEXT, true)
	var claim := _button(card, Rect2(652, 160, 301, 64), "Resgatar", _claim.bind(str(entry["id"])))
	claim.name = "Claim_" + str(entry["id"])
	_rows[entry["id"]] = {"bar": bar, "counter": counter, "button": claim, "card": card}

func _refresh() -> void:
	if not is_instance_valid(_summary):
		return
	var entries: Array = _rewards.call("get_missions", category)
	var ready := 0
	var claimed := 0
	var ready_cards: Array[Control] = []
	var active_cards: Array[Control] = []
	var claimed_cards: Array[Control] = []
	for entry in entries:
		if not _rows.has(entry["id"]):
			continue
		var row: Dictionary = _rows[entry["id"]]
		row["bar"].value = int(entry["progress"])
		row["counter"].text = "%d/%d" % [int(entry["progress"]), int(entry["goal"])]
		var button := row["button"] as Button
		var is_claimed := bool(entry["claimed"])
		var is_ready := bool(entry["ready"])
		if is_claimed:
			claimed += 1
		elif is_ready:
			ready += 1
		button.text = "Resgatado" if is_claimed else ("Resgatar" if is_ready else "Em progresso")
		button.disabled = not is_ready
		var variant := 0 if is_ready else 1
		if int(button.get("variant")) != variant:
			button.set("variant", variant)
			Emerald.glass_button(button, is_ready)
		var card := row["card"] as Panel
		var style := Emerald.glass_style("selected" if is_ready else "panel")
		if card.get_theme_stylebox("panel") != style:
			card.add_theme_stylebox_override("panel", style)
		if is_claimed:
			claimed_cards.append(card)
		elif is_ready:
			ready_cards.append(card)
		else:
			active_cards.append(card)
	var ordered := ready_cards + active_cards + claimed_cards
	for index in range(ordered.size()):
		if ordered[index].get_index() != index:
			_stack.move_child(ordered[index], index)
	_summary.text = "%d/%d resgatadas  ·  %d disponíveis" % [claimed, entries.size(), ready]
	if category == "journey":
		_reset.text = "Objetivos permanentes · sem prazo"
	else:
		var seconds := int(_rewards.call("mission_reset_seconds", category))
		_reset.text = "Renova em %dd %02dh %02dm" % [floori(float(seconds) / 86400.0), floori(float(seconds % 86400) / 3600.0), floori(float(seconds % 3600) / 60.0)]

func _claim(id: String) -> void:
	var result: Dictionary = _rewards.call("claim_mission", id)
	_feedback.text = "Recompensa recebida!" if result.get("ok", false) else str(result.get("error", "Não foi possível resgatar."))
	_feedback.add_theme_color_override("font_color", Design.SUCCESS_TEXT if result.get("ok", false) else Design.OFFENSE)
	_refresh()
