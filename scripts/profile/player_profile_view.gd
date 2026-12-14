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
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const ReferenceArt = preload("res://scripts/profile/profile_reference_art.gd")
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
var _identity_editor: VBoxContainer
var _campaign_states: Dictionary = {}
var _campaign_lock_icons: Dictionary = {}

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
	background.color = Color("#061917")
	background.modulate.a = 0.84
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var frame := Panel.new()
	frame.name = "ProfileFrame"
	frame.position = Vector2(28, 76)
	frame.size = Vector2(1024, 1768)
	Royal.decorate(frame, 148, Royal.icon("person"))
	ReferenceArt.header(frame)
	add_child(frame)
	var title := _label(frame, "PERFIL DO JOGADOR", Vector2(770, 72), 48, Type.GOLD_INK)
	Type.label(title, Type.FONT_DISPLAY, 52, Type.GOLD_INK, true)
	title.position = Vector2(130, 11)
	title.size = Vector2(750, 92)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.name = "ProfileTitle"
	title.visible = ReferenceArt.texture("title") == null
	var close := _button(frame, Rect2(909, 12, 92, 92), "×", func() -> void: close_requested.emit())
	close.name = "CloseProfile"
	Royal.close_button(close)
	ReferenceArt.close_button(close)
	var subtitle := _label(frame, "S U A   J O R N A D A   E M   B E A S T B O U N D", Vector2(0, 32), 24, Type.SECONDARY)
	subtitle.name = "ProfileSubtitle"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_OFF
	subtitle.position = Vector2(90, 108)
	subtitle.size = Vector2(844, 34)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.visible = ReferenceArt.texture("title") == null
	var scroll := ScrollContainer.new()
	scroll.name = "ProfileScroll"
	scroll.position = Vector2(34, 150)
	scroll.size = Vector2(956, 1538)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	frame.add_child(scroll)
	Royal.scroll_skin(scroll)
	_scroll_content = VBoxContainer.new()
	_scroll_content.name = "ProfileSections"
	_scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_content.custom_minimum_size.x = 0
	_scroll_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_scroll_content)
	var data: Dictionary = _manager.call("get_overview")
	_build_identity(data)
	_build_progression(data)
	_build_statistics(data)
	_build_actions()
	if OS.is_debug_build():
		var missing := ReferenceArt.missing_keys()
		print("Beastbound Perfil: PNG %d/%d | %s" % [ReferenceArt.EXPECTED_KEYS.size() - missing.size(), ReferenceArt.EXPECTED_KEYS.size(), "arte aprovada ativa" if missing.is_empty() else "recursos ausentes: " + ", ".join(missing)])
		if not missing.is_empty():
			var notice := _label(frame, "ARTE PNG: %d/%d — execute tools/instalar_arte_perfil.ps1" % [ReferenceArt.EXPECTED_KEYS.size() - missing.size(), ReferenceArt.EXPECTED_KEYS.size()], Vector2.ZERO, 22, Color("#ffcf8c"))
			notice.name = "ProfileArtDiagnostic"
			notice.position = Vector2(40, 117)
			notice.size = Vector2(944, 28)
			notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			notice.autowrap_mode = TextServer.AUTOWRAP_OFF
			subtitle.hide()
	var changed_callback := Callable(self, "_on_profile_changed")
	if _manager.has_signal("profile_changed") and not _manager.is_connected("profile_changed", changed_callback):
		_manager.connect("profile_changed", changed_callback)

