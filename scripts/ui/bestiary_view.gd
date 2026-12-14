extends Control

signal close_requested

const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Art = preload("res://scripts/profile/profile_reference_art.gd")
const Content = preload("res://scripts/combat/enemy_content_catalog.gd")
const CATEGORIES: Array[StringName] = [&"all", &"common", &"elite", &"boss"]
const CATEGORY_LABELS := {&"all": "TODOS", &"common": "COMUNS", &"elite": "ELITES", &"boss": "CHEFES"}

var _manager: Node
var _list: VBoxContainer
var _summary: Label
var _category: StringName = &"all"
var _filter_buttons: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_manager = get_node_or_null("/root/BestiaryManager")
	_build()
	if _manager != null and _manager.has_signal("state_changed"):
		_manager.state_changed.connect(_refresh)

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color("#071315")
	shade.modulate.a = 0.94
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame := Panel.new()
	frame.name = "BestiaryFrame"
	frame.position = Vector2(28, 76)
	frame.size = Vector2(1024, 1768)
	Art.secondary_header(frame, "bestiary", Royal.icon("bestiary"), 150)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(frame)
	var title := Emerald.label(frame, "BESTIÁRIO", Art.secondary_title_rect(), 48, Type.GOLD_INK)
	Type.label(title, Type.FONT_DISPLAY, 52, Type.GOLD_INK, true)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.clip_text = true
	Type.fit_width(title, title.size.x - 16.0, 52, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary = Emerald.label(frame, "", Rect2(40, 110, 944, 38), 26, Type.SECONDARY)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.autowrap_mode = TextServer.AUTOWRAP_OFF
	_summary.clip_text = true
	var close := _button(frame, Rect2(910, 20, 76, 76), "×", func() -> void: close_requested.emit())
	close.name = "CloseBestiary"
	close.position = Vector2(909, 12)
	Royal.close_button(close)
	Art.close_button(close)
	var filters := HBoxContainer.new()
	filters.position = Vector2(34, 166)
	filters.size = Vector2(956, 82)
	filters.add_theme_constant_override("separation", 10)
	frame.add_child(filters)
	for category in CATEGORIES:
		var button := _button(filters, Rect2(), str(CATEGORY_LABELS[category]), func() -> void: _set_category(category))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 82
		_filter_buttons[category] = button
	var scroll := ScrollContainer.new()
	scroll.name = "BestiaryScroll"
	scroll.position = Vector2(34, 268)
	scroll.size = Vector2(956, 1432)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_child(scroll)
	Royal.scroll_skin(scroll)
	_list = VBoxContainer.new()
	_list.name = "BestiaryEntries"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 18)
	scroll.add_child(_list)
	_refresh()

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(100, 64)
	Art.secondary_button(button)
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	parent.add_child(button)
	if rect.size != Vector2.ZERO:
		button.position = rect.position
		button.size = rect.size
	return button

func _set_category(category: StringName) -> void:
	_category = category
	_refresh()

func _refresh() -> void:
	if _list == null or _manager == null:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var overview: Dictionary = _manager.call("get_overview")
	_summary.text = "%d / %d descobertos   ·   %d derrotas registradas" % [int(overview.get("discovered_count", 0)), int(overview.get("catalog_count", 0)), int(overview.get("total_defeats", 0))]
	Type.fit_width(_summary, _summary.size.x - 12.0, 26, 20)
	for category in CATEGORIES:
		var button := _filter_buttons.get(category) as Button
		if button != null:
			Art.secondary_button(button, category == _category)
	var entries: Array[Dictionary] = _manager.call("get_catalog_entries", _category)
	for entry in entries:
		_list.add_child(_entry_card(entry))
	if entries.is_empty():
		Emerald.label(_list, "Nenhuma entrada nesta categoria.", Rect2(), 25, Type.SECONDARY)

