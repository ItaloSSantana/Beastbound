extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Premium = preload("res://scripts/ui/emerald_premium.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Categories := ["daily", "weekly", "journey"]
const Captions := ["Diárias", "Semanais", "Jornada"]
const GOLD_ART = preload("res://ui/emerald/premium/mission_gold.svg")
const CARD_ART = preload("res://ui/emerald/premium/mission_card.svg")
const READY_ART = preload("res://ui/emerald/premium/mission_card_ready.svg")
const FOREST := "res://scenario/emerald_forest/forest.webp"
const ART := "res://ui/emerald/premium/"
const CARD_WIDTH := 1004.0
const CARD_HEIGHT := 182.0
const TAB_ART = preload("res://ui/emerald/premium/mission_tab_active.svg")
const REWARD_ART = preload("res://ui/emerald/premium/mission_reward_slot.svg")
const PROGRESS_ART = preload("res://ui/emerald/premium/mission_progress.svg")
const CLAIM_CHEST = preload("res://ui/emerald/premium/mission_claim_chest.svg")
var category := "daily"
var _rewards: Node
var _scroll: ScrollContainer
var _stack: VBoxContainer
var _tabs: Array[Button] = []
var _tab_dots: Array[Control] = []
var _summary: Label
var _ready_summary: Label
var _title_panel: Panel
var _banner: Panel
var _completion_bar: ProgressBar
var _milestone_host: Control
var _milestones: Array[Panel] = []
var _milestone_icons: Array[TextureRect] = []
var _reset: Label
var _feedback: Label
var _feedback_plate: Panel
var _feedback_tween: Tween
var _rows: Dictionary = {}
var _gold_style: StyleBoxTexture
var _gold_hover: StyleBoxTexture
var _gold_pressed: StyleBoxTexture
var _action_style: StyleBoxTexture
var _action_hover: StyleBoxTexture
var _action_pressed: StyleBoxTexture
var _tab_style: StyleBoxTexture
var _progress_style: StyleBoxTexture
var _reward_style: StyleBoxTexture
var _backdrop: TextureRect
var _backdrop_shade: TextureRect
var _card_style: StyleBoxTexture
var _ready_style: StyleBoxTexture
var _elapsed := 0.0

func _ready() -> void:
	_rewards = get_node("/root/RewardManager")
	_gold_style = _texture_style(GOLD_ART)
	_gold_hover = _gold_style.duplicate() as StyleBoxTexture
	_gold_hover.modulate_color = Color(1.08, 1.06, 1.02)
	_gold_pressed = _gold_style.duplicate() as StyleBoxTexture
	_gold_pressed.modulate_color = Color(0.82, 0.78, 0.70)
	_action_style = _texture_style(preload("res://ui/emerald/premium/mission_action.svg"))
	_action_hover = _action_style.duplicate() as StyleBoxTexture
	_action_hover.modulate_color = Color(1.09, 1.12, 1.06)
	_action_pressed = _action_style.duplicate() as StyleBoxTexture
	_action_pressed.modulate_color = Color(0.76, 0.85, 0.80)
	_tab_style = _texture_style(TAB_ART)
	_reward_style = _texture_style(REWARD_ART)
	_progress_style = _texture_style(PROGRESS_ART)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_progress_style.set_texture_margin(side, 10)
	_card_style = _texture_style(CARD_ART)
	_ready_style = _texture_style(READY_ART)
	var background := ColorRect.new()
	background.color = Emerald.DARK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = Premium.art(self, FOREST, Rect2(0, 170, 1080, 1595), true, Color(0.51, 0.72, 0.59, 0.70))
	_backdrop_shade = Premium.art(self, ART + "mission_backdrop_shade.svg", Rect2(0, 170, 1080, 1595))
	_backdrop_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_title_panel = Panel.new()
	_title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_panel)
	Emerald.rect(_title_panel, Rect2(38, 188, 1004, 76))
	_title_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_title_panel.name = "MissionHeading"
	_title_panel.clip_contents = true
	Premium.art(_title_panel, ART + "mission_medallion.svg", Rect2(4, 6, 62, 62))
	Premium.art(_title_panel, ART + "mission_phase.svg", Rect2(15, 17, 40, 40))
	var page_title := Premium.text(_title_panel, "MISSÕES", Rect2(78, 0, 620, 76), 48, Type.INK)
	Type.label(page_title, Type.FONT_DISPLAY, 48, Type.INK, true)
	Premium.art(_title_panel, ART + "mission_section_rule.svg", Rect2(388, 25, 600, 24))
	for index in range(3):
		var button := _button(self, Rect2(38 + index * 338, 276, 328, 70), Captions[index], select_category.bind(Categories[index]))
		button.name = "MissionTab_" + Categories[index]
		_tabs.append(button)
		var dot := Panel.new()
		dot.name = "ReadyIndicator"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot_style := Emerald.panel_style(Color("#b94f36"), Color("#f4ce8a"))
		dot_style.set_corner_radius_all(12)
		dot.add_theme_stylebox_override("panel", dot_style)
		button.add_child(dot)
		Emerald.rect(dot, Rect2(302, 7, 18, 18))
		dot.hide()
		_tab_dots.append(dot)
	_banner = Premium.plate(self, Rect2(38, 366, 1004, 190))
	_banner.name = "MissionProgress"
	_banner.clip_contents = true
	_banner.add_theme_stylebox_override("panel", _card_style)
	var summary_plate := Control.new()
	summary_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(summary_plate)
	Emerald.rect(summary_plate, Rect2(16, 10, 246, 170))
	var summary_caption := Premium.text(summary_plate, "Resgatadas", Rect2(12, 4, 222, 37), 28, Type.INK)
	summary_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Premium.art(summary_plate, ART + "mission_star.svg", Rect2(22, 52, 58, 58))
	_summary = Premium.text(summary_plate, "", Rect2(87, 41, 145, 78), 60, Type.GOLD_INK)
	Type.label(_summary, Type.FONT_NUMERIC, 60, Type.GOLD_INK, true)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ready_summary = Premium.text(summary_plate, "", Rect2(12, 121, 222, 38), 26, Type.GOLD_INK)
	_ready_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Premium.text(_banner, "Progresso de resgate", Rect2(278, 6, 704, 34), 28, Type.INK, true)
	_milestone_host = Control.new()
	_milestone_host.name = "ClaimMilestones"
	_milestone_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_milestone_host)
	Emerald.rect(_milestone_host, Rect2(278, 40, 708, 108))
	_completion_bar = _progress(_milestone_host, Rect2(18, 70, 642, 17))
	_completion_bar.name = "ClaimProgress"
	Premium.art(_banner, ART + "mission_clock.svg", Rect2(278, 151, 30, 30))
	_reset = Premium.text(_banner, "", Rect2(314, 150, 668, 34), 25, Type.SECONDARY)
	Premium.rule(_banner, Rect2(263, 16, 1, 158))
	# Small milestone ticks connect the illustrations visually to the actual progress.
	_scroll = ScrollContainer.new()
	_scroll.name = "MissionScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	Emerald.rect(_scroll, Rect2(38, 610, 1030, 1050))
	_stack = VBoxContainer.new()
	_stack.custom_minimum_size.x = CARD_WIDTH
	_stack.add_theme_constant_override("separation", 13)
	_scroll.add_child(_stack)
	_feedback_plate = Premium.plate(self, Rect2(38, 1640, 1004, 66), "selected")
	_feedback_plate.name = "MissionFeedback"
	_feedback_plate.hide()
	_feedback = Premium.text(_feedback_plate, "", Rect2(18, 0, 968, 66), 28, Type.INK)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rewards.connect("missions_changed", _refresh)
	_rewards.connect("inventory_changed", _on_inventory)
	_rewards.connect("energy_changed", _on_energy)
	_rewards.call("refresh_mission_journey")
	select_category("daily")
	apply_shared_header_layout(0.0, 0.0)

