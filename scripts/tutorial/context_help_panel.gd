extends Control

## Reusable help overlay with copy driven by the project's mechanics catalog.
const Catalog = preload("res://scripts/tutorial/tutorial_catalog.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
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
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(830, 320)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", Design.surface(Design.SURFACE, Design.GOLD))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	_title = Label.new()
	Type.label(_title, Type.FONT_TITLE, 34, Type.GOLD_INK)
	column.add_child(_title)
	_topics = OptionButton.new()
	_topics.name = "HelpTopics"
	_topics.custom_minimum_size.y = 56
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
	Type.label(_body, Type.FONT_BODY, 24, Type.SECONDARY)
	column.add_child(_body)
	var button := Button.new()
	button.text = "ENTENDI"
	button.custom_minimum_size = Vector2(0, 68)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Emerald.glass_button(button, true)
	button.pressed.connect(close)
	column.add_child(button)

func open_topic(topic_id: StringName) -> bool:
	var topic := Catalog.get_help(topic_id)
	if topic.is_empty() or not is_instance_valid(_title) or not is_instance_valid(_body):
		return false
	_title.text = str(topic.get("title", "Ajuda"))
	_body.text = str(topic.get("body", ""))
	if is_instance_valid(_topics):
		_topics.select(0)
	visible = true
	return true

func open_index() -> void:
	if not is_instance_valid(_title) or not is_instance_valid(_body):
		return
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