func _entry_card(entry: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size.y = 0
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Art.secondary_card(card, bool(entry.get("discovered", false)) and String(entry.get("role", "")) == "boss")
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	margin.add_child(body)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(122, 122)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var visual_path := str(entry.get("visual_path", ""))
	if not visual_path.is_empty() and ResourceLoader.exists(visual_path):
		portrait.texture = load(visual_path) as Texture2D
	if portrait.texture == null:
		portrait.texture = load("res://ui/emerald/hero_locked.svg") as Texture2D
	body.add_child(portrait)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 8)
	body.add_child(copy)
	var display_name := Emerald.label(copy, str(entry.get("display_name", "Inimigo desconhecido")), Rect2(), 30, Type.GOLD_INK)
	display_name.add_theme_font_override("font", Type.FONT_TITLE)
	var meta := "%s   ·   %d derrotas" % [_role_label(StringName(entry.get("role", &"unknown"))), int(entry.get("defeats", 0))] if bool(entry["discovered"]) else "Ainda não encontrado"
	Emerald.label(copy, meta, Rect2(), 25, Type.SECONDARY)
	Emerald.label(copy, str(entry.get("description", "")), Rect2(), 25, Type.INK)
	if bool(entry["discovered"]):
		Emerald.label(copy, "Região: " + str(entry["region_name"]), Rect2(), 24, Type.SECONDARY)
		var stats := "HP %d   ·   Ataque %d   ·   Defesa %d   ·   Vel. %.2f" % [int(entry["hp"]), int(entry["attack"]), int(entry["defense"]), float(entry["attack_speed"])]
		Emerald.label(copy, stats, Rect2(), 24, Type.INK)
		var traits := _trait_summary(entry)
		if not traits.is_empty():
			Emerald.label(copy, traits, Rect2(), 24, Emerald.PALE)
		var reward_summary := _reward_summary(entry.get("rewards", {}))
		if not reward_summary.is_empty():
			Emerald.label(copy, "Recompensas possíveis: " + reward_summary, Rect2(), 23, Type.SECONDARY)
	for child in copy.get_children():
		if child is Label:
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card

func _role_label(role: StringName) -> String:
	match role:
		&"common": return "Comum"
		&"elite": return "Elite"
		&"boss": return "Chefe"
	return "Desconhecido"

func _trait_summary(entry: Dictionary) -> String:
	var parts := PackedStringArray()
	var resistances: Dictionary = entry.get("resistances", {})
	for key in resistances:
		parts.append("%s %+.0f%%" % [_stat_name(str(key)), float(resistances[key]) * 100.0])
	var weaknesses: Dictionary = entry.get("weaknesses", {})
	for key in weaknesses:
		parts.append("Fraqueza: %s %+.0f%%" % [_stat_name(str(key)), absf(float(weaknesses[key])) * 100.0])
	for raw_id in entry.get("abilities", []):
		var ability := Content.get_ability(StringName(raw_id))
		parts.append("Habilidade: %s" % (ability.display_name if ability != null else str(raw_id)))
	for raw_id in entry.get("passives", []):
		var passive := Content.get_passive(StringName(raw_id))
		parts.append("Passiva: %s" % (passive.display_name if passive != null else str(raw_id)))
	for raw_id in entry.get("effects", []):
		parts.append("Efeito: %s" % str(raw_id))
	return "   ·   ".join(parts)

func _stat_name(key: String) -> String:
	return key.trim_prefix("resist_").replace("_", " ").capitalize()

func _reward_summary(rewards: Variant) -> String:
	if not rewards is Dictionary or rewards.is_empty():
		return ""
	var result := "%d–%d moedas, %d XP" % [int(rewards.get("coins_min", 0)), int(rewards.get("coins_max", 0)), int(rewards.get("experience", 0))]
	var drops: Variant = rewards.get("drops", [])
	for drop in drops:
		if drop is Dictionary:
			result += ", " + String(drop.get("item_id", &""))
	return result