func apply_shared_header_layout(top: float, bottom: float) -> void:
	if not is_instance_valid(_scroll):
		return
	var start := Emerald.COMPACT_HEADER_HEIGHT + 14.0 + maxf(0.0, top)
	var end := Emerald.NAV_TOP - maxf(0.0, bottom)
	_backdrop.position.y = start - 14.0
	_backdrop.size.y = maxf(1.0, end - _backdrop.position.y)
	_backdrop_shade.position = _backdrop.position
	_backdrop_shade.size = _backdrop.size
	_title_panel.position.y = start
	for tab in _tabs:
		tab.position.y = start + 86.0
	_banner.position.y = start + 166.0
	_scroll.position.y = start + 369.0
	_feedback_plate.position.y = end - 80.0
	_scroll.size.y = maxf(1.0, end - _scroll.position.y - 12.0)

func _texture_style(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 16)
		style.set_content_margin(side, 0)
	return style

func _progress(parent: Control, bounds: Rect2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Design.surface(Color("#0c2828"), Color("#709381")))
	bar.add_theme_stylebox_override("fill", _progress_style)
	parent.add_child(bar)
	Emerald.rect(bar, bounds)
	return bar

func _button(parent: Control, bounds: Rect2, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 30)
	parent.add_child(button)
	Emerald.rect(button, bounds)
	Emerald.glass_button(button)
	button.pressed.connect(callback)
	return button

