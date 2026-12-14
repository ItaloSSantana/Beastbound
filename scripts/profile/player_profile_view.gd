extends Control

signal close_requested
signal settings_requested
signal help_requested
signal game_info_requested
signal bestiary_requested
signal achievements_requested
signal objectives_requested
signal collections_requested
signal battle_history_requested

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")
const DIFFICULTY_ORDER := [&"normal", &"hard", &"extreme"]
const STAT_LABELS := {
	"enemies_defeated": "Inimigos derrotados",
	"bosses_defeated": "Chefes derrotados",
	"phases_won": "Fases vencidas",
	"equipment_obtained": "Equipamentos obtidos",
	"chests_opened": "Baús abertos",
	"missions_completed": "Missões concluídas",
	"bonds_developed": "Vínculos desenvolvidos",
}

var _manager: Node
var _name_field: LineEdit
var _avatar_picker: OptionButton
var _portrait: TextureRect
var _status_label: Label
var _scroll_content: VBoxContainer
var _identity_name_label: Label
var _account_level_label: Label
var _account_xp_label: Label
var _account_xp_bar: ProgressBar
var _campaign_labels: Dictionary = {}
var _campaign_bars: Dictionary = {}
var _recruited_label: Label
var _stat_labels: Dictionary = {}
var _active_time_label: Label
var _offline_time_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _manager == null:
		_manager = get_node_or_null("/root/PlayerProfile")
	build()

func setup(manager: Node = null) -> void:
	_manager = manager
	if is_node_ready():
		build()

func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if _manager == null:
		_manager = get_node_or_null("/root/PlayerProfile")
	if _manager == null:
		return
	var background := ColorRect.new()
	background.color = Color("#09181b")
	background.modulate.a = 0.93
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var frame := Panel.new()
	frame.name = "ProfileFrame"
	frame.position = Vector2(28, 122)
	frame.size = Vector2(1024, 1676)
	Emerald.secondary_frame(frame, 102)
	add_child(frame)
	var title := _label(frame, "PERFIL DO JOGADOR", Vector2(770, 72), 48, Type.GOLD_INK)
	Type.label(title, Type.FONT_DISPLAY, 46, Type.GOLD_INK, true)
	title.position = Vector2(38, 24)
	title.size = Vector2(810, 72)
	title.name = "ProfileTitle"
	var close := _button(frame, Rect2(910, 20, 76, 76), "×", func() -> void: close_requested.emit())
	close.name = "CloseProfile"
	close.add_theme_font_size_override("font_size", 52)
	var scroll := ScrollContainer.new()
	scroll.name = "ProfileScroll"
	scroll.position = Vector2(26, 126)
	scroll.size = Vector2(972, 1518)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	frame.add_child(scroll)
	_scroll_content = VBoxContainer.new()
	_scroll_content.name = "ProfileSections"
	_scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_content.custom_minimum_size.x = 920
	_scroll_content.add_theme_constant_override("separation", 18)
	scroll.add_child(_scroll_content)
	var data: Dictionary = _manager.call("get_overview")
	_build_identity(data)
	_build_actions()
	_build_progression(data)
	_build_statistics(data)
	var changed_callback := Callable(self, "_on_profile_changed")
	if _manager.has_signal("profile_changed") and not _manager.is_connected("profile_changed", changed_callback):
		_manager.connect("profile_changed", changed_callback)

