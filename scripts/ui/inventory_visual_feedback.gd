extends Node

const ModernDesign = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Premium = preload("res://scripts/ui/emerald_premium.gd")
const ItemDetailSkin = preload("res://scripts/ui/item_detail_skin.gd")
const InventorySkin = preload("res://scripts/ui/emerald_inventory_skin.gd")
const AutoLootConfigModalScript = preload("res://scripts/ui/auto_loot_config_modal.gd")
const EquipmentTransferModalScript = preload("res://scripts/ui/equipment_transfer_modal.gd")

@export_enum("Dados reais", "Prévia de raridades", "Prévia vazia", "Prévia cheia") var preview_mode: int = 0

const PRESS_SCALE := ModernDesign.PRESS_SCALE
const VISUAL_TRANSITION := 0.22
const CLICK_DRAG_DEADZONE := 16.0
const CARD_WIDTH := 224.0
const CARD_HEIGHT := 224.0
const MULTI_CARD_HEIGHT := 224.0
const CARD_GAP_X := 13.5
const CARD_GAP_Y := 20.0
const CARD_STEP_X := CARD_WIDTH + CARD_GAP_X
const CARD_STEP_Y := CARD_HEIGHT + CARD_GAP_Y
const MULTI_CARD_STEP_Y := MULTI_CARD_HEIGHT + CARD_GAP_Y
const GRID_WIDTH := 938.0
const ITEM_NAME_COLOR := Color(0.972549, 0.901961, 0.933333, 1.0)
const SELECTED_ITEM_NAME_COLOR := Color(1.0, 0.898039, 0.709804, 1.0)
const FILTER_SELECTED_COLOR := Color(1.0, 0.878431, 0.662745, 1.0)
const FILTER_IDLE_COLOR := Color(0.862745, 0.772549, 0.87451, 1.0)
const CHECKBOX_EMPTY_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/checkbox_empty.svg")
const CHECKBOX_MARKED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/checkbox_marked.svg")
const LOCK_TEXTURE := preload("res://inventory_ui/Components/beastbound/icons/heroes_lock.svg")
const SLOT_OCCUPIED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg")
const SLOT_SELECTED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/category_current.svg")
const CATEGORY_SELECTED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/category_current.svg")
const MODAL_PANEL_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/panel_expanded.svg")
const MODAL_BUTTON_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

@onready var _screen: Control = get_parent() as Control
@onready var _press_feedback: Node = get_node("PressFeedback")
@onready var _item_viewport: ScrollContainer = _screen.get_node("Conteudo/ItemViewport") as ScrollContainer
@onready var _item_grid: Control = _item_viewport.get_node("ItemGrid") as Control
@onready var _scroll_track: Control = _screen.get_node("Conteudo/ScrollbarTrack") as Control
@onready var _scroll_thumb: Control = _screen.get_node("Conteudo/ScrollbarThumb") as Control
@onready var _selection_checkbox: TextureRect = _screen.get_node("Conteudo/SelectionCheckbox") as TextureRect
@onready var _selection_label: Label = _screen.get_node("Conteudo/SelectionLabel") as Label
@onready var _panel_title: Label = _screen.get_node("Conteudo/PanelTitle") as Label
@onready var _capacity_count: Label = _screen.get_node("Conteudo/CapacityCount") as Label
@onready var _capacity_text: Label = _screen.get_node("Conteudo/CapacityText") as Label
@onready var _selected_caption: Label = _screen.get_node("Conteudo/SelectedCaption") as Label
@onready var _selected_item_name: Label = _screen.get_node("Conteudo/SelectedItemName") as Label
@onready var _selected_quantity: Label = _screen.get_node("Conteudo/SelectedQuantity") as Label

var _reward_manager: Node
var _card_template: Control
var _font_exo: Font
var _font_nunito: Font
var _targets: Array[Dictionary] = []
var _pressed_by_pointer: Dictionary = {}
var _card_by_item_id: Dictionary = {}
var _inventory_items: Array[Dictionary] = []
var _selected_item_id: StringName = &""
var _selected_item_ids: Dictionary = {}
var _active_filter := "all"
const EquipmentPresentation = preload("res://scripts/ui/equipment_presentation.gd")
var _sort_by_rarity := false
var _multi_select := false
var _is_reserve_view := false
var _reserve_royal_frame: Panel
var _reserve_royal_close: Control
var _refresh_queued := false
var _reforge_view: Control
var _auto_loot_modal: Control
var _equipment_transfer_modal: Control
var _confirmation_overlay: Control
var _confirmation_panel: Control
var _confirmation_items: Array[Dictionary] = []
var _bulk_panel: Control
var _bulk_hint: Control
var _bulk_checkbox: TextureRect
var _bulk_count: Label
var _bulk_discard: Control
var _capacity_fill: TextureRect
var _management_button: Control
var _inline_item_panel: Panel
var _inline_close_tween: Tween
var _closing_inline_panel: Panel
var _visible_count_label: Label
var _category_tween: Tween
var _visual_tweens: Dictionary = {}
var _emerald_enabled: bool = false
var _emerald_view_height: float = 1375.0
var _emerald_header_panel: Control


func _ready() -> void:
	_emerald_enabled = _screen.has_meta("emerald_shared_header")
	_reward_manager = get_node("/root/RewardManager")
	_font_exo = load("res://inventory_ui/Components/beastbound/fonts/Exo2.ttf") as Font
	_font_nunito = load("res://inventory_ui/Components/beastbound/fonts/Nunito.ttf") as Font
	_card_template = _item_grid.get_node_or_null("ItemCard01") as Control
	if _card_template == null:
		push_error("A cena de Inventário não contém o cartão visual ItemCard01.")
		return
	_card_template.visible = false
	_card_template.size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	_create_bulk_controls()
	_build_overhaul_layout()
	_apply_modern_layout()
	if _emerald_enabled:
		_apply_emerald_inventory_layout()
	_register_base_targets()
	_register_target(_management_button, [_management_button], "management")
	_connect_reward_signals()
	_refresh_inventory()
	_update_mode_visuals()

	var vertical_bar := _item_viewport.get_v_scroll_bar()
	if not vertical_bar.value_changed.is_connected(_sync_scroll_indicator):
		vertical_bar.value_changed.connect(_sync_scroll_indicator)
	if not _item_viewport.resized.is_connected(_sync_scroll_indicator):
		_item_viewport.resized.connect(_sync_scroll_indicator)
	if not _item_grid.resized.is_connected(_sync_scroll_indicator):
		_item_grid.resized.connect(_sync_scroll_indicator)
	call_deferred("_sync_scroll_indicator")
	get_tree().root.focus_exited.connect(_cancel_presses)
	tree_exiting.connect(_cancel_presses)
	tree_exiting.connect(_close_confirmation_overlay)


func _build_overhaul_layout() -> void:
	# O espaçamento horizontal e as alturas dos controles seguem item-equipment.css
	# (container de 1080 px, 2 cqw de margem interna e 1,3 cqw de intervalo).
	var content := _screen.get_node("Conteudo") as Control
	_panel_title.position = Vector2(59.4, 141.0)
	_capacity_count.position = Vector2(59.4, 172.0)
	_capacity_count.size = Vector2(175.0, 50.5)
	_capacity_count.add_theme_font_size_override("font_size", 46)
	_capacity_text.position = Vector2(232.0, 180.0)
	_capacity_text.size = Vector2(260.0, 40.0)
	_capacity_text.add_theme_font_size_override("font_size", 30)
	var track := TextureRect.new()
	track.name = "CapacityTrackA2"
	track.position = Vector2(59.4, 240.3)
	track.size = Vector2(961.2, 21.06)
	track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track.texture = load("res://inventory_ui/Components/beastbound/ui/bar_track.svg") as Texture2D
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(track)
	_capacity_fill = TextureRect.new()
	_capacity_fill.name = "Fill"
	_capacity_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_capacity_fill.texture = load("res://inventory_ui/Components/beastbound/ui/bar_xp_fill.svg") as Texture2D
	_capacity_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_capacity_fill)
	_add_bulk_label(content, "Capacidade atual do inventário", Vector2(59.4, 280.0), Vector2(700.0, 34.0), 25, Color(0.77, 0.68, 0.80), false)
	_add_a2_action(content, "Expandir inventário", Vector2(572.3, 136.6), Vector2(448.3, 90.18), "expand")
	_add_a2_action(content, "Reserva", Vector2(59.4, 321.5), Vector2(311.0, 90.18), "reserve")
	_add_a2_action(content, "Loot automático", Vector2(384.5, 321.5), Vector2(311.0, 90.18), "loot")
	var selection_button := content.get_node("SelectionButton") as Control
	selection_button.position = Vector2(709.5, 321.5)
	selection_button.size = Vector2(308.2, 90.18)
	_selection_checkbox.position = Vector2(731.0, 343.5)
	_selection_label.position = Vector2(786.0, 321.5)
	_selection_label.size = Vector2(226.0, 90.18)
	for name in ["CategoryTrack", "CategorySelected", "CategoryLabel1", "CategoryLabel2", "CategoryLabel3"]:
		var category := content.get_node(name) as Control
		category.position.y = 424.5
		category.size.y = 75.6
	var categories := [["CategoryLabel1", "Todos", 59.4, 251.8], ["CategoryLabel2", "Materiais", 324.2, 307.0], ["CategoryLabel3", "Equipamentos", 644.1, 376.5]]
	for entry in categories:
		var label := content.get_node(entry[0]) as Label
		label.text = entry[1]
		label.position.x = entry[2]
		label.size.x = entry[3]
		label.add_theme_font_size_override("font_size", 30)
	_add_a2_action(content, "Filtros", Vector2(59.4, 512.8), Vector2(473.6, 90.18), "filter")
	_add_a2_action(content, "Ordenação", Vector2(547.0, 512.8), Vector2(473.6, 90.18), "sort")
	_bulk_hint.position.y = 605.0
	_bulk_panel.position.y = 1269.4
	(_screen.get_node("Conteudo/CraftingLabel") as Label).text = "FORJA"
	(_screen.get_node("Conteudo/CraftingIcon") as TextureRect).texture = _a2_icon("anvil")
	var panel := content.get_node("InventoryPanel") as Control
	panel.size.y = 1074.0
	var footer := NinePatchRect.new()
	footer.name = "A2FooterPanel"
	footer.texture = MODAL_PANEL_TEXTURE
	footer.patch_margin_left = 40
	footer.patch_margin_right = 40
	footer.patch_margin_top = 40
	footer.patch_margin_bottom = 40
	footer.position = Vector2(37.8, 1215.0)
	footer.size = Vector2(1004.4, 310.0)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(footer)
	content.move_child(footer, panel.get_index() + 1)
	_selected_item_name.position = Vector2(59.4, 1235.6)
	_selected_item_name.size = Vector2(700.0, 48.0)
	_selected_quantity.position = Vector2(800.0, 1235.6)
	_selected_quantity.size = Vector2(220.0, 48.0)
	for action_name in ["ActionEquip", "ActionDiscard", "ActionLock", "ActionDetails"]:
		var action := content.get_node(action_name) as Control
		action.position.y = 1294.8
		action.size.y = 99.4
		(action.get_node("Background") as Control).size.y = 99.4
		var action_icon := action.get_node("Icon") as Control
		var caption := action.get_node("Caption") as Label
		action_icon.position = Vector2(18.0, 28.7)
		action_icon.size = Vector2(42.0, 42.0)
		caption.position = Vector2(62.0, 18.7)
		caption.size = Vector2(160.0, 62.0)
		caption.add_theme_font_size_override("font_size", 25)
	var forge_icon := content.get_node("CraftingIcon") as Control
	forge_icon.position.x = 464.0
	var forge_label := content.get_node("CraftingLabel") as Label
	forge_label.position.x = 515.0
	forge_label.size.x = 150.0
	# O cartão mantém os nós e os eventos existentes, com a composição centralizada do Figma.
	var icon := _card_template.get_node("Icon") as Control
	icon.position = Vector2(80.4, 42.9)
	icon.size = Vector2(63.2, 63.2)
	var item_name := _card_template.get_node("Name") as Label
	item_name.position = Vector2(9.0, 106.0)
	item_name.size = Vector2(CARD_WIDTH - 18.0, 76.0)
	item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item_name.add_theme_font_size_override("font_size", 27)
	item_name.add_theme_constant_override("line_spacing", -7)
	(_card_template.get_node("QuantityChip") as Control).visible = false
	var quantity := _card_template.get_node("Quantity") as Label
	quantity.position = Vector2(9.0, 175.0)
	quantity.size = Vector2(CARD_WIDTH - 18.0, 26.0)
	quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var material_category := _add_bulk_label(_card_template, "Material ·", Vector2(20.0, 175.0), Vector2(118.0, 26.0), 24, Color(0.77, 0.68, 0.80), true)
	material_category.name = "MaterialCategory"
	material_category.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _a2_icon(icon_name: String) -> Texture2D:
	var image := Image.new()
	var path := "res://inventory_ui/Components/beastbound/item_system/icons/%s.svg" % icon_name
	if image.load_svg_from_string(FileAccess.get_file_as_string(path)) != OK:
		push_error("Não foi possível carregar o ícone: " + path)
		return null
	return ImageTexture.create_from_image(image)