func _gold_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _gold_style)
	button.add_theme_stylebox_override("hover", _gold_hover)
	button.add_theme_stylebox_override("pressed", _gold_pressed)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color("#213227"))

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 1.0:
		_elapsed = 0.0
		_refresh()

func _on_inventory(_id: StringName, _quantity: int) -> void:
	_refresh()

func _on_energy(_value: int) -> void:
	_refresh()

func select_category(next: String) -> void:
	if next not in Categories:
		return
	category = next
	_feedback.text = ""
	_feedback_plate.hide()
	if is_instance_valid(_feedback_tween):
		_feedback_tween.kill()
	for row in _stack.get_children():
		_stack.remove_child(row)
		row.queue_free()
	_rows.clear()
	for index in range(_tabs.size()):
		Emerald.glass_button(_tabs[index])
		if Categories[index] == category:
			for state in ["normal", "hover", "pressed"]:
				_tabs[index].add_theme_stylebox_override(state, _tab_style)
			_tabs[index].add_theme_color_override("font_color", Type.GOLD_INK)
	_scroll.scroll_vertical = 0
	var entries: Array = _rewards.call("get_missions", category)
	_build_milestones(entries.size())
	for entry in entries:
		_build_row(entry)
	_refresh()

func _build_milestones(count: int) -> void:
	for marker in _milestones:
		_milestone_host.remove_child(marker)
		marker.queue_free()
	_milestones.clear()
	_milestone_icons.clear()
	_completion_bar.max_value = maxi(1, count)
	# Each chest illustration represents a real mission claim, not a bonus chest.
	for index in range(count):
		var x := 18.0 + float(index + 1) * 642.0 / float(count)
		var marker_width := minf(94.0, 642.0 / float(count) - 8.0)
		var marker := Panel.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_milestone_host.add_child(marker)
		Emerald.rect(marker, Rect2(x - marker_width * 0.5, 0, marker_width, 70))
		marker.name = "Milestone_%d" % (index + 1)
		var icon := Premium.art(marker, ART + "mission_claim_chest.svg", Rect2(0, 0, marker_width, 68))
		var tick := Premium.art(marker, "res://map_assets/icons/heroes_check.svg", Rect2(marker_width - 30, 36, 28, 28))
		tick.name = "ClaimedCheck"
		tick.hide()
		var number := Premium.text(marker, str(index + 1), Rect2(0, 87, marker_width, 23), 22, Type.GOLD_INK)
		number.name = "MilestoneNumber"
		var tick_mark := ColorRect.new()
		tick_mark.color = Color("#c1a76b")
		tick_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(tick_mark)
		Emerald.rect(tick_mark, Rect2(marker_width * 0.5 - 1.0, 70, 2, 17))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_milestones.append(marker)
		_milestone_icons.append(icon)

func _mission_icon(metric: String) -> String:
	match metric:
		"kills":
			return ART + "mission_combat.svg"
		"chests":
			return ART + "mission_claim_chest.svg"
		"waves":
			return ART + "mission_waves.svg"
		"phases", "unique_phases", "chapters":
			return ART + "mission_phase.svg"
		"reforges", "enhancements":
			return "res://ui/emerald/anvil.svg"
		"bond_level":
			return "res://icons/heroes_bond.svg"
		_:
			return ART + "rune.svg"

