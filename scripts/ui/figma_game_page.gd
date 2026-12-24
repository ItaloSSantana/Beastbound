extends Control
## Native input and live values over the original Figma frame geometry.
const UI = preload("res://scripts/ui/figma_adventure_ui.gd")
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
const ROOT := "res://ui/figma_pages/"
const HERO_IDS := [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const HeroArt = preload("res://scripts/heroes/hero_visuals.gd")
var route: StringName
var source: Control
var controller: Node
var shell: Control
var frame: Control
var main: Control
var labels: Dictionary = {}
var dynamic: Control
var _signature := ""
var _hero_index := 0
var _hero_scroll := 0
var _timer := 0.0
var _tabs: Array[Button] = []
var _filter := "all"
var _selected := &""
var _category := "daily"
var _inventory_scroll: ScrollContainer
var _scroll_offset := 0

func setup(page_route: StringName, old_screen: Control, host: Control) -> void:
	route = page_route
	source = old_screen
	shell = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "FigmaPage"
	# Keep the existing controllers and their live data, without their old presentation.
	source.set_process_input(false)
	source.set_process_unhandled_input(false)
	for child in source.get_children():
		if child == self:
			continue
		if child is CanvasItem:
			(child as CanvasItem).modulate.a = 0.0
		_disable_legacy_input(child)
	match route:
		&"equipment": controller = source.get_node("VisualFeedback")
		&"heroes": controller = source.get_node("HeroSelectionController")
		&"missions": controller = source
		&"map": controller = source.get_node_or_null("MapController")
	if controller == null and route == &"map":
		controller = _find_script(source, "res://scripts/map/map_controller.gd")
	if controller == null:
		push_error("FigmaPage: controlador ausente para " + String(route))
		return
	frame = UI.group(self, "Frame")
	var bg: Texture2D = FigmaSkin.INVENTORY if route == &"equipment" else FigmaSkin.MISSIONS if route == &"missions" else FigmaSkin.FOREST
	var backdrop := TextureRect.new()
	backdrop.texture = bg
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(backdrop)
	backdrop.size = Vector2(390, 884)
	main = UI.group(frame, "Main")
	main.position = Vector2(14, 123)
	main.size = Vector2(362, 670)
	main.clip_contents = true
	var key := "inventory" if route == &"equipment" else String(route)
	var art := TextureRect.new()
	art.texture = load(ROOT + key + ".png") as Texture2D
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(art)
	art.size = Vector2(362, 670)
	var data: Array = preload("res://scripts/ui/figma_page_labels.gd").DATA[key]
	for entry in data:
		var id := int(entry.id)
		var font: Font = UI.DISPLAY if float(entry.font) >= 13 else UI.BODY
		var align := HORIZONTAL_ALIGNMENT_CENTER if entry.align == "CENTER" else HORIZONTAL_ALIGNMENT_RIGHT if entry.align == "RIGHT" else HORIZONTAL_ALIGNMENT_LEFT
		var rect := Rect2(float(entry.x), float(entry.y), float(entry.w), float(entry.h))
		labels[id] = UI.label(main, "Text%d" % id, str(entry.text), rect, float(entry.font), Color(str(entry.color)), font, align)
	dynamic = UI.group(main, "LiveContent")
	match route:
		&"equipment": _setup_inventory()
		&"missions": _setup_missions()
		&"heroes": _setup_heroes()
		&"map": _setup_map()
	_refresh()

func _find_script(node: Node, path: String) -> Node:
	for child in node.get_children():
		if child.get_script() != null and child.get_script().resource_path == path:
			return child
		var found := _find_script(child, path)
		if found != null:
			return found
	return null

func _disable_legacy_input(node: Node) -> void:
	node.set_process_input(false)
	node.set_process_unhandled_input(false)
	node.set_process_unhandled_key_input(false)
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_disable_legacy_input(child)

func layout(view: Vector2, top: float, bottom: float) -> void:
	if not is_instance_valid(frame) or view.x <= 0 or view.y <= 0:
		return
	var m := UI.metrics(view, top, bottom)
	frame.position = Vector2(m.x, top)
	frame.scale = Vector2(m.y, m.y * UI.VERTICAL_RATIO)

func _process(delta: float) -> void:
	_timer += delta
	if route == &"equipment" and is_instance_valid(controller):
		var modal_open := is_instance_valid(controller.get("_confirmation_overlay")) or is_instance_valid(controller.get("_reforge_view"))
		if controller.is_processing_input() != modal_open:
			controller.set_process_input(modal_open)
	if _timer >= 0.25 and is_instance_valid(controller):
		_timer = 0.0
		_refresh()

func _set_text(id: int, value: String) -> void:
	if labels.has(id):
		(labels[id] as Label).text = value

func _hit(id: String, rect: Rect2, action: Callable) -> void:
	UI.hit(main, id, rect, action)

func _button(parent: Control, rect: Rect2, value: String, action: Callable, selected := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UI.DISPLAY)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", UI.INK)
	FigmaSkin.apply_button(b, selected)
	parent.add_child(b)
	b.position = rect.position
	b.size = rect.size
	b.text = value
	b.pressed.connect(action)
	return b

func _clear_dynamic() -> void:
	if is_instance_valid(_inventory_scroll):
		_scroll_offset = _inventory_scroll.scroll_vertical
	for child in dynamic.get_children():
		dynamic.remove_child(child)
		child.queue_free()

func _texture(parent: Control, tex: Texture2D, rect: Rect2) -> void:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.position = rect.position
	t.size = rect.size

func _setup_inventory() -> void:
	_hit("Forge", Rect2(260, 59, 87, 32), func(): controller.call("_open_reforge"))
	_hit("Select", Rect2(234, 147, 92, 28), func(): controller.call("toggle_multi_select"); _signature = "")
	_hit("Sort", Rect2(332, 147, 28, 28), func(): controller.call("_activate_target", {"kind":"sort"}); _signature = "")
	for i in range(3):
		var f: String = ["all", "materials", "equipment"][i]
		var b := _button(main, Rect2(i * 121, 99, 121, 40), ["Todos", "Materiais", "Equipamentos"][i], _filter_inventory.bind(f), i == 0)
		_tabs.append(b)

func _filter_inventory(f: String) -> void:
	controller.call("set_filter", f)
	_scroll_offset = 0
	_inventory_scroll = null
	_signature = ""

func _inventory_refresh() -> void:
	var items: Array = controller.get("_inventory_items")
	_filter = str(controller.call("get_active_filter"))
	_selected = StringName(controller.call("get_selected_item_id"))
	var count: Label = controller.get("_capacity_count") as Label
	var caption: Label = controller.get("_capacity_text") as Label
	_set_text(1896, count.text)
	_set_text(1897, caption.text)
	var visible_ids: Array = controller.call("get_visible_item_ids")
	_set_text(1926, "%d itens" % visible_ids.size())
	_set_text(1932, "Concluir" if bool(controller.call("is_multi_select_enabled")) else "Selecionar")
	for i in range(_tabs.size()):
		FigmaSkin.apply_button(_tabs[i], ["all","materials","equipment"][i] == _filter)
	var fill := ColorRect.new()
	fill.color = Color("#42cf82")
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dynamic.add_child(fill)
	fill.position = Vector2(16, 31)
	var capacity_parts := count.text.split("/")
	if capacity_parts.size() == 2:
		fill.size = Vector2(330 * clampf(float(capacity_parts[0].to_float()) / maxf(1, capacity_parts[1].to_float()), 0, 1), 6)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dynamic.add_child(scroll)
	scroll.position = Vector2(0, 185)
	scroll.size = Vector2(362, 343)
	_inventory_scroll = scroll
	scroll.set_deferred("scroll_vertical", _scroll_offset)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var selected_item: Dictionary = {}
	var shown := 0
	for item in items:
		if not visible_ids.has(item.id):
			continue
		shown += 1
		var id := StringName(item.id)
		var card := Panel.new()
		card.add_theme_stylebox_override("panel", FigmaSkin.style("selected" if id == _selected else "tile"))
		card.custom_minimum_size = Vector2(115, 109)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(card)
		var definition: RefCounted = item.definition
		var rarity := str(item.get("rarity", "Mat.")).capitalize()
		UI.label(card, "Rarity", rarity, Rect2(8, 5, 65, 13), 9, UI.GOLD, UI.MONO)
		UI.label(card, "Level", "Nv.%d" % int(item.level) if item.has("level") else "×%d" % int(item.quantity), Rect2(69, 5, 39, 13), 9, UI.MUTED, UI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
		var inset := Panel.new()
		inset.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(inset)
		inset.position = Vector2(8, 21)
		inset.size = Vector2(99, 63)
		var icon_path: String = definition.get("icon_path")
		if ResourceLoader.exists(icon_path):
			_texture(card, load(icon_path), Rect2(35, 27, 44, 44))
		UI.label(card, "Name", str(definition.get("display_name")), Rect2(4, 88, 108, 17), 11, UI.INK, UI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
		UI.hit(card, "SelectItem", Rect2(0, 0, 115, 109), _select_item.bind(id))
		if id == _selected:
			selected_item = item
	for i in range(maxi(0, 9 - shown)):
		var empty := Panel.new()
		empty.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.custom_minimum_size = Vector2(115, 109)
		grid.add_child(empty)
		UI.label(empty, "Empty", "⊕\nVazio", Rect2(5, 20, 105, 70), 12, UI.MUTED, UI.BODY, HORIZONTAL_ALIGNMENT_CENTER)
	if bool(controller.call("is_multi_select_enabled")):
		var bulk := Panel.new()
		bulk.add_theme_stylebox_override("panel", FigmaSkin.style("panel"))
		bulk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dynamic.add_child(bulk)
		bulk.position = Vector2(0, 538)
		bulk.size = Vector2(362, 128)
		UI.label(bulk, "Count", "%d selecionados" % controller.call("get_selected_item_ids").size(), Rect2(15, 12, 300, 22), 14)
		_button(bulk, Rect2(13, 72, 160, 44), "Selecionar todos", func(): controller.call("select_all_visible"); _signature = ""; _refresh())
		_button(bulk, Rect2(181, 72, 168, 44), "Descartar", func(): controller.call("request_discard_selected"); controller.set_process_input(true), true)
	elif not selected_item.is_empty():
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", FigmaSkin.style("panel"))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dynamic.add_child(p)
		p.position = Vector2(0, 538)
		p.size = Vector2(362, 128)
		UI.label(p, "ItemName", str(selected_item.definition.get("display_name")), Rect2(15, 9, 230, 25), 14)
		UI.label(p, "ItemRarity", str(selected_item.get("rarity", "Material")).capitalize(), Rect2(250, 10, 95, 20), 10, UI.GOLD, UI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
		_button(p, Rect2(13, 72, 237, 44), "Detalhes e ações", _open_item, true)
		_button(p, Rect2(258, 72, 91, 44), "Opções", _open_item)

func _select_item(id: StringName) -> void:
	controller.call("select_item", id)
	_signature = ""
	_refresh()

func _open_item() -> void:
	controller.call("_open_live_item_details")
	controller.set_process_input(true)

func _setup_missions() -> void:
	for i in range(3):
		var category: String = ["daily", "weekly", "journey"][i]
		var b := _button(main, Rect2(i * 121, 34, 121, 40), ["Diárias", "Semanais", "Jornada"][i], _mission_category.bind(category), i == 0)
		_tabs.append(b)
	_mission_category("daily")

func _mission_category(category: String) -> void:
	_category = category
	controller.call("select_category", category)
	_signature = ""
	_refresh()

func _mission_action(id: String) -> void:
	controller.call("_on_action", id)
	_signature = ""
	_refresh()

func _setup_heroes() -> void:
	_hero_index = maxi(0, HERO_IDS.find(controller.get("_viewed_hero_id")))
	_hit("Previous", Rect2(11, 53, 20, 44), _cycle_hero.bind(-1))
	_hit("Next", Rect2(331, 53, 20, 44), _cycle_hero.bind(1))
	
	_hit("Details", Rect2(142, 535, 63, 27), func(): controller.call("_open_details"))
	_hit("Skills", Rect2(207, 535, 76, 27), func(): controller.call("_open_skills"))
	_hit("Bonds", Rect2(285, 535, 64, 27), _open_bonds)
	_hit("Equipment", Rect2(240, 261, 109, 22), func(): controller.call("_open_inventory"))

func _cycle_hero(direction: int) -> void:
	_choose_hero(posmod(_hero_index + direction, HERO_IDS.size()))

func _choose_hero(index: int) -> void:
	_hero_index = index
	controller.call("_select_hero_if_needed", HERO_IDS[index])
	_signature = ""
	_refresh()

func _team_action() -> void:
	controller.set("_emerald_managing", not bool(controller.get("_emerald_managing")))
	controller.call("_refresh_emerald_summary")
	_signature = ""
	_refresh()

func _open_bonds() -> void:
	var modal := Control.new()
	modal.name = "FigmaBondsModal"
	modal.z_index = 128
	shell.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#061923")
	modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := preload("res://scripts/ui/beastbond_view.gd").new() as Control
	modal.add_child(content)
	var factor := minf(shell.size.x / 1080.0, shell.size.y / 1920.0)
	content.scale = Vector2.ONE * factor
	content.position = Vector2((shell.size.x - 1004 * factor) / 2, 160 * factor)
	content.size = Vector2(1004, 1500)
	content.connect("close_requested", modal.queue_free)

func _setup_map() -> void:
	_hit("Return", Rect2(242, 0, 108, 28), func(): controller.call("_return_to_combat"))
	_hit("Difficulty", Rect2(200, 568, 149, 36), _map_difficulty)
	_hit("Start", Rect2(13, 609, 336, 48), func(): controller.call("_request_start_phase"))

func _map_chapter(id: int) -> void:
	controller.call("_select_chapter", id)
	_signature = ""
	_refresh()

func _map_phase(id: int) -> void:
	controller.call("_select_phase", id)
	_signature = ""
	_refresh()

func _map_difficulty() -> void:
	var progression := get_node("/root/MapProgression")
	var current := StringName(progression.call("get_active_difficulty"))
	var options: Array = progression.call("get_difficulty_ids")
	var start := options.find(current)
	for step in range(1, options.size() + 1):
		var candidate := StringName(options[posmod(start + step, options.size())])
		if bool(progression.call("is_difficulty_unlocked", candidate)):
			controller.call("_on_difficulty_selected", candidate)
			break
	_signature = ""
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(controller) or not is_instance_valid(dynamic):
		return
	var signature := ""
	match route:
		&"equipment":
			var ids: Array = controller.call("get_visible_item_ids")
			var quantities: Array = []
			for item in controller.get("_inventory_items"):
				quantities.append([str(item.id), item.quantity])
			signature = JSON.stringify([ids, quantities, controller.call("get_active_filter"), controller.call("get_selected_item_id"), controller.call("is_multi_select_enabled")])
		&"missions":
			signature = JSON.stringify([_category, controller.get("_vm").entries(_category), controller.get("_vm").reset_text(_category)])
		&"heroes":
			var roster := get_node("/root/HeroRoster")
			var profile: Variant = roster.call("get_profile", HERO_IDS[_hero_index])
			signature = str([_hero_index, roster.call("get_team_ids"), profile.level if profile != null else 0, profile.experience if profile != null else 0])
		&"map":
			signature = str([controller.get("_selected_chapter_id"), controller.get("_display_chapter_id"), controller.get("_selected_phase_id"), controller.get("_active_difficulty")])
	if signature == _signature:
		return
	_signature = signature
	_clear_dynamic()
	match route:
		&"equipment": _inventory_refresh()
		&"missions": _missions_refresh()
		&"heroes": _heroes_refresh()
		&"map": _map_refresh()

func _missions_refresh() -> void:
	var vm: Variant = controller.get("_vm")
	var entries: Array = vm.entries(_category)
	var claimed := 0
	var ready := 0
	for entry in entries:
		if bool(entry.claimed): claimed += 1
		elif bool(entry.ready): ready += 1
	_set_text(1379, vm.reset_text(_category))
	_set_text(1395, "%d/%d" % [claimed, entries.size()])
	_set_text(1397, "%d\ndisponíveis" % ready)
	for i in range(_tabs.size()):
		FigmaSkin.apply_button(_tabs[i], ["daily", "weekly", "journey"][i] == _category)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dynamic.add_child(scroll)
	scroll.position = Vector2(0, 203)
	scroll.size = Vector2(362, 467)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for entry in entries:
		var row := Control.new()
		row.custom_minimum_size = Vector2(360, 66)
		list.add_child(row)
		var art := TextureRect.new()
		art.texture = preload("res://ui/figma_pages/mission_card.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)
		art.size = Vector2(360, 66)
		UI.label(row, "Title", str(entry.title), Rect2(63, 12, 121, 16), 13)
		UI.label(row, "Description", str(entry.description), Rect2(63, 29, 121, 15), 10, UI.MUTED, UI.BODY)
		UI.label(row, "Progress", "%d/%d" % [entry.progress, entry.goal], Rect2(63, 46, 110, 14), 10, UI.GOLD, UI.MONO)
		# Cover the sample reward and action area with live controls.
		var surface := Panel.new()
		surface.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
		surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(surface)
		surface.position = Vector2(190, 6)
		surface.size = Vector2(164, 54)
		UI.label(surface, "Coins", "◉ %d" % int(entry.get("coins", 0)), Rect2(4, 4, 70, 22), 11, UI.GOLD, UI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(surface, "Energy", "ϟ %d" % int(entry.get("energy", 0)), Rect2(4, 28, 70, 22), 11, UI.MUTED, UI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
		_texture(row, preload("res://ui/figma_screens/icon_hunter.png"), Rect2(15, 15, 36, 36))
		var b := _button(surface, Rect2(78, 5, 82, 44), "Resgatar" if bool(entry.ready) else "Ir", _mission_action.bind(str(entry.id)), bool(entry.ready))
		if bool(entry.claimed):
			b.text = "Resgatada"
			b.disabled = true

func _heroes_refresh() -> void:
	var roster := get_node("/root/HeroRoster")
	var id: StringName = HERO_IDS[_hero_index]
	var profile: Variant = roster.call("get_profile", id)
	if profile == null:
		return
	# The original carousel labels remain outside the frame that was rasterized.
	# Hide all of them before drawing the live cards, otherwise names stack twice.
	for placeholder_id in [2383, 2386, 2390, 2391, 2396, 2401, 2406]:
		if labels.has(placeholder_id):
			(labels[placeholder_id] as Label).hide()
	for i in range(5):
		var tile := Panel.new()
		tile.add_theme_stylebox_override("panel", FigmaSkin.style("selected" if i == _hero_index else "tile"))
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dynamic.add_child(tile)
		tile.position = Vector2(33 + i * 44, 45)
		tile.size = Vector2(40, 59)
		_texture(tile, HeroArt.portrait(HERO_IDS[i]), Rect2(3, 3, 34, 37))
		UI.label(tile, "Name", str(roster.call("get_profile", HERO_IDS[i]).display_name), Rect2(1, 42, 38, 15), 9, UI.INK, UI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
		UI.hit(tile, "Choose", Rect2(0, 0, 40, 59), _choose_hero.bind(i))

	for n in [2468, 2470]:
		if labels.has(n): (labels[n] as Label).hide()
	_texture(dynamic, HeroArt.portrait(id), Rect2(73, 305, 216, 224))
	_set_text(2422, "%d/%d ativos" % [roster.call("get_team_ids").size(), roster.call("get_max_team_size")])
	if labels.has(2424): (labels[2424] as Label).hide()
	var state := StringName(roster.call("get_action_state", id))
	var team_button := _button(dynamic, Rect2(242, 152, 107, 21), "Concluir" if bool(controller.get("_emerald_managing")) else "Gerenciar equipe", _team_action)
	team_button.disabled = false
	var team: Array = roster.call("get_team_ids")
	var names: Array = []
	for member in team:
		var member_profile: Variant = roster.call("get_profile", member)
		if member_profile != null: names.append(str(member_profile.display_name))
	_set_text(2429, names[0] if names.size() > 0 else "Vazio")
	_set_text(2432, names[1] if names.size() > 1 else "Vazio")
	for label_id in [2438, 2440]:
		if labels.has(label_id):
			(labels[label_id] as Label).visible = not bool(controller.get("_emerald_managing"))
	if bool(controller.get("_emerald_managing")):
		var action_caption := "Remover " + str(profile.display_name) if state == &"in_team" else "Adicionar " + str(profile.display_name) if state == &"add" else "Equipe cheia" if state == &"full" else "Herói bloqueado"
		var action := _button(dynamic, Rect2(137, 184, 212, 39), action_caption, _team_member_action, true)
		action.disabled = state not in [&"in_team", &"add"]
	_set_text(2492, "%s · NÍVEL %d" % [str(profile.hero_class).to_upper(), profile.level])
	_set_text(2493, str(profile.display_name))
	var stats: Dictionary = profile.effective_attributes()
	_set_text(2505, str(roundi(float(stats.hp))))
	_set_text(2509, str(roundi(float(stats.physical) + float(stats.magic))))
	_set_text(2513, str(roundi(float(stats.armor))))
	_set_text(2520, "%d%%" % roundi(100.0 * float(profile.experience) / maxi(1, profile.experience_needed_for_next_level())))
	# The sample Figma frame has a short fixed cyan fill. Cover it with a live
	# track so the bar agrees with the experience percentage shown beside it.
	var xp_track := Panel.new()
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color("#071f2a")
	track_style.set_corner_radius_all(4)
	xp_track.add_theme_stylebox_override("panel", track_style)
	xp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dynamic.add_child(xp_track)
	xp_track.position = Vector2(80, 644)
	xp_track.size = Vector2(248, 8)
	var xp_fill := Panel.new()
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color("#42c9df")
	fill_style.set_corner_radius_all(4)
	xp_fill.add_theme_stylebox_override("panel", fill_style)
	xp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_track.add_child(xp_fill)
	var ratio := clampf(float(profile.experience) / maxi(1, profile.experience_needed_for_next_level()), 0.0, 1.0)
	xp_fill.size = Vector2(248.0 * ratio, 8.0)
	if not bool(roster.call("is_unlocked", id)):
		_set_text(2492, "BLOQUEADO")

func _team_member_action() -> void:
	controller.call("_apply_action")
	controller.call("_refresh_emerald_summary")
	_signature = ""
	_refresh()

func _map_refresh() -> void:
	var progression := get_node("/root/MapProgression")
	var chapter_id := int(controller.get("_selected_chapter_id"))
	var display_id := int(controller.get("_display_chapter_id"))
	var phase_id := StringName(controller.get("_selected_phase_id"))
	var chapter: Variant = progression.call("get_chapter", display_id)
	var difficulty := StringName(progression.call("get_active_difficulty"))
	_map_tiles(progression, chapter_id, phase_id, difficulty)
	if chapter != null:
		_set_text(1081, "CAPÍTULO %02d" % display_id)
		_set_text(1083, str(chapter.display_name))
		_set_text(1088, "%d/%d concluídas" % [progression.call("get_completed_phase_count", display_id, difficulty), chapter.phases.size()])
		for i in range(chapter.phases.size()):
			var phase_label := [1093, 1100, 1142, 1103, 1108, 1113, 1118, 1123, 1128, 1135]
			if i < phase_label.size(): _set_text(phase_label[i], "%d-%d" % [display_id, i + 1])
	_set_text(1036, "Cap. %02d" % chapter_id)
	_set_text(1150, "Fase %s" % String(phase_id))
	_set_text(1152, "Fase atual" if StringName(progression.call("get_phase_state", phase_id, difficulty)) == &"current" else "Fase selecionada")
	var phase: Variant = progression.call("get_phase", phase_id)
	if phase != null: _set_text(1156, "%d ondas" % phase.wave_count)
	_set_text(1166, str(progression.call("get_difficulty_name", difficulty)))
	_set_text(1173, "Continuar Fase" if bool(controller.get("_phase_button_enabled")) and not bool(controller.get("_locked_chapter_view")) else "Bloqueada")

func _map_tiles(progression: Node, chapter_id: int, phase_id: StringName, difficulty: StringName) -> void:
	var names := ["Floresta", "Cavernas", "Cinzas", "Geleiras"]
	var emblems := ["chapter_esmeralda.svg", "chapter_cristal.svg", "chapter_cinzas.svg", "chapter_gelo.svg"]
	for i in range(4):
		var tile := Panel.new()
		tile.add_theme_stylebox_override("panel", FigmaSkin.style("selected" if i + 1 == chapter_id else "tile"))
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dynamic.add_child(tile)
		tile.position = Vector2(i * 92, 38)
		tile.size = Vector2(86, 73)
		_texture(tile, load("res://map_assets/chapters/" + emblems[i]), Rect2(29, 7, 28, 28))
		UI.label(tile, "Chapter", "Cap. %02d" % (i + 1), Rect2(8, 39, 70, 13), 10, UI.GOLD, UI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
		UI.label(tile, "Name", names[i], Rect2(4, 53, 78, 15), 10, UI.INK, UI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
		UI.hit(tile, "Select", Rect2(0, 0, 86, 73), _map_chapter.bind(i + 1))
	var positions := [Vector2(7, 294), Vector2(101, 264), Vector2(187, 254), Vector2(264, 205), Vector2(181, 182), Vector2(84, 175), Vector2(51, 129), Vector2(145, 114), Vector2(238, 87), Vector2(135, 51)]
	for i in range(positions.size()):
		var id := StringName("%d-%d" % [int(controller.get("_display_chapter_id")), i + 1])
		var state := StringName(progression.call("get_phase_state", id, difficulty))
		var selected := id == phase_id and chapter_id == int(controller.get("_display_chapter_id"))
		var b := _button(dynamic, Rect2(positions[i] + Vector2(0, 121), Vector2(93 if i == 9 else 68 if selected else 58, 40 if selected else 34)), String(id), _map_phase.bind(i + 1), selected)
		if state == &"locked":
			b.modulate = Color(0.65, 0.75, 0.78)