func _build_identity(data: Dictionary) -> void:
	var card := _section("IDENTIDADE")
	card.name = "IdentitySection"
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	card.add_child(top)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(196, 196)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var portrait_frame := PanelContainer.new()
	portrait_frame.add_theme_stylebox_override("panel", Emerald.secondary_style("card", true))
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(portrait_frame)
	portrait_frame.add_child(_portrait)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 10)
	top.add_child(identity)
	_identity_name_label = _label(identity, str(data.get("display_name", "Aventureiro")), Vector2(0, 56), 44, Design.TEXT)
	Type.label(_identity_name_label, Type.FONT_TITLE, 44, Type.INK, true)
	var level := int(data.get("level", 1))
	var xp := int(data.get("experience", 0))
	var needed := int(data.get("experience_required", 1))
	_account_level_label = _label(identity, "NÍVEL DA CONTA  %d" % level, Vector2(0, 44), 34, Design.GOLD)
	var xp_line := HBoxContainer.new()
	identity.add_child(xp_line)
	_account_xp_label = _label(xp_line, "%d / %d XP" % [xp, needed], Vector2(0, 36), 26, Design.MUTED)
	_account_xp_bar = ProgressBar.new()
	_account_xp_bar.name = "AccountExperienceBar"
	_account_xp_bar.show_percentage = false
	_account_xp_bar.min_value = 0
	_account_xp_bar.max_value = maxf(1.0, float(needed))
	_account_xp_bar.value = minf(float(xp), float(needed))
	_account_xp_bar.custom_minimum_size = Vector2(0, 26)
	Emerald.secondary_progress(_account_xp_bar)
	identity.add_child(_account_xp_bar)
	_name_field = LineEdit.new()
	_name_field.name = "PlayerName"
	_name_field.placeholder_text = "Nome (2 a 24 caracteres)"
	_name_field.text = str(data.get("display_name", "Aventureiro"))
	_name_field.max_length = 24
	_name_field.custom_minimum_size.y = 76
	_name_field.add_theme_font_override("font", Type.FONT_BODY)
	_name_field.add_theme_font_size_override("font_size", 28)
	_name_field.add_theme_stylebox_override("normal", Emerald.secondary_style("tile"))
	card.add_child(_name_field)
	var edit_row := HBoxContainer.new()
	edit_row.add_theme_constant_override("separation", 12)
	card.add_child(edit_row)
	_avatar_picker = OptionButton.new()
	_avatar_picker.name = "AvatarPicker"
	_avatar_picker.custom_minimum_size = Vector2(320, 76)
	Emerald.secondary_button(_avatar_picker)
	_avatar_picker.add_theme_font_size_override("font_size", 27)
	_editable_avatars(data)
	edit_row.add_child(_avatar_picker)
	var save := _button(edit_row, Rect2(), "SALVAR PERFIL", _save_identity)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.custom_minimum_size.y = 76
	Emerald.secondary_button(save, true)
	_status_label = _label(card, "O avatar pode ser alterado entre heróis recrutados.", Vector2(0, 32), 22, Design.MUTED)
	_refresh_portrait()

func _editable_avatars(data: Dictionary) -> void:
	_avatar_picker.clear()
	var selected := String(data.get("avatar_id", "tigran"))
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null:
		_avatar_picker.add_item("Maeron")
		_avatar_picker.set_item_metadata(0, "tigran")
		return
	var selected_index := 0
	for hero in roster.call("get_roster"):
		if not bool(hero.is_unlocked):
			continue
		_avatar_picker.add_item(str(hero.display_name))
		_avatar_picker.set_item_metadata(_avatar_picker.item_count - 1, String(hero.id))
		if String(hero.id) == selected:
			selected_index = _avatar_picker.item_count - 1
	if _avatar_picker.item_count > 0:
		_avatar_picker.select(selected_index)
	_avatar_picker.item_selected.connect(func(_index: int) -> void: _refresh_portrait())

func _refresh_portrait() -> void:
	if _portrait == null or _avatar_picker == null or _avatar_picker.item_count == 0:
		return
	var id := StringName(_avatar_picker.get_item_metadata(_avatar_picker.selected))
	_portrait.texture = HeroVisuals.portrait(id)

func _save_identity() -> void:
	if _avatar_picker.item_count == 0:
		return
	var avatar_id := StringName(_avatar_picker.get_item_metadata(_avatar_picker.selected))
	var ok := bool(_manager.call("update_identity", _name_field.text, avatar_id))
	_status_label.text = "Perfil salvo." if ok else "Confira o nome e selecione um avatar recrutado."
	_status_label.add_theme_color_override("font_color", Design.SUCCESS_TEXT if ok else Design.DESTRUCTIVE_TEXT)

