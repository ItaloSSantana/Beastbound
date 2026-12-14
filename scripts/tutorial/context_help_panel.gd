extends Control

## Reusable help overlay with copy driven by the project's mechanics catalog.
const Catalog = preload("res://scripts/tutorial/tutorial_catalog.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Art = preload("res://scripts/profile/profile_reference_art.gd")
var _header_title: Label
var _emblem: TextureRect
var _scroll: ScrollContainer
var _title: Label
var _body: Label
var _topics: OptionButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.035, 0.74)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed: close()
	)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := Panel.new()
	frame.name = "HelpFrame"
	frame.position = Vector2(28, 76)
	frame.size = Vector2(1024, 1768)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	Art.secondary_header(frame, "help", Royal.icon("help"))
	add_child(frame)
	_header_title = Emerald.label(frame, "AJUDA", Art.secondary_title_rect(), 48, Type.GOLD_INK)
	_header_title.name = "HelpHeaderTitle"
	_header_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	Type.label(_header_title, Type.FONT_DISPLAY, 52, Type.GOLD_INK, true)
	_emblem = frame.get_node_or_null("RoyalEmblemPlate/RoyalEmblem") as TextureRect
	var dismiss := Button.new()
	dismiss.name = "CloseHelp"
	dismiss.position = Vector2(909, 12)
	Royal.close_button(dismiss)
	Art.close_button(dismiss)
	dismiss.pressed.connect(close)
	frame.add_child(dismiss)
	var subtitle := Emerald.label(frame, "Informações sobre o Beastbound", Rect2(40, 112, 944, 42), 26, Type.SECONDARY)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll = ScrollContainer.new()
	_scroll.name = "HelpScroll"
	_scroll.position = Vector2(34, 180)
	_scroll.size = Vector2(956, 1520)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	frame.add_child(_scroll)
	Royal.scroll_skin(_scroll)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Art.secondary_card(panel)
	_scroll.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	margin.add_child(column)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Type.label(_title, Type.FONT_TITLE, 34, Type.GOLD_INK)
	column.add_child(_title)
	_topics = OptionButton.new()
	_topics.name = "HelpTopics"
	_topics.custom_minimum_size.y = 76
	Art.secondary_button(_topics)
	_topics.add_theme_font_size_override("font_size", 28)
	_topics.add_item("Escolha um assunto")
	for topic_id in Catalog.get_help_topics():
		var topic: Dictionary = Catalog.get_help(topic_id)
		_topics.add_item(str(topic.get("title", topic_id)))
		_topics.set_item_metadata(_topics.item_count - 1, String(topic_id))
	_topics.item_selected.connect(_on_topic_selected)
	column.add_child(_topics)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Type.label(_body, Type.FONT_BODY, 30, Type.INK)
	_body.add_theme_constant_override("line_spacing", 10)
	column.add_child(_body)
	var button := Button.new()
	button.text = "ENTENDI"
	button.custom_minimum_size = Vector2(0, 68)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Art.secondary_button(button, true)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(close)
	column.add_child(button)

func _set_mode(about: bool) -> void:
	_header_title.text = "SOBRE O JOGO" if about else "AJUDA"
	_header_title.clip_text = true
	Type.fit_width(_header_title, _header_title.size.x - 16.0, 52, 30)
	if _emblem != null:
		var key := "scroll" if about else "help"
		_emblem.texture = Art.icon(key, Royal.icon(key))
	_topics.visible = not about
	_scroll.scroll_vertical = 0

func open_about() -> void:
	if not is_instance_valid(_title):
		return
	_set_mode(true)
	_title.text = "Beastbound — Experimental"
	_body.text = "Versão %s\n\nPerfil local e sistemas de campanha disponíveis neste dispositivo." % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	visible = true

func open_topic(topic_id: StringName) -> bool:
	var topic := Catalog.get_help(topic_id)
	if topic.is_empty() or not is_instance_valid(_title) or not is_instance_valid(_body):
		return false
	_set_mode(false)
	_title.text = str(topic.get("title", "Ajuda"))
	_body.text = str(topic.get("body", ""))
	if is_instance_valid(_topics):
		_topics.select(0)
	visible = true
	return true

func open_index() -> void:
	if not is_instance_valid(_title) or not is_instance_valid(_body):
		return
	_set_mode(false)
	_title.text = "Ajuda contextual"
	_body.text = "Selecione um assunto para consultar informações sobre as regras atuais do jogo."
	_topics.select(0)
	visible = true

func _on_topic_selected(index: int) -> void:
	if index <= 0 or index >= _topics.item_count:
		return
	var topic_id := StringName(_topics.get_item_metadata(index))
	var topic: Dictionary = Catalog.get_help(topic_id)
	_title.text = str(topic.get("title", "Ajuda"))
	_body.text = str(topic.get("body", ""))

func close() -> void:
	visible = false