func _build_identity(data: Dictionary) -> void:
	var identity_panel := PanelContainer.new()
	identity_panel.add_theme_stylebox_override("panel", Royal.surface(Royal.IDENTITY, 30.0))
	ReferenceArt.panel(identity_panel, "identity")
	_scroll_content.add_child(identity_panel)
	var identity_inset := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		identity_inset.add_theme_constant_override("margin_" + side, 20 if side == "left" or side == "right" else 16)
	identity_panel.add_child(identity_inset)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	identity_inset.add_child(card)
	card.name = "IdentitySection"
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	card.add_child(top)
	var portrait_frame := Control.new()
	portrait_frame.custom_minimum_size = Vector2(230, 230)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(portrait_frame)
	Royal.art(portrait_frame, Royal.PORTRAIT, Rect2(0, 0, 230, 230))
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(_portrait)
	_portrait.position = Vector2(20, 16)
	_portrait.size = Vector2(190, 190)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 7)
	top.add_child(identity)
	_identity_name_label = _label(identity, str(data.get("display_name", "Aventureiro")), Vector2(0, 60), 52, Type.GOLD_INK)
	Type.label(_identity_name_label, Type.FONT_DISPLAY, 52, Type.GOLD_INK, true)
	_identity_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_identity_name_label.clip_text = true
	Type.fit_width(_identity_name_label, 630, 52, 32)
	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 10)
	identity.add_child(level_row)
	var level_caption := _label(level_row, "Nível da conta", Vector2(0, 40), 32, Type.INK)
	level_caption.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	level_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	var level_badge := PanelContainer.new()
	level_badge.custom_minimum_size = Vector2(64, 42)
	Royal.status(level_badge, true)
	level_row.add_child(level_badge)
	_account_level_label = _label(level_badge, str(int(data.get("level", 1))), Vector2(0, 40), 33, Type.GOLD_INK)
	_account_level_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_account_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Type.label(_account_level_label, Type.FONT_NUMERIC, 33, Type.GOLD_INK, true)
	var xp := int(data.get("experience", 0))
	var needed := maxi(1, int(data.get("experience_required", 1)))
	var xp_row := HBoxContainer.new()
	xp_row.name = "AccountExperienceRow"
	xp_row.add_theme_constant_override("separation", 8)
	identity.add_child(xp_row)
	_account_xp_bar = ProgressBar.new()
	_account_xp_bar.name = "AccountExperienceBar"
	_account_xp_bar.custom_minimum_size = Vector2(100, 34)
	_account_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_account_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_account_xp_bar.max_value = needed
	_account_xp_bar.value = xp
	Royal.progress(_account_xp_bar, true)
	xp_row.add_child(_account_xp_bar)
	_account_xp_label = _label(xp_row, "%d / %d XP" % [xp, needed], Vector2(190, 38), 28, Type.INK)
	_account_xp_label.name = "AccountExperienceValue"
	_account_xp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_account_xp_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_account_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Type.label(_account_xp_label, Type.FONT_NUMERIC, 28, Type.INK, true)
	var identity_actions := HBoxContainer.new()
	identity_actions.add_theme_constant_override("separation", 14)
	identity_actions.name = "ProfileIdentityActions"
	identity.add_child(identity_actions)
	var recruited_tile := PanelContainer.new()
	recruited_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Royal.tile(recruited_tile)
	ReferenceArt.panel(recruited_tile, "action_tile", 16.0)
	identity_actions.add_child(recruited_tile)
	var recruited_inset := MarginContainer.new()
	recruited_inset.add_theme_constant_override("margin_left", 12)
	recruited_inset.add_theme_constant_override("margin_right", 12)
	recruited_inset.add_theme_constant_override("margin_top", 5)
	recruited_inset.add_theme_constant_override("margin_bottom", 5)
	recruited_tile.add_child(recruited_inset)
	var recruited_row := HBoxContainer.new()
	recruited_row.add_theme_constant_override("separation", 10)
	recruited_row.alignment = BoxContainer.ALIGNMENT_CENTER
	recruited_inset.add_child(recruited_row)
	var recruited_icon := TextureRect.new()
	recruited_icon.texture = ReferenceArt.icon("party", Royal.icon("party"))
	recruited_icon.custom_minimum_size = Vector2(36, 36)
	recruited_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	recruited_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	recruited_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recruited_row.add_child(recruited_icon)
	_recruited_label = _label(recruited_row, "Heróis  %d / %d" % [int(data.get("heroes_recruited", 0)), int(data.get("heroes_available", 0))], Vector2(0, 46), 28, Type.GOLD_INK)
	_recruited_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_recruited_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_recruited_label.tooltip_text = "Heróis recrutados"
	var edit := _button(identity_actions, Rect2(), "EDITAR PERFIL", func() -> void: _identity_editor.visible = not _identity_editor.visible)
	edit.name = "EditIdentity"
	edit.tooltip_text = "Editar nome e avatar"
	edit.custom_minimum_size = Vector2(260, 62)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 26)
	ReferenceArt.action_button(edit)
	edit.icon = ReferenceArt.icon("pencil", Royal.icon("pencil"))
	edit.expand_icon = true
	edit.add_theme_constant_override("icon_max_width", 36)
	edit.add_theme_constant_override("h_separation", 8)
	_identity_editor = VBoxContainer.new()
	_identity_editor.name = "IdentityEditor"
	_identity_editor.add_theme_constant_override("separation", 10)
	card.add_child(_identity_editor)
	_name_field = LineEdit.new()
	_name_field.name = "PlayerName"
	_name_field.placeholder_text = "Nome (2 a 24 caracteres)"
	_name_field.text = str(data.get("display_name", "Aventureiro"))
	_name_field.max_length = 24
	_name_field.custom_minimum_size.y = 76
	_name_field.add_theme_font_override("font", Type.FONT_BODY)
	_name_field.add_theme_font_size_override("font_size", 28)
	_name_field.add_theme_stylebox_override("normal", Emerald.secondary_style("tile"))
	_identity_editor.add_child(_name_field)
	var edit_row := HBoxContainer.new()
	edit_row.add_theme_constant_override("separation", 12)
	_identity_editor.add_child(edit_row)
	_avatar_picker = OptionButton.new()
	_avatar_picker.name = "AvatarPicker"
	_avatar_picker.custom_minimum_size = Vector2(300, 72)
	_avatar_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Royal.button(_avatar_picker)
	_avatar_picker.add_theme_font_size_override("font_size", 28)
	_editable_avatars(data)
	edit_row.add_child(_avatar_picker)
	var save := _button(edit_row, Rect2(), "SALVAR PERFIL", _save_identity)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.custom_minimum_size.y = 72
	Royal.button(save, true)
	_status_label = _label(_identity_editor, "Escolha um avatar entre os heróis recrutados.", Vector2(0, 32), 23, Type.SECONDARY)
	_identity_editor.hide()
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
	var indexed: Dictionary = {}
	for summary in data.get("campaign", []):
		indexed[StringName(summary.get("id", &""))] = summary
	for difficulty in DIFFICULTY_ORDER:
		var summary: Dictionary = indexed.get(difficulty, {})
		var tile := PanelContainer.new()
		Royal.tile(tile)
		ReferenceArt.panel(tile, "campaign_tile", 20.0)
		card.add_child(tile)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 6)
		tile.add_child(margin)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		margin.add_child(line)
		var crest: Texture2D = ReferenceArt.icon("normal", Royal.icon("difficulty_normal"))
		if difficulty == &"hard":
			crest = ReferenceArt.icon("hard", Royal.icon("difficulty_hard"))
		elif difficulty == &"extreme":
			crest = ReferenceArt.icon("extreme", Royal.icon("difficulty_extreme"))
		var crest_view := TextureRect.new()
		crest_view.texture = crest
		crest_view.custom_minimum_size = Vector2(88, 88)
		crest_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		crest_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(crest_view)
		var difficulty_name := {&"normal": "Normal", &"hard": "Difícil", &"extreme": "Extremo"}.get(difficulty, String(difficulty)) as String
		var ink := Color("#a8eaa7") if difficulty == &"normal" else Color("#edd39c") if difficulty == &"hard" else Color("#dab4f7")
		var heading := _label(line, difficulty_name, Vector2(148, 0), 34, ink)
		heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		heading.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		Type.label(heading, Type.FONT_DISPLAY, 34, ink, true)
		var separator := ColorRect.new()
		separator.color = Color("#648d75")
		separator.custom_minimum_size = Vector2(2, 56)
		separator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(separator)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 5)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(column)
		var info := _label(column, "", Vector2(0, 34), 28, Type.INK)
		info.autowrap_mode = TextServer.AUTOWRAP_OFF
		_campaign_labels[difficulty] = info
		var progress := ProgressBar.new()
		progress.custom_minimum_size.y = 22
		Royal.progress(progress)
		column.add_child(progress)
		_campaign_bars[difficulty] = progress
		var state_tile := PanelContainer.new()
		state_tile.custom_minimum_size = Vector2(164, 48)
		state_tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Royal.tile(state_tile)
		line.add_child(state_tile)
		var state_row := HBoxContainer.new()
		state_row.alignment = BoxContainer.ALIGNMENT_CENTER
		state_row.add_theme_constant_override("separation", 5)
		state_tile.add_child(state_row)
		var lock_icon := TextureRect.new()
		lock_icon.texture = Royal.icon("lock")
		lock_icon.custom_minimum_size = Vector2(26, 26)
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		state_row.add_child(lock_icon)
		_campaign_lock_icons[difficulty] = lock_icon
		var state := _label(state_row, "", Vector2(0, 42), 25, Type.GOLD_INK)
		state.autowrap_mode = TextServer.AUTOWRAP_OFF
		state.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_campaign_states[difficulty] = state
		_update_campaign_row(difficulty, summary)