func _build_progression(data: Dictionary) -> void:
	var card := _section("PROGRESSÃO DA CAMPANHA")
	card.name = "CampaignSection"
	var campaigns: Array = data.get("campaign", [])
	var indexed: Dictionary = {}
	for summary in campaigns:
		indexed[StringName(summary.get("id", &""))] = summary
	for difficulty in DIFFICULTY_ORDER:
		var summary: Dictionary = indexed.get(difficulty, {})
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)
		var name := {&"normal": "Normal", &"hard": "Difícil", &"extreme": "Extremo"}.get(difficulty, String(difficulty)) as String
		var completed := int(summary.get("completed_phases", 0))
		var total := int(summary.get("total_phases", 0))
		var label := _label(row, "%s  ·  %d/%d fases  ·  %d/%d capítulos%s" % [name, completed, total, int(summary.get("completed_chapters", 0)), int(summary.get("total_chapters", 0)), "  ·  BLOQUEADO" if not bool(summary.get("unlocked", false)) else ""], Vector2(0, 46), 27, Design.TEXT)
		_campaign_labels[difficulty] = label
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var progress := ProgressBar.new()
		progress.show_percentage = false
		progress.custom_minimum_size = Vector2(0, 26)
		progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress.max_value = maxf(1, total)
		progress.value = completed
		Emerald.secondary_progress(progress)
		_campaign_bars[difficulty] = progress
		row.add_child(progress)
	_recruited_label = _label(card, "Heróis recrutados  %d / %d" % [int(data.get("heroes_recruited", 0)), int(data.get("heroes_available", 0))], Vector2(0, 42), 28, Design.GOLD)

func _build_statistics(data: Dictionary) -> void:
	var card := _section("ESTATÍSTICAS")
	card.name = "StatisticsSection"
	_label(card, "A contagem começa nesta versão; saves antigos não recebem valores históricos estimados.", Vector2(0, 44), 22, Design.MUTED)
	var stats: Dictionary = data.get("statistics", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	card.add_child(grid)
	for key in STAT_LABELS:
		var value := int(stats.get(key, 0))
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", Emerald.secondary_style("tile"))
		grid.add_child(tile)
		var inset := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			inset.add_theme_constant_override("margin_" + side, 14)
		tile.add_child(inset)
		var metric := VBoxContainer.new()
		metric.add_theme_constant_override("separation", 5)
		inset.add_child(metric)
		_label(metric, str(STAT_LABELS[key]), Vector2(0, 34), 25, Type.SECONDARY)
		var label := _label(metric, _format_count(value), Vector2(0, 50), 40, Type.GOLD_INK)
		Type.label(label, Type.FONT_NUMERIC, 40, Type.GOLD_INK)
		_stat_labels[String(key)] = label
	var active := int(data.get("time_active_seconds", 0))
	var offline := int(data.get("time_offline_seconds", 0))
	_active_time_label = _label(card, "Tempo ativo  %s" % _format_duration(active), Vector2(0, 42), 27, Design.MUTED)
	_offline_time_label = _label(card, "Tempo offline contabilizado  %s" % _format_duration(offline), Vector2(0, 42), 27, Design.MUTED)

func _build_actions() -> void:
	var card := _section("EXPLORE SUA JORNADA")
	var actions: Array[Dictionary] = [
		{"caption": "CONFIGURAÇÕES", "icon": preload("res://ui/emerald/options.svg"), "callback": func() -> void: settings_requested.emit()},
		{"caption": "AJUDA", "icon": preload("res://ui/emerald/premium/rune.svg"), "callback": func() -> void: help_requested.emit()},
		{"caption": "BESTIÁRIO", "icon": preload("res://ui/emerald/hero_crest.svg"), "callback": func() -> void: bestiary_requested.emit()},
		{"caption": "CONQUISTAS", "icon": preload("res://ui/emerald/premium/mission_medallion.svg"), "callback": func() -> void: achievements_requested.emit()},
		{"caption": "OBJETIVOS", "icon": preload("res://ui/emerald/premium/flag.svg"), "callback": func() -> void: objectives_requested.emit()},
		{"caption": "COLEÇÕES", "icon": preload("res://ui/emerald/chest.svg"), "callback": func() -> void: collections_requested.emit()},
		{"caption": "BATALHAS", "icon": preload("res://ui/emerald/premium/swords.svg"), "callback": func() -> void: battle_history_requested.emit()},
		{"caption": "SOBRE O JOGO", "icon": preload("res://ui/emerald/premium/mission_star.svg"), "callback": func() -> void: game_info_requested.emit()},
	]
	for index in range(0, actions.size(), 2):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		for action_index in range(index, mini(index + 2, actions.size())):
			var action: Dictionary = actions[action_index]
			var button := _button(row, Rect2(), str(action["caption"]), action["callback"])
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.custom_minimum_size.y = 108
			button.add_theme_font_size_override("font_size", 32)
			button.add_theme_font_override("font", Type.FONT_TITLE)
			button.icon = action["icon"] as Texture2D
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 50)
			button.add_theme_constant_override("h_separation", 12)

