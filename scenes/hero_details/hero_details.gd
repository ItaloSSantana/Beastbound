@tool
extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")
const CombatAttributes = preload("res://scripts/combat/combat_attributes.gd")

@export_enum("Recolhido", "Ofensivo", "Defensivo", "Elemental", "Todos", "Composição") var estado: int = 0:
	set(value):
		estado = value
		if is_inside_tree():
			call_deferred("_build")

const GOLD := Design.MODAL_GOLD
const TEXT := Design.TEXT
const MUTED := Design.MUTED
const PANEL := preload("res://inventory_ui/Components/beastbound/inventory/panel_expanded.svg")
const SMALL := preload("res://ui/heroes_small_panel.svg")
const EXO := Type.FONT_TITLE
const NUNITO := Type.FONT_BODY
var expanded_categories: Dictionary = {}
var interactive_mode := false
var popup_open := false
var saved_scroll := 0
var scroll_view: ScrollContainer
const TRANSITION_TIME := Design.MODAL_TRANSITION
const CATEGORY_TIME := Design.STANDARD_TRANSITION
const PRESS_TIME := Design.PRESS_DURATION
const RELEASE_TIME := Design.RELEASE_DURATION
const START_SCALE := Design.MODAL_START_SCALE
var veil_node: ColorRect
var panel_node: Control
var popup_scrim: ColorRect
var popup_panel: Control
var modal_tween: Tween
var popup_tween: Tween
var category_nodes: Dictionary = {}
var category_tweens: Dictionary = {}
var press_tweens: Dictionary = {}
var closing := false
var selected_profile: HeroProfile
var bonds_expanded := false
var _build_presets_overlay: Control
const BondCatalog = preload("res://scripts/heroes/bond_catalog.gd")
const STAT_KEYS := [
	["physical", "magic", "speed", "crit", "crit_damage", "physical_pen", "magic_pen", "accuracy"],
	["hp", "armor", "magic_defense", "block", "block_efficiency", "dodge", "reduction"],
	[],
	["element_multiplier", "element_pen", "effect_chance", "effect_duration", "effect_power"],
	["movement", "cooldown", "regen", "lifesteal", "healing_done", "healing_received", "energy"],
	["resist_stun", "resist_freeze", "resist_silence", "resist_slow", "resist_bleed", "resist_burn", "resist_root", "resist_blind", "resist_curse"],
]
const PERCENT_STATS := ["crit", "crit_damage", "physical_pen", "magic_pen", "accuracy", "block", "block_efficiency", "dodge", "reduction", "element_multiplier", "element_pen", "effect_chance", "effect_duration", "effect_power", "movement", "cooldown", "lifesteal", "healing_done", "healing_received"]
const ELEMENT_KEYS := ["fire", "ice", "lightning", "nature", "poison", "light", "dark"]
const CATEGORIES := [
	["Atributos ofensivos", "icons/heroes_attack.svg", [["Dano físico", "240"], ["Dano mágico", "48"], ["Velocidade de ataque", "1,25 / s"], ["Chance crítica", "18%"], ["Dano crítico", "165%"], ["Penetração física", "12%"], ["Penetração mágica", "6%"], ["Precisão", "94%"]]],
	["Atributos defensivos", "icons/heroes_defense.svg", [["Vida máxima", "960"], ["Armadura", "118"], ["Defesa mágica", "64"], ["Chance de bloqueio", "14%"], ["Eficiência de bloqueio", "32%"], ["Esquiva", "8%"], ["Redução de dano", "9%"]]],
	["Atributos elementais", "hero_details_assets/hero_details/icons/elemental.svg", [["Elemento", "Dano     Resistência"], ["Fogo", "32       +18%"], ["Gelo", "8        −8%"], ["Elétrico", "12       0%"], ["Natureza", "16       +12%"], ["Veneno", "4        +6%"], ["Luz", "0        0%"], ["Sombrio", "6        −5%"]]],
	["Modificadores elementais", "hero_details_assets/hero_details/icons/modifiers.svg", [["Multiplicador de dano elemental", "115%"], ["Penetração elemental", "7%"], ["Chance de aplicar efeitos", "16%"], ["Duração de efeitos", "+12%"], ["Potência de efeitos", "+8%"]]],
	["Utilidade e recuperação", "hero_details_assets/hero_details/icons/recovery.svg", [["Velocidade de movimento", "110%"], ["Redução de cooldown", "10%"], ["Regeneração de vida", "12 / s"], ["Roubo de vida", "4%"], ["Eficiência de cura realizada", "102%"], ["Eficiência de cura recebida", "108%"], ["Geração de energia", "9 / s"]]],
	["Resistências a efeitos negativos", "hero_details_assets/hero_details/icons/resistances.svg", [["Resistência a atordoamento", "12%"], ["Resistência a congelamento", "8%"], ["Resistência a silêncio", "0%"], ["Resistência a lentidão", "16%"], ["Resistência a sangramento", "6%"], ["Resistência a queimadura", "18%"], ["Resistência a enraizamento", "10%"], ["Resistência a cegueira", "4%"], ["Resistência a maldição", "0%"]]],
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not Engine.is_editor_hint() and name == "HeroDetailsModal":
		interactive_mode = true
		for index in CATEGORIES.size():
			expanded_categories[index] = false
	_build()
	if interactive_mode:
		_animate_modal_open()

func _build() -> void:
	category_nodes.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.08, 0.08, 0.85)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	veil_node = veil
	var panel := _texture(self, PANEL, Rect2(32, 95, 1016, 1730))
	panel.self_modulate.a = 0.0
	var panel_surface := Design.backdrop(panel)
	panel_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	panel_node = panel
	_label(panel, "HERÓIS / FICHA DO PERSONAGEM", Rect2(115, 25, 700, 30), 23, GOLD, NUNITO)
	RoyalArt.adapted_heading(panel, "DETALHES DO HERÓI", Rect2(115, 54, 740, 62), null, 42)
	_icon(panel, "icons/heroes_details.svg", Rect2(32, 35, 65, 65))
	_close_icon(panel, Rect2(918, 29, 62, 62))
	_button(panel, Rect2(910, 22, 75, 80), "CloseX", _close_modal)
	var scroll := ScrollContainer.new()
	scroll.name = "DetailsScroll"
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	scroll_view = scroll
	scroll.position = Vector2(32, 138)
	scroll.size = Vector2(952, 1410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	if interactive_mode:
		var scroll_bar := scroll.get_v_scroll_bar()
		scroll_bar.mouse_entered.connect(_scroll_feedback.bind(scroll_bar, true))
		scroll_bar.mouse_exited.connect(_scroll_feedback.bind(scroll_bar, false))
	if interactive_mode:
		scroll.set_deferred("scroll_vertical", saved_scroll)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 925
	stack.add_theme_constant_override("separation", 12)
	scroll.add_child(stack)
	var profile := _block(stack, Vector2(925, 181))
	var scenery := _texture(profile, ScreenBackdrop.SANCTUARY, Rect2(2, 2, 921, 177))
	scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scenery.modulate = Color(0.38, 0.54, 0.45, 0.75)
	var selected: HeroProfile
	if not Engine.is_editor_hint():
		var roster := get_node_or_null("/root/HeroRoster")
		if roster != null:
			selected = roster.call("get_profile", roster.call("get_selected_hero_id")) as HeroProfile
	selected_profile = selected
	var actual_stats: Dictionary = selected.effective_attributes() if selected != null else {}
	var selected_id := selected.id if selected != null else HeroVisuals.MAERON_ID
	var portrait := _texture(profile, HeroVisuals.portrait(selected_id), Rect2(20, 20, 138, 138))
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_label(profile, selected.display_name.to_upper() if selected != null else "MAERON", Rect2(180, 32, 340, 65), 57, GOLD, EXO)
	_label(profile, "%s  ◆  Nível %d" % [selected.hero_class, selected.level] if selected != null else "Cavaleiro  ◆  Nível 12", Rect2(180, 100, 420, 40), 29, TEXT, NUNITO)
	_label(profile, "PODER DE COMBATE\n%s" % str(CombatAttributes.combat_power(actual_stats)) if selected != null else "PODER DE COMBATE\n1.480", Rect2(620, 38, 270, 90), 26, GOLD, EXO)
	if interactive_mode and selected != null:
		var presets_button := Button.new()
		presets_button.name = "OpenBuildPresets"
		presets_button.text = "PRESETS DE BUILD"
		presets_button.position = Vector2(620, 134)
		presets_button.size = Vector2(270, 38)
		presets_button.focus_mode = Control.FOCUS_NONE
		RoyalArt.adapted_button(presets_button)
		presets_button.add_theme_font_override("font", Type.FONT_SMALL)
		presets_button.add_theme_font_size_override("font_size", 18)
		presets_button.pressed.connect(_open_build_presets)
		profile.add_child(presets_button)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	stack.add_child(stats)
	for item in [["VIDA MÁXIMA", str(roundi(actual_stats.get("hp", 960.0))), "icons/heroes_hp.svg"], ["ATAQUE", str(roundi(float(actual_stats.get("physical", 130.0)) + float(actual_stats.get("magic", 0.0)))), "icons/heroes_attack.svg"], ["DEFESA", str(roundi(actual_stats.get("armor", 48.0))), "icons/heroes_defense.svg"]]:
		var block := _block(stats, Vector2(300, 103))
		_icon(block, item[2], Rect2(16, 29, 45, 45))
		_label(block, item[0], Rect2(72, 15, 220, 30), 23, MUTED, NUNITO)
		_label(block, item[1], Rect2(72, 48, 210, 48), 41, TEXT, EXO)
	var heading := _block(stack, Vector2(925, 54), false)
	_label(heading, "ATRIBUTOS", Rect2(0, 0, 310, 50), 30, GOLD, EXO)
	_label(heading, "Toque para expandir", Rect2(615, 0, 310, 50), 23, MUTED, NUNITO)
	for index in CATEGORIES.size():
		var category: Array = CATEGORIES[index]
		var expanded: bool = bool(expanded_categories.get(index, false)) if interactive_mode else estado == 4 or (estado == 5 and index == 0) or (estado >= 1 and estado <= 3 and index == estado - 1)
		var height := 88
		var row_count: int = category[2].size() if expanded else 0
		var section := _block(stack, Vector2(925, height + row_count * 53))
		section.clip_contents = interactive_mode
		var backdrop := section.get_child(0) as Control
		section.resized.connect(func() -> void: backdrop.size = section.size)
		_icon(section, category[1], Rect2(18, 12, 62, 62))
		var category_label := _label(section, category[0], Rect2(95, 12, 730, 64), 34, GOLD if expanded else TEXT, EXO)
		var indicator := _icon(section, "hero_details_assets/hero_details/icons/collapse.svg" if expanded or interactive_mode else "hero_details_assets/hero_details/icons/expand.svg", Rect2(850, 23, 40, 40))
		indicator.pivot_offset = indicator.size * 0.5
		indicator.rotation = PI if interactive_mode and not expanded else 0.0
		category_nodes[index] = {"section": section, "indicator": indicator, "label": category_label, "height": height, "full_height": height + category[2].size() * 53}
		_button(section, Rect2(0, 0, 925, height), "Category%d" % index, _toggle_category.bind(index))
		if expanded or interactive_mode:
			for row_index in category[2].size():
				var row: Array = category[2][row_index].duplicate()
				if selected != null:
					if index == 2 and row_index > 0:
						var element: String = ELEMENT_KEYS[row_index - 1]
						row[1] = "%s     %s%%" % [_stat_number(actual_stats.get("damage_" + element, 0.0)), _stat_number(float(actual_stats.get("resist_" + element, 0.0)) * 100.0)]
					elif index != 2:
						var key: String = STAT_KEYS[index][row_index]
						var percent := key in PERCENT_STATS or key.begins_with("resist_")
						row[1] = _stat_number(float(actual_stats.get(key, 0.0)) * (100.0 if percent else 1.0)) + ("%" if percent else (" / s" if key in ["speed", "regen", "energy"] else ""))
				if index == 2:
					var parts := String(row[1]).split(" ", false)
					if row_index > 0:
						var element_files := ["fire", "ice", "lightning", "nature", "poison", "light", "dark"]
						_icon(section, "hero_details_assets/hero_details/elements/" + element_files[row_index - 1] + ".svg", Rect2(30, height + row_index * 53 + 8, 36, 36))
					_label(section, row[0], Rect2(75 if row_index > 0 else 30, height + row_index * 53, 460, 50), 26, TEXT, NUNITO)
					var damage := _label(section, parts[0], Rect2(530, height + row_index * 53, 150, 50), 26, GOLD, EXO)
					damage.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
					var resist := _label(section, parts[1] if parts.size() > 1 else "", Rect2(700, height + row_index * 53, 190, 50), 26, GOLD, EXO)
					resist.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				else:
					_label(section, row[0], Rect2(30, height + row_index * 53, 650, 50), 29, TEXT, NUNITO)
					var value := _label(section, row[1], Rect2(670, height + row_index * 53, 220, 50), 31, GOLD, EXO)
					value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
					if index == 0 and row_index == 0:
						_button(section, Rect2(0, height, 925, 53), "AttributeBreakdown", _open_popup)
	if interactive_mode and selected != null:
		_build_bonds_section(stack, selected)
	var close := _block(panel, Vector2(950, 80), false)
	close.position = Vector2(33, 1600)
	var footer_surface := Design.backdrop(close)
	footer_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("button", true))
	var close_label := _label(close, "FECHAR", Rect2(0, 0, 950, 80), 32, Design.TEXT, NUNITO)
	close_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(close, Rect2(0, 0, 950, 80), "CloseFooter", _close_modal)
	if popup_open or (not interactive_mode and estado == 5):
		_create_popup()