func _update_campaign_row(difficulty: StringName, summary: Dictionary) -> void:
	var completed := int(summary.get("completed_phases", 0))
	var total := int(summary.get("total_phases", 0))
	_campaign_labels[difficulty].text = "%d/%d fases   ·   %d/%d capítulos" % [completed, total, int(summary.get("completed_chapters", 0)), int(summary.get("total_chapters", 0))]
	var state := _campaign_states[difficulty] as Label
	var unlocked := bool(summary.get("unlocked", false))
	state.text = "%d%%" % roundi(float(completed) * 100.0 / maxi(1, total)) if unlocked else "Bloqueado"
	state.add_theme_color_override("font_color", Color("#b4efaf") if unlocked else Type.SECONDARY)
	(_campaign_lock_icons[difficulty] as TextureRect).visible = not unlocked
	_campaign_bars[difficulty].max_value = maxi(1, total)
	_campaign_bars[difficulty].value = completed

func _build_statistics(data: Dictionary) -> void:
	var card := _section("ESTATÍSTICAS")
	card.name = "StatisticsSection"
	var stats: Dictionary = data.get("statistics", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 6)
	card.add_child(grid)
	var icons := {
		"enemies_defeated": ReferenceArt.icon("swords", Royal.icon("swords")),
		"bosses_defeated": ReferenceArt.icon("skull", Royal.icon("skull")),
		"phases_won": ReferenceArt.icon("trophy", Royal.icon("trophy")),
		"equipment_obtained": ReferenceArt.icon("armor", Royal.icon("armor")),
		"chests_opened": ReferenceArt.icon("chest", preload("res://ui/emerald/chest.svg")),
		"missions_completed": ReferenceArt.icon("mission", Royal.icon("flag")),
		"bonds_developed": ReferenceArt.icon("chain", Royal.icon("chain")),
	}
	for key in STAT_LABELS:
		var line := _stat_tile(grid, str(STAT_LABELS[key]), icons[key])
		var label := _metric_value(line, _format_count(int(stats.get(key, 0))), 74)
		_stat_labels[String(key)] = label
	var active := int(data.get("time_active_seconds", 0))
	var offline := int(data.get("time_offline_seconds", 0))
	var time_row := _stat_tile(grid, "Tempo ativo", ReferenceArt.icon("hourglass", Royal.icon("hourglass")))
	_active_time_label = _metric_value(time_row, _format_duration(active), 146)
	_active_time_label.name = "ProfileActiveTimeValue"
	var offline_row := _stat_tile(card, "Tempo offline contabilizado", ReferenceArt.icon("lightning", Royal.icon("lightning")))
	_offline_time_label = _metric_value(offline_row, _format_duration(offline), 146)
	_offline_time_label.name = "ProfileOfflineTimeValue"
	_label(card, "Estatísticas históricas indisponíveis não são estimadas.", Vector2.ZERO, 21, Type.SECONDARY)

