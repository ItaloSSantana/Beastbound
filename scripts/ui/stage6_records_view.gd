extends Control

signal close_requested

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Art = preload("res://scripts/profile/profile_reference_art.gd")
const ItemCatalog = preload("res://scripts/rewards/item_catalog.gd")

var mode: StringName = &"achievements"
var _scroll: ScrollContainer
var _content: VBoxContainer
var _filters: Dictionary = {}
var _selected_reports: Array[String] = []
var _report_detail: VBoxContainer
var _compare_label: Label
var _detail_id := ""

func setup(view_mode: StringName) -> void:
	mode = view_mode
	if is_node_ready():
		_build()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color("#071313")
	shade.modulate.a = 0.90 if mode == &"achievements" else 0.92
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var frame := Panel.new()
	frame.name = "Stage6Frame"
	frame.position = Vector2(28, 76)
	frame.size = Vector2(1024, 1768)
	var emblem_key := "trophy"
	match mode:
		&"objectives": emblem_key = "target"
		&"collections": emblem_key = "cards"
		&"history": emblem_key = "swords"
	Art.secondary_header(frame, emblem_key, Royal.icon(emblem_key))
	add_child(frame)
	var title := _label(frame, _title(), Art.secondary_title_rect(), 48, Type.GOLD_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	Type.label(title, Type.FONT_DISPLAY, 58 if mode == &"achievements" else 48, Type.GOLD_INK, true)
	title.clip_text = true
	Type.fit_width(title, title.size.x - 16.0, 52 if mode == &"achievements" else 48, 28)
	var close := _button(frame, Rect2(910, 20, 76, 76), "×", func() -> void: close_requested.emit())
	close.name = "CloseStage6"
	close.add_theme_font_size_override("font_size", 48)
	close.position = Vector2(909, 12)
	Royal.close_button(close)
	Art.close_button(close)
	var head := _label(frame, _subtitle(), Rect2(40, 112, 944, 42), 26, Type.SECONDARY)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll = ScrollContainer.new()
	_scroll.name = "Stage6Scroll"
	_scroll.position = Vector2(34, 180)
	_scroll.size = Vector2(956, 1520)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.clip_contents = true
	frame.add_child(_scroll)
	Royal.scroll_skin(_scroll)
	_content = VBoxContainer.new()
	_content.name = "Stage6Content"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.custom_minimum_size.x = 0
	_content.add_theme_constant_override("separation", 12 if mode == &"achievements" else 14)
	_scroll.add_child(_content)
	match mode:
		&"achievements", &"objectives":
			_build_goal_list()
		&"collections":
			_build_collection_list()
		&"history":
			_build_history()

func _title() -> String:
	match mode:
		&"achievements": return "Conquistas"
		&"objectives": return "OBJETIVOS DE LONGO PRAZO"
		&"collections": return "COLEÇÕES"
		&"history": return "HISTÓRICO DE BATALHAS"
	return "PROGRESSO"

func _subtitle() -> String:
	match mode:
		&"achievements": return "Marcos da sua jornada em Beastbound."
		&"objectives": return "Objetivos permanentes sem substituir missões existentes"
		&"collections": return "Descoberto, já obtido e posse atual são estados diferentes"
		&"history": return "Relatórios agregados de combates ativos • sem estimativas offline"
	return ""

func _build_goal_list() -> void:
	var manager := get_node_or_null("/root/PermanentProgressManager")
	if manager == null:
		_add_note("Sistema indisponível.")
		return
	var kind := "objective" if mode == &"objectives" else "achievement"
	var overview: Dictionary = manager.call("get_overview", kind)
	var summary := _card(_content, Vector2.ZERO, true)
	var completed := int(overview.get("completed", 0))
	var available := int(overview.get("available", 0))
	if mode == &"achievements":
		var summary_row := HBoxContainer.new()
		summary_row.name = "AchievementOverview"
		summary_row.add_theme_constant_override("separation", 18)
		summary.add_child(summary_row)
		Royal.badge(summary_row, Art.icon("trophy", Royal.icon("trophy")), 136)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 5)
		summary_row.add_child(column)
		var heading := _label(column, "Progresso geral", Vector2.ZERO, 36, Type.GOLD_INK)
		Type.label(heading, Type.FONT_DISPLAY, 36, Type.GOLD_INK)
		_label(column, "%d de %d concluídas" % [completed, available], Vector2.ZERO, 28, Type.INK)
		var total_bar := ProgressBar.new()
		total_bar.custom_minimum_size.y = 24
		total_bar.max_value = maxi(1, available)
		total_bar.value = completed
		Royal.progress(total_bar)
		column.add_child(total_bar)
		var percent_frame := PanelContainer.new()
		percent_frame.custom_minimum_size = Vector2(145, 90)
		percent_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Art.secondary_status(percent_frame, true)
		summary_row.add_child(percent_frame)
		var percentage := _label(percent_frame, "%d%%" % roundi(float(completed) * 100.0 / maxi(1, available)), Vector2(0, 76), 48, Type.GOLD_INK)
		percentage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		percentage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Type.label(percentage, Type.FONT_NUMERIC, 48, Type.GOLD_INK)
		_label(summary, "Progresso histórico indisponível não é estimado.", Vector2.ZERO, 23, Type.SECONDARY)
	else:
		var count := _label(summary, "%d / %d concluídas" % [completed, available], Vector2(0, 58), 43, Type.GOLD_INK)
		Type.label(count, Type.FONT_NUMERIC, 43, Type.GOLD_INK)
		var total_bar := ProgressBar.new()
		total_bar.custom_minimum_size.y = 26
		total_bar.max_value = maxi(1, available)
		total_bar.value = completed
		Royal.progress(total_bar)
		summary.add_child(total_bar)
		_label(summary, "O progresso histórico indisponível em saves antigos não é estimado.", Vector2.ZERO, 25, Type.SECONDARY)
	var category := _option("Categoria", ["Todas as conquistas" if mode == &"achievements" else "Todas", "Campanha", "Combate", "Heróis", "Equipamentos", "Ferreiro", "Vínculos", "Coleções"])
	var selected := StringName(_filters.get("category", &""))
	var categories := ["", "campaign", "combat", "heroes", "equipment", "forge", "affinity", "collection"]
	var current_index := maxi(0, categories.find(String(selected)))
	if mode == &"achievements":
		var filter_row := HBoxContainer.new()
		filter_row.add_theme_constant_override("separation", 14)
		_content.add_child(filter_row)
		_label(filter_row, "Filtro", Vector2(100, 60), 28, Type.GOLD_INK)
		category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Art.secondary_button(category)
		filter_row.add_child(category)
		var counter := _label(filter_row, "%d / %d" % [completed, available], Vector2(116, 60), 28, Type.GOLD_INK)
		counter.autowrap_mode = TextServer.AUTOWRAP_OFF
		counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		_content.add_child(category)
	category.select(current_index)
	category.item_selected.connect(func(index: int) -> void:
		_filters["category"] = StringName(categories[index])
		_build()
	)
	var entries: Array = manager.call("get_entries", kind, selected)
	if entries.is_empty():
		_add_note("Nenhum marco disponível para esta categoria.")
	for row in entries:
		_add_goal_card(row)