func _create_popup() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.08, 0.08, 0.8)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)
	popup_scrim = scrim
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	var popup := _texture(self, PANEL, Rect2(97, 580, 886, 760))
	popup.self_modulate.a = 0.0
	var popup_surface := Design.backdrop(popup)
	popup_surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	popup_panel = popup
	_label(popup, "COMPOSIÇÃO DE ATRIBUTO", Rect2(40, 30, 740, 40), 24, GOLD, NUNITO)
	_label(popup, "Dano físico", Rect2(40, 74, 700, 60), 48, TEXT, EXO)
	_close_icon(popup, Rect2(790, 29, 62, 62))
	_label(popup, "Impacto dos ataques físicos do herói antes das defesas do alvo.", Rect2(40, 150, 800, 80), 29, MUTED, NUNITO)
	var breakdown := [["Valor base", "150"], ["Bônus de equipamentos", "+50"], ["Bônus de habilidades", "+25"], ["Bônus de afinidade", "+10"], ["Bônus temporários", "+5"], ["Valor total", "240"]]
	if selected_profile != null:
		var values := selected_profile.attribute_breakdown("physical")
		breakdown = [["Valor base", _stat_number(values["base"])], ["Crescimento por nível", _stat_number(values["growth"])], ["Bônus de equipamentos", _stat_number(values["equipment"])], ["Bônus de habilidades", _stat_number(values["skills"])], ["Bônus de afinidade", _stat_number(values["affinity"])], ["Bônus temporários", _stat_number(values["temporary"])], ["Valor total", _stat_number(values["total"])]]
	for index in breakdown.size():
		var spacing := 55 if selected_profile != null else 63
		_label(popup, breakdown[index][0], Rect2(45, 250 + index * spacing, 580, 50), 29, TEXT, NUNITO)
		var value := _label(popup, breakdown[index][1], Rect2(650, 250 + index * spacing, 180, 50), 31, GOLD, EXO)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var done := _label(popup, "FECHAR", Rect2(40, 660, 806, 65), 32, GOLD, NUNITO)
	done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(popup, Rect2(780, 20, 80, 80), "PopupCloseX", _close_popup)
	_button(popup, Rect2(40, 660, 806, 65), "PopupClose", _close_popup)