func _metric_value(parent: Control, caption: String, reserved_width: float) -> Label:
	var value := _label(parent, caption, Vector2(reserved_width, 46), 30, Type.GOLD_INK)
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.size_flags_horizontal = Control.SIZE_SHRINK_END
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Type.label(value, Type.FONT_NUMERIC, 30, Type.GOLD_INK)
	return value

func _stat_tile(parent: Control, caption: String, texture: Texture2D) -> HBoxContainer:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Royal.tile(tile)
	ReferenceArt.panel(tile, "stat_tile", 15.0)
	parent.add_child(tile)
	var inset := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 7 if side == "top" or side == "bottom" else 14)
	tile.add_child(inset)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	inset.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(42, 42)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var metric_name := _label(row, caption, Vector2(0, 46), 28, Type.INK)
	metric_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	metric_name.clip_text = true
	metric_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return row

func _build_actions() -> void:
	var card := _section("ATALHOS")
	card.name = "ShortcutSection"
	var actions: Array[Dictionary] = [
		{"caption": "CONFIGURAÇÕES", "art": "gear", "icon": Royal.icon("gear"), "callback": func() -> void: settings_requested.emit()},
		{"caption": "AJUDA", "art": "help", "icon": Royal.icon("help"), "callback": func() -> void: help_requested.emit()},
		{"caption": "BESTIÁRIO", "art": "bestiary", "icon": Royal.icon("bestiary"), "callback": func() -> void: bestiary_requested.emit()},
		{"caption": "CONQUISTAS", "art": "trophy", "icon": ReferenceArt.icon("trophy", Royal.icon("trophy")), "callback": func() -> void: achievements_requested.emit()},
		{"caption": "OBJETIVOS", "art": "target", "icon": Royal.icon("target"), "callback": func() -> void: objectives_requested.emit()},
		{"caption": "COLEÇÕES", "art": "cards", "icon": Royal.icon("cards"), "callback": func() -> void: collections_requested.emit()},
		{"caption": "BATALHAS", "art": "swords", "icon": ReferenceArt.icon("swords", Royal.icon("swords")), "callback": func() -> void: battle_history_requested.emit()},
		{"caption": "SOBRE O JOGO", "art": "scroll", "icon": Royal.icon("scroll"), "callback": func() -> void: game_info_requested.emit()},
	]
	var grid := GridContainer.new()
	grid.name = "ProfileShortcutGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	card.add_child(grid)
	for action in actions:
		var button := _button(grid, Rect2(), str(action["caption"]), action["callback"])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 144)
		Royal.shortcut(button)
		button.add_theme_font_size_override("font_size", 26)
		button.add_theme_font_override("font", Type.FONT_TITLE)
		button.icon = action["icon"] as Texture2D
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width", 82)
		button.clip_text = true
		button.add_theme_constant_override("h_separation", 4)
		button.add_theme_constant_override("outline_size", 1)
		button.icon = ReferenceArt.icon(str(action["art"]), action["icon"] as Texture2D)
		ReferenceArt.shortcut(button, str(action["art"]))