func _add_goal_card(row: Dictionary) -> void:
	if mode != &"achievements":
		_add_standard_goal_card(row)
		return
	var done := bool(row.get("complete", false))
	var card := _card(_content, Vector2(0, 154), done)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	card.add_child(heading)
	var requirements: Dictionary = row.get("requirements", {})
	var category := String(row.get("category", ""))
	var icon_key := "trophy"
	if requirements.has("equipment_enhanced") or requirements.has("equipment_upgrades") or requirements.has("equipment_enhancements") or requirements.has("enhancements_completed"):
		icon_key = "hammer"
	elif requirements.has("bosses_defeated"):
		icon_key = "shield"
	elif requirements.has("enemies_defeated"):
		icon_key = "skull"
	elif requirements.has("difficulties_unlocked"):
		icon_key = "swords"
	elif requirements.has("bonds_developed"):
		icon_key = "chain"
	elif requirements.has("phases_won"):
		icon_key = "flag"
	else:
		match category:
			"combat": icon_key = "swords"
			"campaign": icon_key = "flag"
			"forge": icon_key = "hammer"
			"affinity": icon_key = "chain"
			"equipment": icon_key = "armor"
			"heroes": icon_key = "person"
			"collection": icon_key = "cards"
	var badge_variant := "crimson" if icon_key == "swords" or icon_key == "shield" else "violet" if icon_key == "skull" else "emerald"
	var raster_key := "mission" if icon_key == "flag" else icon_key
	Royal.badge(heading, Art.icon(raster_key, Royal.icon(icon_key)), 140, done, badge_variant)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 5)
	heading.add_child(copy)
	var title := _label(copy, str(row.get("title", "Marco")), Vector2.ZERO, 38, Type.GOLD_INK)
	Type.label(title, Type.FONT_DISPLAY, 38, Type.GOLD_INK, true)
	_label(copy, str(row.get("description", "")), Vector2.ZERO, 28, Type.INK)
	var progress: Dictionary = row.get("progress", {})
	var started := false
	if requirements.is_empty():
		_label(copy, "Progresso oculto até descobrir este marco.", Vector2.ZERO, 25, Type.SECONDARY)
	else:
		for metric in requirements:
			var goal := maxi(1, int(requirements[metric]))
			var value := int(progress.get(metric, 0))
			started = started or value > 0
			if requirements.size() > 1:
				_label(copy, _metric_name(String(metric)), Vector2.ZERO, 23, Type.SECONDARY)
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 12)
			copy.add_child(line)
			var bar := ProgressBar.new()
			bar.custom_minimum_size.y = 24
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.max_value = goal
			bar.value = value
			Royal.progress(bar)
			line.add_child(bar)
			var amount := _label(line, "%d / %d" % [value, goal], Vector2.ZERO, 27, Type.INK)
			amount.autowrap_mode = TextServer.AUTOWRAP_OFF
			amount.size_flags_horizontal = Control.SIZE_SHRINK_END
			Type.label(amount, Type.FONT_NUMERIC, 27, Type.INK)
			bar.custom_minimum_size.x = 90
	var status := PanelContainer.new()
	status.name = "AchievementStatus"
	status.custom_minimum_size = Vector2(222, 92)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Art.secondary_status(status, done or started)
	heading.add_child(status)
	var status_inset := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		status_inset.add_theme_constant_override("margin_" + side, 9)
	status.add_child(status_inset)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 8)
	status_inset.add_child(status_row)
	var status_icon := TextureRect.new()
	status_icon.custom_minimum_size = Vector2(40, 40)
	status_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	status_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var status_key := "check" if done else "target" if started else "hourglass"
	status_icon.texture = Art.icon(status_key, Royal.icon(status_key))
	status_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(status_icon)
	var status_box := VBoxContainer.new()
	status_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_box.add_theme_constant_override("separation", 2)
	status_box.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_child(status_box)
	var status_text := "Concluída" if done else "Em progresso" if started else "Próximo marco"
	if requirements.is_empty() and not done:
		status_text = "Secreta"
	var state := _label(status_box, status_text, Vector2.ZERO, 24, Color("#b8ffb9") if done else Type.GOLD_INK)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.autowrap_mode = TextServer.AUTOWRAP_OFF
	state.clip_text = true
	Type.fit_width(state, 150, 24, 18)
	var next: Dictionary = row.get("next_milestone", {})
	if not done and not next.is_empty() and not requirements.is_empty():
		var tier := int(row.get("milestone", -1)) + 2
		var marker := _label(status_box, "%d de %d" % [tier, int(row.get("milestone_count", 1))], Vector2.ZERO, 23, Type.INK)
		marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.autowrap_mode = TextServer.AUTOWRAP_OFF