func _add_a2_action(parent: Control, caption: String, pos: Vector2, dimensions: Vector2, icon_name: String = "") -> void:
	var button := Control.new()
	button.name = "A2_" + caption.replace(" ", "_")
	button.position = pos
	button.size = dimensions
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_bulk_texture(button, MODAL_BUTTON_TEXTURE, Vector2.ZERO, dimensions)
	var label_text := caption
	var font_size := 24 if icon_name == "loot" else 28
	var label := _add_bulk_label(button, label_text, Vector2.ZERO, dimensions, font_size, Color(0.961, 0.875, 0.922), true)
	var text_width := 0.0
	for line in label_text.split("\n"):
		text_width = maxf(text_width, label.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	text_width = minf(text_width + 12.0, dimensions.x - (72.0 if not icon_name.is_empty() else 16.0))
	var group_width := text_width + (55.5 if not icon_name.is_empty() else 0.0)
	var group_x := (dimensions.x - group_width) * 0.5
	if not icon_name.is_empty():
		_add_bulk_texture(button, _a2_icon(icon_name), Vector2(group_x, 24.0), Vector2(42.0, 42.0))
	label.position.x = group_x + (55.5 if not icon_name.is_empty() else 0.0)
	label.size.x = text_width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(button)


func _create_bulk_controls() -> void:
	var content := _screen.get_node("Conteudo") as Control
	_bulk_hint = Control.new()
	_bulk_hint.name = "BulkHint"
	_bulk_hint.position = Vector2(64.8, 338.2)
	_bulk_hint.size = Vector2(950.4, 40.0)
	content.add_child(_bulk_hint)
	_add_bulk_texture(_bulk_hint, LOCK_TEXTURE, Vector2(0, 1), Vector2(32.4, 32.4))
	_add_bulk_label(_bulk_hint, "Itens bloqueados e equipados não entram no descarte.", Vector2(44, 0), Vector2(900, 40), 28, Color(0.847, 0.753, 0.875), false)
	_bulk_panel = Control.new()
	_bulk_panel.name = "BulkPanel"
	_bulk_panel.position = Vector2(64.8, 1269.4)
	_bulk_panel.size = Vector2(950.4, 235.9)
	content.add_child(_bulk_panel)
	_modern_backdrop(_bulk_panel, ModernDesign.SURFACE, ModernDesign.ACTION_OUTLINE)
	var select := Control.new()
	select.name = "SelectAll"
	select.position = Vector2(25.9, 18.9)
	select.size = Vector2(400, 82.6)
	_bulk_panel.add_child(select)
	_bulk_checkbox = _add_bulk_texture(select, CHECKBOX_EMPTY_TEXTURE, Vector2(0, 18.6), Vector2(45.4, 45.4))
	_add_bulk_label(select, "Selecionar todos", Vector2(57, 0), Vector2(340, 82.6), 28, Color(0.961, 0.827, 0.635), false)
	_bulk_count = _add_bulk_label(_bulk_panel, "0 itens selecionados", Vector2(520, 18.9), Vector2(390, 82.6), 28, Color(0.863, 0.761, 0.855), false)
	_bulk_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var cancel := _make_bulk_button("Cancel", "CANCELAR", Vector2(18.9, 111.2), Vector2(313.8, 105.8))
	_bulk_panel.add_child(cancel)
	_bulk_discard = _make_bulk_button("Discard", "DESCARTAR\nSELECIONADOS", Vector2(345.7, 111.2), Vector2(585.8, 105.8))
	_bulk_panel.add_child(_bulk_discard)
	_add_bulk_texture(_bulk_discard, preload("res://inventory_ui/Components/beastbound/icons/inventory_discard.svg"), Vector2(57.5, 31.9), Vector2(42.1, 42.1))


func _add_bulk_texture(parent: Control, texture: Texture2D, pos: Vector2, dimensions: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.position = pos
	node.size = dimensions
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


func _add_bulk_label(parent: Control, value: String, pos: Vector2, dimensions: Vector2, font_size: int, color: Color, exo: bool) -> Label:
	var font: Font
	if _emerald_enabled:
		font = Type.FONT_TITLE if exo else Type.FONT_BODY
	else:
		var weighted := FontVariation.new()
		weighted.base_font = _font_exo if exo else _font_nunito
		weighted.variation_opentype = {2003265652: 800}
		font = weighted
	var label := ModernDesign.make_label(value, font, font_size, InventorySkin.ink(color) if _emerald_enabled else color)
	label.position = pos
	label.size = dimensions
	parent.add_child(label)
	return label


func _make_bulk_button(node_name: String, value: String, pos: Vector2, dimensions: Vector2) -> Control:
	var button := Control.new()
	button.name = node_name
	button.position = pos
	button.size = dimensions
	var destructive := node_name == "Discard" or value == "Descartar"
	if destructive:
		ModernDesign.rpg_frame(button, ModernDesign.DESTRUCTIVE_SURFACE, ModernDesign.DESTRUCTIVE_TEXT)
	else:
		_modern_backdrop(button, ModernDesign.ELEVATED, ModernDesign.BORDER)
	var label := _add_bulk_label(button, value, Vector2.ZERO, dimensions, 30, ModernDesign.DESTRUCTIVE_TEXT if destructive else ModernDesign.TEXT, true)
	if node_name == "Discard":
		label.position.x = 110
		label.size.x = dimensions.x - 125
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return button


func _connect_reward_signals() -> void:
	if not _reward_manager.inventory_changed.is_connected(_on_inventory_changed):
		_reward_manager.inventory_changed.connect(_on_inventory_changed)
	if not _reward_manager.item_lock_changed.is_connected(_on_item_lock_changed):
		_reward_manager.item_lock_changed.connect(_on_item_lock_changed)
	if not _reward_manager.equipment_changed.is_connected(_on_inventory_equipment_changed):
		_reward_manager.equipment_changed.connect(_on_inventory_equipment_changed)
	if _reward_manager.has_signal("reserve_changed") and not _reward_manager.reserve_changed.is_connected(_on_storage_changed):
		_reward_manager.reserve_changed.connect(_on_storage_changed)
	if _reward_manager.has_signal("storage_changed") and not _reward_manager.storage_changed.is_connected(_on_storage_state_changed):
		_reward_manager.storage_changed.connect(_on_storage_state_changed)
	if _reward_manager.has_signal("storage_operation_failed") and not _reward_manager.storage_operation_failed.is_connected(_on_storage_operation_failed):
		_reward_manager.storage_operation_failed.connect(_on_storage_operation_failed)

func _on_inventory_equipment_changed(_hero_id: StringName) -> void:
	_queue_refresh()


func _register_base_targets() -> void:
	var utility_targets := {
		"A2_Expandir_inventário": "expand",
		"A2_Reserva": "reserve",
		"A2_Loot_automático": "loot",
		"A2_Filtros": "visual_only",
		"A2_Ordenação": "sort",
	}
	for action_name in utility_targets:
		_register_named_group("Conteudo/" + action_name, ["Conteudo/" + action_name], String(utility_targets[action_name]))
	_register_named_group(
		"Conteudo/SelectionButton",
		["Conteudo/SelectionButton", "Conteudo/SelectionCheckbox", "Conteudo/SelectionLabel"],
		"selection"
	)
	_register_named_group("Conteudo/CategoryLabel1", ["Conteudo/CategorySelected", "Conteudo/CategoryLabel1"], "filter_all")
	_register_named_group("Conteudo/CategoryLabel2", ["Conteudo/CategoryLabel2"], "filter_materials")
	_register_named_group("Conteudo/CategoryLabel3", ["Conteudo/CategoryLabel3"], "filter_equipment")
	_register_named_group("Conteudo/BulkPanel/SelectAll", ["Conteudo/BulkPanel/SelectAll"], "select_all")
	_register_named_group("Conteudo/BulkPanel/Cancel", ["Conteudo/BulkPanel/Cancel"], "bulk_cancel")
	_register_named_group("Conteudo/BulkPanel/Discard", ["Conteudo/BulkPanel/Discard"], "bulk_discard")
	_register_named_group("Conteudo/ActionDiscard", ["Conteudo/ActionDiscard"], "discard")
	_register_named_group("Conteudo/ActionEquip", ["Conteudo/ActionEquip"], "storage_primary")
	_register_named_group("Conteudo/ActionLock", ["Conteudo/ActionLock"], "lock")
	_register_named_group("Conteudo/ActionDetails", ["Conteudo/ActionDetails"], "details")
	_register_named_group(
		"Conteudo/CraftingButton",
		["Conteudo/CraftingButton", "Conteudo/CraftingIcon", "Conteudo/CraftingLabel"],
		"crafting"
	)


func _register_named_group(hit_path: String, visual_paths: Array[String], kind: String) -> void:
	var hit := _screen.get_node_or_null(hit_path) as Control
	if hit == null:
		return
	var visuals: Array[Control] = []
	for visual_path in visual_paths:
		var visual := _screen.get_node_or_null(visual_path) as Control
		if visual != null:
			visuals.append(visual)
	_register_target(hit, visuals, kind)


func _register_target(hit: Control, visuals: Array[Control], kind: String, data: Dictionary = {}) -> void:
	if hit == null or visuals.is_empty():
		return
	var target := {"hit": hit, "visuals": visuals, "kind": kind}
	target.merge(data, true)
	_targets.append(target)


func _input(event: InputEvent) -> void:
	if is_instance_valid(_auto_loot_modal) or is_instance_valid(_equipment_transfer_modal):
		return
	if is_instance_valid(_reforge_view):
		if event.is_action_pressed("ui_cancel"):
			_reforge_view.call("close")
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_mark_pointer_as_drag("touch_%d" % event.index, event.position)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_mark_pointer_as_drag("mouse", event.position)


func _handle_pointer(pointer_id: String, point: Vector2, pressed: bool) -> void:
	if pressed:
		if _pressed_by_pointer.has(pointer_id):
			_release_pointer(pointer_id, false)
		var target := _target_at(point)
		if target.is_empty():
			if _multi_select and _confirmation_overlay == null and not _bulk_panel.get_global_rect().has_point(point) and (_screen.get_node("Conteudo") as Control).get_global_rect().has_point(point):
				_pressed_by_pointer[pointer_id] = {"target": {"kind": "bulk_blank", "visuals": []}, "origin": point, "hit_rect": (_screen.get_node("Conteudo") as Control).get_global_rect(), "dragged": false}
				return
			if _confirmation_overlay == null and is_instance_valid(_inline_item_panel) and not _inline_item_panel.get_global_rect().has_point(point) and not _item_viewport.get_global_rect().has_point(point):
				_clear_inline_selection()
			if _confirmation_overlay != null:
				if _confirmation_overlay.name == &"LiveItemDetails" and _confirmation_panel.get_global_rect().has_point(point):
					return # Let the native RichTextLabel consume scroll and touch.
				if not _confirmation_panel.get_global_rect().has_point(point):
					cancel_pending_discard()
				var modal_viewport := get_viewport()
				if modal_viewport != null:
					modal_viewport.set_input_as_handled()
			return
		_pressed_by_pointer[pointer_id] = {
			"target": target,
			"origin": point,
			"hit_rect": _visible_hit_rect(target),
			"dragged": false,
		}
		for visual_variant in target["visuals"]:
			var visual := visual_variant as Control
			if is_instance_valid(visual):
				_press_feedback.call("press", visual, pointer_id, PRESS_SCALE)
		if _confirmation_overlay != null:
			var modal_viewport := get_viewport()
			if modal_viewport != null:
				modal_viewport.set_input_as_handled()
		return

	if _pressed_by_pointer.has(pointer_id):
		_release_pointer(pointer_id, true, point)
		if _confirmation_overlay != null:
			var modal_viewport := get_viewport()
			if modal_viewport != null:
				modal_viewport.set_input_as_handled()


func _mark_pointer_as_drag(pointer_id: String, point: Vector2) -> void:
	if not _pressed_by_pointer.has(pointer_id):
		return
	var pointer_state: Dictionary = _pressed_by_pointer[pointer_id]
	if pointer_state["dragged"]:
		return
	if Vector2(pointer_state["origin"]).distance_to(point) < CLICK_DRAG_DEADZONE:
		return
	pointer_state["dragged"] = true
	_pressed_by_pointer[pointer_id] = pointer_state
	for visual_variant in pointer_state["target"]["visuals"]:
		var visual := visual_variant as Control
		if is_instance_valid(visual):
			_press_feedback.call("cancel", visual)


func _release_pointer(pointer_id: String, activate: bool, point: Vector2 = Vector2.ZERO) -> void:
	var pointer_state: Dictionary = _pressed_by_pointer[pointer_id]
	_pressed_by_pointer.erase(pointer_id)
	var target: Dictionary = pointer_state["target"]
	for visual_variant in target["visuals"]:
		var visual := visual_variant as Control
		if not is_instance_valid(visual):
			continue
		if activate:
			_press_feedback.call("release", visual, pointer_id)
		else:
			_press_feedback.call("cancel", visual)
	if not activate or pointer_state["dragged"]:
		return
	var pressed_rect: Rect2 = pointer_state["hit_rect"]
	if not pressed_rect.has_point(point):
		return
	if String(target.get("kind", "")) == "bulk_blank" and not _target_at(point).is_empty():
		return
	_activate_target(target)


func _target_at(point: Vector2) -> Dictionary:
	for index in range(_targets.size() - 1, -1, -1):
		var target: Dictionary = _targets[index]
		var hit := target["hit"] as Control
		if not is_instance_valid(hit) or not hit.is_visible_in_tree():
			continue
		var kind := String(target.get("kind", ""))
		if _confirmation_overlay != null and not kind.begins_with("modal_"):
			continue
		if kind in ["discard", "lock", "details"] and _selected_item_id == &"":
			continue
		if kind == "storage_primary":
			if preview_mode != 0 or not _is_reserve_view:
				continue
			if not _can_withdraw_selected_items():
				continue
		if kind == "discard" and _is_selected_item_locked():
			continue
		if preview_mode != 0 and kind in ["discard", "lock", "bulk_discard"]:
			continue
		if String(target.get("kind", "")) == "bulk_discard" and _selected_item_ids.is_empty():
			continue
		if String(target.get("kind", "")) == "select_all" and not _multi_select:
			continue
		if _visible_hit_rect(target).has_point(point):
			return target
	return {}


func _visible_hit_rect(target: Dictionary) -> Rect2:
	var hit := target["hit"] as Control
	var rect := hit.get_global_rect()
	if String(target.get("kind", "")).begins_with("item"):
		rect = rect.intersection(_item_viewport.get_global_rect())
	return rect.intersection(Rect2(Vector2.ZERO, _screen.get_viewport_rect().size))


func _activate_target(target: Dictionary) -> void:
	if preview_mode != 0 and String(target.get("kind", "")) in ["discard", "bulk_discard", "lock", "modal_confirm"]:
		return
	match String(target.get("kind", "")):
		"expand":
			if preview_mode == 0:
				_open_expansion_confirmation()
		"reserve":
			if preview_mode == 0:
				set_reserve_view(not _is_reserve_view)
		"storage_primary":
			if preview_mode == 0 and _is_reserve_view:
				var moved := false
				if _multi_select and not _selected_item_ids.is_empty():
					moved = bool(_reward_manager.call("withdraw_reserved_items", get_selected_item_ids()))
				elif not _multi_select and _selected_item_id != &"":
					moved = bool(_reward_manager.call("withdraw_reserved_item", _selected_item_id))
				if moved:
					_selected_item_ids.clear()
					_selected_item_id = &""
					_multi_select = false
					_update_mode_visuals()
					_queue_refresh()
		"reserve_withdraw":
			if preview_mode == 0:
				set_reserve_view(true)
		"modal_expand_inventory":
			if preview_mode == 0:
				_close_confirmation_overlay()
				_open_expansion_confirmation()
		"confirm_expand_inventory":
			if preview_mode == 0:
				var expanded := bool(_reward_manager.call("expand_inventory_capacity"))
				_close_confirmation_overlay()
				if expanded:
					_queue_refresh()
		"loot":
			if preview_mode == 0:
				_open_auto_loot_config()
		"modal_loot_config":
			_close_confirmation_overlay()
			if preview_mode == 0:
				_open_auto_loot_config()
		"modal_open_reserve":
			if preview_mode == 0:
				_close_confirmation_overlay()
				set_reserve_view(true)
		"item":
			if select_item(StringName(target.get("item_id", &""))) and not _multi_select:
				_refresh_selected_details()
				_open_item_sheet()
		"inline_close":
			_clear_inline_selection()
		"inline_details":
			_remove_inline_panel()
			_open_item_preview()
		"inline_lock":
			_remove_inline_panel()
			toggle_selected_lock()
			_open_item_sheet()
		"inline_discard":
			_remove_inline_panel()
			request_discard_selected()
		"inline_withdraw":
			var moved := bool(_reward_manager.call("withdraw_reserved_item", _selected_item_id))
			if moved:
				_selected_item_id = &""
				_remove_inline_panel()
				_queue_refresh()
		"inline_equip":
			if _is_reserve_view:
				return
			var roster := get_node("/root/HeroRoster")
			var hero_id := StringName(roster.call("get_selected_hero_id"))
			var definition := ItemCatalogScript.get_item(_selected_item_id)
			if definition != null and definition.equipment_slot != &"":
				var slots: Dictionary = _reward_manager.call("get_equipment", hero_id)
				if StringName(slots.get(definition.equipment_slot, &"")) == _selected_item_id:
					_reward_manager.call("unequip_item", hero_id, definition.equipment_slot)
				else:
					_reward_manager.call("equip_item", hero_id, _selected_item_id)
				_apply_card_states()
				_open_item_sheet()
		"inline_transfer":
			if preview_mode == 0:
				_open_equipment_transfer()
		"management":
			_open_management_sheet()
		"modal_manage_selection":
			_close_confirmation_overlay()
			toggle_multi_select()
		"selection":
			toggle_multi_select()
		"sort":
			_sort_by_rarity = not _sort_by_rarity
			_clear_inline_selection()
			_sort_inventory_items()
			_item_viewport.scroll_vertical = 0
			_rebuild_cards()
			_update_mode_visuals()
			_sync_scroll_indicator()
		"filter_all":
			set_filter("all")
		"filter_materials":
			set_filter("materials")
		"filter_equipment":
			set_filter("equipment")
		"select_all":
			if _multi_select:
				select_all_visible()
		"bulk_cancel", "bulk_blank":
			if _multi_select:
				toggle_multi_select()
		"bulk_discard":
			request_discard_selected()
		"bulk_withdraw":
			if preview_mode == 0 and _multi_select:
				var ids := get_selected_item_ids()
				if bool(_reward_manager.call("withdraw_reserved_items", ids)):
					_selected_item_ids.clear()
					_multi_select = false
					_update_mode_visuals()
					_queue_refresh()
		"discard":
			request_discard_selected()
		"lock":
			if _multi_select:
				toggle_multi_select()
			else:
				toggle_selected_lock()
		"details":
			_open_item_preview()
		"crafting":
			_open_reforge()
		"modal_item_equip":
			_close_confirmation_overlay()
			if not _is_reserve_view:
				_activate_target({"kind": "inline_equip"})
		"modal_item_forge":
			var id := _selected_item_id
			_close_confirmation_overlay()
			_open_reforge()
			if is_instance_valid(_reforge_view):
				_reforge_view.call("set_mode", "enhancement")
				_reforge_view.call("select_enhancement", id)
		"modal_cancel":
			if _confirmation_overlay != null and _confirmation_overlay.has_method("close_modal"):
				_confirmation_overlay.call("close_modal")
			else:
				cancel_pending_discard()
		"modal_confirm":
			confirm_pending_discard()


func _on_inventory_changed(_item_id: StringName, _quantity: int) -> void:
	_queue_refresh()

func _on_storage_changed(_item_id: StringName, _quantity: int) -> void:
	_queue_refresh()

func _on_storage_state_changed(_state: Dictionary) -> void:
	_queue_refresh()

func _on_storage_operation_failed(reason: StringName) -> void:
	var messages := {
		&"storage_full": "Inventário e reserva estão cheios.",
		&"inventory_full": "Não há espaço no inventário.",
		&"reserve_full": "Não há espaço na reserva.",
		&"insufficient_currency": "Moedas insuficientes para expandir.",
		&"capacity_maximum": "Inventário já está na capacidade máxima.",
		&"save_failed": "Não foi possível salvar a alteração. Nada foi movido.",
	}
	_capacity_text.text = str(messages.get(reason, "Operação de armazenamento não concluída."))
	_capacity_text.add_theme_color_override("font_color", ModernDesign.DESTRUCTIVE_TEXT)

func set_reserve_view(enabled: bool) -> void:
	if preview_mode != 0 or _confirmation_overlay != null:
		return
	if _is_reserve_view == enabled:
		return
	_is_reserve_view = enabled
	_selected_item_id = &""
	_selected_item_ids.clear()
	_multi_select = false
	_update_mode_visuals()
	_item_viewport.scroll_vertical = 0
	_refresh_inventory()

func is_reserve_view_active() -> bool:
	return _is_reserve_view

func _current_storage_inventory() -> Dictionary:
	return _reward_manager.call("get_reserved_inventory") if _is_reserve_view else _reward_manager.call("get_inventory")

func _current_storage_quantity(item_id: StringName) -> int:
	return int(_reward_manager.call("get_reserved_item_quantity", item_id)) if _is_reserve_view else int(_reward_manager.call("get_item_quantity", item_id))

func _can_withdraw_selected_items() -> bool:
	var ids: Array[StringName] = []
	if _multi_select:
		ids = get_selected_item_ids()
	if not _multi_select and _selected_item_id != &"":
		ids.append(_selected_item_id)
	if ids.is_empty():
		return false
	var inventory: Dictionary = _reward_manager.call("get_inventory")
	var slots_needed := 0
	for item_id in ids:
		if not inventory.has(item_id):
			slots_needed += 1
	var available := int(_reward_manager.call("get_inventory_capacity")) - int(_reward_manager.call("get_inventory_used_slots"))
	return slots_needed <= available


func _on_item_lock_changed(_item_id: StringName, _is_locked: bool) -> void:
	_queue_refresh()


func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_run_queued_refresh")


func _run_queued_refresh() -> void:
	_refresh_queued = false
	if is_inside_tree():
		_refresh_inventory()


func _refresh_inventory() -> void:
	var previous_scroll := _item_viewport.scroll_vertical
	_inventory_items.clear()
	var inventory: Dictionary = _current_storage_inventory()
	for item_variant in inventory.keys():
		var item_id := StringName(item_variant)
		var quantity := int(inventory[item_variant])
		if quantity <= 0:
			continue
		var definition := ItemCatalogScript.get_item(item_id) as ItemDefinition
		if definition == null:
			continue
		var entry := {"id": item_id, "quantity": quantity, "definition": definition}
		if definition.category == "equipment":
			var data: Dictionary = ItemCatalogScript.instances.get(item_id, {})
			entry["rarity"] = ["common", "uncommon", "rare", "epic", "legendary", "mythic"][clampi(int(data.get("rarity", 0)), 0, 5)]
			entry["level"] = int(data.get("level", 1))
			entry["enhancement"] = ItemCatalogScript.enhancement(item_id)
		_inventory_items.append(entry)
	if preview_mode != 0:
		_inventory_items.clear()
		if preview_mode != 2:
			var rarities := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]
			var names := ["Elmo de Bronze", "Armadura", "Espada de Ferro", "Lâmina de Geada", "Lâmina Ancestral", "Machado do Eclipse"]
			var icons := ["helmet", "armor", "sword", "sword", "sword", "axe"]
			for i in range(18):
				var variant_index := i % rarities.size()
				var preview_id := StringName("preview_%d" % i)
				var path := ("res://inventory_ui/Components/beastbound/equipment/icons/%s.svg" if variant_index < 2 else "res://inventory_ui/Components/beastbound/item_system/icons/%s.svg") % icons[variant_index]
				var definition := ItemDefinition.new(preview_id, names[variant_index] + (" %d" % (i / 6 + 1) if i >= 6 else ""), "", "equipment", path)
				_inventory_items.append({"id": preview_id, "quantity": 1, "definition": definition, "rarity": rarities[variant_index], "enhancement": i % 16, "demo_state": variant_index})
			for material_id in [&"slime_jelly", &"mushroom_spore"]:
				var material := ItemCatalogScript.get_item(material_id) as ItemDefinition
				if material != null:
					_inventory_items.append({"id": material_id, "quantity": 5, "definition": material, "demo_state": 9 if material_id == &"slime_jelly" else 10})
	_sort_inventory_items()

	var available_ids: Dictionary = {}
	for item in _inventory_items:
		available_ids[item["id"]] = true
	for item_id_variant in _selected_item_ids.keys():
		if not available_ids.has(StringName(item_id_variant)):
			_selected_item_ids.erase(item_id_variant)
	if not available_ids.has(_selected_item_id):
		_selected_item_id = &""

	var used := int(_reward_manager.call("get_reserve_used_slots")) if _is_reserve_view else int(_reward_manager.call("get_inventory_used_slots"))
	var capacity := int(_reward_manager.call("get_reserve_capacity")) if _is_reserve_view else int(_reward_manager.call("get_inventory_capacity"))
	_capacity_count.text = "%d / %d" % [used, capacity] if preview_mode == 0 else ("100 / 100" if preview_mode == 3 else "%d / 100" % _inventory_items.size())
	_capacity_text.text = "espaços na reserva" if _is_reserve_view else "espaços ocupados"
	_capacity_text.remove_theme_color_override("font_color")
	if preview_mode == 0:
		var storage_state: Dictionary = _reward_manager.call("get_storage_state")
		if _is_reserve_view and bool(storage_state.get("reserve_full", false)):
			_capacity_text.text = "Reserva cheia · confira o inventário"
		elif not _is_reserve_view and bool(storage_state.get("inventory_full", false)):
			_capacity_text.text = "Cheio · recompensas seguem para a reserva" if not bool(storage_state.get("reserve_full", false)) else "Inventário e reserva cheios"
	if preview_mode != 0:
		capacity = 100
		used = 100 if preview_mode == 3 else _inventory_items.size()
	_capacity_fill.size = Vector2((940.0 if _emerald_enabled else 961.2) * clampf(float(used) / float(maxi(capacity, 1)), 0.0, 1.0), 16.0 if _emerald_enabled else 10.0)
	if _emerald_enabled:
		Type.fit_width(_capacity_count, 300.0, 45, 26)
		_capacity_text.position.x = _capacity_count.position.x + Type.measured_width(_capacity_count) + 22.0
		_capacity_fill.visible = used > 0
	_rebuild_cards()
	_update_mode_visuals()
	_refresh_selected_details()
	call_deferred("_restore_scroll_position", previous_scroll)
	call_deferred("_sync_scroll_indicator")


func _open_item_preview() -> void:
	if _confirmation_overlay != null:
		return
	if preview_mode == 0:
		_open_live_item_details()
		return
	var state := -1
	for item in _inventory_items:
		if item["id"] == _selected_item_id:
			state = int(item.get("demo_state", String(_selected_item_id).trim_prefix("preview_").to_int()))
			break
	if state < 0:
		return
	var scene := load("res://item_details_ui/item_details_preview.tscn") as PackedScene
	var preview := scene.instantiate() as Control
	preview.set("estado", state)
	preview.name = "InventoryItemDetailsPreview"
	preview.z_index = 100
	preview.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_overlay = preview
	_confirmation_panel = preview
	_screen.add_child(preview)
	preview.close_requested.connect(_close_confirmation_overlay)
	var preview_files: Array = preload("res://item_details_ui/item_details_preview.gd").FILES
	var layout: Dictionary = preview.call("_read_json", "res://item_details_ui/data/" + preview_files[state] + ".json")
	var preview_elements: Dictionary = preview.get("elements")
	for entry in layout.get("texts", []):
		if String(entry.get("text", "")) != "Fechar":
			continue
		var hit := preview_elements.get(int(entry.get("parent", -1))) as Control
		if hit == null:
			continue
		if String(hit.get_meta("figma_name", "")) == "sr-only":
			hit = hit.get_parent() as Control
		_register_target(hit, [hit], "modal_cancel")


func _sort_inventory_items() -> void:
	var catalog_order: Array[StringName] = ItemCatalogScript.get_item_ids()
	var ranks := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]
	_inventory_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if _sort_by_rarity:
			var ar := ranks.find(a.get("rarity", ""))
			var br := ranks.find(b.get("rarity", ""))
			if ar != br:
				return ar > br
			var al := int(a.get("level", 0))
			var bl := int(b.get("level", 0))
			if al != bl:
				return al > bl
		var ai := catalog_order.find(StringName(a["id"]))
		var bi := catalog_order.find(StringName(b["id"]))
		if ai != bi:
			return ai < bi
		return String(a["id"]) < String(b["id"])
	)