func _section(title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Emerald.secondary_style("card", title == "IDENTIDADE"))
	_scroll_content.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 20)
	card.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	margin.add_child(body)
	var heading := _label(body, title, Vector2(0, 52), 34, Type.GOLD_INK)
	Type.label(heading, Type.FONT_TITLE, 34, Type.GOLD_INK, true)
	var divider := ColorRect.new()
	divider.color = Color("#826f49")
	divider.custom_minimum_size.y = 2
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(divider)
	return body

func _label(parent: Control, text_value: String, minimum: Vector2, size_value: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.custom_minimum_size = minimum
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Type.label(label, Type.FONT_BODY, size_value, color)
	parent.add_child(label)
	return label

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(100, 64)
	button.focus_mode = Control.FOCUS_NONE
	Emerald.secondary_button(button)
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(callback)
	parent.add_child(button)
	if rect.size != Vector2.ZERO:
		button.position = rect.position
		button.size = rect.size
	return button

func _on_profile_changed(_profile: Dictionary) -> void:
	if is_inside_tree() and _manager != null:
		_refresh_display(_manager.call("get_overview"))

func _refresh_display(data: Dictionary) -> void:
	if is_instance_valid(_account_level_label):
		_identity_name_label.text = str(data.get("display_name", "Aventureiro"))
		_account_level_label.text = "NÍVEL DA CONTA  %d" % int(data.get("level", 1))
		var xp := int(data.get("experience", 0))
		var required := maxi(1, int(data.get("experience_required", 1)))
		_account_xp_label.text = "%d / %d XP" % [xp, required]
		_account_xp_bar.max_value = required
		_account_xp_bar.value = mini(xp, required)
	if is_instance_valid(_name_field) and not _name_field.has_focus():
		_name_field.text = str(data.get("display_name", "Aventureiro"))
	if is_instance_valid(_avatar_picker) and not _avatar_picker.has_focus():
		var desired := String(data.get("avatar_id", "tigran"))
		for index in _avatar_picker.item_count:
			if String(_avatar_picker.get_item_metadata(index)) == desired:
				_avatar_picker.select(index)
				break
		_refresh_portrait()
	var campaign_by_id: Dictionary = {}
	for summary in data.get("campaign", []):
		campaign_by_id[StringName(summary.get("id", &""))] = summary
	for difficulty in DIFFICULTY_ORDER:
		var summary: Dictionary = campaign_by_id.get(difficulty, {})
		if not is_instance_valid(_campaign_labels.get(difficulty)):
			continue
		var name := {&"normal": "Normal", &"hard": "Difícil", &"extreme": "Extremo"}.get(difficulty, String(difficulty)) as String
		var completed := int(summary.get("completed_phases", 0))
		var total := int(summary.get("total_phases", 0))
		_campaign_labels[difficulty].text = "%s  ·  %d/%d fases  ·  %d/%d capítulos%s" % [name, completed, total, int(summary.get("completed_chapters", 0)), int(summary.get("total_chapters", 0)), "  ·  BLOQUEADO" if not bool(summary.get("unlocked", false)) else ""]
		_campaign_bars[difficulty].max_value = maxf(1, total)
		_campaign_bars[difficulty].value = completed
	if is_instance_valid(_recruited_label):
		_recruited_label.text = "Heróis recrutados  %d / %d" % [int(data.get("heroes_recruited", 0)), int(data.get("heroes_available", 0))]
	var stats: Dictionary = data.get("statistics", {})
	for key in _stat_labels:
		_stat_labels[key].text = _format_count(int(stats.get(key, 0)))
	if is_instance_valid(_active_time_label):
		_active_time_label.text = "Tempo ativo  %s" % _format_duration(int(data.get("time_active_seconds", 0)))
		_offline_time_label.text = "Tempo offline contabilizado  %s" % _format_duration(int(data.get("time_offline_seconds", 0)))

func _format_count(value: int) -> String:
	var text := str(maxi(0, value))
	var result := ""
	while text.length() > 3:
		result = "." + text.right(3) + result
		text = text.left(text.length() - 3)
	return text + result

func _format_duration(seconds: int) -> String:
	var hours := seconds / 3600
	var minutes := (seconds % 3600) / 60
	return "%dh %02dmin" % [hours, minutes]