func _add_standard_goal_card(row: Dictionary) -> void:
	var done := bool(row.get("complete", false))
	var card := _card(_content, Vector2.ZERO, done)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 20)
	card.add_child(heading)
	var medal := PanelContainer.new()
	medal.custom_minimum_size = Vector2(100, 100)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Art.secondary_card(medal, done)
	heading.add_child(medal)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(82, 82)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var category := String(row.get("category", ""))
	match category:
		"combat": art.texture = preload("res://ui/emerald/premium/swords.svg")
		"campaign": art.texture = preload("res://ui/emerald/premium/flag.svg")
		"forge": art.texture = preload("res://ui/emerald/anvil.svg")
		"affinity": art.texture = preload("res://ui/emerald/premium/rune.svg")
		_: art.texture = preload("res://ui/emerald/premium/mission_medallion.svg")
	art.modulate = Color.WHITE if done else Color("#c9b98c")
	medal.add_child(art)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 7)
	heading.add_child(copy)
	var title := _label(copy, str(row.get("title", "Marco")), Vector2.ZERO, 36, Type.GOLD_INK)
	Type.label(title, Type.FONT_TITLE, 36, Type.GOLD_INK, true)
	_label(copy, str(row.get("description", "")), Vector2.ZERO, 28, Type.INK)
	if done:
		_label(copy, "CONCLUÍDO", Vector2.ZERO, 24, Color("#a8d6a5"))
	var requirements: Dictionary = row.get("requirements", {})
	var progress: Dictionary = row.get("progress", {})
	if requirements.is_empty():
		_label(card, "Progresso oculto até descobrir este marco.", Vector2.ZERO, 25, Type.SECONDARY)
	else:
		for metric in requirements:
			var goal := maxi(1, int(requirements[metric]))
			var value := int(progress.get(metric, 0))
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 16)
			card.add_child(line)
			var metric_label := _label(line, _metric_name(String(metric)), Vector2.ZERO, 26, Type.SECONDARY)
			metric_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var amount := _label(line, "%d / %d" % [value, goal], Vector2.ZERO, 28, Type.GOLD_INK)
			amount.autowrap_mode = TextServer.AUTOWRAP_OFF
			Type.label(amount, Type.FONT_NUMERIC, 28, Type.GOLD_INK)
			var bar := ProgressBar.new()
			bar.custom_minimum_size.y = 24
			bar.max_value = goal
			bar.value = value
			Royal.progress(bar)
			card.add_child(bar)
		var next: Dictionary = row.get("next_milestone", {})
		if not done and not next.is_empty():
			var tier := int(row.get("milestone", -1)) + 2
			_label(card, "Marco %d de %d" % [tier, int(row.get("milestone_count", 1))], Vector2.ZERO, 23, Type.SECONDARY)

