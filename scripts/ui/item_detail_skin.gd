extends RefCounted
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Premium = preload("res://scripts/ui/emerald_premium.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Presentation = preload("res://scripts/ui/equipment_presentation.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const COLORS := [Color("#b5aebd"), Color("#96ce8d"), Color("#8eb2ed"), Color("#bd8be6"), Color("#e8ba66"), Color("#e9869d")]

static func sheet_height(item: ItemDefinition, slots: Dictionary, viewport: Vector2) -> float:
	var keys := item.modifiers.keys()
	for key in Presentation.displaced_modifiers(item, slots):
		if not keys.has(key):
			keys.append(key)
	return minf(1060.0 + float(maxi(0, keys.size() - 1)) * 72.0, viewport.y - 180.0) if item.category == "equipment" else minf(850.0, viewport.y - 180.0)

static func build(panel: Panel, item: ItemDefinition, profile: HeroProfile, slots: Dictionary, rewards: Node, width: float, height: float) -> void:
	panel.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#12332f"), Emerald.GOLD))
	panel.clip_contents = true
	ScreenBackdrop.mount(panel, ScreenBackdrop.RUNIC, 0.59)
	var data: Dictionary = Catalog.instances.get(item.id, {})
	var rank := clampi(int(data.get("rarity", 0)), 0, 5)
	var rarity: Color = COLORS[rank]
	Premium.text(panel, "Detalhes do item", Rect2(30, 12, width - 130, 66), 42, Type.GOLD_INK, true)
	var stage := Premium.plate(panel, Rect2(28, 86, width - 56, 372), "slot")
	stage.clip_contents = true
	ScreenBackdrop.mount(stage, ScreenBackdrop.RUNIC, 0.43)
	Premium.art(stage, "res://ui/emerald/premium/item_altar.svg", Rect2(6, 12, 340, 330))
	Premium.art(stage, item.icon_path, Rect2(66, 42, 220, 230))
	var tag := Premium.plate(stage, Rect2(350, 20, 250, 46), "slot")
	var tag_text := Premium.text(tag, Catalog.RARITIES[rank] if item.category == "equipment" else "Material", Rect2(10, 0, 230, 46), 29, rarity, true)
	tag_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Premium.text(stage, Presentation.title(item), Rect2(350, 74, width - 424, 66), 36, Type.INK, true)
	var meta := "Nível %d · +%d" % [int(data.get("level", 1)), Catalog.enhancement(item.id)] if item.category == "equipment" else "Quantidade: %d" % int(rewards.call("get_item_quantity", item.id))
	Premium.text(stage, meta, Rect2(350, 146, width - 424, 42), 27, Type.GOLD_INK)
	var description := RichTextLabel.new()
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.position = Vector2(350, 194)
	description.size = Vector2(width - 424, 158)
	description.add_theme_font_override("normal_font", Type.FONT_BODY)
	description.add_theme_font_size_override("normal_font_size", 25)
	description.add_theme_color_override("default_color", Type.INK)
	description.text = item.description
	stage.add_child(description)
	Emerald.frame(stage)
	var scroll := ScrollContainer.new()
	scroll.name = "EquipmentComparison"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	Emerald.rect(scroll, Rect2(28, 474, width - 56, maxf(100.0, height - 594.0)))
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = width - 86
	stack.add_theme_constant_override("separation", 10)
	scroll.add_child(stack)
	if item.category != "equipment":
		var quantity := Design.make_label("Na mochila: %d" % int(rewards.call("get_item_quantity", item.id)), Type.FONT_TITLE, 34, Type.GOLD_INK)
		stack.add_child(quantity)
		return
	var context := Premium.plate(stack, Rect2(0, 0, width - 86, 142), "panel")
	context.custom_minimum_size = Vector2(width - 86, 142)
	var current := Catalog.get_item(StringName(slots.get(item.equipment_slot, &"")))
	if current != null:
		Premium.art(context, current.icon_path, Rect2(14, 14, 110, 110))
	var equipped_name := Presentation.title(current) if current != null else "Slot vazio"
	Premium.text(context, "Equipamento atual · " + (profile.display_name if profile != null else "Herói selecionado"), Rect2(142, 8, width - 244, 49), 29, Type.GOLD_INK, true)
	Premium.text(context, equipped_name, Rect2(142, 61, width - 244, 64), 31, Type.INK)
	var heading := Design.make_label("Comparação de bônus", Type.FONT_TITLE, 32, Type.GOLD_INK)
	heading.custom_minimum_size.y = 50
	stack.add_child(heading)
	var col_width := (width - 86.0) / 4.0
	var columns := Premium.plate(stack, Rect2(0, 0, width - 86, 54), "selected")
	columns.custom_minimum_size = Vector2(width - 86, 54)
	for index in range(4):
		Premium.text(columns, ["Atributo", "Atual", "Novo", "Diferença"][index], Rect2(10 + index * col_width, 0, col_width - 16, 54), 25, Type.GOLD_INK)
	var previous := Presentation.displaced_modifiers(item, slots)
	var keys := item.modifiers.keys()
	for key in previous:
		if not keys.has(key):
			keys.append(key)
	for key in keys:
		var old_value := float(previous.get(key, 0.0))
		var new_value := float(item.modifiers.get(key, 0.0))
		var delta := new_value - old_value
		var row := Premium.plate(stack, Rect2(0, 0, width - 86, 72), "slot")
		row.custom_minimum_size = Vector2(width - 86, 72)
		var values := [str(Catalog.STAT_LABELS.get(key, key)), Presentation.stat_value(str(key), old_value), Presentation.stat_value(str(key), new_value), Presentation.stat_value(str(key), delta, true)]
		for index in range(4):
			Premium.text(row, values[index], Rect2(10 + index * col_width, 0, col_width - 16, 72), 29, (Design.SUCCESS_TEXT if delta > 0.0 else Design.OFFENSE if delta < 0.0 else Type.SECONDARY) if index == 3 else Type.INK)
	var reason := Presentation.equip_block_reason(item, profile, rewards, slots)
	if Catalog.is_two_handed(item.id):
		var note := Design.make_label("Ocupa as duas mãos; comparação inclui o secundário.", Type.FONT_BODY, 25, Type.SECONDARY)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(note)
	if not reason.is_empty():
		var notice := Design.make_label(reason, Type.FONT_BODY, 25, Design.OFFENSE)
		notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(notice)