func _section(title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	Royal.tile(card)
	_scroll_content.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)
	var heading_plate := Control.new()
	heading_plate.custom_minimum_size.y = 54
	body.add_child(heading_plate)
	var section_texture: Texture2D = Royal.SECTION
	var raster_key := "section_campaign"
	if title == "ESTATÍSTICAS":
		section_texture = Royal.SECTION_STATS
		raster_key = "section_stats"
	elif title == "ATALHOS":
		section_texture = Royal.SECTION_SHORTCUTS
		raster_key = "section_shortcuts"
	var raster_section := ReferenceArt.texture(raster_key)
	if raster_section != null:
		section_texture = raster_section
	var plate := Royal.art(heading_plate, section_texture, Rect2())
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	var heading := _label(heading_plate, title, Vector2.ZERO, 33, Type.GOLD_INK)
	Type.label(heading, Type.FONT_DISPLAY, 33, Type.GOLD_INK, true)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var section_icon := "swords" if title == "PROGRESSÃO DA CAMPANHA" else "stats" if title == "ESTATÍSTICAS" else "compass"
	if raster_section == null:
		Royal.art(heading_plate, Royal.icon(section_icon), Rect2(28, 10, 34, 34))
	else:
		heading.hide()
	heading.offset_left = 72
	heading.offset_right = -20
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
	Royal.button(button)
	button.add_theme_font_override("font", Type.FONT_TITLE)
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
		Type.fit_width(_identity_name_label, 630, 52, 32)
		_account_level_label.text = str(int(data.get("level", 1)))
		var xp := int(data.get("experience", 0))
		var required := maxi(1, int(data.get("experience_required", 1)))
		_account_xp_label.text = "%d / %d XP" % [xp, required]
		_account_xp_bar.max_value = required
		_account_xp_bar.value = mini(xp, required)
	if is_instance_valid(_name_field) and not _identity_editor.visible:
		_name_field.text = str(data.get("display_name", "Aventureiro"))
	if is_instance_valid(_avatar_picker) and not _identity_editor.visible:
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
		_update_campaign_row(difficulty, summary)
	if is_instance_valid(_recruited_label):
		_recruited_label.text = "Heróis  %d / %d" % [int(data.get("heroes_recruited", 0)), int(data.get("heroes_available", 0))]
	var stats: Dictionary = data.get("statistics", {})
	for key in _stat_labels:
		_stat_labels[key].text = _format_count(int(stats.get(key, 0)))
	if is_instance_valid(_active_time_label):
		_active_time_label.text = _format_duration(int(data.get("time_active_seconds", 0)))
		_offline_time_label.text = _format_duration(int(data.get("time_offline_seconds", 0)))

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