func _metric_name(key: String) -> String:
	var names := {
		"bonds_developed": "Vínculos desenvolvidos",
		"bosses_defeated": "Chefes derrotados",
		"phases_won": "Fases vencidas",
		"difficulties_unlocked": "Dificuldades desbloqueadas",
		"enemies_defeated": "Inimigos derrotados",
		"equipment_enhancements": "Aprimoramentos",
		"equipment_equipped": "Equipamentos utilizados",
		"equipment_rarity_2": "Equipamentos de raridade 2",
		"equipment_rarity_4": "Equipamentos de raridade 4",
		"equipment_rarity_5": "Equipamentos de raridade 5",
		"forge_operations": "Operações no Ferreiro",
		"equipment_obtained": "Equipamentos obtidos",
		"hero_levels": "Níveis de heróis",
		"heroes_recruited": "Heróis recrutados",
		"effects_applied": "Efeitos aplicados",
		"talents_invested": "Talentos investidos",
		"formations_used": "Formações utilizadas",
		"bestiary_entries_discovered": "Descobertas no Bestiário",
		"regions_completed": "Regiões concluídas",
	}
	return str(names.get(key, key.replace("_", " ").capitalize()))

func _build_collection_list() -> void:
	var manager := get_node_or_null("/root/CollectionManager")
	if manager == null:
		_add_note("Sistema de coleções indisponível.")
		return
	var overview: Dictionary = manager.call("get_overview")
	_add_note("Descobertas: %d • atualmente possuídos: %d" % [int(overview.get("discovered_count", 0)), int(overview.get("currently_owned_count", 0))])
	var categories := ["all", "heroes", "enemies", "equipment", "materials", "bonds"]
	var labels := ["Todas", "Heróis", "Inimigos", "Equipamentos", "Materiais", "Vínculos"]
	var category := _option("Categoria", labels)
	var selected := StringName(_filters.get("category", &"all"))
	_content.add_child(category)
	category.select(maxi(0, categories.find(String(selected))))
	category.item_selected.connect(func(index: int) -> void:
		_filters["category"] = StringName(categories[index])
		_build()
	)
	for entry in manager.call("get_catalog", selected):
		_add_collection_card(entry)