func _rebuild_cards() -> void:
	for target_index in range(_targets.size() - 1, -1, -1):
		if String(_targets[target_index].get("kind", "")) == "item":
			_targets.remove_at(target_index)
	for child in _item_grid.get_children():
		if child != _card_template:
			_item_grid.remove_child(child)
			child.queue_free()
	_card_by_item_id.clear()
	_card_template.visible = false
	var card_height := MULTI_CARD_HEIGHT if _multi_select else CARD_HEIGHT
	var card_step_y := MULTI_CARD_STEP_Y if _multi_select else CARD_STEP_Y

	var visible_items: Array[Dictionary] = []
	for item in _inventory_items:
		if _active_filter == "all" or String(item["definition"].category) == _active_filter:
			visible_items.append(item)

	for index in range(visible_items.size()):
		var item: Dictionary = visible_items[index]
		var card: Control
		if index == 0:
			card = _card_template
		else:
			card = _card_template.duplicate() as Control
			_item_grid.add_child(card)
		card.visible = true
		for stale_name in ["PreviewRarity", "PreviewEnhancement"]:
			var stale := card.get_node_or_null(stale_name)
			if stale != null:
				card.remove_child(stale)
				stale.queue_free()
		card.name = "ItemCard_%s" % String(item["id"])
		card.position = Vector2(float(index % 4) * CARD_STEP_X, float(floori(float(index) / 4.0)) * card_step_y)
		card.size = Vector2(CARD_WIDTH, card_height)
		card.set_meta("item_id", item["id"])
		var definition: ItemDefinition = item["definition"]
		var icon := card.get_node("Icon") as TextureRect
		icon.texture = _a2_icon(String(definition.icon_path.get_file().get_basename())) if item.has("rarity") and "/item_system/" in definition.icon_path else load(definition.icon_path) as Texture2D
		(card.get_node("Name") as Label).text = definition.display_name
		(card.get_node("Quantity") as Label).text = "×%d" % int(item["quantity"])
		var category_label := card.get_node("MaterialCategory") as Label
		category_label.visible = not item.has("rarity") and String(definition.category) == "materials"
		var quantity_label := card.get_node("Quantity") as Label
		quantity_label.position.x = 137.0 if category_label.visible else 9.0
		quantity_label.size.x = 77.0 if category_label.visible else CARD_WIDTH - 18.0
		quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if category_label.visible else HORIZONTAL_ALIGNMENT_CENTER
		var slot := card.get_node("Slot") as TextureRect
		slot.size = Vector2(CARD_WIDTH, card_height)
		slot.texture = SLOT_SELECTED_TEXTURE if item["id"] == _selected_item_id else SLOT_OCCUPIED_TEXTURE
		if item.has("rarity"):
			var frame := TextureRect.new()
			frame.name = "PreviewRarity"
			var frame_image := Image.new()
			var frame_path := "res://inventory_ui/Components/beastbound/item_system/frames/%s.svg" % item["rarity"]
			if frame_image.load_svg_from_string(FileAccess.get_file_as_string(frame_path)) == OK:
				frame.texture = ImageTexture.create_from_image(frame_image)
			frame.size = Vector2(CARD_WIDTH, card_height)
			frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(frame)
			card.move_child(frame, 1)
			var boost := _add_bulk_label(card, "+%d" % int(item.get("enhancement", 0)), Vector2(10.0, 3.0), Vector2(70.0, 35.0), 26, FILTER_SELECTED_COLOR, true)
			boost.name = "PreviewEnhancement"
			boost.visible = int(item.get("enhancement", 0)) > 0
			boost.add_theme_color_override("font_color", Type.GOLD_INK if _emerald_enabled else FILTER_SELECTED_COLOR)
			var rarity_names := {"common": "Comum", "uncommon": "Incomum", "rare": "Raro", "epic": "Épico", "legendary": "Lendário", "mythic": "Mítico"}
			(card.get_node("Quantity") as Label).text = "%s · Nv. %d" % [rarity_names[item["rarity"]], int(item.get("level", 1))] if item.has("level") else rarity_names[item["rarity"]]
		_style_modern_card(card, item)
		_add_card_state_icons(card, item["id"])
		_card_by_item_id[item["id"]] = card
		_register_target(card, [card], "item", {"item_id": item["id"]})

	var rows := ceili(float(visible_items.size()) / 4.0)
	var content_gaps := maxi(rows - 1, 0)
	var desired_height := maxf(_item_viewport.size.y, float(rows) * card_height + float(content_gaps) * CARD_GAP_Y)
	_item_grid.custom_minimum_size = Vector2(GRID_WIDTH, desired_height)
	_item_grid.size = _item_grid.custom_minimum_size
	if visible_items.is_empty():
		var empty_label := Label.new()
		empty_label.name = "EmptyState"
		empty_label.position = Vector2(24.0, 36.0)
		empty_label.size = Vector2(GRID_WIDTH - 48.0, 70.0)
		empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.text = "Nenhum item nesta categoria."
		empty_label.add_theme_font_override("font", Type.FONT_BODY if _emerald_enabled else _font_nunito)
		empty_label.add_theme_font_size_override("font_size", 30)
		empty_label.add_theme_color_override("font_color", Type.SECONDARY if _emerald_enabled else ModernDesign.MUTED)
		var empty_surface: Panel = ModernDesign.backdrop(empty_label, ModernDesign.SURFACE, ModernDesign.BORDER)
		if _emerald_enabled:
			empty_surface.add_theme_stylebox_override("panel", InventorySkin.plate("slot"))
		empty_surface.show_behind_parent = true
		_item_grid.add_child(empty_label)