func _open_build_presets() -> void:
	if not interactive_mode or selected_profile == null or is_instance_valid(_build_presets_overlay):
		return
	var packed := load("res://scenes/hero_details/BuildPresets.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível abrir os presets de build.")
		return
	_build_presets_overlay = packed.instantiate() as Control
	_build_presets_overlay.name = "HeroBuildPresets"
	_build_presets_overlay.z_index = 140
	_build_presets_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_presets_overlay.call("setup", selected_profile.id)
	add_child(_build_presets_overlay)

func _stat_number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else ("%.2f" % value).replace(".", ",")

func _close_icon(parent: Control, rect: Rect2) -> void:
	var frame := Panel.new()
	frame.position = rect.position
	frame.size = rect.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("523c5c")
	style.border_color = Color("80638a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	frame.add_theme_stylebox_override("panel", style)
	parent.add_child(frame)
	var cross := _label(frame, "×", Rect2(Vector2.ZERO, rect.size), 39, TEXT, NUNITO)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	RoyalArt.adapted_close_art(frame)

func _button(parent: Node, rect: Rect2, button_name: String, callback: Callable) -> void:
	var button := Button.new()
	button.name = button_name
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	var feedback := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.91, 0.74, 0.12)
	style.set_corner_radius_all(12 if button_name.begins_with("Category") else 5)
	feedback.add_theme_stylebox_override("panel", style)
	feedback.modulate.a = 0.0
	feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := 7.0 if button_name.begins_with("Category") else 3.0
	feedback.offset_left = inset
	feedback.offset_top = inset
	feedback.offset_right = -inset
	feedback.offset_bottom = -inset
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(feedback)
	button.button_down.connect(_press_feedback.bind(feedback, true))
	button.button_up.connect(_press_feedback.bind(feedback, false))
	button.pressed.connect(callback)
	parent.add_child(button)