func _add_collection_card(entry: Dictionary) -> void:
	var found := bool(entry.get("discovered", false))
	var owned := bool(entry.get("currently_owned", false))
	var card := _card(_content, Vector2(0, 102), owned)
	var title := _label(card, str(entry.get("display_name", entry.get("name", "Desconhecido"))), Vector2(0, 42), 34, Type.GOLD_INK if found else Type.SECONDARY)
	Type.label(title, Type.FONT_TITLE, 34, Type.GOLD_INK if found else Type.SECONDARY, found)
	var line := "Descoberto" if found else "Ainda desconhecido"
	line += "  •  Em posse: %s" % ("sim" if owned else "não")
	line += "  •  Obtido: %d" % int(entry.get("obtained_count", 0))
	_label(card, line, Vector2(0, 32), 21, Design.TEXT if owned else Type.SECONDARY)

func _build_history() -> void:
	var manager := get_node_or_null("/root/BattleHistoryManager")
	if manager == null:
		_add_note("Histórico de batalhas indisponível.")
		return
	var lifetime: Dictionary = manager.call("get_lifetime_stats")
	_add_note("Registradas: %d batalhas • vitórias %d • derrotas %d • abandonadas %d" % [int(lifetime.get("battles", 0)), int(lifetime.get("victories", 0)), int(lifetime.get("defeats", 0)), int(lifetime.get("abandoned", 0))])
	_add_history_filters()
	var controls := HBoxContainer.new()
	_content.add_child(controls)
	_button(controls, Rect2(), "COMPARAR 2 SELECIONADAS", _compare_selected)
	_compare_label = _label(_content, "", Vector2(0, 40), 21, Type.SECONDARY)
	var detail_card := _card(_content, Vector2(0, 120))
	_report_detail = detail_card
	_label(detail_card, "RELATÓRIO", Rect2(), 26, Type.GOLD_INK)
	_add_history_detail(manager)
	var filters: Dictionary = _current_history_filters()
	var records: Array = manager.call("get_history", filters)
	if records.is_empty():
		_add_note("Ainda não há batalhas concluídas desde a instalação do histórico.")
	for record in records:
		_add_history_row(record)