func _add_card_state_icons(card: Control, item_id: StringName) -> void:
	var stale_checkbox := card.get_node_or_null("MultiCheckbox")
	if stale_checkbox != null:
		card.remove_child(stale_checkbox)
		stale_checkbox.queue_free()
	var stale_lock := card.get_node_or_null("LockIndicator")
	if stale_lock != null:
		card.remove_child(stale_lock)
		stale_lock.queue_free()
	var equipped := int(_reward_manager.call("equipped_count", item_id)) > 0
	var manually_locked := bool(_reward_manager.call("is_item_locked", item_id))
	var is_locked := manually_locked or equipped
	var old_equipped := card.get_node_or_null("EquippedIndicator")
	if old_equipped != null:
		card.remove_child(old_equipped)
		old_equipped.queue_free()
	if _multi_select:
		var checkbox := TextureRect.new()
		checkbox.name = "MultiCheckbox"
		checkbox.position = Vector2(174.0, 9.0)
		checkbox.size = Vector2(38.0, 38.0)
		checkbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		checkbox.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		checkbox.texture = LOCK_TEXTURE if is_locked else (CHECKBOX_MARKED_TEXTURE if _selected_item_ids.has(item_id) else CHECKBOX_EMPTY_TEXTURE)
		card.add_child(checkbox)
	elif manually_locked:
		var lock_icon := TextureRect.new()
		lock_icon.name = "LockIndicator"
		lock_icon.position = Vector2(177.0, 9.0)
		lock_icon.size = Vector2(32.0, 32.0)
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.texture = LOCK_TEXTURE
		card.add_child(lock_icon)
	if equipped and not _multi_select:
		var badge := _add_bulk_label(card, "Em uso", Vector2(112, 4), Vector2(105, 32), 21, Type.GOLD_INK, false)
		badge.name = "EquippedIndicator"
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if manually_locked:
			badge.position.x = 78
			badge.size.x = 92


func _restore_scroll_position(previous_scroll: int) -> void:
	if not is_instance_valid(_item_viewport):
		return
	var max_scroll := maxi(0, int(_item_grid.size.y - _item_viewport.size.y))
	_item_viewport.scroll_vertical = mini(previous_scroll, max_scroll)


func set_filter(filter_id: String) -> void:
	if not ["all", "materials", "equipment"].has(filter_id):
		return
	_active_filter = filter_id
	_item_viewport.scroll_vertical = 0
	_rebuild_cards()
	_update_filter_visuals(true)
	_refresh_selected_details()
	_sync_scroll_indicator()


func select_item(item_id: StringName) -> bool:
	if not _card_by_item_id.has(item_id):
		return false
	if _multi_select and (bool(_reward_manager.call("is_item_locked", item_id)) or int(_reward_manager.call("equipped_count", item_id)) > 0):
		return false
	if _multi_select:
		if _selected_item_ids.has(item_id):
			_selected_item_ids.erase(item_id)
		else:
			_selected_item_ids[item_id] = true
	else:
		_selected_item_id = &"" if _selected_item_id == item_id else item_id
	if _multi_select:
		_apply_card_states()
		_refresh_selected_details()
	else:
		_update_mode_visuals()
	return true


func toggle_multi_select() -> void:
	_remove_inline_panel()
	if _multi_select:
		_multi_select = false
		_selected_item_ids.clear()
	else:
		_multi_select = true
		_selected_item_ids.clear()
		_selected_item_id = &""
	_rebuild_cards()
	_update_mode_visuals()
	_refresh_selected_details()
	if _multi_select:
		_animate_appearance(_bulk_panel)
	else:
		for name in ["SelectedItemName", "SelectedQuantity", "ActionEquip", "ActionDiscard", "ActionLock", "ActionDetails", "CraftingButton", "CraftingIcon", "CraftingLabel"]:
			_animate_appearance(_screen.get_node("Conteudo/" + name) as Control)


func select_all_visible() -> void:
	if not _multi_select:
		return
	var eligible_ids := _eligible_visible_ids()
	var every_item_selected := not eligible_ids.is_empty()
	for item_id in eligible_ids:
		if not _selected_item_ids.has(item_id):
			every_item_selected = false
			break
	if every_item_selected:
		for item_id in eligible_ids:
			_selected_item_ids.erase(item_id)
	else:
		for item_id in eligible_ids:
			_selected_item_ids[item_id] = true
	_apply_card_states()
	_refresh_selected_details()


func _eligible_visible_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for item_id_variant in _card_by_item_id.keys():
		var item_id := StringName(item_id_variant)
		if not bool(_reward_manager.call("is_item_locked", item_id)) and int(_reward_manager.call("equipped_count", item_id)) == 0:
			result.append(item_id)
	return result


func toggle_selected_lock() -> bool:
	if _multi_select or _selected_item_id == &"":
		return false
	var locked := bool(_reward_manager.call("is_item_locked", _selected_item_id))
	return bool(_reward_manager.call("set_item_locked", _selected_item_id, not locked))


func request_discard_selected() -> bool:
	var ids: Array[StringName] = []
	if _multi_select:
		for item_id_variant in _selected_item_ids.keys():
			ids.append(StringName(item_id_variant))
	else:
		if _selected_item_id == &"":
			return false
		ids.append(_selected_item_id)
	return _open_discard_confirmation(ids)


func _open_discard_confirmation(item_ids: Array[StringName]) -> bool:
	if item_ids.is_empty() or _confirmation_overlay != null:
		return false
	_confirmation_items.clear()
	for item_id in item_ids:
		var quantity := _current_storage_quantity(item_id)
		if quantity <= 0 or bool(_reward_manager.call("is_item_locked", item_id)):
			continue
		var definition := ItemCatalogScript.get_item(item_id) as ItemDefinition
		if definition == null:
			continue
		_confirmation_items.append({"id": item_id, "name": definition.display_name, "quantity": quantity, "reserve": _is_reserve_view})
	if _confirmation_items.is_empty():
		return false
	_create_confirmation_overlay()
	return true


func _create_confirmation_overlay() -> void:
	var viewport_size := _screen.get_viewport_rect().size
	_confirmation_overlay = _mount_modal_overlay("InventoryDiscardConfirmation", 0.84)
	var panel_width := minf(viewport_size.x - 96.0, 960.0)
	var name_width := maxf(40.0, panel_width - 250.0)
	var name_font: Font
	if _emerald_enabled:
		name_font = Type.FONT_BODY
	else:
		var weighted := FontVariation.new()
		weighted.base_font = _font_nunito
		weighted.variation_opentype = {2003265652: 800}
		name_font = weighted
	var row_heights: Array[float] = []
	for item in _confirmation_items:
		var text_size := name_font.get_multiline_string_size(String(item["name"]), HORIZONTAL_ALIGNMENT_LEFT, name_width, 30, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)
		row_heights.append(maxf(65.0, text_size.y + 18.0))
	var desired_list_height := 0.0
	for index in range(mini(row_heights.size(), 5)):
		desired_list_height += row_heights[index]
	var list_height := minf(desired_list_height, maxf(0.0, viewport_size.y - 651.0))
	var panel_size := Vector2(panel_width, 555.0 + list_height)
	_confirmation_panel = TextureRect.new()
	_confirmation_panel.name = "ConfirmationPanel"
	_confirmation_panel.texture = MODAL_PANEL_TEXTURE
	_confirmation_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_confirmation_overlay.call("mount_panel", _confirmation_panel, panel_size, viewport_size)
	_confirmation_panel.self_modulate.a = 0.0
	var confirm_surface: Panel = ModernDesign.rpg_frame(_confirmation_panel, ModernDesign.SURFACE, ModernDesign.DESTRUCTIVE_OUTLINE)
	if _emerald_enabled:
		confirm_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))

	_modal_text("INVENTÁRIO / CONFIRMAÇÃO", Vector2(40, 28), Vector2(panel_size.x - 160, 40), 26, ModernDesign.MUTED, true)
	_modal_text("Confirmar descarte", Vector2(40, 67), Vector2(panel_size.x - 160, 66), 49, ModernDesign.TEXT, true)
	_add_confirmation_button("×", "modal_cancel", Vector2(panel_size.x - 112, 34), Vector2(72, 72), false)
	var summary := TextureRect.new()
	summary.texture = preload("res://equipment_ui_assets/ui/heroes_small_panel.svg")
	summary.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	summary.position = Vector2(40, 145)
	summary.size = Vector2(panel_size.x - 80, 140)
	_confirmation_panel.add_child(summary)
	summary.self_modulate.a = 0.0
	ModernDesign.backdrop(summary, ModernDesign.DESTRUCTIVE_SURFACE, ModernDesign.DESTRUCTIVE_OUTLINE)
	_add_bulk_texture(summary, preload("res://inventory_ui/Components/beastbound/icons/inventory_discard.svg"), Vector2(30, 45), Vector2(45, 45))
	var count := _confirmation_items.size()
	_add_bulk_label(summary, "%d %s selecionado%s" % [count, "item" if count == 1 else "itens", "" if count == 1 else "s"], Vector2(105, 20), Vector2(panel_size.x - 220, 50), 38, Color(1, 0.83, 0.55), true)
	_add_bulk_label(summary, "Revise os itens que serão descartados.", Vector2(105, 73), Vector2(panel_size.x - 220, 45), 28, Color(0.9, 0.83, 0.91), false)
	var list := _confirmation_overlay.call("mount_scroll", _confirmation_panel, Rect2(40, 305, panel_size.x - 80, list_height), "ItemList") as ScrollContainer
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = panel_size.x - 110
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	list.add_child(rows)
	for index in range(_confirmation_items.size()):
		var item: Dictionary = _confirmation_items[index]
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 0)
		rows.add_child(row_box)
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = row_heights[index] - 1.0
		row.add_theme_constant_override("separation", 10)
		row_box.add_child(row)
		var row_surface := ModernDesign.backdrop(row_box, ModernDesign.ELEVATED, ModernDesign.BORDER)
		if _emerald_enabled:
			row_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
		row_surface.show_behind_parent = true
		var name_label := _new_modal_label(String(item["name"]), 30, Color(1, 0.92, 0.94), false)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.custom_minimum_size.x = name_width
		row.add_child(name_label)
		var amount := _new_modal_label("×%d" % int(item["quantity"]), 30, Color(1, 0.83, 0.55), true)
		amount.custom_minimum_size.x = 100
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(amount)
		if index < _confirmation_items.size() - 1:
			var divider := ColorRect.new()
			divider.custom_minimum_size.y = 1
			divider.color = Color(0.68, 0.53, 0.67, 0.35)
			row_box.add_child(divider)
	_modal_text("Esta ação é permanente e não poderá ser desfeita.", Vector2(40, 320 + list_height), Vector2(panel_size.x - 80, 60), 28, ModernDesign.DESTRUCTIVE_TEXT, false)
	var button_y := panel_size.y - 135.0
	var usable := panel_size.x - 100.0
	_add_confirmation_button("CANCELAR", "modal_cancel", Vector2(40, button_y), Vector2(usable * 0.34, 95), false)
	_add_confirmation_button("CONFIRMAR DESCARTE", "modal_confirm", Vector2(50 + usable * 0.34, button_y), Vector2(usable * 0.66, 95), true)