func _press_feedback(target: Control, pressed: bool) -> void:
	if not interactive_mode or not is_instance_valid(target):
		return
	var old: Tween = press_tweens.get(target)
	if old != null and old.is_valid():
		old.kill()
	var tween := create_tween().bind_node(target)
	press_tweens[target] = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "modulate:a", 1.0 if pressed else 0.0, PRESS_TIME if pressed else RELEASE_TIME)

func _scroll_feedback(bar: VScrollBar, active: bool) -> void:
	var old: Tween = press_tweens.get(bar)
	if old != null and old.is_valid():
		old.kill()
	var tween := create_tween().bind_node(bar)
	press_tweens[bar] = tween
	tween.tween_property(bar, "modulate", Color(1.1, 1.1, 1.1, 1.0) if active else Color.WHITE, RELEASE_TIME)

func _toggle_category(index: int) -> void:
	if closing or not category_nodes.has(index):
		return
	interactive_mode = true
	var expanded := not bool(expanded_categories.get(index, false))
	expanded_categories[index] = expanded
	var nodes: Dictionary = category_nodes[index]
	var section := nodes["section"] as Control
	var indicator := nodes["indicator"] as Control
	var category_label := nodes["label"] as Label
	category_label.add_theme_color_override("font_color", GOLD if expanded else TEXT)
	var old: Tween = category_tweens.get(index)
	if old != null and old.is_valid():
		old.kill()
	var tween := create_tween().bind_node(section).set_parallel(true)
	category_tweens[index] = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(section, "custom_minimum_size:y", float(nodes["full_height"] if expanded else nodes["height"]), CATEGORY_TIME)
	tween.tween_property(indicator, "rotation", 0.0 if expanded else PI, CATEGORY_TIME)

