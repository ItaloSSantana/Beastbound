extends Control

signal close_requested

const Type = preload("res://scripts/ui/emerald_typography.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Art = preload("res://scripts/profile/profile_reference_art.gd")
const CATEGORIES: Array[StringName] = [&"all", &"common", &"elite", &"boss"]
const CATEGORY_LABELS := {&"all": "TODOS", &"common": "COMUNS", &"elite": "ELITES", &"boss": "CHEFES"}
const Services = preload("res://scripts/core/service_access.gd")
const FigmaUI = preload("res://scripts/ui/figma_adventure_ui.gd")
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")

const BestiaryVM = preload("res://scripts/ui/bestiary_view_model.gd")
var _vm := BestiaryVM.new()
var _list: VBoxContainer
var _summary: Label
var _category: StringName = &"all"
var _filter_buttons: Dictionary = {}
var _header_count: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_vm.configure(Services.resolve(self, &"BestiaryManager"))
	_build()
	_vm.state_changed.connect(_refresh)

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.name = "BestiaryBackdrop"
	shade.color = Color("#081E28")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame := Control.new()
	frame.name = "BestiaryFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(frame)
	var view := get_viewport_rect().size
	var factor := minf(view.x / 390.0, maxf(1.0, view.y) / (973.0 * FigmaUI.VERTICAL_RATIO))
	frame.position = Vector2((view.x - 390.0 * factor) * 0.5, 0)
	frame.scale = Vector2(factor, factor * FigmaUI.VERTICAL_RATIO)
	frame.size = Vector2(390, 973)
	var header := PanelContainer.new()
	header.name = "BestiaryHeader"
	header.position = Vector2(14, 14)
	header.size = Vector2(362, 62)
	header.add_theme_stylebox_override("panel", FigmaSkin.compact_surface("panel"))
	frame.add_child(header)
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	header.add_child(header_row)
	var emblem := TextureRect.new()
	emblem.custom_minimum_size = Vector2(34, 34)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture = FigmaSkin.icon("bestiary", Royal.icon("bestiary"))
	header_row.add_child(emblem)
	var title_column := VBoxContainer.new()
	title_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_column.add_theme_constant_override("separation", 1)
	header_row.add_child(title_column)
	var title := _label("Bestiário", 15, Type.GOLD_INK)
	title_column.add_child(title)
	_summary = _label("", 9, Type.SECONDARY)
	_summary.custom_minimum_size.y = 0
	title_column.add_child(_summary)
	var close := _button(frame, Rect2(910, 20, 76, 76), "×", func() -> void: close_requested.emit())
	close.name = "CloseBestiary"
	close.position = Vector2(335, 23)
	close.size = Vector2(40, 40)
	close.text = ""
	close.add_theme_stylebox_override("normal", FigmaSkin.compact_surface("tile"))
	close.add_theme_stylebox_override("hover", FigmaSkin.compact_surface("tile"))
	var close_icon := TextureRect.new()
	close_icon.name = "BestiaryCloseIcon"
	close_icon.texture = FigmaSkin.icon("close", Royal.icon("close"))
	close_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	close_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	close_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_icon.position = Vector2(12, 12)
	close_icon.size = Vector2(16, 16)
	close.add_child(close_icon)
	var filters := HBoxContainer.new()
	filters.name = "BestiaryFilters"
	filters.position = Vector2(14, 84)
	filters.size = Vector2(362, 36)
	filters.add_theme_constant_override("separation", 6)
	frame.add_child(filters)
	for category in CATEGORIES:
		var button := _button(filters, Rect2(), str(CATEGORY_LABELS[category]), func() -> void: _set_category(category))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 34
		_filter_buttons[category] = button
	var scroll := ScrollContainer.new()
	scroll.name = "BestiaryScroll"
	scroll.position = Vector2(14, 130)
	scroll.size = Vector2(362, 829)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(scroll)
	Royal.scroll_skin(scroll)
	_list = VBoxContainer.new()
	_list.name = "BestiaryEntries"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_refresh()

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 34)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FigmaSkin.apply_compact_button(button)
	button.add_theme_font_override("font", FigmaUI.BODY)
	button.add_theme_font_size_override("font_size", 10)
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
	if _list == null or not _vm.available():
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_summary.text = _vm.summary()
	for category in CATEGORIES:
		var button := _filter_buttons.get(category) as Button
		if button != null:
			FigmaSkin.apply_compact_button(button, category == _category)
	var entries: Array[Dictionary] = _vm.entries(_category)
	for entry in entries:
		_list.add_child(_entry_card(entry))
	if entries.is_empty():
		_list.add_child(_label("Nenhuma entrada nesta categoria.", 10, Type.SECONDARY))

func _entry_card(entry: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size.y = 0 if bool(entry.get("discovered", false)) else 58
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", FigmaSkin.compact_surface("tile", Color.WHITE if bool(entry.get("discovered", false)) else Color("#AABBC0")))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(58, 58)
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
	copy.add_theme_constant_override("separation", 4)
	body.add_child(copy)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	copy.add_child(name_row)
	var display_name := _label(str(entry.get("display_name", "Criatura desconhecida")) if bool(entry.get("discovered", false)) else "Criatura desconhecida", 11, Type.GOLD_INK if bool(entry.get("discovered", false)) else Type.SECONDARY)
	display_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(display_name)
	var kind := _label(BestiaryVM.role_label(StringName(entry.get("role", &"unknown"))) if bool(entry.get("discovered", false)) else str(entry.get("rarity_label", "Comum")), 8, Type.SECONDARY)
	name_row.add_child(kind)
	if bool(entry.get("discovered", false)):
		var meta := _label("%s  ·  %d derrotas" % [str(entry.get("region_name", "Floresta Esmeralda")), int(entry.get("defeats", 0))], 8, Type.SECONDARY)
		meta.custom_minimum_size.y = 0
		copy.add_child(meta)
		var stats_row := HBoxContainer.new()
		stats_row.add_theme_constant_override("separation", 4)
		copy.add_child(stats_row)
		for stat in [["HP", int(entry.get("hp", 0))], ["ATQ", int(entry.get("attack", 0))], ["DEF", int(entry.get("defense", 0))], ["VEL", "%.2f" % float(entry.get("attack_speed", 0.0))]]:
			var stat_card := PanelContainer.new()
			stat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stat_card.add_theme_stylebox_override("panel", FigmaSkin.compact_surface("tile"))
			stats_row.add_child(stat_card)
			var value := _label("%s  %s" % [str(stat[0]), str(stat[1])], 8, Type.INK)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.custom_minimum_size.y = 22
			stat_card.add_child(value)
		var description := _label(str(entry.get("description", "")), 8, Type.SECONDARY)
		description.custom_minimum_size.y = 0
		copy.add_child(description)
		var reward_summary := BestiaryVM.reward_summary(entry.get("rewards", {}))
		if not reward_summary.is_empty():
			var rewards := _label("RECOMPENSAS POSSÍVEIS  ·  " + reward_summary, 7, FigmaUI.GOLD)
			rewards.custom_minimum_size.y = 0
			copy.add_child(rewards)
	else:
		var detail := _label("Região e ficha ocultas · Encontre em batalha", 8, Type.SECONDARY)
		detail.custom_minimum_size.y = 0
		copy.add_child(detail)
	for child in copy.get_children():
		if child is Label:
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", FigmaUI.BODY)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