func _modal_text(value: String, pos: Vector2, dimensions: Vector2, font_size: int, color: Color, exo: bool) -> void:
	var label := _new_modal_label(value, font_size, color, exo)
	label.position = pos
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_confirmation_panel.add_child(label)


func _add_confirmation_button(label_text: String, kind: String, button_position: Vector2, button_size: Vector2, highlighted: bool) -> void:
	var button := Control.new()
	button.name = "ConfirmButton" if kind == "modal_confirm" else ("CloseButton" if label_text == "×" else "CancelButton")
	button.position = button_position
	button.size = button_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.texture = MODAL_BUTTON_TEXTURE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(background)
	background.self_modulate.a = 0.0
	if highlighted:
		ModernDesign.rpg_frame(button, ModernDesign.DESTRUCTIVE_SURFACE, ModernDesign.DESTRUCTIVE_OUTLINE)
	else:
		_modern_backdrop(button, ModernDesign.ELEVATED, ModernDesign.BORDER)
	var label := _new_modal_label(label_text, 28 if label_text != "×" else 42, ModernDesign.DESTRUCTIVE_TEXT if highlighted else ModernDesign.TEXT, true)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	_confirmation_panel.add_child(button)
	if label_text == "×" and _emerald_enabled:
		RoyalArt.adapted_close_art(button)
	_register_target(button, [button], kind)