func _add_history_filters() -> void:
	var row := GridContainer.new()
	row.columns = 2
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	_content.add_child(row)
	_add_filter_option(row, "Dificuldade", "difficulty", ["Todas", "Normal", "Difícil", "Extremo"], ["", "normal", "hard", "extreme"])
	_add_filter_option(row, "Resultado", "result", ["Todos", "Vitória", "Derrota", "Abandonada"], ["", "victory", "defeat", "abandoned"])
	var phase := LineEdit.new()
	phase.placeholder_text = "Fase (ex. 1-1)"
	phase.text = str(_filters.get("phase", ""))
	phase.custom_minimum_size = Vector2(250, 52)
	row.add_child(phase)
	phase.text_submitted.connect(func(value: String) -> void: _filters["phase"] = value.strip_edges(); _build())
	var hero := _option("Herói", ["Todos"] + _hero_names())
	var hero_ids := [""] + _hero_ids()
	var selected_hero := String(_filters.get("hero", ""))
	hero.select(maxi(0, hero_ids.find(selected_hero)))
	row.add_child(hero)
	hero.item_selected.connect(func(index: int) -> void: _filters["hero"] = hero_ids[index]; _build())

func _add_filter_option(parent: Control, _caption: String, key: String, labels: Array, values: Array) -> void:
	var option := _option("", labels)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(option)
	var selected := str(_filters.get(key, ""))
	option.select(maxi(0, values.find(selected)))
	option.item_selected.connect(func(index: int) -> void: _filters[key] = values[index]; _build())

func _current_history_filters() -> Dictionary:
	var result := {}
	for key in ["difficulty", "phase", "result", "hero"]:
		var value := str(_filters.get(key, ""))
		if not value.is_empty():
			result[key] = value
	return result

func _add_history_row(record: Dictionary) -> void:
	var card := _card(_content, Vector2(0, 112))
	var id := str(record.get("id", ""))
	var title := "%s  •  %s  •  %s  •  %d ondas" % [str(record.get("result", "")).to_upper(), str(record.get("difficulty_id", "")).capitalize(), str(record.get("phase_id", "")), int(record.get("waves_completed", 0))]
	_button(card, Rect2(), title, func() -> void: _detail_id = id; _refresh_history_detail())
	var row := HBoxContainer.new()
	card.add_child(row)
	var compare := CheckBox.new()
	compare.text = "Comparar"
	compare.button_pressed = _selected_reports.has(id)
	row.add_child(compare)
	compare.toggled.connect(func(on: bool) -> void:
		if on and not _selected_reports.has(id) and _selected_reports.size() < 2:
			_selected_reports.append(id)
		elif not on:
			_selected_reports.erase(id)
		elif _selected_reports.size() >= 2:
			compare.set_pressed_no_signal(false)
	)
	_label(row, "Duração efetiva %.1fs • real %.1fs" % [float(record.get("combat_seconds", 0.0)), float(record.get("wall_seconds", 0.0))], Vector2(0, 34), 20, Type.SECONDARY)

func _add_history_detail(manager: Node) -> void:
	if _detail_id.is_empty():
		_label(_report_detail, "Selecione um relatório da lista abaixo.", Vector2(0, 38), 22, Type.SECONDARY)
	else:
		var report: Dictionary = manager.call("get_report", _detail_id)
		_render_report(report)

func _refresh_history_detail() -> void:
	_build()