func _open_popup() -> void:
	if closing or popup_open:
		return
	interactive_mode = true
	if popup_tween != null and popup_tween.is_valid():
		popup_tween.kill()
	if is_instance_valid(popup_panel):
		_remove_popup()
	popup_open = true
	_create_popup()
	popup_panel.pivot_offset = popup_panel.size * 0.5
	popup_panel.scale = START_SCALE
	popup_panel.modulate.a = 0.0
	popup_scrim.modulate.a = 0.0
	popup_tween = create_tween().set_parallel(true)
	popup_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	popup_tween.tween_property(popup_panel, "scale", Vector2.ONE, TRANSITION_TIME)
	popup_tween.tween_property(popup_panel, "modulate:a", 1.0, TRANSITION_TIME)
	popup_tween.tween_property(popup_scrim, "modulate:a", 1.0, TRANSITION_TIME)

func _close_popup() -> void:
	if not popup_open or not is_instance_valid(popup_panel):
		return
	popup_open = false
	if popup_tween != null and popup_tween.is_valid():
		popup_tween.kill()
	popup_tween = create_tween().set_parallel(true)
	popup_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	popup_tween.tween_property(popup_panel, "scale", START_SCALE, TRANSITION_TIME)
	popup_tween.tween_property(popup_panel, "modulate:a", 0.0, TRANSITION_TIME)
	popup_tween.tween_property(popup_scrim, "modulate:a", 0.0, TRANSITION_TIME)
	popup_tween.chain().tween_callback(_remove_popup)

func _remove_popup() -> void:
	if is_instance_valid(popup_panel):
		popup_panel.queue_free()
	if is_instance_valid(popup_scrim):
		popup_scrim.queue_free()
	popup_panel = null
	popup_scrim = null

func _animate_modal_open() -> void:
	panel_node.pivot_offset = panel_node.size * 0.5
	panel_node.scale = START_SCALE
	panel_node.modulate.a = 0.0
	veil_node.modulate.a = 0.0
	modal_tween = create_tween().set_parallel(true)
	modal_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	modal_tween.tween_property(panel_node, "scale", Vector2.ONE, TRANSITION_TIME)
	modal_tween.tween_property(panel_node, "modulate:a", 1.0, TRANSITION_TIME)
	modal_tween.tween_property(veil_node, "modulate:a", 1.0, TRANSITION_TIME)