func _build_row(entry: Dictionary) -> void:
	var card := Panel.new()
	var id := str(entry["id"])
	var metric := str(entry.get("metric", ""))
	card.name = "Mission_" + id
	card.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _card_style)
	_stack.add_child(card)
	Premium.art(card, ART + "mission_medallion.svg", Rect2(14, 33, 116, 116))
	Premium.art(card, _mission_icon(metric), Rect2(30, 49, 84, 84))
	var heading := Premium.text(card, str(entry["title"]), Rect2(144, 12, 438, 43), 34, Type.INK, true)
	heading.name = "MissionTitle"
	var description := Premium.text(card, str(entry["description"]), Rect2(144, 54, 438, 66), 28, Type.SECONDARY)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 27)
	description.max_lines_visible = 2
	description.clip_text = true
	var counter := Premium.text(card, "", Rect2(476, 126, 108, 32), 25, Type.GOLD_INK)
	counter.name = "ProgressCount"
	Type.label(counter, Type.FONT_NUMERIC, 25, Type.GOLD_INK)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bar := _progress(card, Rect2(144, 134, 324, 22))
	bar.name = "Progress"
	bar.max_value = int(entry["goal"])

	var rewards: Array[Dictionary] = []
	if int(entry["coins"]) > 0:
		rewards.append({"icon": ART + "coin.svg", "amount": str(entry["coins"]), "name": "Moedas"})
	if int(entry["energy"]) > 0:
		rewards.append({"icon": ART + "energy.svg", "amount": str(entry["energy"]), "name": "Energia"})
	for key in entry["items"]:
		var definition := Catalog.get_item(StringName(key))
		var reward_icon := definition.icon_path if definition != null else ART + "rune.svg"
		if StringName(key) == &"slime_jelly":
			reward_icon = ART + "mission_jelly.svg"
		elif StringName(key) == &"mushroom_spore":
			reward_icon = ART + "mission_spore.svg"
		rewards.append({"icon": reward_icon, "amount": str(entry["items"][key]), "name": definition.display_name if definition != null else str(key)})
	var reward_host := Control.new()
	reward_host.name = "Rewards"
	reward_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(reward_host)
	Emerald.rect(reward_host, Rect2(596, 35, 204, 112))
	var tile_width := minf(102.0, 204.0 / maxf(1.0, float(rewards.size())))
	var reward_start := (204.0 - tile_width * rewards.size()) * 0.5
	for i in range(rewards.size()):
		var reward: Dictionary = rewards[i]
		var tile := Premium.plate(reward_host, Rect2(reward_start + i * tile_width + 3, 0, tile_width - 6, 112), "slot")
		tile.name = "Reward_%d" % i
		tile.add_theme_stylebox_override("panel", _reward_style)
		tile.tooltip_text = str(reward["name"])
		Premium.art(tile, str(reward["icon"]), Rect2((tile_width - 66) * 0.5, 7, 60, 60))
		var quantity := Premium.text(tile, str(reward["amount"]), Rect2(4, 70, tile_width - 14, 36), 28, Type.INK)
		quantity.name = "Quantity"
		Type.label(quantity, Type.FONT_NUMERIC, 28, Type.INK)
		Type.fit_width(quantity, tile_width - 18, 28, 18)
		quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var claim := _button(card, Rect2(811, 50, 177, 82), "Resgatar", _on_action.bind(id))
	claim.name = "Claim_" + id
	claim.add_theme_font_size_override("font_size", 29)
	claim.add_theme_font_override("font", Type.FONT_TITLE)
	var ready_dot := Panel.new()
	ready_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := Emerald.panel_style(Color("#c84e36"), Color("#f4d99b"))
	badge_style.set_corner_radius_all(10)
	ready_dot.add_theme_stylebox_override("panel", badge_style)
	claim.add_child(ready_dot)
	Emerald.rect(ready_dot, Rect2(155, 3, 18, 18))
	ready_dot.hide()
	_rows[id] = {"bar": bar, "counter": counter, "button": claim, "card": card, "state": "", "route": _mission_route(metric), "ready_dot": ready_dot, "heading": heading}

func _mission_route(metric: String) -> StringName:
	match metric:
		"kills", "waves", "phases", "unique_phases", "chapters", "chests":
			return &"adventure"
		"hero_level", "talents", "bond_level":
			return &"heroes"
		"reforges", "enhancements":
			return &"equipment"
		_:
			return &""