func _render_report(report: Dictionary) -> void:
	if report.is_empty():
		_label(_report_detail, "Relatório não encontrado.", Vector2(0, 38), 22, Type.SECONDARY)
		return
	var overview := _section("VISÃO GERAL")
	_label(overview, "%s • %s • Fase %s • dificuldade %s" % [str(report.get("result", "")).to_upper(), Time.get_datetime_string_from_unix_time(int(report.get("timestamp_unix", 0))), str(report.get("phase_id", "")), str(report.get("difficulty_id", ""))], Vector2(0, 34), 21, Design.TEXT)
	_label(overview, "Combate efetivo %.1fs • duração real %.1fs • ondas %d/%d" % [float(report.get("combat_seconds", 0.0)), float(report.get("wall_seconds", 0.0)), int(report.get("waves_completed", 0)), int(report.get("total_waves", 0))], Vector2(0, 34), 21, Design.TEXT)
	_label(overview, "Equipe: %s" % ", ".join(PackedStringArray(report.get("team_ids", []))), Vector2(0, 34), 21, Design.TEXT)
	_label(overview, "Inimigos encontrados: %s" % ", ".join(PackedStringArray(report.get("enemy_ids", []))), Vector2(0, 34), 20, Type.SECONDARY)
	var summary: Dictionary = report.get("team_summary", {})
	_label(overview, "Equipe: DPS %.1f • dano %d (direto %d, periódico %d) • cura efetiva %d" % [float(summary.get("dps_combat_time", 0.0)), int(summary.get("damage_dealt", 0)), int(summary.get("direct_damage", 0)), int(summary.get("periodic_damage", 0)), int(summary.get("healing_effective", 0))], Vector2(0, 34), 21, Design.TEXT)
	_section_metric("DANO", "DPS efetivo = dano aplicado / tempo de combate. DPS vivo = dano aplicado / tempo vivo do herói. Participação usa dano aplicado do grupo.", report, ["damage_dealt", "direct_damage", "periodic_damage", "damage_calculated", "dps_combat_time", "dps_alive_time", "damage_share"])
	_section_metric("DEFESA", "Dano recebido é aplicado ao HP. Mitigação, bloqueio, escudo e imunidade são contabilizados separadamente.", report, ["damage_received", "damage_mitigated", "damage_blocked", "damage_absorbed", "damage_overkill", "damage_immune", "blocks", "block_rate", "evades", "evade_rate", "shields_granted", "shields_received", "deaths", "alive_seconds"])
	_section_metric("CURA", "Eficiência = cura efetiva / cura tentada. Cura desperdiçada = tentativa que excedeu HP faltante.", report, ["healing_attempted", "healing_effective", "healing_wasted", "healing_efficiency", "healing_per_combat_second", "healing_share"])
	_section_metric("HABILIDADES", "Ações, acertos e usos são contagens separadas; crítico é crítico confirmado / tentativas diretas.", report, ["attacks", "skills_used", "skills", "critical_hits", "hit_attempts", "critical_rate", "enemies_defeated", "alive_seconds"])
	_section_metric("EFEITOS", "Atribuídos à origem quando o motor reportou a aplicação confirmada.", report, ["positive_effects", "negative_effects", "effects_received"])
	var rewards: Dictionary = report.get("rewards", {})
	_section("RECOMPENSAS")
	_label(_report_detail, "Recebidas em combate: %d moedas • %d XP • %d itens. Recompensa offline não é incluída." % [int(rewards.get("coins", 0)), int(rewards.get("experience", 0)), (rewards.get("items", []) as Array).size()], Vector2(0, 38), 21, Design.TEXT)
	for item_row in rewards.get("items", []):
		if not item_row is Dictionary:
			continue
		var item := ItemCatalog.get_item(StringName(item_row.get("item_id", "")))
		_label(_report_detail, "%s ×%d • %s" % [item.display_name if item != null else str(item_row.get("item_id", "Item")), int(item_row.get("quantity", 0)), str(item_row.get("destination", "inventory"))], Vector2(0, 32), 19, Design.TEXT)

func _section_metric(title: String, description: String, report: Dictionary, keys: Array) -> void:
	var section := _section(title)
	_label(section, description, Vector2(0, 40), 20, Type.SECONDARY)
	var actors: Dictionary = report.get("actors", {})
	for hero_id in report.get("team_ids", []):
		var actor: Dictionary = actors.get(hero_id, {})
		var values: Array[String] = []
		for key in keys:
			var value: Variant = actor.get(key, 0)
			if value is Dictionary:
				values.append("%s: %s" % [str(key).replace("_", " "), JSON.stringify(value)])
			else:
				values.append("%s: %s" % [str(key).replace("_", " "), _format_metric(key, value)])
		_label(section, "%s  ·  %s" % [str(actor.get("display_name", hero_id)), "  |  ".join(values)], Vector2(0, 34), 19, Design.TEXT)

