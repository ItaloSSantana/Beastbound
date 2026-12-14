extends Control

signal close_requested

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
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
	shade.modulate.a = 0.92
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var frame := Panel.new()
	frame.name = "Stage6Frame"
	frame.position = Vector2(28, 142)
	frame.size = Vector2(1024, 1628)
	frame.add_theme_stylebox_override("panel", Emerald.glass_style("panel"))
	add_child(frame)
	var title := _label(frame, _title(), Rect2(30, 20, 830, 70), 42, Type.GOLD_INK)
	Type.label(title, Type.FONT_TITLE, 42, Type.GOLD_INK, true)
	var close := _button(frame, Rect2(920, 18, 72, 68), "×", func() -> void: close_requested.emit())
	close.name = "CloseStage6"
	var head := _label(frame, _subtitle(), Rect2(34, 94, 950, 62), 24, Type.SECONDARY)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scroll = ScrollContainer.new()
	_scroll.name = "Stage6Scroll"
	_scroll.position = Vector2(22, 166)
	_scroll.size = Vector2(980, 1418)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.clip_contents = true
	frame.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.name = "Stage6Content"
	_content.custom_minimum_size.x = 940
	_content.add_theme_constant_override("separation", 14)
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
		&"achievements": return "CONQUISTAS"
		&"objectives": return "OBJETIVOS DE LONGO PRAZO"
		&"collections": return "COLEÇÕES"
		&"history": return "HISTÓRICO DE BATALHAS"
	return "PROGRESSO"

func _subtitle() -> String:
	match mode:
		&"achievements": return "Marcos permanentes • progresso real desta versão"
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
	_add_note("Concluídas: %d de %d • os saves antigos não recebem progresso histórico estimado." % [int(overview.get("completed", 0)), int(overview.get("available", 0))])
	var category := _option("Categoria", ["Todas", "campaign", "combat", "heroes", "equipment", "forge", "affinity", "collection"])
	var selected := StringName(_filters.get("category", &""))
	var categories := ["", "campaign", "combat", "heroes", "equipment", "forge", "affinity", "collection"]
	var current_index := maxi(0, categories.find(String(selected)))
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
	var card := _card(_content, Vector2(0, 0))
	var done := bool(row.get("complete", false))
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	card.add_child(heading)
	var icon := _label(heading, "◆", Vector2(40, 40), 30, Type.GOLD_INK)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _label(heading, str(row.get("title", "Marco")), Vector2(0, 38), 29, Type.GOLD_INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if done:
		var status := _label(heading, "CONCLUÍDO", Vector2(155, 38), 20, Color("#a8d6a5"))
		status.autowrap_mode = TextServer.AUTOWRAP_OFF
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status.size_flags_horizontal = Control.SIZE_SHRINK_END
	var desc := _label(card, str(row.get("description", "")), Vector2(0, 52), 22, Design.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var requirements: Dictionary = row.get("requirements", {})
	var progress: Dictionary = row.get("progress", {})
	if requirements.is_empty():
		_label(card, "Progresso oculto até descobrir este marco.", Vector2(0, 35), 20, Type.SECONDARY)
	else:
		for metric in requirements:
			var goal := maxi(1, int(requirements[metric]))
			var value := int(progress.get(metric, 0))
			_label(card, "%s   %d / %d%s" % [String(metric).replace("_", " ").capitalize(), value, goal, "  ·  CONCLUÍDO" if done else ""], Vector2(0, 38), 22, Design.TEXT)
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 22
			bar.max_value = goal
			bar.value = value
			bar.add_theme_stylebox_override("background", Design.surface(Design.BACKGROUND, Design.BORDER))
			bar.add_theme_stylebox_override("fill", Design.surface(Color("#539d82"), Color("#85d3a2")))
			card.add_child(bar)
		var next: Dictionary = row.get("next_milestone", {})
		if not done and not next.is_empty():
			var tier := int(row.get("milestone", -1)) + 2
			_label(card, "Próximo marco %d de %d" % [tier, int(row.get("milestone_count", 1))], Vector2(0, 30), 19, Type.SECONDARY)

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
	var card := _card(_content, Vector2(0, 102))
	var title := _label(card, str(entry.get("display_name", entry.get("name", "Desconhecido"))), Rect2(), 27, Type.GOLD_INK if found else Type.SECONDARY)
	title.custom_minimum_size.y = 38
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
	_add_filter_option(row, "Dificuldade", "difficulty", ["Todas", "normal", "hard", "extreme"], ["", "normal", "hard", "extreme"])
	_add_filter_option(row, "Resultado", "result", ["Todos", "victory", "defeat", "abandoned"], ["", "victory", "defeat", "abandoned"])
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
	option.custom_minimum_size = Vector2(160, 54)
	return option

func _add_note(text: String) -> void:
	var card := _card(_content, Vector2(0, 76))
	var label := _label(card, text, Rect2(), 22, Type.SECONDARY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _section(title: String) -> VBoxContainer:
	var panel := _card(_report_detail if mode == &"history" and is_instance_valid(_report_detail) else _content, Vector2(0, 60))
	var label := _label(panel, title, Rect2(), 26, Type.GOLD_INK)
	label.custom_minimum_size.y = 38
	return panel

func _card(parent: Control, minimum: Vector2) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = minimum
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", Emerald.glass_style("panel"))
	parent.add_child(frame)
	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 18)
	margins.add_theme_constant_override("margin_right", 18)
	margins.add_theme_constant_override("margin_top", 12)
	margins.add_theme_constant_override("margin_bottom", 12)
	frame.add_child(margins)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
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
	Emerald.glass_button(button)
	button.add_theme_font_override("font", Type.FONT_TITLE)
	button.add_theme_font_size_override("font_size", 24)
	if rect.size != Vector2.ZERO:
		button.position = rect.position
		button.size = rect.size
	else:
		button.custom_minimum_size.y = 58
	parent.add_child(button)
	button.pressed.connect(callback)
	return button