func _close_modal() -> void:
	if closing:
		return
	closing = true
	if modal_tween != null and modal_tween.is_valid():
		modal_tween.kill()
	modal_tween = create_tween().set_parallel(true)
	modal_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	modal_tween.tween_property(panel_node, "scale", START_SCALE, TRANSITION_TIME)
	modal_tween.tween_property(panel_node, "modulate:a", 0.0, TRANSITION_TIME)
	modal_tween.tween_property(veil_node, "modulate:a", 0.0, TRANSITION_TIME)
	modal_tween.chain().tween_callback(queue_free)

func _block(parent: Node, dimensions: Vector2, background: bool = true) -> Control:
	var block := Control.new()
	block.custom_minimum_size = dimensions
	block.size = dimensions
	parent.add_child(block)
	if background:
		var surface := Design.backdrop(block)
		surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
	return block

func _texture(parent: Node, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture = texture
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _icon(parent: Node, path: String, rect: Rect2) -> TextureRect:
	var resource_path := "res://" + path
	var icon: Texture2D
	if path.begins_with("hero_details_assets/"):
		var data := FileAccess.get_file_as_string(resource_path)
		var svg := Image.new()
		if svg.load_svg_from_string(data, 2.0) == OK:
			icon = ImageTexture.create_from_image(svg)
	else:
		icon = load(resource_path) as Texture2D
	return _texture(parent, icon, rect)

func _label(parent: Node, value: String, rect: Rect2, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _build_bonds_section(stack: VBoxContainer, selected: HeroProfile) -> void:
	var manager := get_node_or_null("/root/BondManager")
	var roster := get_node_or_null("/root/HeroRoster")
	if manager == null or roster == null:
		return
	var heading := _block(stack, Vector2(925, 88))
	heading.name = "BondHeading"
	_label(heading, "VÍNCULOS · BEASTBOND", Rect2(24, 0, 720, 88), 32, GOLD, EXO)
	var arrow := _label(heading, "−" if bonds_expanded else "+", Rect2(835, 0, 70, 88), 42, GOLD, EXO)
	var rows := VBoxContainer.new()
	rows.name = "BondRows"
	rows.add_theme_constant_override("separation", 12)
	stack.add_child(rows)
	rows.visible = bonds_expanded
	_button(heading, Rect2(0, 0, 925, 88), "ToggleBonds", func() -> void:
		bonds_expanded = not bonds_expanded
		rows.visible = bonds_expanded
		arrow.text = "−" if bonds_expanded else "+"
	)
	for raw_id in BondCatalog.HERO_IDS:
		var partner_id := StringName(raw_id)
		if partner_id == selected.id:
			continue
		var partner := roster.call("get_profile", partner_id) as HeroProfile
		if partner == null:
			continue
		var bond: Dictionary = manager.call("describe", selected.id, partner_id)
		var card := _block(rows, Vector2(925, 222))
		var portrait := _texture(card, HeroVisuals.portrait(partner_id), Rect2(16, 16, 104, 104))
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_label(card, partner.display_name, Rect2(140, 12, 565, 42), 34, TEXT, EXO)
		_label(card, str(bond["name"]), Rect2(140, 54, 560, 40), 28, GOLD, NUNITO)
		_label(card, "Nv. %d/5" % int(bond["level"]), Rect2(735, 14, 174, 42), 31, GOLD, EXO)
		var description := _label(card, "%s: +%s%% (máx. %s%%)" % [bond["description"], _stat_number(float(bond["power"]) * 100.0), _stat_number(float(bond["max"]) * 100.0)], Rect2(140, 94, 755, 78), 24, MUTED, NUNITO)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var level: int = bond["level"]
		var xp: int = bond["xp"]
		var floor_xp: int = BondCatalog.THRESHOLDS[level - 1]
		var ceiling: int = bond["next_xp"]
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.position = Vector2(24, 178)
		bar.size = Vector2(580, 22)
		bar.max_value = maxi(1, ceiling - floor_xp)
		bar.value = bar.max_value if level == 5 else xp - floor_xp
		bar.add_theme_stylebox_override("background", Design.surface(Design.BACKGROUND, Design.BORDER))
		bar.add_theme_stylebox_override("fill", Design.surface(Color("#65b88a"), Color("#a9d9ad")))
		card.add_child(bar)
		_label(card, "MÁXIMO" if level == 5 else "%d / %d XP" % [xp, ceiling], Rect2(620, 165, 280, 48), 24, MUTED, NUNITO)