func _new_modal_label(text_value: String, font_size: int, color: Color, use_exo: bool) -> Label:
	var font: Font
	if _emerald_enabled:
		font = Type.FONT_TITLE if use_exo else Type.FONT_BODY
	else:
		var weighted := FontVariation.new()
		weighted.base_font = _font_exo if use_exo else _font_nunito
		weighted.variation_opentype = {2003265652: 800}
		font = weighted
	var label := ModernDesign.make_label(text_value, font, font_size, InventorySkin.ink(color) if _emerald_enabled else color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func confirm_pending_discard() -> bool:
	if _confirmation_overlay == null or _confirmation_items.is_empty():
		return false
	for entry in _confirmation_items:
		var id := StringName(entry["id"])
		var current_quantity := int(_reward_manager.call("get_reserved_item_quantity", id)) if bool(entry.get("reserve", false)) else int(_reward_manager.call("get_item_quantity", id))
		var confirmed_quantity := int(entry["quantity"])
		if bool(_reward_manager.call("is_item_locked", id)) or current_quantity < confirmed_quantity or (_multi_select and current_quantity != confirmed_quantity):
			return false
	var success := false
	if _multi_select:
		var ids: Array[StringName] = []
		for item in _confirmation_items:
			ids.append(StringName(item["id"]))
		success = bool(_reward_manager.call("discard_reserved_items" if _is_reserve_view else "discard_items", ids))
	else:
		var item: Dictionary = _confirmation_items[0]
		success = bool(_reward_manager.call("discard_reserved_item" if _is_reserve_view else "discard_item", StringName(item["id"]), int(item["quantity"])))
	if not success:
		return false
	_close_confirmation_overlay()
	if _multi_select:
		_selected_item_ids.clear()
		_multi_select = false
		_update_mode_visuals()
	if _is_reserve_view:
		var current := _screen.get_node("Conteudo/PageTitle") as Label
		current.text = "Reserva"
	_refresh_inventory()
	return true


func cancel_pending_discard() -> void:
	var was_item_sheet := is_instance_valid(_confirmation_overlay) and _confirmation_overlay.name == "InventoryItemSheet"
	_close_confirmation_overlay()
	if was_item_sheet:
		_selected_item_id = &""
		_apply_card_states()
		_refresh_selected_details()


func _close_confirmation_overlay() -> void:
	if _confirmation_overlay == null:
		return
	for target_index in range(_targets.size() - 1, -1, -1):
		if String(_targets[target_index].get("kind", "")).begins_with("modal_"):
			_targets.remove_at(target_index)
	if is_instance_valid(_confirmation_overlay):
		if _confirmation_overlay.has_method("dismiss"):
			_confirmation_overlay.call("dismiss")
		else:
			_confirmation_overlay.hide()
			_confirmation_overlay.queue_free()
	_confirmation_overlay = null
	_confirmation_panel = null
	_confirmation_items.clear()


func _update_mode_visuals() -> void:
	_selection_checkbox.texture = _modern_selection_texture()
	_panel_title.text = ""
	var page_title := _screen.get_node("Conteudo/PageTitle") as Label
	page_title.text = "Seleção múltipla" if _multi_select else ("Reserva" if _is_reserve_view else "Inventário")
	_sync_reserve_royal()
	_selection_label.text = ""
	for node_name in ["SelectionButton", "SelectionCheckbox", "SelectionLabel", "SelectedPanel", "SelectedCaption", "SelectedItemName", "SelectedQuantity", "ActionEquip", "ActionDiscard", "ActionLock", "ActionDetails", "CraftingButton", "CraftingIcon", "CraftingLabel"]:
		(_screen.get_node("Conteudo/" + node_name) as Control).visible = not _multi_select or (_is_reserve_view and node_name == "ActionEquip")
	(_screen.get_node("Conteudo/SelectedPanel") as Control).hide()
	_selected_caption.hide()
	_bulk_panel.visible = _multi_select
	_bulk_hint.visible = _multi_select
	_item_viewport.offset_top = (337.0 if _multi_select else 280.0) if _emerald_enabled else (462.0 if _multi_select else 407.0)
	_item_viewport.offset_bottom = (minf(_grid_bottom(), _inline_item_panel.position.y - 16.0) if is_instance_valid(_inline_item_panel) else _grid_bottom()) if _emerald_enabled else (1090.0 if _multi_select else 1200.0)
	_scroll_track.position.y = _item_viewport.position.y + 8.0
	_scroll_track.size.y = maxf(0.0, _item_viewport.size.y - 24.0)
	var equip_action := _screen.get_node("Conteudo/ActionEquip") as Control
	var equip_background := equip_action.get_node("Background") as Control
	var equip_icon := equip_action.get_node("Icon") as Control
	var equip_tint := equip_action.get_node("DisabledTint") as Control
	var equip_caption := equip_action.get_node("Caption") as Label
	var lock_action := _screen.get_node("Conteudo/ActionLock") as Control
	var lock_icon := lock_action.get_node("Icon") as Control
	var lock_caption := lock_action.get_node("Caption") as Label
	var details_action := _screen.get_node("Conteudo/ActionDetails") as Control
	var crafting_button := _screen.get_node("Conteudo/CraftingButton") as Control
	var crafting_icon := _screen.get_node("Conteudo/CraftingIcon") as Control
	var crafting_label := _screen.get_node("Conteudo/CraftingLabel") as Control
	if not _multi_select:
		(equip_background as TextureRect).texture = MODAL_BUTTON_TEXTURE
		equip_background.modulate.a = 1.0
		equip_icon.modulate.a = 1.0
		var can_withdraw := _is_reserve_view and _can_withdraw_selected_items()
		equip_action.modulate.a = 1.0 if can_withdraw else 0.54
		equip_icon.show()
		equip_tint.hide()
		equip_caption.text = "RETIRAR" if _is_reserve_view else "EQUIPAR"
		equip_caption.add_theme_font_size_override("font_size", 25)
		lock_icon.show()
		lock_caption.text = "DESBLOQUEAR" if _is_selected_item_locked() else "BLOQUEAR"
		details_action.show()
		crafting_button.show()
		crafting_icon.show()
		crafting_label.show()
		var reserve_button := _screen.get_node("Conteudo/A2_Reserva") as Control
		for child in reserve_button.get_children():
			if child is Label:
				child.text = "Inventário" if _is_reserve_view else "Reserva"
	_update_filter_visuals()
	_apply_card_states()


func _is_selected_item_locked() -> bool:
	return _selected_item_id != &"" and bool(_reward_manager.call("is_item_locked", _selected_item_id))


func _update_filter_visuals(animate: bool = false) -> void:
	if is_instance_valid(_visible_count_label):
		var count := 0
		for item in _inventory_items:
			if _active_filter == "all" or String(item["definition"].category) == _active_filter:
				count += 1
		_visible_count_label.text = "%d %s" % [count, "equipamentos" if _active_filter == "equipment" else ("materiais" if _active_filter == "materials" else "itens")]
		if _sort_by_rarity:
			_visible_count_label.text += " · Raridade"
		if _emerald_enabled:
			Type.fit_width(_visible_count_label, _visible_count_label.size.x - 4.0, 34, 23)
	var category_data := {
		"all": {"path": "Conteudo/CategoryLabel1", "x": 59.4, "width": 320.4},
		"materials": {"path": "Conteudo/CategoryLabel2", "x": 379.8, "width": 320.4},
		"equipment": {"path": "Conteudo/CategoryLabel3", "x": 700.2, "width": 320.4},
	}
	var selected: Dictionary = category_data[_active_filter]
	var selector := _screen.get_node("Conteudo/CategorySelected") as Control
	if _category_tween != null and _category_tween.is_valid():
		_category_tween.kill()
	if animate and is_inside_tree():
		_category_tween = ModernDesign.motion(self, null, true)
		_category_tween.tween_property(selector, "position:x", float(selected["x"]), VISUAL_TRANSITION)
		_category_tween.tween_property(selector, "size:x", float(selected["width"]), VISUAL_TRANSITION)
	else:
		selector.position.x = float(selected["x"])
		selector.size.x = float(selected["width"])
	for key in category_data:
		var label := _screen.get_node(str(category_data[key]["path"])) as Label
		label.position.x = float(category_data[key]["x"])
		label.size.x = float(category_data[key]["width"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", (Type.GOLD_INK if key == _active_filter else Type.SECONDARY) if _emerald_enabled else (FILTER_SELECTED_COLOR if key == _active_filter else FILTER_IDLE_COLOR))


func _apply_card_states() -> void:
	for item_id_variant in _card_by_item_id.keys():
		var item_id := StringName(item_id_variant)
		var card := _card_by_item_id[item_id] as Control
		var slot := card.get_node("Slot") as TextureRect
		var is_single_selected := not _multi_select and item_id == _selected_item_id
		var state_key := "%s:%s" % [is_single_selected, _multi_select and _selected_item_ids.has(item_id)]
		var previous_state := String(card.get_meta("visual_selection", state_key))
		card.set_meta("visual_selection", state_key)
		slot.texture = SLOT_SELECTED_TEXTURE if is_single_selected else SLOT_OCCUPIED_TEXTURE
		var name_label := card.get_node("Name") as Label
		name_label.add_theme_color_override("font_color", SELECTED_ITEM_NAME_COLOR if is_single_selected else ITEM_NAME_COLOR)
		var surface := card.get_node_or_null("ModernSurface") as Panel
		if surface != null:
			if _emerald_enabled:
				var selected: bool = is_single_selected or (_multi_select and _selected_item_ids.has(item_id))
				surface.add_theme_stylebox_override("panel", InventorySkin.plate("selected" if selected else "slot"))
				name_label.add_theme_color_override("font_color", Type.GOLD_INK if selected else Type.INK)
			else:
				surface.add_theme_stylebox_override("panel", _modern_surface(ModernDesign.SURFACE, ModernDesign.GOLD if is_single_selected or (_multi_select and _selected_item_ids.has(item_id)) else Color("#40364b")))
		_add_card_state_icons(card, item_id)
		if previous_state != state_key:
			_animate_appearance(surface if surface != null else slot)
			var checkbox := card.get_node_or_null("MultiCheckbox") as Control
			if checkbox != null:
				_animate_appearance(checkbox)
	_refresh_selected_details()


func _animate_appearance(target: Control) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var id := target.get_instance_id()
	if not target.has_meta("transition_cleanup_registered"):
		target.set_meta("transition_cleanup_registered", true)
		target.tree_exiting.connect(func() -> void:
			var active := _visual_tweens.get(id) as Tween
			if active != null and active.is_valid():
				active.kill()
			_visual_tweens.erase(id)
		, CONNECT_ONE_SHOT)
	var previous := _visual_tweens.get(id) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	var original_alpha := target.modulate.a
	if target.has_meta("transition_alpha"):
		original_alpha = float(target.get_meta("transition_alpha"))
	target.set_meta("transition_alpha", original_alpha)
	target.modulate.a = original_alpha * 0.65
	var tween := ModernDesign.motion(self, target)
	_visual_tweens[id] = tween
	tween.tween_property(target, "modulate:a", original_alpha, VISUAL_TRANSITION)
	tween.finished.connect(func() -> void:
		_visual_tweens.erase(id)
		if is_instance_valid(target):
			target.remove_meta("transition_alpha")
	)


func _refresh_selected_details() -> void:
	if _multi_select or _selected_item_id == &"":
		_remove_inline_panel()
	if _multi_select:
		var selected_count := _selected_item_ids.size()
		_bulk_count.text = "%d %s" % [selected_count, "item selecionado" if selected_count == 1 else "itens selecionados"]
		_bulk_count.add_theme_color_override("font_color", (Type.GOLD_INK if selected_count > 0 else Type.SECONDARY) if _emerald_enabled else (ModernDesign.GOLD if selected_count > 0 else ModernDesign.MUTED))
		var eligible := _eligible_visible_ids()
		var all_selected := not eligible.is_empty()
		for item_id in eligible:
			if not _selected_item_ids.has(item_id):
				all_selected = false
				break
		_bulk_checkbox.texture = CHECKBOX_MARKED_TEXTURE if all_selected else CHECKBOX_EMPTY_TEXTURE
		_bulk_discard.modulate.a = 1.0 if selected_count > 0 else 0.54
		var storage_action := _screen.get_node("Conteudo/ActionEquip") as Control
		storage_action.visible = _is_reserve_view
		storage_action.modulate.a = 1.0 if _is_reserve_view and selected_count > 0 else 0.54
		(storage_action.get_node("Caption") as Label).text = "RETIRAR SELECIONADOS"
		var bulk_label := _bulk_discard.get_node_or_null("Caption") as Label
		if bulk_label != null:
			bulk_label.text = "DESCARTAR SELECIONADOS"
		return
	for action_name in ["ActionEquip", "ActionDiscard", "ActionLock", "ActionDetails"]:
		(_screen.get_node("Conteudo/" + action_name) as Control).hide()
	var has_selection := _selected_item_id != &""
	_selected_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if has_selection else HORIZONTAL_ALIGNMENT_CENTER
	_selected_item_name.size.x = 700.0 if has_selection else 961.2
	_selected_item_name.add_theme_font_size_override("font_size", 36 if has_selection else 28)
	_selected_item_name.add_theme_color_override("font_color", ModernDesign.TEXT if has_selection else ModernDesign.MUTED)
	_selected_item_name.hide()
	_selected_quantity.hide()
	_item_viewport.offset_bottom = minf(_grid_bottom(), _inline_item_panel.position.y - 16.0) if is_instance_valid(_inline_item_panel) else _grid_bottom()
	_scroll_track.size.y = maxf(0.0, _item_viewport.size.y - 24.0)
	call_deferred("_sync_scroll_indicator")
	_selected_caption.text = "ITEM SELECIONADO"
	for action_name in ["ActionDiscard", "ActionLock", "ActionDetails"]:
		var action := _screen.get_node("Conteudo/" + action_name) as Control
		var tween := _visual_tweens.get(action.get_instance_id()) as Tween
		if tween != null and tween.is_valid():
			tween.kill()
		_visual_tweens.erase(action.get_instance_id())
		if action.has_meta("transition_alpha"):
			action.remove_meta("transition_alpha")
		action.modulate.a = 0.54 if _selected_item_id == &"" else 1.0
	if _selected_item_id == &"":
		_selected_item_name.text = ""
		_selected_quantity.text = ""
		return
	if preview_mode != 0:
		for preview_item in _inventory_items:
			if preview_item["id"] == _selected_item_id:
				_selected_item_name.text = (preview_item["definition"] as ItemDefinition).display_name
				_selected_quantity.text = "Prévia"
				return
	var definition := ItemCatalogScript.get_item(_selected_item_id) as ItemDefinition
	var quantity := _current_storage_quantity(_selected_item_id)
	if definition == null or quantity <= 0:
		_selected_item_id = &""
		_selected_item_name.text = "Selecione um item"
		_selected_quantity.text = ""
		return
	_selected_item_name.text = definition.display_name
	_selected_quantity.text = "%d unidade%s" % [quantity, "" if quantity == 1 else "s"]


func _sync_scroll_indicator(_value: float = 0.0) -> void:
	if not is_instance_valid(_item_grid) or not is_instance_valid(_item_viewport):
		return
	var track_height := _scroll_track.size.y
	var view_height := _item_viewport.size.y
	var content_height := maxf(_item_grid.size.y, _item_grid.get_combined_minimum_size().y)
	if track_height <= 0.0 or view_height <= 0.0 or content_height <= 0.0:
		return
	var visible_ratio := minf(view_height / content_height, 1.0)
	var thumb_height := clampf(track_height * visible_ratio, minf(48.0, track_height), track_height)
	var max_scroll := maxf(0.0, content_height - view_height)
	var scroll_ratio := 0.0
	if max_scroll > 0.0:
		scroll_ratio = clampf(float(_item_viewport.scroll_vertical) / max_scroll, 0.0, 1.0)
	_scroll_track.visible = max_scroll > 0.0
	_scroll_thumb.visible = max_scroll > 0.0
	_scroll_thumb.position.y = _scroll_track.position.y + (track_height - thumb_height) * scroll_ratio
	_scroll_thumb.size.y = thumb_height


func _cancel_presses() -> void:
	for pointer_variant in _pressed_by_pointer.keys():
		_release_pointer(str(pointer_variant), false)


func get_visible_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id_variant in _card_by_item_id.keys():
		ids.append(StringName(item_id_variant))
	return ids


func get_selected_item_id() -> StringName:
	return _selected_item_id


func get_selected_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id_variant in _selected_item_ids.keys():
		ids.append(StringName(item_id_variant))
	return ids


func is_multi_select_enabled() -> bool:
	return _multi_select


func get_active_filter() -> String:
	return _active_filter


func has_confirmation_modal() -> bool:
	return _confirmation_overlay != null or is_instance_valid(_reforge_view)

func _open_reforge() -> void:
	if preview_mode != 0 or _multi_select or has_confirmation_modal():
		return
	_cancel_presses()
	_remove_inline_panel()
	_reforge_view = preload("res://scripts/ui/reforge_view.gd").new()
	_reforge_view.name = "ReforgeView"
	_reforge_view.z_index = 100
	_screen.add_child(_reforge_view)
	_reforge_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reforge_view.connect("closed", func() -> void:
		_reforge_view = null
		_queue_refresh()
	)


# Experimental visual layer. Existing inventory events and data remain authoritative.
func _modern_surface(fill: Color, outline: Color) -> StyleBoxFlat:
	return ModernDesign.surface(fill, outline)

func _modern_backdrop(target: Control, fill: Color, outline: Color) -> void:
	var panel: Panel = ModernDesign.backdrop(target, fill, outline)
	if _emerald_enabled:
		var kind: String = "slot"
		if fill == ModernDesign.PRIMARY_BUTTON or target.name == &"CategorySelected":
			kind = "gold"
		elif target.name in [&"BulkPanel", &"InventoryPanel"]:
			kind = "panel"
		panel.add_theme_stylebox_override("panel", InventorySkin.plate(kind))

func _apply_modern_layout() -> void:
	var content := _screen.get_node("Conteudo") as Control
	for node_name in ["PageBackground", "TitleBadge", "TitleIcon", "TitleRule", "InventoryPanel", "A2FooterPanel"]:
		(content.get_node(node_name) as Control).hide()
	var page := ColorRect.new()
	page.color = InventorySkin.BACKGROUND if _emerald_enabled else ModernDesign.BACKGROUND
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(page)
	content.move_child(page, 0)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _emerald_enabled:
		ScreenBackdrop.mount(page, ScreenBackdrop.STORAGE, 0.52)
	var title := content.get_node("PageTitle") as Label
	title.text = "Inventário"
	title.position.x = 59.4
	var category_track := content.get_node("CategoryTrack") as Control
	category_track.self_modulate.a = 0.0
	_modern_backdrop(category_track, ModernDesign.SURFACE, ModernDesign.BORDER)
	var category_selected := content.get_node("CategorySelected") as Control
	category_selected.self_modulate.a = 0.0
	_modern_backdrop(category_selected, ModernDesign.BORDER, ModernDesign.BORDER)
	_panel_title.position.y = 105.0
	_capacity_count.position.y = 115.0
	_capacity_text.position.y = 123.0
	_capacity_text.position.x = 270.0
	var track := content.get_node("CapacityTrackA2") as Control
	track.position.y = 190.0
	track.size.y = 10.0
	track.self_modulate.a = 0.0
	_modern_backdrop(track, ModernDesign.BORDER, ModernDesign.BORDER)
	_capacity_fill.texture = null
	_modern_backdrop(_capacity_fill, ModernDesign.PRIMARY_BUTTON, ModernDesign.PRIMARY_BUTTON)
	var expand := content.get_node("A2_Expandir_inventário") as Control
	expand.position = Vector2(790.0, 128.0)
	expand.size = Vector2(230.0, 68.0)
	for child in expand.get_children():
		if child is TextureRect:
			child.hide()
	for child in expand.get_children():
		if child is Label:
			child.text = "+ Expandir"
			child.position = Vector2.ZERO
			child.size = expand.size
	var selection := content.get_node("SelectionButton") as Control
	if selection is TextureRect:
		selection.self_modulate.a = 0.0
	_modern_backdrop(selection, ModernDesign.SURFACE, ModernDesign.BORDER)
	_scroll_track.self_modulate.a = 0.0
	_scroll_thumb.self_modulate.a = 0.0
	_modern_backdrop(_scroll_track, ModernDesign.BORDER, ModernDesign.BORDER)
	_modern_backdrop(_scroll_thumb, ModernDesign.MUTED, ModernDesign.MUTED)
	_scroll_track.size.x = 6.0
	_scroll_thumb.size.x = 6.0
	for child in content.get_children():
		if child is Label and child.text == "Capacidade atual do inventário":
			child.hide()
	for name in ["A2_Reserva", "A2_Loot_automático", "SelectionButton", "SelectionCheckbox", "SelectionLabel"]:
		var control := content.get_node(name) as Control
		control.position.y -= 70.0
	for name in ["CategoryTrack", "CategorySelected", "CategoryLabel1", "CategoryLabel2", "CategoryLabel3"]:
		(content.get_node(name) as Control).position.y -= 65.0
	for name in ["A2_Filtros", "A2_Ordenação"]:
		(content.get_node(name) as Control).position.y -= 65.0
	_bulk_hint.position.y = 412.0
	for name in ["A2_Expandir_inventário", "A2_Reserva", "A2_Loot_automático", "A2_Filtros", "A2_Ordenação"]:
		var button := content.get_node(name) as Control
		for child in button.get_children():
			if child is TextureRect and child.size.is_equal_approx(button.size):
				child.hide()
		_modern_backdrop(button, ModernDesign.SURFACE, ModernDesign.BORDER)
	for name in ["A2_Expandir_inventário", "A2_Reserva", "A2_Loot_automático"]:
		(content.get_node(name) as Control).hide()
	for name in ["CategoryTrack", "CategorySelected", "CategoryLabel1", "CategoryLabel2", "CategoryLabel3"]:
		(content.get_node(name) as Control).position.y -= 130.0
	for name in ["A2_Filtros", "A2_Ordenação"]:
		var tool := content.get_node(name) as Control
		tool.position.y = 314.0
		tool.size.y = 68.0
		tool.position.x = 830.0 if name == "A2_Filtros" else 930.0
		tool.size.x = 90.0
		for child in tool.get_children():
			if child is Label:
				child.position = Vector2.ZERO
				child.size = tool.size
				child.text = ""
				child.add_theme_font_size_override("font_size", 42)
			elif child is TextureRect:
				child.hide()
		var glyph := _add_bulk_texture(tool, _a2_icon("filter" if name == "A2_Filtros" else "sort"), Vector2(13, 2), Vector2(64, 64))
		glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.modulate = Color(1.2, 1.2, 1.2, 1.0)
	selection.position = Vector2(730.0, 314.0)
	selection.size = Vector2(90.0, 68.0)
	_selection_checkbox.position = Vector2(743.0, 316.0)
	_selection_checkbox.size = Vector2(64.0, 64.0)
	_selection_checkbox.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_selection_checkbox.texture = _modern_selection_texture()
	_selection_label.position = Vector2(730.0, 314.0)
	_selection_label.size = Vector2(90.0, 68.0)
	_visible_count_label = _add_bulk_label(content, "", Vector2(59.4, 314.0), Vector2(640.0, 68.0), 34, ModernDesign.MUTED, false)
	_management_button = Control.new()
	_management_button.name = "ManagementMenu"
	_management_button.position = Vector2(930.0, 24.0)
	_management_button.size = Vector2(90.0, 76.0)
	content.add_child(_management_button)
	_modern_backdrop(_management_button, ModernDesign.SURFACE, ModernDesign.BORDER)
	var menu_label := _add_bulk_label(_management_button, "•••", Vector2.ZERO, _management_button.size, 36, ModernDesign.TEXT, true)
	menu_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var forge := content.get_node("CraftingButton") as Control
	if forge is TextureRect:
		forge.self_modulate.a = 0.0
	_modern_backdrop(forge, ModernDesign.PRIMARY_BUTTON, ModernDesign.GOLD)
	var forge_label := content.get_node("CraftingLabel") as Label
	forge_label.text = "Forja"
	forge_label.add_theme_font_size_override("font_size", 36)
	for name in ["ActionEquip", "ActionDiscard", "ActionLock", "ActionDetails"]:
		var action := content.get_node(name) as Control
		(action.get_node("Background") as Control).hide()
		_modern_backdrop(action, ModernDesign.SURFACE, ModernDesign.BORDER)
		(action.get_node("Caption") as Label).add_theme_color_override("font_color", ModernDesign.DESTRUCTIVE_TEXT if name == "ActionDiscard" else ModernDesign.TEXT)

func _style_modern_card(card: Control, item: Dictionary) -> void:
	var surface := card.get_node_or_null("ModernSurface") as Panel
	if surface == null:
		surface = preload("res://ui/components/modern/ItemSurface.tscn").instantiate() as Panel
		surface.name = "ModernSurface"
		surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(surface)
		card.move_child(surface, 0)
	surface.size = card.size
	surface.add_theme_stylebox_override("panel", InventorySkin.plate("slot") if _emerald_enabled else _modern_surface(ModernDesign.SURFACE, Color("#40364b")))
	(card.get_node("Slot") as Control).modulate.a = 0.0
	(card.get_node("Name") as Control).hide()
	(card.get_node("MaterialCategory") as Control).hide()
	var icon := card.get_node("Icon") as TextureRect
	icon.position = Vector2(44.0, 44.0)
	icon.size = Vector2(136.0, 136.0)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var quantity := card.get_node("Quantity") as Label
	quantity.position = Vector2(12.0, 181.0)
	quantity.size = Vector2(CARD_WIDTH - 24.0, 30.0)
	quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quantity.visible = not item.has("rarity") or item.has("level")
	var frame := card.get_node_or_null("PreviewRarity") as Control
	if frame != null:
		frame.hide()
	var rarity_line := card.get_node_or_null("ModernRarity") as ColorRect
	if rarity_line == null:
		rarity_line = ColorRect.new()
		rarity_line.name = "ModernRarity"
		rarity_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(rarity_line)
	var colors := {"common": Color("#929292"), "uncommon": Color("#4caf50"), "rare": Color("#438de5"), "epic": Color("#a66de0"), "legendary": Color("#e3ad43"), "mythic": Color("#e45757")}
	rarity_line.color = colors.get(item.get("rarity", "common"), Color("#929292"))
	rarity_line.position = Vector2(18.0, CARD_HEIGHT - 9.0)
	rarity_line.size = Vector2(CARD_WIDTH - 36.0, 5.0)
	rarity_line.visible = item.has("rarity")
	var tint := card.get_node_or_null("ModernRarityGradient") as TextureRect
	if tint == null:
		tint = TextureRect.new()
		tint.name = "ModernRarityGradient"
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.add_child(tint)
		card.move_child(tint, 1)
	tint.position = Vector2(8.0, 8.0)
	tint.size = card.size - Vector2(16.0, 16.0)
	tint.visible = item.has("rarity")
	tint.texture = ModernDesign.rarity_texture(rarity_line.color)
	if _emerald_enabled:
		InventorySkin.card(card, item, rarity_line.color)


func _open_management_sheet() -> void:
	if _confirmation_overlay != null:
		return
	var viewport_size := _screen.get_viewport_rect().size
	_confirmation_overlay = _mount_modal_overlay("InventoryManagementSheet", 0.72)
	var width := minf(viewport_size.x - 48.0, 1032.0)
	var height := 760.0
	_confirmation_panel = Panel.new()
	_confirmation_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_confirmation_overlay.call("mount_panel", _confirmation_panel, Vector2(width, height), viewport_size, true)
	var bounds := Rect2(0, 0, width, height)
	RoyalArt.page_chrome(_confirmation_panel, bounds, "GERENCIAR INVENTÁRIO", "chest", preload("res://ui/emerald/chest.svg"))
	var close_bounds := RoyalArt.page_close_rect(bounds)
	var close := _make_bulk_button("Close", "×", close_bounds.position, close_bounds.size)
	_confirmation_panel.add_child(close)
	RoyalArt.adapted_close_art(close)
	_register_target(close, [close], "modal_cancel")
	var state: Dictionary = _reward_manager.call("get_storage_state") if preview_mode == 0 else {}
	var reserve_used := int(state.get("reserve_used", 0))
	var reserve_capacity := int(state.get("reserve_capacity", 40))
	var expansion: Dictionary = _reward_manager.call("get_next_inventory_expansion") if preview_mode == 0 else {}
	var pending_rewards := int(_reward_manager.call("get_pending_storage_reward_count")) if preview_mode == 0 else 0
	var expand_description := "Capacidade máxima alcançada"
	if not expansion.is_empty():
		expand_description = "Próxima capacidade: %d · %d moedas" % [int(expansion["capacity"]), int(expansion["cost"])]
	var entries := [
		["Reserva", "%d / %d espaços · Ver ou retirar itens" % [reserve_used, reserve_capacity], "modal_open_reserve"],
		["Loot automático", "%d recompensas aguardam espaço · Configurar regras" % pending_rewards, "modal_loot_config"],
		["Expandir inventário", expand_description, "modal_expand_inventory"],
		["Seleção múltipla", "Gerencie vários itens de uma vez", "modal_manage_selection"],
	]
	for index in range(entries.size()):
		var row := Control.new()
		row.position = Vector2(32, 142 + index * 132)
		row.size = Vector2(width - 64, 116)
		row.name = "Management_%s" % String(entries[index][2])
		_confirmation_panel.add_child(row)
		var row_plate := ModernDesign.backdrop(row)
		row_plate.add_theme_stylebox_override("panel", RoyalArt.adapted_style("card", index == 3))
		_add_bulk_label(row, entries[index][0], Vector2(24, 10), Vector2(row.size.x - 48, 48), 34, ModernDesign.TEXT if index == 3 else ModernDesign.MUTED, true)
		_add_bulk_label(row, entries[index][1], Vector2(24, 57), Vector2(row.size.x - 48, 42), 25, ModernDesign.MUTED, false)
		var target_kind := String(entries[index][2])
		if target_kind != "visual_only":
			_register_target(row, [row], target_kind)
	_confirmation_overlay.call("enter_sheet", _confirmation_panel)

func _open_auto_loot_config() -> void:
	if is_instance_valid(_auto_loot_modal):
		return
	if _confirmation_overlay != null:
		_close_confirmation_overlay()
	_auto_loot_modal = AutoLootConfigModalScript.new()
	_auto_loot_modal.name = "AutoLootConfiguration"
	_auto_loot_modal.set("rules_model", _reward_manager.call("get_auto_loot_rules"))
	_auto_loot_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_auto_loot_modal)
	_auto_loot_modal.tree_exited.connect(func() -> void: _auto_loot_modal = null, CONNECT_ONE_SHOT)

func _open_expansion_confirmation() -> void:
	if _confirmation_overlay != null:
		return
	var expansion: Dictionary = _reward_manager.call("get_next_inventory_expansion")
	if expansion.is_empty():
		_queue_refresh()
		return
	var viewport_size := _screen.get_viewport_rect().size
	var width := minf(viewport_size.x - 48.0, 920.0)
	var height := 370.0
	_confirmation_overlay = _mount_modal_overlay("InventoryExpansionConfirmation", 0.78)
	_confirmation_panel = Panel.new()
	_confirmation_panel.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	_confirmation_overlay.call("mount_panel", _confirmation_panel, Vector2(width, height), viewport_size, true)
	_add_bulk_label(_confirmation_panel, "EXPANDIR INVENTÁRIO", Vector2(26, 28), Vector2(width - 52, 58), 36, ModernDesign.TEXT, true)
	_add_bulk_label(_confirmation_panel, "Nova capacidade: %d espaços\nCusto provisório: %d moedas" % [int(expansion["capacity"]), int(expansion["cost"])], Vector2(26, 100), Vector2(width - 52, 118), 28, ModernDesign.MUTED, true)
	_add_bulk_label(_confirmation_panel, "Valor provisório, configurável e sujeito ao balanceamento.", Vector2(26, 218), Vector2(width - 52, 48), 22, ModernDesign.MUTED, false)
	var cancel := _make_bulk_button("CancelExpansion", "Cancelar", Vector2(24, height - 92), Vector2((width - 72) * 0.46, 68))
	var confirm := _make_bulk_button("ConfirmExpansion", "Confirmar expansão", Vector2(48 + (width - 72) * 0.46, height - 92), Vector2((width - 72) * 0.54, 68))
	_confirmation_panel.add_child(cancel)
	_confirmation_panel.add_child(confirm)
	_register_target(cancel, [cancel], "modal_cancel")
	_register_target(confirm, [confirm], "confirm_expand_inventory")
	_confirmation_overlay.call("enter_sheet", _confirmation_panel)

func _open_equipment_transfer() -> void:
	if is_instance_valid(_equipment_transfer_modal) or _selected_item_id == &"":
		return
	var source_hero := StringName(_reward_manager.call("get_equipment_owner", _selected_item_id))
	if source_hero.is_empty():
		return
	_remove_inline_panel()
	_equipment_transfer_modal = EquipmentTransferModalScript.new()
	_equipment_transfer_modal.name = "EquipmentTransfer"
	_equipment_transfer_modal.set("item_id", _selected_item_id)
	_equipment_transfer_modal.set("source_hero_id", source_hero)
	_equipment_transfer_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_equipment_transfer_modal)
	_equipment_transfer_modal.tree_exited.connect(func() -> void: _equipment_transfer_modal = null, CONNECT_ONE_SHOT)


func _modern_selection_texture() -> Texture2D:
	var image := Image.new()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><g fill="none" stroke="#e8d6bd" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"><rect x="19" y="9" width="35" height="35" rx="5" opacity=".55"/><rect x="9" y="19" width="35" height="35" rx="5" fill="#372d44"/><path d="M17 36l7 7 13-15"/></g></svg>'
	if image.load_svg_from_string(svg) != OK:
		return CHECKBOX_EMPTY_TEXTURE
	return ImageTexture.create_from_image(image)


func _remove_inline_panel() -> void:
	if is_instance_valid(_closing_inline_panel):
		if _inline_close_tween != null and _inline_close_tween.is_valid():
			_inline_close_tween.kill()
		_closing_inline_panel.hide()
		if _closing_inline_panel.get_parent() != null:
			_closing_inline_panel.get_parent().remove_child(_closing_inline_panel)
		_closing_inline_panel.queue_free()
		_closing_inline_panel = null
	for index in range(_targets.size() - 1, -1, -1):
		if String(_targets[index].get("kind", "")).begins_with("inline_"):
			_targets.remove_at(index)
	if is_instance_valid(_inline_item_panel):
		_inline_item_panel.hide()
		if _inline_item_panel.get_parent() != null:
			_inline_item_panel.get_parent().remove_child(_inline_item_panel)
		_inline_item_panel.queue_free()
	_inline_item_panel = null
	if not _multi_select:
		_item_viewport.offset_bottom = _grid_bottom()


func _clear_inline_selection() -> void:
	var panel := _inline_item_panel
	if not is_instance_valid(panel):
		return
	for index in range(_targets.size() - 1, -1, -1):
		if String(_targets[index].get("kind", "")).begins_with("inline_"):
			_targets.remove_at(index)
	_inline_item_panel = null
	_closing_inline_panel = panel
	_selected_item_id = &""
	_apply_card_states()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inline_close_tween = ModernDesign.motion(self, null, true)
	_inline_close_tween.tween_property(panel, "modulate:a", 0.0, 0.18)
	_inline_close_tween.tween_property(panel, "position:y", panel.position.y + 24.0, 0.18)
	_inline_close_tween.tween_property(_item_viewport, "offset_bottom", _grid_bottom(), 0.20)
	_inline_close_tween.chain().tween_callback(func():
		if is_instance_valid(panel):
			panel.queue_free()
		_closing_inline_panel = null
		_refresh_selected_details()
	)



func _open_item_sheet() -> void:
	var previous_scroll := _item_viewport.scroll_vertical
	_remove_inline_panel()
	if _confirmation_overlay != null or _multi_select or _selected_item_id == &"":
		return
	var item: Dictionary = {}
	for entry in _inventory_items:
		if entry["id"] == _selected_item_id:
			item = entry
			break
	if item.is_empty():
		return
	var definition := item["definition"] as ItemDefinition
	var content := _screen.get_node("Conteudo") as Control
	var forge := content.get_node("CraftingButton") as Control
	var width := 961.2
	_inline_item_panel = Panel.new()
	_inline_item_panel.name = "InlineItemPanel"
	_inline_item_panel.position = Vector2(59.4, forge.position.y - 280.0)
	_inline_item_panel.size = Vector2(width, 260.0)
	_inline_item_panel.add_theme_stylebox_override("panel", InventorySkin.plate("panel") if _emerald_enabled else ModernDesign.rpg_surface(ModernDesign.SURFACE, ModernDesign.ACTION_OUTLINE))
	content.add_child(_inline_item_panel)
	var panel := _inline_item_panel
	var artwork := load(definition.icon_path) as Texture2D
	var icon := _add_bulk_texture(panel, artwork, Vector2(20, 20), Vector2(112, 112))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var rarity := String(item.get("rarity", ""))
	var names := {"common":"Comum", "uncommon":"Incomum", "rare":"Raro", "epic":"Épico", "legendary":"Lendário", "mythic":"Mítico"}
	var colors := {"common":"#929292", "uncommon":"#4caf50", "rare":"#438de5", "epic":"#a66de0", "legendary":"#e3ad43", "mythic":"#e45757"}
	_add_bulk_label(panel, String(names.get(rarity, "Material")), Vector2(150, 16), Vector2(700, 36), 27, Color(String(colors.get(rarity, "#a99db8"))), true)
	var item_name := definition.display_name
	if int(item.get("enhancement", 0)) > 0:
		item_name += " +%d" % int(item.get("enhancement", 0))
	_add_bulk_label(panel, item_name, Vector2(150, 54), Vector2(680, 54), 35, ModernDesign.TEXT, true)
	var detail_line := "Nível %d" % int(item["level"]) if item.has("level") else "%d unidade(s)" % int(item["quantity"])
	var owner_id := StringName(_reward_manager.call("get_equipment_owner", _selected_item_id)) if _reward_manager.has_method("get_equipment_owner") else &""
	if not owner_id.is_empty():
		var owner_profile := get_node("/root/HeroRoster").call("get_profile", owner_id) as HeroProfile
		detail_line += " · Equipado por %s" % (owner_profile.display_name if owner_profile != null else String(owner_id))
	_add_bulk_label(panel, detail_line, Vector2(150, 110), Vector2(700, 36), 26, ModernDesign.MUTED, false)
	var close := Control.new()
	close.position = Vector2(850, 12)
	close.size = Vector2(92, 92)
	_modern_backdrop(close, ModernDesign.ELEVATED, ModernDesign.BORDER)
	var close_label := _add_bulk_label(close, "×", Vector2.ZERO, close.size, 58, ModernDesign.TEXT, true)
	close_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(close)
	_register_target(close, [close], "inline_close")
	var equip_reason := ""
	var actions := [["Detalhes", "inline_details"], ["Desbloquear" if _is_selected_item_locked() else "Bloquear", "inline_lock"], ["Descartar", "inline_discard"]]
	if preview_mode == 0 and _is_reserve_view:
		actions.push_front(["Retirar", "inline_withdraw"])
	if preview_mode == 0 and not _is_reserve_view and definition.category == "equipment" and definition.equipment_slot != &"":
		var hero_id := StringName(get_node("/root/HeroRoster").call("get_selected_hero_id"))
		var slots: Dictionary = _reward_manager.call("get_equipment", hero_id)
		var profile := get_node("/root/HeroRoster").call("get_profile", hero_id) as HeroProfile
		equip_reason = EquipmentPresentation.equip_block_reason(definition, profile, _reward_manager, slots)
		actions.push_front(["Desequipar" if StringName(slots.get(definition.equipment_slot, &"")) == _selected_item_id else "Equipar", "inline_equip"])
		if not equip_reason.is_empty():
			var reason_label := _add_bulk_label(panel, equip_reason, Vector2(150, 144), Vector2(680, 25), 22, ModernDesign.OFFENSE, false)
			reason_label.clip_text = true
			Type.fit_width(reason_label, 676, 22, 16)
		if not owner_id.is_empty():
			actions.push_front(["Transferir", "inline_transfer"])
	var action_width := 300.0 if actions.size() == 3 else (width - 20.0 * (actions.size() + 1)) / actions.size()
	var action_step := 310.0 if actions.size() == 3 else action_width + 20.0
	for index in range(actions.size()):
		var button := _make_bulk_button("Action%d" % index, actions[index][0], Vector2(20 + index * action_step, 170), Vector2(action_width, 70))
		panel.add_child(button)
		var kind: String = actions[index][1]
		var has_inventory_space := _can_withdraw_selected_items()
		var enabled := (kind == "inline_details") or (preview_mode == 0 and (kind == "inline_transfer" and not owner_id.is_empty() and not _is_selected_item_locked() or kind == "inline_lock" or (kind == "inline_withdraw" and has_inventory_space) or (kind == "inline_equip" and equip_reason.is_empty()) or (kind == "inline_discard" and not _is_selected_item_locked() and int(_reward_manager.call("equipped_count", _selected_item_id)) == 0)))
		if _emerald_enabled and kind == "inline_equip":
			for child in button.get_children():
				if child is Panel:
					child.add_theme_stylebox_override("panel", Emerald.glass_style("selected" if enabled else "slot"))
		if enabled:
			_register_target(button, [button], actions[index][1])
		else:
			button.modulate.a = 0.45
	_item_viewport.offset_bottom = minf(_grid_bottom(), panel.position.y - 16.0)
	_scroll_track.size.y = maxf(0.0, _item_viewport.size.y - 24.0)
	call_deferred("_restore_scroll_position", previous_scroll)
	call_deferred("_sync_scroll_indicator")
	panel.modulate.a = 0.0
	ModernDesign.motion(self, panel).tween_property(panel, "modulate:a", 1.0, 0.18)


func _mount_modal_overlay(overlay_name: String, opacity: float) -> Control:
	var overlay := preload("res://ui/components/modern/ModalOverlay.tscn").instantiate() as Control
	overlay.name = overlay_name
	_screen.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scrim := overlay.get_node("Scrim") as ColorRect
	scrim.color.a = opacity
	return overlay


func _open_live_item_details() -> void:
	var item := ItemCatalogScript.get_item(_selected_item_id)
	if item == null:
		return
	var viewport_size := _screen.get_viewport_rect().size
	var width := minf(viewport_size.x - 48.0, 1032.0)
	var roster := get_node("/root/HeroRoster")
	var hero_id := StringName(roster.call("get_selected_hero_id"))
	var slots: Dictionary = _reward_manager.call("get_equipment", hero_id)
	var profile := roster.call("get_profile", hero_id) as HeroProfile
	var height := ItemDetailSkin.sheet_height(item, slots, viewport_size)
	_confirmation_overlay = _mount_modal_overlay("LiveItemDetails", 0.84)
	_confirmation_panel = Panel.new()
	_confirmation_overlay.call("mount_panel", _confirmation_panel, Vector2(width, height), viewport_size, true)
	ItemDetailSkin.build(_confirmation_panel, item, profile, slots, _reward_manager, width, height)
	var close_bounds := RoyalArt.page_close_rect(Rect2(0, 0, width, height))
	var close_x := _make_bulk_button("CloseX", "×", close_bounds.position, close_bounds.size)
	_confirmation_panel.add_child(close_x)
	RoyalArt.adapted_close_art(close_x)
	_register_target(close_x, [close_x], "modal_cancel")
	if item.category == "equipment" and not _is_reserve_view:
		var reason := EquipmentPresentation.equip_block_reason(item, profile, _reward_manager, slots)
		var equipped: bool = StringName(slots.get(item.equipment_slot, &"")) == item.id
		var action := _make_bulk_button("EquipFromDetails", "Desequipar" if equipped else "Equipar", Vector2(28, height - 142), Vector2((width - 76) * 0.55, 72))
		_confirmation_panel.add_child(action)
		for child in action.get_children():
			if child is Panel:
				child.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#ac8540"), Color("#f3d28b")))
			elif child is Label:
				child.add_theme_color_override("font_color", Color("#182d26"))
		if reason.is_empty():
			_register_target(action, [action], "modal_item_equip")
		else:
			action.modulate.a = 0.45
		var forge := _make_bulk_button("ForgeFromDetails", "Aprimorar", Vector2(44 + (width - 76) * 0.55, height - 142), Vector2((width - 76) * 0.45, 72))
		_confirmation_panel.add_child(forge)
		if bool(_reward_manager.call("enhancement_eligible", item.id)):
			_register_target(forge, [forge], "modal_item_forge")
		else:
			forge.modulate.a = 0.45
	else:
		var close := _make_bulk_button("Close", "Fechar", Vector2(28, height - 142), Vector2(width - 56, 72))
		_confirmation_panel.add_child(close)
		_register_target(close, [close], "modal_cancel")
	_confirmation_overlay.call("enter_sheet", _confirmation_panel)

# Capacity summary belongs below the shared compact header.
func _apply_emerald_inventory_layout() -> void:
	var content := _screen.get_node("Conteudo") as Control
	var root_bg := _screen.get_node_or_null("Fundo_Base") as ColorRect
	if root_bg != null:
		root_bg.color = InventorySkin.BACKGROUND
	content.clip_contents = false
	_emerald_header_panel = Control.new()
	_emerald_header_panel.name = "EmeraldInventorySummary"
	_emerald_header_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_emerald_header_panel)
	content.move_child(_emerald_header_panel, 1)
	Emerald.rect(_emerald_header_panel, Rect2(37.8, -150, 1004.4, 138))
	var forest := TextureRect.new()
	forest.texture = ScreenBackdrop.STORAGE
	forest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	forest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	forest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	forest.modulate = Color(0.45, 0.68, 0.55, 0.85)
	_emerald_header_panel.add_child(forest)
	forest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emerald_header_panel.clip_contents = true
	var glass := Panel.new()
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.add_theme_stylebox_override("panel", InventorySkin.plate("glass"))
	_emerald_header_panel.add_child(glass)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Emerald.label(_emerald_header_panel, "Capacidade da mochila", Rect2(25, 5, 710, 43), 35)
	Type.label(title, Type.FONT_DISPLAY, 36, Type.INK, true)
	# Keep the existing data nodes and their paths; the summary is below the HUD.
	Type.label(_capacity_count, Type.FONT_NUMERIC, 45, Type.GOLD_INK, true)
	_capacity_count.clip_text = true
	Emerald.rect(_capacity_count, Rect2(63, -101, 320, 47))
	Type.label(_capacity_text, Type.FONT_BODY, 28, Type.SECONDARY)
	Emerald.rect(_capacity_text, Rect2(418, -99, 385, 43))
	var track := content.get_node("CapacityTrackA2") as TextureRect
	# Native nine-slice track: do not stretch a tiny rounded SVG across the entire bar.
	track.self_modulate.a = 0.0
	for child in track.get_children():
		if child is Panel:
			(child as Panel).add_theme_stylebox_override("panel", InventorySkin.plate("capacity_track"))
	Emerald.rect(track, Rect2(63, -46, 950, 26))
	_capacity_fill.self_modulate.a = 0.0
	for child in _capacity_fill.get_children():
		if child is Panel:
			(child as Panel).add_theme_stylebox_override("panel", InventorySkin.plate("capacity_fill"))
	_capacity_fill.position = Vector2(5, 5)
	_capacity_fill.size.y = 16
	var page_title := content.get_node("PageTitle") as Label
	Type.label(page_title, Type.FONT_DISPLAY, 53, Type.INK, true)
	page_title.clip_text = true
	Emerald.rect(page_title, Rect2(120, 10, 790, 72))
	var crest := TextureRect.new()
	crest.name = "InventoryPageCrest"
	crest.texture = preload("res://ui/emerald/hero_crest.svg")
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(crest)
	Emerald.fit(crest, Rect2(40, 12, 66, 66))
	for node_name in ["CategoryTrack", "CategorySelected", "CategoryLabel1", "CategoryLabel2", "CategoryLabel3"]:
		var node := content.get_node(node_name) as Control
		node.position.y = 100.0
		node.size.y = 76.0
		if node is Label:
			Type.label(node as Label, Type.FONT_TITLE, 30, Type.SECONDARY, true)
	for node_name in ["SelectionButton", "SelectionCheckbox", "SelectionLabel", "A2_Filtros", "A2_Ordenação"]:
		var node := content.get_node(node_name) as Control
		node.position.y = 190.0 if node_name != "SelectionCheckbox" else 192.0
	_visible_count_label.position.y = 190.0
	Type.label(_visible_count_label, Type.FONT_BODY, 34, Type.SECONDARY)
	_bulk_hint.position.y = 280.0
	var forge := content.get_node("CraftingButton") as Control
	forge.size.y = 84.0
	var forge_icon := content.get_node("CraftingIcon") as TextureRect
	forge_icon.texture = Emerald.art("anvil", preload("res://ui/emerald/anvil.svg"))
	Emerald.fit(forge_icon, Rect2(422, forge.position.y + 12, 60, 60))
	var forge_label := content.get_node("CraftingLabel") as Label
	Type.label(forge_label, Type.FONT_DISPLAY, 38, Type.INK, true)
	Emerald.rect(forge_label, Rect2(496, forge.position.y, 185, 68))
	InventorySkin.restyle_labels(content)
	for node_name in ["CategoryLabel1", "CategoryLabel2", "CategoryLabel3"]:
		Type.label(content.get_node(node_name) as Label, Type.FONT_TITLE, 32, Type.INK, true)
	Type.label(title, Type.FONT_DISPLAY, 36, Type.INK, true)
	(content.get_node("A2_Filtros") as Control).hide() # Categories already provide filters.
	for tool_name in ["A2_Filtros", "A2_Ordenação"]:
		var tool := content.get_node(tool_name) as Control
		for child in tool.get_children():
			if child is TextureRect and child.visible:
				(child as TextureRect).modulate = Color("#f2d492")
	apply_emerald_layout(0.0, 0.0)