func _refresh() -> void:
	if not is_instance_valid(_summary) or _rows.is_empty():
		return
	var entries: Array = _rewards.call("get_missions", category)
	var ready := 0
	var claimed := 0
	var ready_cards: Array[Control] = []
	var active_cards: Array[Control] = []
	var claimed_cards: Array[Control] = []
	for entry in entries:
		var id := str(entry["id"])
		if not _rows.has(id):
			continue
		var row: Dictionary = _rows[id]
		row["bar"].value = int(entry["progress"])
		row["counter"].text = "%d/%d" % [int(entry["progress"]), int(entry["goal"])]
		var button := row["button"] as Button
		var card := row["card"] as Panel
		var is_claimed := bool(entry["claimed"])
		var is_ready := bool(entry["ready"]) and not is_claimed
		var state := "claimed" if is_claimed else "ready" if is_ready else "active"
		if row["state"] != state:
			row["state"] = state
			Emerald.glass_button(button)
			if is_ready:
				_gold_button(button)
			elif not is_claimed:
				button.add_theme_stylebox_override("normal", _action_style)
				button.add_theme_stylebox_override("hover", _action_hover)
				button.add_theme_stylebox_override("pressed", _action_pressed)
			button.text = "Resgatado" if is_claimed else "Resgatar" if is_ready else "Ir"
			button.disabled = is_claimed or (not is_ready and StringName(row["route"]).is_empty())
			(row["ready_dot"] as Control).visible = is_ready
			card.add_theme_stylebox_override("panel", _ready_style if is_ready else _card_style)
			(row["heading"] as Label).add_theme_color_override("font_color", Type.GOLD_INK if is_ready else Type.INK)
			(row["counter"] as Label).add_theme_color_override("font_color", Color("#b4e4a2") if is_ready else Type.SECONDARY)
			card.modulate = Color(0.75, 0.82, 0.77) if is_claimed else Color.WHITE
		if is_claimed:
			claimed += 1
			claimed_cards.append(card)
		elif is_ready:
			ready += 1
			ready_cards.append(card)
		else:
			active_cards.append(card)
	var ordered := ready_cards + active_cards + claimed_cards
	for index in range(ordered.size()):
		if ordered[index].get_index() != index:
			_stack.move_child(ordered[index], index)
	_summary.text = "%d/%d" % [claimed, entries.size()]
	Type.fit_width(_summary, 140, 60, 37)
	_ready_summary.text = "%d disponíveis" % ready
	_completion_bar.max_value = maxi(1, entries.size())
	_completion_bar.value = claimed
	for index in range(_milestones.size()):
		var done := index < claimed
		_milestone_icons[index].texture = CLAIM_CHEST
		_milestone_icons[index].modulate = Color.WHITE if done else Color(0.60, 0.67, 0.63)
		(_milestones[index].get_node("ClaimedCheck") as TextureRect).visible = done
		(_milestones[index].get_node("MilestoneNumber") as Label).add_theme_color_override("font_color", Color("#b6e49e") if done else Type.GOLD_INK)
		_milestones[index].tooltip_text = "Missão resgatada" if done else "Marco de resgate pendente"
	for index in range(Categories.size()):
		var group: Array = entries if Categories[index] == category else _rewards.call("get_missions", Categories[index])
		var pending := false
		for mission in group:
			if bool(mission["ready"]) and not bool(mission["claimed"]):
				pending = true
				break
		_tab_dots[index].visible = pending
	if category == "journey":
		_reset.text = "Objetivos permanentes · sem prazo"
	else:
		var seconds := int(_rewards.call("mission_reset_seconds", category))
		_reset.text = "Renova em %dd %02dh %02dm" % [floori(float(seconds) / 86400.0), floori(float(seconds % 86400) / 3600.0), floori(float(seconds % 3600) / 60.0)]

func _on_action(id: String) -> void:
	# Re-read live state; don't grant rewards or navigate from a stale visual state.
	for entry in _rewards.call("get_missions", category):
		if str(entry["id"]) != id or bool(entry["claimed"]):
			continue
		if bool(entry["ready"]):
			_claim(id)
		else:
			var route := _mission_route(str(entry.get("metric", "")))
			var shell := get_tree().current_scene
			if not route.is_empty() and is_instance_valid(shell) and shell.has_method("navigate"):
				shell.call_deferred("navigate", route)
		return

func _claim(id: String) -> void:
	var result: Dictionary = _rewards.call("claim_mission", id)
	_feedback.text = "Recompensa recebida!" if result.get("ok", false) else str(result.get("error", "Não foi possível resgatar."))
	_feedback.add_theme_color_override("font_color", Design.SUCCESS_TEXT if result.get("ok", false) else Design.OFFENSE)
	Type.fit_width(_feedback, 960, 28, 20)
	if is_instance_valid(_feedback_tween):
		_feedback_tween.kill()
	_feedback_plate.modulate.a = 0.0
	_feedback_plate.show()
	_feedback_tween = create_tween()
	_feedback_tween.tween_property(_feedback_plate, "modulate:a", 1.0, 0.14)
	_feedback_tween.tween_interval(2.4)
	_feedback_tween.tween_property(_feedback_plate, "modulate:a", 0.0, 0.22)
	_feedback_tween.tween_callback(_feedback_plate.hide)
	_refresh()