func _format_metric(key: String, value: Variant) -> String:
	if key.ends_with("_rate") or key.ends_with("_share") or key.ends_with("_efficiency"):
		return "%.1f%%" % (float(value) * 100.0)
	if key.ends_with("_seconds"):
		return "%.1fs" % float(value)
	return str(value)

func _compare_selected() -> void:
	var manager := get_node_or_null("/root/BattleHistoryManager")
	if manager == null or _selected_reports.size() != 2:
		if is_instance_valid(_compare_label):
			_compare_label.text = "Selecione exatamente dois relatórios."
		return
	var comparison: Dictionary = manager.call("compare_reports", _selected_reports[0], _selected_reports[1])
	if is_instance_valid(_compare_label):
		if not bool(comparison.get("comparable", false)):
			_compare_label.text = str(comparison.get("reason", "Comparação indisponível."))
		else:
			var deltas: Dictionary = comparison.get("deltas", {})
			var lines: Array[String] = []
			for hero_id in deltas:
				var delta: Dictionary = deltas[hero_id]
				lines.append("%s: dano %+d • cura %+d" % [String(hero_id), int(delta.get("damage_dealt", 0)), int(delta.get("healing_effective", 0))])
			_compare_label.text = "Relatório 2 menos relatório 1 • " + " | ".join(lines)

func _hero_ids() -> Array[String]:
	var result: Array[String] = []
	var roster := get_node_or_null("/root/HeroRoster")
	if roster != null:
		for profile in roster.call("get_roster"):
			if profile != null and profile.is_unlocked:
				result.append(String(profile.id))
	return result

func _hero_names() -> Array[String]:
	var result: Array[String] = []
	var roster := get_node_or_null("/root/HeroRoster")
	if roster != null:
		for profile in roster.call("get_roster"):
			if profile != null and profile.is_unlocked:
				result.append(String(profile.display_name))
	return result

func _option(_caption: String, labels: Array) -> OptionButton:
	var option := OptionButton.new()
	for label in labels:
		option.add_item(str(label).capitalize())
	option.custom_minimum_size = Vector2(160, 76)
	Art.secondary_button(option)
	option.add_theme_font_size_override("font_size", 28)
	return option

func _add_note(text: String) -> void:
	var card := _card(_content, Vector2(0, 76))
	var label := _label(card, text, Vector2.ZERO, 26, Type.SECONDARY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _section(title: String) -> VBoxContainer:
	var panel := _card(_report_detail if mode == &"history" and is_instance_valid(_report_detail) else _content, Vector2(0, 60))
	var label := _label(panel, title, Vector2(0, 46), 32, Type.GOLD_INK)
	Type.label(label, Type.FONT_TITLE, 32, Type.GOLD_INK, true)
	return panel

func _card(parent: Control, minimum: Vector2, emphasized: bool = false) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = minimum
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Art.secondary_card(frame, emphasized)
	parent.add_child(frame)
	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 24)
	margins.add_theme_constant_override("margin_right", 24)
	margins.add_theme_constant_override("margin_top", 12 if mode == &"achievements" else 20)
	margins.add_theme_constant_override("margin_bottom", 12 if mode == &"achievements" else 20)
	frame.add_child(margins)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	margins.add_child(content)
	return content

func _label(parent: Control, value: String, rect: Variant, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Type.FONT_BODY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rect is Rect2:
		label.position = rect.position
		label.size = rect.size
	elif rect is Vector2:
		label.custom_minimum_size = rect
	parent.add_child(label)
	return label

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	Art.secondary_button(button)
	button.add_theme_font_override("font", Type.FONT_TITLE)
	button.add_theme_font_size_override("font_size", 24)
	if rect.size != Vector2.ZERO:
		button.position = rect.position
		button.size = rect.size
	else:
		button.custom_minimum_size.y = 76
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