func _grid_bottom() -> float:
	if not _emerald_enabled:
		return 1280.0
	if _multi_select:
		return _bulk_panel.position.y - 18.0
	var forge := _screen.get_node("Conteudo/CraftingButton") as Control
	return forge.position.y - 18.0

func apply_emerald_layout(top: float, bottom: float) -> void:
	if not _emerald_enabled:
		return
	var content := _screen.get_node("Conteudo") as Control
	content.scale = Vector2.ONE
	content.position = Vector2(0, Emerald.COMPACT_HEADER_HEIGHT + 162.0 + top)
	_emerald_view_height = maxf(1.0, Emerald.NAV_TOP - bottom - content.position.y)
	content.size = Vector2(1080, _emerald_view_height)
	var forge := content.get_node("CraftingButton") as Control
	forge.position.y = _emerald_view_height - forge.size.y - (56.0 if _is_reserve_view else 24.0)
	var forge_icon := content.get_node("CraftingIcon") as Control
	forge_icon.position.y = forge.position.y + (forge.size.y - forge_icon.size.y) * 0.5
	var forge_label := content.get_node("CraftingLabel") as Label
	forge_label.position.y = forge.position.y + (forge.size.y - forge_label.size.y) * 0.5
	_bulk_panel.position.y = _emerald_view_height - _bulk_panel.size.y - (52.0 if _is_reserve_view else 20.0)
	if is_instance_valid(_inline_item_panel):
		_inline_item_panel.position.y = forge.position.y - 280.0
	_item_viewport.offset_top = 337.0 if _multi_select else 280.0
	_item_viewport.offset_bottom = minf(_grid_bottom(), _inline_item_panel.position.y - 16.0) if is_instance_valid(_inline_item_panel) else _grid_bottom()
	_scroll_track.position.y = _item_viewport.position.y + 8.0
	_scroll_track.size.y = maxf(0.0, _item_viewport.size.y - 24.0)
	_sync_scroll_indicator()
	_sync_reserve_royal()


# Reserve reuses the inventory data/grid, but its own visual chrome is only
# shown while the reserve subview is active. Inventory itself stays Classic.
func _sync_reserve_royal() -> void:
	if not _emerald_enabled or _emerald_view_height < 500.0:
		return
	var content := _screen.get_node("Conteudo") as Control
	var title := content.get_node("PageTitle") as Label
	var crest := content.get_node_or_null("InventoryPageCrest") as Control
	title.visible = not _is_reserve_view
	if crest != null:
		crest.visible = not _is_reserve_view
	if not _is_reserve_view:
		if is_instance_valid(_reserve_royal_frame):
			_reserve_royal_frame.hide()
		if is_instance_valid(_reserve_royal_close):
			_reserve_royal_close.hide()
	else:
		var bounds := Rect2(18, 0, 1044, _emerald_view_height)
		if is_instance_valid(_reserve_royal_frame) and not is_equal_approx(_reserve_royal_frame.size.y * _reserve_royal_frame.scale.y, bounds.size.y):
			_reserve_royal_frame.hide()
			content.remove_child(_reserve_royal_frame)
			_reserve_royal_frame.queue_free()
			_reserve_royal_frame = null
		if not is_instance_valid(_reserve_royal_frame):
			_reserve_royal_frame = RoyalArt.page_chrome(content, bounds, "RESERVA", "chest", preload("res://ui/emerald/chest.svg"), true, 90.0)
			content.move_child(_reserve_royal_frame, 1)
			var plate := _reserve_royal_frame.get_node("RoyalTitlePlate") as TextureRect
			plate.position.y = -15.0
			plate.size.y = 103.0
			var caption := _reserve_royal_frame.get_node("RoyalPageTitle") as Label
			caption.position.y = 32.0
			caption.size.y = 44.0
		var caption := _reserve_royal_frame.get_node("RoyalPageTitle") as Label
		caption.text = "SELEÇÃO NA RESERVA" if _multi_select else "RESERVA"
		Type.fit_width(caption, caption.size.x - 16.0, 40, 24)
		_reserve_royal_frame.show()
		if not is_instance_valid(_reserve_royal_close):
			var close_bounds := RoyalArt.page_close_rect(bounds)
			_reserve_royal_close = _make_bulk_button("ReserveClose", "×", close_bounds.position, Vector2(76, 76))
			content.add_child(_reserve_royal_close)
			RoyalArt.adapted_close_art(_reserve_royal_close)
			_register_target(_reserve_royal_close, [_reserve_royal_close], "reserve")
		_reserve_royal_close.position = RoyalArt.page_close_rect(bounds).position
		_reserve_royal_close.show()
	var forge := content.get_node("CraftingButton") as Control
	forge.position.y = _emerald_view_height - forge.size.y - (56.0 if _is_reserve_view else 24.0)
	var forge_icon := content.get_node("CraftingIcon") as Control
	forge_icon.position.y = forge.position.y + (forge.size.y - forge_icon.size.y) * 0.5
	var forge_label := content.get_node("CraftingLabel") as Control
	forge_label.position.y = forge.position.y + (forge.size.y - forge_label.size.y) * 0.5
	_bulk_panel.position.y = _emerald_view_height - _bulk_panel.size.y - (52.0 if _is_reserve_view else 20.0)
	# Recalculate list bounds after moving the footer, including an open
	# inline detail sheet, so cards cannot extend under the bottom gem.
	if is_instance_valid(_inline_item_panel):
		_inline_item_panel.position.y = forge.position.y - 280.0
	_item_viewport.offset_bottom = minf(_grid_bottom(), _inline_item_panel.position.y - 16.0) if is_instance_valid(_inline_item_panel) else _grid_bottom()
	_scroll_track.position.y = _item_viewport.position.y + 8.0
	_scroll_track.size.y = maxf(0.0, _item_viewport.size.y - 24.0)
	_sync_scroll_indicator()
