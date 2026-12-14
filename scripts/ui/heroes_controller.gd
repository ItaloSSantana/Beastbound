extends Node

const ModernDesign = preload("res://scripts/ui/modern_design.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const EmeraldHeroes = preload("res://scripts/ui/emerald_heroes_skin.gd")

@export_enum("Dados reais", "Oito slots vazios", "Raridades", "Aprimorados e bloqueados", "Arma de duas mãos") var equipment_preview: int = 0
@export_range(1, 15) var equipment_preview_enhancement: int = 15

const HERO_IDS: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const PORTRAIT_NAMES := {
	&"tigran": "Retrato_Tigran",
	&"fyra": "Retrato_Fyra",
	&"luma": "Retrato_Luma",
	&"brutus": "Retrato_Brutus",
	&"niko": "Retrato_Niko",
}
const SELECTED_FRAME = preload("res://ui/heroes_portrait_selected.svg")
const AVAILABLE_FRAME = preload("res://ui/heroes_portrait_available.svg")
const LOCKED_FRAME = preload("res://ui/heroes_portrait_locked.svg")
const LOCKED_PLACEHOLDER_MODULATE := Color(1.0, 1.0, 1.0, 0.45)
const ACTION_ACTIVE = preload("res://ui/heroes_action_active.svg")
const ACTION_ADD = preload("res://ui/heroes_action_add.svg")
const CHECK_ICON = preload("res://icons/heroes_check.svg")
const PLUS_ICON = preload("res://icons/heroes_plus.svg")
const TEAM_SLOT_PATHS: Array[NodePath] = [
	NodePath("../Conteudo/HeroScroll/ScrollContent/Minha_Equipe/Equipe_Tigran"),
	NodePath("../Conteudo/HeroScroll/ScrollContent/Minha_Equipe/Equipe_Fyra"),
]

const HP_BAR_MAX := 1200.0
const ATTACK_BAR_MAX := 150.0
const DEFENSE_BAR_MAX := 70.0
const ADD_COLOR := Color(1.0, 0.88, 0.67, 1.0)
const FULL_COLOR := Color(0.63, 0.60, 0.69, 1.0)
const ACTIVE_COLOR := Color(0.78, 0.93, 0.74, 1.0)
const SCROLL_TRACK_TEXTURE = preload("res://inventory_ui/Components/beastbound/scrollbars/track.svg")
const SCROLL_THUMB_TEXTURE = preload("res://inventory_ui/Components/beastbound/scrollbars/thumb.svg")
const EMPTY_SLOT_TEXTURE = preload("res://equipment_ui_assets/equipment/slot_unequipped.svg")
const EQUIPMENT_SLOT_ICONS := {
	"Capacete": "res://inventory_ui/Components/beastbound/equipment/icons/helmet.svg",
	"Calça": "res://inventory_ui/Components/beastbound/equipment/icons/pants.svg",
	"Anel": "res://inventory_ui/Components/beastbound/equipment/icons/ring.svg",
	"Armadura": "res://inventory_ui/Components/beastbound/equipment/icons/armor.svg",
	"Bota": "res://inventory_ui/Components/beastbound/equipment/icons/boots.svg",
	"Amuleto": "res://inventory_ui/Components/beastbound/equipment/icons/amulet.svg",
	"Arma principal": "res://inventory_ui/Components/beastbound/item_system/icons/sword.svg",
	"Mão secundária": "res://inventory_ui/Components/beastbound/item_system/icons/shield.svg",
}
const SCROLL_TOP := 309.5
const SCROLL_VIEW_HEIGHT := 1257.0
const SCROLL_CONTENT_HEIGHT := 1231.6
const PANEL_WIDTH := 1004.4
const NUNITO_BOLD = ModernDesign.FONT_BODY
const NUNITO_EXTRA_BOLD = ModernDesign.FONT_EMPHASIS
const EXO_VARIABLE = ModernDesign.FONT_DISPLAY

var _roster: Node
var _viewed_hero_id: StringName = &""
var _portrait_nodes: Dictionary = {}
var _pressed_targets: Dictionary = {}
var _action_button: Control
var _action_background: TextureRect
var _action_icon: TextureRect
var _action_label: Label
var _scroll_container: ScrollContainer
var _scroll_thumb: TextureRect
var _scroll_track: TextureRect
var _scroll_drag_id := ""
var _scroll_drag_y := 0.0
var _scroll_drag_origin := 0.0
var _pointer_dragged := false
var _team_manage_button: Control
var _press_feedback: Node
var _selection_tweens: Dictionary = {}
var _bond_screen: Control
var _bond_return_scroll := 0
var _emerald_enabled := false
var _emerald_summary: Control
var _emerald_count: Label
var _emerald_bond_name: Label
var _emerald_bond_detail: Label
var _emerald_members: Array[Control] = []
var _emerald_manage: Button
var _emerald_action: Button
var _emerald_managing := false
var _emerald_portraits: Dictionary = {}
var _emerald_bond_progress: ProgressBar
const BondScreen = preload("res://scripts/ui/beastbond_view.gd")

func _ready() -> void:
	_roster = get_node("/root/HeroRoster")
	_viewed_hero_id = StringName(_roster.call("get_selected_hero_id"))
	_emerald_enabled = get_parent().has_meta("emerald_shared_header")
	_build_scroll_layout()
	_press_feedback = preload("res://scripts/ui/press_feedback.gd").new()
	add_child(_press_feedback)
	get_tree().root.focus_exited.connect(_cancel_hero_presses)
	tree_exiting.connect(_cancel_hero_presses)
	_action_button = get_node("../Conteudo/HeroScroll/ScrollContent/Atributos/Na_Equipe") as Control
	_action_background = _action_button.get_node("heroes_action_active") as TextureRect
	_action_icon = _action_button.get_node("heroes_check") as TextureRect
	_action_label = _action_button.get_node("Na_equipe") as Label

	for hero_id in HERO_IDS:
		var portrait_name: String = PORTRAIT_NAMES[hero_id]
		_portrait_nodes[hero_id] = get_node("../Conteudo/Escolha_Seu_Heroi/%s" % portrait_name) as Control

	_roster.selected_hero_changed.connect(_on_selected_hero_changed)
	_roster.team_changed.connect(_on_team_changed)
	_roster.hero_progress_changed.connect(_on_modern_hero_progress_changed)
	get_node("/root/RewardManager").equipment_changed.connect(_on_equipment_changed)
	_scroll_container.get_v_scroll_bar().value_changed.connect(_update_scroll_thumb)
	_scroll_container.resized.connect(_update_scroll_thumb)
	if _emerald_enabled:
		_build_emerald_summary()
		get_node("/root/BondManager").connect("bond_changed", _on_emerald_bond_changed)
	_refresh_all()
	_update_scroll_thumb()

func _build_scroll_layout() -> void:
	var content := get_node("../Conteudo") as Control
	_scroll_container = ScrollContainer.new()
	_scroll_container.name = "HeroScroll"
	_scroll_container.position = Vector2(0.0, SCROLL_TOP)
	_scroll_container.size = Vector2(1080.0, SCROLL_VIEW_HEIGHT)
	_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll_container.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(_scroll_container)
	var scroll_content := Control.new()
	scroll_content.name = "ScrollContent"
	scroll_content.custom_minimum_size = Vector2(1080.0, SCROLL_CONTENT_HEIGHT)
	scroll_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll_container.add_child(scroll_content)
	for node_name in ["Destaque", "Atributos", "Minha_Equipe"]:
		var section := content.get_node(node_name) as Control
		content.remove_child(section)
		scroll_content.add_child(section)
		section.position = Vector2(37.8, 0.0)
		section.size.x = PANEL_WIDTH
	content.move_child(_scroll_container, content.get_node("Titulo").get_index() + 1)
	var focus := scroll_content.get_node("Destaque") as Control
	focus.position = Vector2(37.8, 0.0)
	focus.size = Vector2(PANEL_WIDTH, 893.0)
	_resize_texture(focus.get_node("heroes_focus_panel") as TextureRect, focus.size)
	var sanctuary := focus.get_node("Santuario") as Control
	sanctuary.position = Vector2(8.0, 100.0)
	sanctuary.size = Vector2(964.0, 562.0)
	for child_name in ["heroes_sanctuary", "heroes_sanctuary_trim"]:
		_resize_texture(sanctuary.get_node(child_name) as TextureRect, sanctuary.size)
	var selection_chip := sanctuary.get_node("Selecionado") as Control
	selection_chip.position = Vector2(340.0, 20.0)
	var hero_sprite := sanctuary.get_node("placeholder_tigran") as TextureRect
	hero_sprite.position = Vector2(305.0, 90.0)
	hero_sprite.size = Vector2(354.0, 354.0)
	var shadow := sanctuary.get_node("sprite_shadow") as TextureRect
	shadow.position = Vector2(293.0, 430.0)
	shadow.size = Vector2(378.0, 95.0)
	var identity := focus.get_node("Identidade") as Control
	identity.position = Vector2(8.0, 662.0)
	identity.size = Vector2(964.0, 225.0)
	var name_label := identity.get_node("Tigran") as Label
	name_label.position = Vector2(0.0, 0.0)
	name_label.size = Vector2(964.0, 66.0)
	var name_font := FontVariation.new()
	name_font.base_font = EXO_VARIABLE
	name_font.variation_opentype = {2003265652: 800}
	name_font.spacing_glyph = 2
	name_label.add_theme_font_override("font", name_font)
	name_label.add_theme_font_size_override("font_size", 59)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var class_label := identity.get_node("Guerreiro") as Label
	class_label.position = Vector2(270.0, 78.0)
	class_label.size = Vector2(215.0, 33.0)
	(identity.get_node("heroes_diamond") as TextureRect).position = Vector2(490.0, 85.0)
	var level_label := identity.get_node("Nivel_1") as Label
	level_label.position = Vector2(520.0, 78.0)
	level_label.size = Vector2(420.0, 34.0)
	var details := identity.get_node("Ver_Detalhes") as Control
	details.position = Vector2(63.0, 119.0)
	details.size = Vector2(410.0, 88.0)
	_resize_action(details, details.size)
	_build_focus_header(focus)
	_build_equipment_slots(sanctuary)
	_build_skills_button(identity)
	var roster := content.get_node("Escolha_Seu_Heroi") as Control
	roster.position = Vector2(37.8, 122.6)
	roster.size = Vector2(PANEL_WIDTH, 214.6)
	for hero_id in HERO_IDS:
		var card := roster.get_node(PORTRAIT_NAMES[hero_id]) as Control
		card.scale.y = 0.888
	var attributes := scroll_content.get_node("Atributos") as Control
	attributes.position = Vector2(37.8, 910.0)
	attributes.size = Vector2(PANEL_WIDTH, 238.0)
	_resize_texture(attributes.get_node("heroes_small_panel") as TextureRect, attributes.size)
	for index in 3:
		var stat := attributes.get_node(["HP", "Ataque", "Defesa"][index]) as Control
		stat.position.x = 29.0 + 307.0 * index
		stat.scale.x = 0.97
	var xp_icon := TextureRect.new()
	xp_icon.name = "ExperienceIconA31"
	xp_icon.texture = load("res://resources/icon_experience.svg") as Texture2D
	xp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	xp_icon.position = Vector2(720.0, 18.0)
	xp_icon.size = Vector2(27.0, 27.0)
	attributes.add_child(xp_icon)
	var xp_label := _new_label("Experiência", 27, Color(0.898, 0.792, 0.91), NUNITO_BOLD)
	xp_label.name = "ExperienceLabel"
	xp_label.position = Vector2(750.0, 15.0)
	xp_label.size = Vector2(200.0, 36.0)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	attributes.add_child(xp_label)
	var team_action := attributes.get_node("Na_Equipe") as Control
	team_action.position = Vector2(29.0, 145.0)
	team_action.size = Vector2(922.0, 78.0)
	for action_child in team_action.get_children():
		if action_child is Control:
			var action_control := action_child as Control
			if action_control is TextureRect:
				if action_control.name == "heroes_action_active":
					action_control.position = Vector2.ZERO
					action_control.size = team_action.size
				else:
					action_control.position = Vector2(330.0, 18.0)
					action_control.size = Vector2(42.0, 42.0)
			elif action_control is Label:
				action_control.position = Vector2(385.0, 21.0)
				action_control.size = Vector2(360.0, 36.0)
	var team := scroll_content.get_node("Minha_Equipe") as Control
	team.position = Vector2(37.8, 1165.0)
	team.size = Vector2(PANEL_WIDTH, 240.0)
	_resize_texture(team.get_node("heroes_small_panel") as TextureRect, team.size)
	(team.get_node("Ocupacao") as Control).position.x = 693.0
	for team_slot_name in ["Equipe_Tigran", "Equipe_Fyra"]:
		(team.get_node(team_slot_name) as Control).position.y = 95.0
	(team.get_node("Equipe_Fyra") as Control).position.x = 486.0
	var nav_label := content.get_node_or_null("../Navegacao/Aba_Equipamentos/Equipamentos") as Label
	if nav_label != null:
		nav_label.text = "Inventário"
	_build_custom_scrollbar(content)
	_apply_a31_layout(content, scroll_content)
	_apply_modern_hero_layout(content, scroll_content)
	if _emerald_enabled:
		EmeraldHeroes.apply_layout(content, scroll_content, _scroll_container)
		_team_manage_button.hide()
	call_deferred("_update_scroll_thumb")


func _apply_a31_layout(content: Control, scroll_content: Control) -> void:
	var roster := content.get_node("Escolha_Seu_Heroi") as Control
	roster.position = Vector2(37.8, 127.4)
	roster.size = Vector2(1004.4, 178.8)
	(roster.get_node("Escolha_seu_heroi") as Control).hide()
	(roster.get_node("heroes_heading_rule") as Control).hide()
	ModernDesign.backdrop(roster)
	for index in HERO_IDS.size():
		var id := HERO_IDS[index]
		var card := roster.get_node(PORTRAIT_NAMES[id]) as Control
		card.scale = Vector2.ONE
		card.position = Vector2(28.1 + 193.95 * index, 24.3)
		card.size = Vector2(172.4, 130.3)
		var frame := card.get_child(0) as Control
		frame.position = Vector2(21.4, 0.0)
		frame.size = Vector2(129.6, 95.0)
		for child in card.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				_set_ink_centered(child as TextureRect, Rect2(40.0, 1.5, 92.0, 92.0))
			elif child is Label:
				child.visible = String(child.name).to_lower() == String(id)
				if child.visible:
					child.position = Vector2(0.0, 99.4)
					child.size = Vector2(172.4, 31.0)
					child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			elif child is TextureRect and child.name in ["heroes_diamond", "heroes_lock"]:
				child.position = Vector2(128.0, 3.0)
	var focus := scroll_content.get_node("Destaque") as Control
	focus.size = Vector2(1004.4, 1027.1)
	(focus.get_node("heroes_focus_panel") as Control).hide()
	_add_a32_panel(focus, focus.size)
	var subtitle := focus.get_node("EquipmentSubtitle") as Label
	subtitle.position = Vector2(21.6, 55.4)
	subtitle.size = Vector2(500.0, 46.0)
	subtitle.add_theme_font_override("font", NUNITO_EXTRA_BOLD)
	subtitle.add_theme_font_size_override("font_size", 33)
	subtitle.add_theme_color_override("font_color", Color("fae9f0"))
	var sanctuary := focus.get_node("Santuario") as Control
	sanctuary.position = Vector2(ModernDesign.CONTENT_INSET, 116.0)
	sanctuary.size = Vector2(968.4, 592.0)
	for part in ["heroes_sanctuary", "heroes_sanctuary_trim"]:
		_resize_texture(sanctuary.get_node(part) as TextureRect, sanctuary.size)
	(sanctuary.get_node("Selecionado") as Control).hide()
	var sprite := sanctuary.get_node("placeholder_tigran") as TextureRect
	sprite.position = Vector2(265.0, 40.0)
	sprite.size = Vector2(438.4, 510.0)
	var identity := focus.get_node("Identidade") as Control
	identity.position = Vector2(ModernDesign.CONTENT_INSET, 716.3)
	identity.size = Vector2(sanctuary.size.x, 100.0)
	var hero_name := identity.get_node("Tigran") as Label
	hero_name.position = Vector2(0, 31.1)
	hero_name.size = Vector2(337.4, 56.2)
	hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	(identity.get_node("heroes_diamond") as Control).hide()
	var details := identity.get_node("Ver_Detalhes") as Control
	details.position = Vector2(identity.size.x - 590.8 - ModernDesign.CONTROL_GAP, 0.4)
	details.size = Vector2(295.4, 86.4)
	_resize_action(details, details.size)
	(details.get_node("heroes_action_details") as TextureRect).texture = load("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg") as Texture2D
	var details_label := details.get_node("Ver_detalhes") as Label
	details_label.position = Vector2(72, 24)
	details_label.size = Vector2(215, 38)
	details_label.add_theme_font_override("font", NUNITO_EXTRA_BOLD)
	details_label.add_theme_font_size_override("font_size", 25)
	var skills := identity.get_node("SkillsVisualOnly") as Control
	skills.position = Vector2(identity.size.x - 295.4, 0.4)
	skills.size = Vector2(295.4, 86.4)
	(skills.get_child(1) as Control).position = Vector2(18, 21)
	(skills.get_child(2) as Control).position = Vector2(69, 24)
	(skills.get_child(2) as Control).size = Vector2(220, 38)
	(skills.get_child(0) as TextureRect).texture = load("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg") as Texture2D
	(skills.get_child(2) as Label).add_theme_font_override("font", NUNITO_EXTRA_BOLD)
	(skills.get_child(2) as Label).add_theme_font_size_override("font_size", 25)
	var equipment_button := focus.get_node("EquipmentAction") as Control
	equipment_button.position = Vector2(sanctuary.position.x + sanctuary.size.x - 378.1, 21.6)
	equipment_button.size = Vector2(378.1, 86.4)
	(equipment_button.get_child(0) as TextureRect).texture = load("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg") as Texture2D
	(equipment_button.get_child(1) as Control).show()
	(equipment_button.get_child(1) as TextureRect).texture = load("res://inventory_ui/Components/beastbound/icons/inventory_equip.svg") as Texture2D
	(equipment_button.get_child(1) as Control).position = Vector2(20, 22)
	(equipment_button.get_child(1) as Control).size = Vector2(42, 42)
	var equipment_caption := equipment_button.get_child(2) as Label
	equipment_caption.text = "VER EQUIPAMENTOS"
	equipment_caption.position = Vector2(70, 22)
	equipment_caption.size = Vector2(300, 42)
	var action_font := FontVariation.new()
	action_font.base_font = EXO_VARIABLE
	action_font.variation_opentype = {2003265652: 800}
	equipment_caption.add_theme_font_override("font", action_font)
	equipment_caption.add_theme_font_size_override("font_size", 30)
	_center_action_contents(details, details.get_node("heroes_details") as TextureRect, details_label)
	_center_action_contents(skills, skills.get_child(1) as TextureRect, skills.get_child(2) as Label)
	_center_action_contents(equipment_button, equipment_button.get_child(1) as TextureRect, equipment_caption)
	for button in [details, skills, equipment_button]:
		(button.get_child(0) as CanvasItem).hide()
		var action_surface := preload("res://ui/components/modern/ActionSurface.tscn").instantiate() as Panel
		button.add_child(action_surface)
		button.move_child(action_surface, 0)
		action_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var attributes := scroll_content.get_node("Atributos") as Control
	attributes.position = Vector2(37.8, 820.3)
	attributes.size = Vector2(1004.4, 185.0)
	attributes.z_index = 1
	(attributes.get_node("heroes_small_panel") as Control).hide()
	(attributes.get_node("Atributos") as Control).hide()
	(attributes.get_node("ExperienceIconA31") as Control).hide()
	for index in 3:
		var stat := attributes.get_node(["HP", "Ataque", "Defesa"][index]) as Control
		var card_width := ModernDesign.column_width(sanctuary.size.x, 3)
		stat.position = Vector2(ModernDesign.CONTENT_INSET + (card_width + ModernDesign.CONTROL_GAP) * index, 0)
		stat.scale = Vector2.ONE
		stat.size = Vector2(card_width, 108)
		var stat_label := stat.get_node(["HP", "Ataque", "Defesa"][index]) as Label
		var title_font := stat_label.get_theme_font("font")
		for child in stat.get_children():
			if child is CanvasItem:
				child.hide()
		var card := preload("res://ui/components/modern/StatCard.tscn").instantiate() as Control
		card.name = "ModernStatCard"
		stat.add_child(card)
		card.size = stat.size
		card.call("configure", ["Vida", "Ataque", "Defesa"][index], title_font, action_font, _modern_symbol_texture(["heart", "sword", "shield"][index]))
	var xp := attributes.get_node("ExperienceLabel") as Label
	xp.position = Vector2(ModernDesign.CONTENT_INSET, 120)
	xp.size = Vector2(961.2, 32)
	xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	xp.add_theme_font_size_override("font_size", 30)
	xp.add_theme_color_override("font_color", Color("ceb8d6"))
	var xp_counter := _new_label("", 30, Color("ceb8d6"), NUNITO_BOLD)
	xp_counter.name = "ExperienceCounter"
	xp_counter.position = Vector2(ModernDesign.CONTENT_INSET + sanctuary.size.x * 0.5, 120)
	xp_counter.size = Vector2(sanctuary.size.x * 0.5, 32)
	xp_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	attributes.add_child(xp_counter)
	var xp_track := preload("res://ui/components/modern/ExperienceBar.tscn").instantiate() as TextureRect
	attributes.add_child(xp_track)
	xp_track.position = Vector2(ModernDesign.CONTENT_INSET, 160)
	xp_track.size = Vector2(sanctuary.size.x, 21)
	var xp_fill := xp_track.get_node("ExperienceFillA31") as TextureRect
	xp_fill.size = Vector2(0, 21)
	var team_action := attributes.get_node("Na_Equipe") as Control
	team_action.position = Vector2(648.2, 303.6)
	team_action.size = Vector2(334.6, 86.4)
	(team_action.get_node("heroes_action_active") as Control).size = team_action.size
	(team_action.get_node("heroes_check") as Control).position = Vector2(22, 22)
	var team_action_label := team_action.get_node("Na_equipe") as Label
	team_action_label.position = Vector2(70, 20)
	team_action_label.size = Vector2(255, 45)
	team_action_label.add_theme_font_size_override("font_size", 24)
	team_action.hide()
	var team := scroll_content.get_node("Minha_Equipe") as Control
	team.position = Vector2(37.8, 1046.5)
	team.size = Vector2(1004.4, 185.5)
	(team.get_node("heroes_small_panel") as Control).hide()
	_add_a32_panel(team, team.size)
	(team.get_node("Minha_equipe") as Label).text = "Gerenciamento da equipe"
	(team.get_node("Minha_equipe") as Control).size.x = 640
	(team.get_node("Minha_equipe") as Label).add_theme_font_override("font", action_font)
	(team.get_node("Minha_equipe") as Label).add_theme_font_size_override("font_size", 41)
	(team.get_node("Lutam_na_aba_Aventura") as Control).hide()
	(team.get_node("Ocupacao") as Control).position = Vector2(845, 20)
	(team.get_node("Ocupacao/heroes_team_count") as Control).hide()
	(team.get_node("Ocupacao/Personagens") as Control).hide()
	var team_count := team.get_node("Ocupacao/2_2") as Label
	team_count.position = Vector2(0, 0)
	team_count.size = Vector2(140, 40)
	team_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for index in 2:
		var team_slot := team.get_node(["Equipe_Tigran", "Equipe_Fyra"][index]) as Control
		team_slot.position = Vector2(21.6 + 188.6 * index, 91.0)
		team_slot.size = Vector2(167, 57.2)
		var selected_frame := NinePatchRect.new()
		selected_frame.name = "SelectedMemberFrame"
		selected_frame.texture = SELECTED_FRAME
		selected_frame.patch_margin_left = 14
		selected_frame.patch_margin_right = 14
		selected_frame.patch_margin_top = 14
		selected_frame.patch_margin_bottom = 14
		selected_frame.size = team_slot.size
		selected_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selected_frame.hide()
		team_slot.add_child(selected_frame)
		team_slot.move_child(selected_frame, 0)
		var diamond := TextureRect.new()
		diamond.name = "SelectedMemberDiamond"
		diamond.texture = load("res://icons/heroes_diamond.svg") as Texture2D
		diamond.position = Vector2(149, 1)
		diamond.size = Vector2(16, 16)
		diamond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diamond.hide()
		team_slot.add_child(diamond)
		(team_slot.get_node("heroes_team_slot") as Control).hide()
		(team_slot.get_node("indicator_auto") as Control).hide()
		(team_slot.get_node("Ativo") as Control).hide()
		for child in team_slot.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				_set_ink_centered(child as TextureRect, Rect2(0, 0, 57.2, 57.2))
			elif child is Label and child.name != "Ativo":
				child.position = Vector2(63, 12)
				child.size = Vector2(104, 34)
	_team_manage_button = _make_action_button("GERENCIAR EQUIPE", "res://icons/heroes_plus.svg")
	_team_manage_button.position = Vector2(648.2, 77.5)
	_team_manage_button.size = Vector2(334.6, 86.4)
	(_team_manage_button.get_child(1) as Control).hide()
	(_team_manage_button.get_child(0) as TextureRect).texture = load("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg") as Texture2D
	var manage_label := _team_manage_button.get_child(2) as Label
	manage_label.position = Vector2(0, 22)
	manage_label.size = Vector2(334.6, 42)
	manage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	manage_label.add_theme_font_size_override("font_size", 30)
	manage_label.add_theme_font_override("font", action_font)
	team.add_child(_team_manage_button)


func _add_a32_panel(parent: Control, _dimensions: Vector2) -> void:
	ModernDesign.backdrop(parent)


func _set_ink_centered(rect: TextureRect, area: Rect2) -> void:
	ModernDesign.center_ink(rect, area)


func _center_action_contents(button: Control, icon: TextureRect, label: Label) -> void:
	var text_width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	var icon_size := 48.0
	var gap := 12.0
	text_width = minf(text_width + 2.0, button.size.x - icon_size - gap - 12.0)
	var left := (button.size.x - icon_size - gap - text_width) * 0.5
	_set_ink_centered(icon, Rect2(left, (button.size.y - icon_size) * 0.5, icon_size, icon_size))
	label.position = Vector2(left + icon_size + gap, (button.size.y - 42.0) * 0.5)
	label.size = Vector2(text_width, 42.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _resize_texture(texture_rect: TextureRect, target_size: Vector2) -> void:
	texture_rect.position = Vector2.ZERO
	texture_rect.size = target_size

func _resize_action(action: Control, target_size: Vector2) -> void:
	action.size = target_size
	for child in action.get_children():
		if child is Control:
			var control := child as Control
			if control.name == "heroes_details":
				control.position = Vector2(28.0, 23.0)
				control.size = Vector2(42.0, 42.0)
			elif control is TextureRect:
				control.position = Vector2.ZERO
				control.size = target_size
			elif control is Label:
				control.position = Vector2(82.0, 25.0)
				control.size = Vector2(target_size.x - 98.0, 38.0)

func _build_focus_header(focus: Control) -> void:
	var heading := _new_label("PERSONAGEM E EQUIPAMENTOS", 28, Color(1.0, 0.84, 0.62), NUNITO_EXTRA_BOLD)
	var heading_font := FontVariation.new()
	heading_font.base_font = NUNITO_EXTRA_BOLD
	heading_font.spacing_glyph = 2
	heading.add_theme_font_override("font", heading_font)
	heading.position = Vector2(27.0, 12.0)
	heading.size = Vector2(590.0, 40.0)
	focus.add_child(heading)
	var subtitle := _new_label("Oito slots por herói", 23, Color(0.77, 0.68, 0.80), NUNITO_BOLD)
	subtitle.name = "EquipmentSubtitle"
	subtitle.position = Vector2(27.0, 48.0)
	subtitle.size = Vector2(360.0, 34.0)
	focus.add_child(subtitle)
	var equipment_action := _make_action_button("Ver equipamentos", "res://inventory_ui/Components/beastbound/icons/heroes_details.svg")
	equipment_action.name = "EquipmentAction"
	(equipment_action.get_child(1) as Control).visible = false
	var equipment_label := equipment_action.get_child(2) as Label
	equipment_label.position = Vector2(8.0, 18.0)
	equipment_label.size = Vector2(276.0, 38.0)
	equipment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equipment_label.add_theme_font_size_override("font_size", 23)
	equipment_action.position = Vector2(670.0, 17.0)
	equipment_action.size = Vector2(292.0, 74.0)
	focus.add_child(equipment_action)

func _build_equipment_slots(sanctuary: Control) -> void:
	var slots := [
		{"name": "Capacete", "position": Vector2(18.0, 18.0)},
		{"name": "Arma principal", "position": Vector2(744.0, 18.0)},
		{"name": "Armadura", "position": Vector2(18.0, 160.0)},
		{"name": "Mão secundária", "position": Vector2(744.0, 160.0)},
		{"name": "Calça", "position": Vector2(18.0, 302.0)},
		{"name": "Anel", "position": Vector2(744.0, 302.0)},
		{"name": "Bota", "position": Vector2(18.0, 444.0)},
		{"name": "Amuleto", "position": Vector2(744.0, 444.0)},
	]
	var rarity_ids := ["common", "rare", "uncommon", "epic", "legendary", "mythic", "rare", "epic"]
	var rarity_names := ["Comum", "Raro", "Incomum", "Épico", "Lendário", "Mítico", "Raro", "Épico"]
	var rarity_colors := [Color("c6bfcb"), Color("9dcbf3"), Color("a8d7a2"), Color("d4a4f2"), Color("f2d3a0"), Color("f39b9d"), Color("9dcbf3"), Color("d4a4f2")]
	var slot_ids := [&"helmet", &"weapon", &"armor", &"offhand", &"pants", &"ring", &"boots", &"amulet"]
	var viewed_unlocked := bool(_roster.call("is_unlocked", _viewed_hero_id))
	var actual_equipment: Dictionary = get_node("/root/RewardManager").call("get_equipment", _viewed_hero_id) if equipment_preview == 0 and viewed_unlocked else {}
	for index in slots.size():
		var slot_variant: Variant = slots[index]
		var slot: Dictionary = slot_variant
		var actual_item: ItemDefinition = preload("res://scripts/rewards/item_catalog.gd").get_item(StringName(actual_equipment.get(slot_ids[index], &"")))
		var filled := equipment_preview >= 2 or actual_item != null
		var unavailable := index == 3 and (equipment_preview == 4 or preload("res://scripts/rewards/item_catalog.gd").is_two_handed(StringName(actual_equipment.get(&"weapon", &""))))
		var selected := equipment_preview == 3 and index == 1
		var rarity_index := 5 if equipment_preview == 4 and index == 1 else index
		if actual_item != null:
			var data: Dictionary = preload("res://scripts/rewards/item_catalog.gd").instances.get(actual_item.id, {})
			var rank := clampi(int(data.get("rarity", 0)), 0, 5)
			rarity_index = [0, 2, 1, 3, 4, 5][rank]
		var panel := preload("res://ui/components/modern/EquipmentSlot.tscn").instantiate() as Control
		panel.name = "Slot_%s" % String(slot["name"]).replace(" ", "_")
		panel.set_meta("equipped_item_id", actual_item.id if actual_item != null else &"")
		panel.set_meta("unavailable_slot", unavailable)
		panel.set_meta("slot_index", index)
		panel.position = slot["position"]
		panel.size = Vector2(206.4, 130.0)
		var icon := TextureRect.new()
		var icon_path: String = EQUIPMENT_SLOT_ICONS[String(slot["name"])]
		if actual_item != null:
			icon.texture = load(actual_item.icon_path) as Texture2D
		elif unavailable:
			icon.texture = load("res://icons/heroes_lock.svg") as Texture2D
		elif equipment_preview == 4 and index == 1:
			icon.texture = _equipment_svg("res://inventory_ui/Components/beastbound/item_system/icons/axe.svg")
		elif slot["name"] in ["Arma principal", "Mão secundária"]:
			var image := Image.new()
			if image.load_svg_from_string(FileAccess.get_file_as_string(icon_path)) == OK:
				icon.texture = ImageTexture.create_from_image(image)
		else:
			icon.texture = load(icon_path) as Texture2D
		var status_text := "Slot vazio"
		if unavailable:
			status_text = "Arma de duas mãos"
		elif actual_item != null:
			status_text = actual_item.display_name
			var enhancement := preload("res://scripts/rewards/item_catalog.gd").enhancement(actual_item.id)
			if enhancement > 0:
				status_text += " +%d" % enhancement
		elif filled:
			status_text = rarity_names[rarity_index]
			if equipment_preview == 3 or (equipment_preview == 4 and index == 1):
				status_text += " +%d" % (equipment_preview_enhancement if index == 1 else index + 1)
		var status_color: Color = Color("ffb7be") if unavailable else rarity_colors[rarity_index] if filled else Color(0.808, 0.722, 0.839)
		panel.call("configure", String(slot["name"]), icon.texture, filled, unavailable, selected, rarity_colors[rarity_index], status_text, status_color, equipment_preview == 3 and index == 2)
		icon.free()
		sanctuary.add_child(panel)
		if _emerald_enabled:
			EmeraldHeroes.style_slot(panel, filled, unavailable, rarity_colors[rarity_index])


func _equipment_svg(path: String) -> Texture2D:
	var image := Image.new()
	if image.load_svg_from_string(FileAccess.get_file_as_string(path)) != OK:
		push_error("Não foi possível carregar o asset de equipamento: " + path)
		return null
	return ImageTexture.create_from_image(image)

func _build_skills_button(identity: Control) -> void:
	var button := _make_action_button("HABILIDADES", "res://skill_tree_ui/figma/Components/beastbound/skill_tree/icons/tree.svg")
	button.name = "SkillsVisualOnly"
	button.position = Vector2(490.3, 119.0)
	button.size = Vector2(410.0, 88.0)
	identity.add_child(button)

func _make_action_button(label_text: String, icon_path: String) -> Control:
	var button := Control.new()
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := TextureRect.new()
	background.texture = load("res://ui/heroes_action_details.svg") as Texture2D
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	button.add_child(background)
	var icon := TextureRect.new()
	icon.texture = load(icon_path) as Texture2D
	icon.position = Vector2(38.0, 20.0)
	icon.size = Vector2(47.5, 47.5)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(icon)
	var label := _new_label(label_text, 29, Color(1.0, 0.88, 0.69), NUNITO_EXTRA_BOLD)
	var action_font := FontVariation.new()
	action_font.base_font = NUNITO_EXTRA_BOLD
	action_font.spacing_glyph = 3
	label.add_theme_font_override("font", action_font)
	label.position = Vector2(98.0, 25.0)
	label.size = Vector2(294.0, 38.0)
	button.add_child(label)
	return button

func _new_label(label_text: String, font_size: int, color: Color, font: Font) -> Label:
	return ModernDesign.make_label(label_text, font, font_size, color)


func _build_custom_scrollbar(parent: Control) -> void:
	_scroll_track = TextureRect.new()
	_scroll_track.name = "HeroScrollTrack"
	_scroll_track.texture = SCROLL_TRACK_TEXTURE
	_scroll_track.position = Vector2(1028.0, SCROLL_TOP)
	_scroll_track.size = Vector2(12.0, SCROLL_VIEW_HEIGHT)
	_scroll_track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scroll_track.stretch_mode = TextureRect.STRETCH_SCALE
	_scroll_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_track.z_index = 5
	parent.add_child(_scroll_track)
	_scroll_thumb = TextureRect.new()
	_scroll_thumb.name = "HeroScrollThumb"
	_scroll_thumb.texture = SCROLL_THUMB_TEXTURE
	_scroll_thumb.position = _scroll_track.position
	_scroll_thumb.size = Vector2(10.0, SCROLL_VIEW_HEIGHT)
	_scroll_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scroll_thumb.stretch_mode = TextureRect.STRETCH_SCALE
	_scroll_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_thumb.z_index = 6
	parent.add_child(_scroll_thumb)

func _update_scroll_thumb(_value: float = 0.0) -> void:
	if not is_instance_valid(_scroll_container) or not is_instance_valid(_scroll_thumb):
		return
	if is_instance_valid(_bond_screen):
		_scroll_track.hide()
		_scroll_thumb.hide()
		return
	var bar := _scroll_container.get_v_scroll_bar()
	var max_scroll := maxf(0.0, bar.max_value - bar.page)
	_scroll_track.visible = max_scroll > 0.0
	_scroll_thumb.visible = max_scroll > 0.0
	if max_scroll <= 0.0:
		return
	var thumb_height := maxf(90.0, _scroll_container.size.y * bar.page / bar.max_value)
	var thumb_range := _scroll_container.size.y - thumb_height
	_scroll_thumb.size.y = thumb_height
	_scroll_thumb.position.y = _scroll_container.position.y + thumb_range * _scroll_container.scroll_vertical / max_scroll

func _input(event: InputEvent) -> void:
	if is_instance_valid(_bond_screen):
		if event.is_action_pressed("ui_cancel"):
			close_bonds()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_handle_pointer("mouse", event.position, event.pressed)
		elif event is InputEventScreenTouch:
			_handle_pointer("touch_%d" % event.index, event.position, event.pressed)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _scroll_container.get_global_rect().has_point(event.position):
			_scroll_drag_id = "mouse"
			_scroll_drag_y = event.position.y
			_scroll_drag_origin = event.position.y
			_pointer_dragged = false
		elif not event.pressed and _scroll_drag_id == "mouse":
			_scroll_drag_id = ""
		elif event.pressed:
			_scroll_drag_id = ""
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventMouseMotion and _scroll_drag_id == "mouse":
		_drag_scroll(event.position.y)
	elif event is InputEventMouseButton and event.pressed and _scroll_container.get_global_rect().has_point(event.position):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_container.scroll_vertical = maxi(0, _scroll_container.scroll_vertical - 90)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_container.scroll_vertical += 90
	elif event is InputEventScreenTouch:
		if event.pressed and _scroll_container.get_global_rect().has_point(event.position):
			_scroll_drag_id = "touch_%d" % event.index
			_scroll_drag_y = event.position.y
			_scroll_drag_origin = event.position.y
			_pointer_dragged = false
		elif not event.pressed and _scroll_drag_id == "touch_%d" % event.index:
			_scroll_drag_id = ""
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag and _scroll_drag_id == "touch_%d" % event.index:
		_drag_scroll(event.position.y)

func _drag_scroll(pointer_y: float) -> void:
	var delta_y := pointer_y - _scroll_drag_y
	if absf(delta_y) > 1.0:
		_pointer_dragged = _pointer_dragged or absf(pointer_y - _scroll_drag_origin) > 12.0
		var bar := _scroll_container.get_v_scroll_bar()
		_scroll_container.scroll_vertical = clampi(
			_scroll_container.scroll_vertical - roundi(delta_y / maxf(0.01, _scroll_container.get_global_transform().get_scale().y)),
			0,
			maxi(0, int(bar.max_value - bar.page))
		)
	_scroll_drag_y = pointer_y
	if _pointer_dragged:
		for target: Dictionary in _pressed_targets.values():
			var node := target.get("node") as Control
			if is_instance_valid(node):
				_press_feedback.call("cancel", node)
		_pressed_targets.clear()
		get_viewport().set_input_as_handled()

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		if _pressed_targets.has(pointer_id):
			var old := _pressed_targets[pointer_id].get("node") as Control
			if is_instance_valid(old):
				_press_feedback.call("cancel", old)
		_pointer_dragged = false
		_pressed_targets[pointer_id] = _target_at(point)
		var node := _pressed_targets[pointer_id].get("node") as Control
		if is_instance_valid(node):
			_press_feedback.call("press", node, pointer_id)
		return
	if not _pressed_targets.has(pointer_id):
		return

	var target: Dictionary = _pressed_targets[pointer_id]
	_pressed_targets.erase(pointer_id)
	var node := target.get("node") as Control
	if is_instance_valid(node):
		_press_feedback.call("release", node, pointer_id)
	if _pointer_dragged or target.is_empty() or not _target_contains(target, point):
		return

	match StringName(target.get("kind", &"")):
		&"hero":
			_select_hero_if_needed(StringName(target.get("id", &"")))
		&"team_slot":
			_select_team_slot(target)
		&"action":
			_apply_action()
			_action_button.hide()
			_team_manage_button.show()
		&"emerald_manage":
			_emerald_managing = not _emerald_managing
			_refresh_emerald_summary()
		&"emerald_action":
			_apply_action()
			_refresh_emerald_summary()
		&"manage_team":
			_team_manage_button.hide()
			_action_button.show()
		&"details":
			_open_details()
		&"equipment_details":
			_open_equipment_preview(int(target.get("slot_index", 0)))
		&"live_equipment_details":
			_open_live_equipment_details(StringName(target.get("item_id", &"")))
		&"open_inventory":
			_open_inventory()
		&"skills":
			_open_skills()
		&"bonds":
			_open_bonds()

func _cancel_hero_presses() -> void:
	for target: Dictionary in _pressed_targets.values():
		var node := target.get("node") as Control
		if is_instance_valid(node) and is_instance_valid(_press_feedback):
			_press_feedback.call("cancel", node)
	_pressed_targets.clear()


func _fade_selection(node: Control) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var id := node.get_instance_id()
	var previous := _selection_tweens.get(id) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	node.modulate.a = 0.65
	var tween := ModernDesign.motion(self, node)
	_selection_tweens[id] = tween
	tween.tween_property(node, "modulate:a", 1.0, 0.15)
	tween.finished.connect(func() -> void: _selection_tweens.erase(id))


func _transition_highlight(node: Control, selected: bool, immediate: bool) -> void:
	var id := node.get_instance_id()
	var previous := _selection_tweens.get(id) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	_selection_tweens.erase(id)
	if immediate:
		node.visible = selected
		node.modulate.a = 1.0 if selected else 0.0
		return
	if selected and not node.visible:
		node.modulate.a = 0.0
	node.show()
	var tween := ModernDesign.motion(self, node)
	_selection_tweens[id] = tween
	tween.tween_property(node, "modulate:a", 1.0 if selected else 0.0, 0.15)
	tween.finished.connect(func() -> void:
		_selection_tweens.erase(id)
		if is_instance_valid(node) and not selected:
			node.hide()
	)


func _transition_label(label: Label, color: Color, immediate: bool) -> void:
	var id := label.get_instance_id()
	var previous := _selection_tweens.get(id) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	_selection_tweens.erase(id)
	if immediate:
		label.add_theme_color_override("font_color", color)
		return
	var start := label.get_theme_color("font_color")
	var tween := ModernDesign.motion(self, label)
	_selection_tweens[id] = tween
	tween.tween_method(func(value: Color) -> void: label.add_theme_color_override("font_color", value), start, color, 0.15)
	tween.finished.connect(func() -> void: _selection_tweens.erase(id))

func _select_hero_if_needed(hero_id: StringName) -> void:
	_viewed_hero_id = hero_id
	if bool(_roster.call("is_unlocked", hero_id)):
		_roster.call("select_hero", hero_id)
	else:
		_refresh_selection()
		_refresh_equipment_slots()
		_refresh_action_state()

func _select_team_slot(target: Dictionary) -> void:
	var slot_index := int(target.get("slot_index", -1))
	var team_ids: Array = _roster.call("get_team_ids")
	if slot_index < 0 or slot_index >= team_ids.size():
		return

	var hero_id: StringName = StringName(target.get("id", &""))
	if team_ids[slot_index] != hero_id:
		return
	_select_hero_if_needed(hero_id)

func _target_at(point: Vector2) -> Dictionary:
	if _emerald_enabled and is_instance_valid(_emerald_summary) and not is_instance_valid(_bond_screen):
		var shell := get_tree().current_scene
		if shell != null and shell.has_method("navigation_blocked") and bool(shell.call("navigation_blocked")):
			return {}
		if _emerald_manage.get_global_rect().has_point(point):
			return {"kind": &"emerald_manage", "node": _emerald_manage}
		if _emerald_action.visible and not _emerald_action.disabled and _emerald_action.get_global_rect().has_point(point):
			return {"kind": &"emerald_action", "node": _emerald_action}
		var members: Array = _roster.call("get_team_ids")
		for i in range(mini(members.size(), _emerald_members.size())):
			if _emerald_members[i].get_global_rect().has_point(point):
				return {"kind": &"team_slot", "id": members[i], "slot_index": i, "node": _emerald_members[i]}
	for direction in [-1, 1]:
		var arrow := get_node_or_null("../Conteudo/Escolha_Seu_Heroi/ModernArrow%d" % direction) as Control
		if is_instance_valid(arrow) and arrow.get_global_rect().has_point(point):
			var current := HERO_IDS.find(_viewed_hero_id)
			for step in range(1, HERO_IDS.size()):
				var candidate = HERO_IDS[posmod(current + direction * step, HERO_IDS.size())]
				return {"kind": &"hero", "id": candidate, "node": arrow}
	if is_instance_valid(_bond_screen):
		for hero_id in HERO_IDS:
			var portrait := _portrait_nodes[hero_id] as Control
			if portrait.get_global_rect().has_point(point):
				return {"kind": &"hero", "id": hero_id, "node": portrait}
		return {}
	var equipment := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/EquipmentAction") as Control
	if bool(_roster.call("is_unlocked", _viewed_hero_id)) and _scroll_container.get_global_rect().has_point(point) and equipment.get_global_rect().has_point(point):
		return {"kind": &"open_inventory" if equipment_preview == 0 else &"visual_only", "node": equipment}
	var sanctuary := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Santuario") as Control
	for child in sanctuary.get_children():
		if child is Control and String(child.name).begins_with("Slot_") and child.get_global_rect().has_point(point) and _scroll_container.get_global_rect().has_point(point):
			if not bool(_roster.call("is_unlocked", _viewed_hero_id)):
				return {}
			if equipment_preview == 4 and child.name == "Slot_Mão_secundária":
				return {}
			if equipment_preview >= 2:
				return {"kind": &"equipment_details", "node": child, "slot_index": int(child.get_meta("slot_index", 0))}
			if bool(child.get_meta("unavailable_slot", false)):
				return {}
			var item_id := StringName(child.get_meta("equipped_item_id", &""))
			if not item_id.is_empty():
				return {"kind": &"live_equipment_details", "node": child, "item_id": item_id}
			return {"kind": &"open_inventory", "node": child}
	var details := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/Ver_Detalhes") as Control
	if _scroll_container.get_global_rect().has_point(point) and details.get_global_rect().has_point(point):
		return {"kind": &"details", "node": details}
	var skills := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/SkillsVisualOnly") as Control
	if _scroll_container.get_global_rect().has_point(point) and skills.get_global_rect().has_point(point):
		return {"kind": &"skills", "node": skills}
	var bonds := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/BondsAction") as Control
	if _scroll_container.get_global_rect().has_point(point) and bonds.get_global_rect().has_point(point):
		return {"kind": &"bonds", "node": bonds}
	for hero_id in HERO_IDS:
		var portrait := _portrait_nodes[hero_id] as Control
		if portrait.get_global_rect().has_point(point):
			return {"kind": &"hero", "id": hero_id, "node": portrait}

	var team_ids: Array = _roster.call("get_team_ids")
	for slot_index in range(mini(TEAM_SLOT_PATHS.size(), team_ids.size())):
		var slot := get_node(TEAM_SLOT_PATHS[slot_index]) as Control
		if slot.is_visible_in_tree() and slot.get_global_rect().has_point(point):
			return {
				"kind": &"team_slot",
				"id": team_ids[slot_index],
				"slot_index": slot_index,
				"node": slot,
			}

	if is_instance_valid(_team_manage_button) and _team_manage_button.is_visible_in_tree() and _team_manage_button.get_global_rect().has_point(point):
		return {"kind": &"manage_team", "node": _team_manage_button}
	if _action_button.is_visible_in_tree() and _action_button.get_global_rect().has_point(point) and StringName(_roster.call("get_action_state", _roster.call("get_selected_hero_id"))) not in [&"full", &"locked"]:
		return {"kind": &"action", "node": _action_button}
	return {}

func _open_details() -> void:
	var shell := get_tree().current_scene
	if shell == null or shell.get_node_or_null("HeroDetailsModal") != null:
		return
	var modal := (load("res://scenes/hero_details/hero_details.tscn") as PackedScene).instantiate() as Control
	modal.name = "HeroDetailsModal"
	modal.z_index = 100
	set_process_input(false)
	modal.tree_exiting.connect(func() -> void: if is_instance_valid(self): set_process_input(true))
	shell.add_child(modal)

func _open_inventory() -> void:
	var shell := get_tree().current_scene
	if shell != null and shell.has_method("navigate"):
		shell.call("navigate", &"equipment")

func _open_live_equipment_details(item_id: StringName) -> void:
	var item := preload("res://scripts/rewards/item_catalog.gd").get_item(item_id)
	var shell := get_tree().current_scene
	if item == null or shell == null or shell.has_node("HeroEquipmentDetails"):
		return
	var presentation = preload("res://scripts/ui/equipment_presentation.gd")
	var overlay := preload("res://ui/components/modern/ModalOverlay.tscn").instantiate() as Control
	overlay.name = "HeroEquipmentDetails"
	overlay.z_index = 100
	set_process_input(false)
	overlay.tree_exiting.connect(func() -> void: if is_instance_valid(self): set_process_input(true))
	shell.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	var viewport_size := get_viewport().get_visible_rect().size
	var width := minf(1032.0, viewport_size.x - 48.0)
	var rewards := get_node("/root/RewardManager")
	var hero_id := StringName(_roster.call("get_selected_hero_id"))
	var profile := _roster.call("get_profile", hero_id) as HeroProfile
	var slots: Dictionary = rewards.call("get_equipment", hero_id)
	var skin = preload("res://scripts/ui/item_detail_skin.gd")
	var height: float = skin.sheet_height(item, slots, viewport_size)
	overlay.call("mount_panel", panel, Vector2(width, height), viewport_size, true)
	skin.build(panel, item, profile, slots, rewards, width, height)
	var close := Button.new()
	close.text = "Fechar"
	close.add_theme_font_override("font", Type.FONT_BODY)
	close.add_theme_font_size_override("font_size", 32)
	RoyalArt.adapted_button(close, true)
	panel.add_child(close)
	Emerald.rect(close, Rect2(30, height - 134, width - 60, 64))
	RoyalArt.page_close(panel, RoyalArt.page_close_rect(Rect2(0, 0, width, height)), func() -> void: overlay.call("dismiss"), "CloseX")
	close.pressed.connect(func() -> void: overlay.call("dismiss"))
	overlay.call("enter_sheet", panel)

func _open_equipment_preview(slot_index: int) -> void:
	var shell := get_tree().current_scene
	if shell == null or shell.get_node_or_null("HeroEquipmentDetailsPreview") != null:
		return
	var preview := (load("res://item_details_ui/item_details_preview.tscn") as PackedScene).instantiate() as Control
	preview.name = "HeroEquipmentDetailsPreview"
	preview.z_index = 100
	preview.set("estado", clampi(slot_index, 0, 8))
	set_process_input(false)
	preview.close_requested.connect(func() -> void:
		if is_instance_valid(preview):
			preview.queue_free()
		if is_instance_valid(self):
			set_process_input(true)
	)
	shell.add_child(preview)

func _open_skills() -> void:
	var shell := get_tree().current_scene
	if shell == null or shell.get_node_or_null("SkillTreePreview") != null:
		return
	var preview := (load("res://skill_tree_ui/skill_tree_preview.tscn") as PackedScene).instantiate() as Control
	preview.name = "SkillTreePreview"
	preview.z_index = 100
	preview.set("preview_hero_id", _viewed_hero_id)
	preview.set("read_only_preview", not bool(_roster.call("is_unlocked", _viewed_hero_id)))
	set_process_input(false)
	preview.tree_exiting.connect(func() -> void: if is_instance_valid(self): set_process_input(true))
	shell.add_child(preview)

func _open_bonds() -> void:
	if is_instance_valid(_bond_screen):
		return
	_cancel_hero_presses()
	_scroll_drag_id = ""
	_pointer_dragged = false
	_bond_return_scroll = _scroll_container.scroll_vertical
	_scroll_container.hide()
	_scroll_track.hide()
	_scroll_thumb.hide()
	_bond_screen = BondScreen.new()
	_bond_screen.name = "BeastbondView"
	_bond_screen.position = Vector2(37.8, _scroll_container.position.y if _emerald_enabled else SCROLL_TOP)
	_bond_screen.size = Vector2(PANEL_WIDTH, 1240)
	_bond_screen.connect("close_requested", close_bonds)
	get_node("../Conteudo").add_child(_bond_screen)
	if _emerald_enabled:
		_emerald_managing = false
		_refresh_emerald_summary()
		_fit_emerald_bonds()

func close_bonds() -> bool:
	if not is_instance_valid(_bond_screen):
		return false
	_cancel_hero_presses()
	var old := _bond_screen
	_bond_screen = null
	old.get_parent().remove_child(old)
	old.queue_free()
	_scroll_container.show()
	if _emerald_enabled:
		_emerald_summary.show()
	_scroll_container.set_deferred("scroll_vertical", _bond_return_scroll)
	_update_scroll_thumb()
	return true

func _target_contains(target: Dictionary, point: Vector2) -> bool:
	var target_node := target.get("node") as Control
	return is_instance_valid(target_node) and target_node.get_global_rect().has_point(point)

func _apply_action() -> void:
	var hero_id: StringName = _roster.call("get_selected_hero_id")
	match _roster.call("get_action_state", hero_id):
		&"in_team":
			_roster.call("remove_from_team", hero_id)
		&"add":
			_roster.call("add_to_team", hero_id)

func _on_selected_hero_changed(_hero_id: StringName) -> void:
	_viewed_hero_id = _hero_id
	_refresh_all()
	_refresh_equipment_slots()

func _on_equipment_changed(hero_id: StringName) -> void:
	if hero_id == StringName(_roster.call("get_selected_hero_id")):
		_refresh_equipment_slots()

func _refresh_equipment_slots() -> void:
	if equipment_preview != 0:
		return
	var sanctuary := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque/Santuario") as Control
	for child in sanctuary.get_children():
		if String(child.name).begins_with("Slot_"):
			sanctuary.remove_child(child)
			child.queue_free()
	_build_equipment_slots(sanctuary)

func _on_team_changed() -> void:
	_refresh_team()
	_refresh_action_state()
	_refresh_emerald_summary()

func _refresh_all() -> void:
	_refresh_selection()
	_refresh_team()
	_refresh_action_state()
	_refresh_emerald_summary()

func _refresh_selection() -> void:
	var hero_id: StringName = _viewed_hero_id if not _viewed_hero_id.is_empty() else StringName(_roster.call("get_selected_hero_id"))
	var profile := _roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	if bool(_roster.call("is_unlocked", hero_id)):
		_update_modern_roster_indicator(hero_id)

	var focus := get_node("../Conteudo/HeroScroll/ScrollContent/Destaque")
	var viewed_unlocked := bool(_roster.call("is_unlocked", hero_id))
	var recruitment: Dictionary = _roster.call("get_recruitment_details", hero_id)
	(focus.get_node("EquipmentSubtitle") as Label).text = "Oito slots · %s" % profile.display_name if viewed_unlocked else "RECRUTAMENTO · %s" % String(recruitment.get("requirement_text", "Herói bloqueado"))
	(focus.get_node("EquipmentAction") as Control).visible = viewed_unlocked
	(focus.get_node("Identidade/BondsAction") as Control).visible = viewed_unlocked
	var focus_portrait := focus.get_node("Santuario/placeholder_tigran") as TextureRect
	focus_portrait.texture = _portrait_texture(hero_id)
	focus_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	(focus.get_node("Identidade/Tigran") as Label).text = profile.display_name
	(focus.get_node("Identidade/ClassRow/Guerreiro") as Label).text = profile.hero_class.to_upper() if viewed_unlocked else "BLOQUEADO"
	(focus.get_node("Identidade/ClassRow/Nivel_1") as Label).text = "NÍVEL %d" % profile.level if viewed_unlocked else String(recruitment.get("requirement_text", "Recrute este herói na campanha"))

	var attributes := get_node("../Conteudo/HeroScroll/ScrollContent/Atributos")
	var xp_required := maxi(1, profile.experience_needed_for_next_level())
	var xp_label := attributes.get_node("ExperienceLabel") as Label
	xp_label.text = "Experiência" if viewed_unlocked else "%s · %s" % [String(recruitment.get("description", "Herói recrutável")), String(recruitment.get("specialization", profile.hero_class))]
	xp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if not viewed_unlocked else TextServer.AUTOWRAP_OFF
	xp_label.position.y = 112 if not viewed_unlocked else 120
	xp_label.size.y = 48 if not viewed_unlocked else 32
	var xp_counter := attributes.get_node("ExperienceCounter") as Label
	xp_counter.text = "%d / %d" % [profile.experience, xp_required] if viewed_unlocked else "REQUISITO · %s" % String(recruitment.get("requirement_text", "Recrutamento indisponível"))
	xp_counter.position.y = 160
	xp_counter.add_theme_font_size_override("font_size", 25 if not viewed_unlocked else 30)
	var xp_track := attributes.get_node("ExperienceTrackA31") as TextureRect
	xp_track.visible = viewed_unlocked
	var xp_fill := xp_track.get_node("ExperienceFillA31") as TextureRect
	xp_fill.size.x = (xp_track.size.x - 10.0 if _emerald_enabled else xp_track.size.x) * clampf(float(profile.experience) / float(xp_required), 0.0, 1.0)
	var stats := profile.effective_attributes()
	var hp := roundi(float(stats["hp"]))
	var attack := roundi(float(stats["physical"]) + float(stats["magic"]))
	var defense := roundi(float(stats["armor"]))
	(attributes.get_node("HP/120") as Label).text = str(hp)
	attributes.get_node("HP/ModernStatCard").call("set_value", str(hp))
	(attributes.get_node("Ataque/24") as Label).text = str(attack)
	attributes.get_node("Ataque/ModernStatCard").call("set_value", str(attack))
	(attributes.get_node("Defesa/16") as Label).text = str(defense)
	attributes.get_node("Defesa/ModernStatCard").call("set_value", str(defense))
	_set_bar("HP/Barra/bar_hp_fill", hp, HP_BAR_MAX)
	_set_bar("Ataque/Barra/heroes_bar_atk_fill", attack, ATTACK_BAR_MAX)
	_set_bar("Defesa/Barra/heroes_bar_def_fill", defense, DEFENSE_BAR_MAX)

	for portrait_id in HERO_IDS:
		var portrait := _portrait_nodes[portrait_id] as Control
		var unlocked: bool = _roster.call("is_unlocked", portrait_id)
		var frame := portrait.get_child(0) as TextureRect
		var lock_icon := portrait.get_node_or_null("heroes_lock") as TextureRect
		if lock_icon != null:
			lock_icon.visible = not unlocked
		var diamond := portrait.get_node_or_null("heroes_diamond") as Control
		if diamond != null:
			diamond.visible = unlocked and portrait_id == hero_id

		var placeholder: TextureRect
		for child in portrait.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				placeholder = child as TextureRect
				break
		if placeholder != null:
			if _emerald_enabled:
				placeholder.texture = _emerald_portrait(portrait_id)
				Emerald.fit(placeholder, Rect2(10, 5, 140, 115))
			else:
				placeholder.texture = _portrait_texture(portrait_id)
				_set_ink_centered(placeholder, Rect2(35, 6, 90, 90))
			placeholder.modulate = Color.WHITE if unlocked else LOCKED_PLACEHOLDER_MODULATE
		var card_profile := _roster.call("get_profile", portrait_id) as HeroProfile
		if card_profile != null:
			for child in portrait.get_children():
				if child is Label:
					var card_label := child as Label
					if String(card_label.name).to_lower() == String(portrait_id):
						card_label.text = card_profile.display_name
						if _emerald_enabled:
							Type.fit_width(card_label, 148.0, 28, 20)
					else:
						card_label.text = card_profile.hero_class

		if unlocked:
			if _emerald_enabled:
				frame.texture = EmeraldHeroes.SELECTED if portrait_id == hero_id else EmeraldHeroes.AVAILABLE
			else:
				frame.texture = SELECTED_FRAME if portrait_id == hero_id else AVAILABLE_FRAME
			var changed := bool(portrait.get_meta("last_selected", portrait_id == hero_id)) != (portrait_id == hero_id)
			if changed:
				_fade_selection(frame)
			for child in portrait.get_children():
				if child is Label and child.visible:
					_transition_label(child, ADD_COLOR if portrait_id == hero_id else (Type.INK if _emerald_enabled else Color(0.913725, 0.835294, 0.905882)), not changed)
		else:
			frame.texture = EmeraldHeroes.LOCKED if _emerald_enabled else LOCKED_FRAME
		var fx := portrait.get_node_or_null("EmeraldFX") as Control
		if fx != null:
			fx.visible = unlocked and portrait_id == hero_id
		portrait.set_meta("last_selected", portrait_id == hero_id)

func _refresh_team() -> void:
	var team_ids: Array = _roster.call("get_team_ids")
	var count_label := get_node("../Conteudo/HeroScroll/ScrollContent/Minha_Equipe/Ocupacao/2_2") as Label
	count_label.text = "%d/%d ativos" % [team_ids.size(), _roster.call("get_max_team_size")]

	for slot_index in TEAM_SLOT_PATHS.size():
		var slot := get_node(TEAM_SLOT_PATHS[slot_index]) as Control
		var portrait: TextureRect
		for child in slot.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				portrait = child as TextureRect
				break
		var name_label: Label
		for child in slot.get_children():
			if child is Label and child.name != "Ativo":
				name_label = child as Label
				break
		var indicator := slot.get_node("indicator_auto") as TextureRect
		var status := slot.get_node("Ativo") as Label
		var selected_frame := slot.get_node("SelectedMemberFrame") as Control
		var selected_diamond := slot.get_node("SelectedMemberDiamond") as Control

		if slot_index < team_ids.size():
			var member_id: StringName = team_ids[slot_index]
			var profile := _roster.call("get_profile", member_id) as HeroProfile
			if profile != null:
				var selected := member_id == StringName(_roster.call("get_selected_hero_id"))
				var changed := bool(slot.get_meta("last_selected", selected)) != selected
				if changed or not slot.has_meta("last_selected"):
					_transition_highlight(selected_frame, selected, not changed)
					_transition_highlight(selected_diamond, selected, not changed)
				slot.set_meta("last_selected", selected)
				portrait.texture = _portrait_texture(member_id)
				_set_ink_centered(portrait, Rect2(0, 0, 57.2, 57.2))
				portrait.visible = true
				name_label.text = profile.display_name
				_transition_label(name_label, ADD_COLOR if selected else Color(0.984314, 0.905882, 0.921569), not changed)
				name_label.visible = true
				indicator.visible = false
				status.visible = false
		else:
			selected_frame.hide()
			selected_diamond.hide()
			portrait.visible = false
			name_label.text = ""
			name_label.visible = false
			indicator.visible = false
			status.visible = false

func _refresh_action_state() -> void:
	var hero_id: StringName = _viewed_hero_id if not _viewed_hero_id.is_empty() else StringName(_roster.call("get_selected_hero_id"))
	var state: StringName = _roster.call("get_action_state", hero_id)
	var unlocked := bool(_roster.call("is_unlocked", hero_id))
	_action_button.visible = unlocked
	if not unlocked:
		_action_background.texture = ACTION_ADD
		_action_background.modulate = FULL_COLOR
		_action_icon.visible = false
		_action_label.text = "BLOQUEADO"
		_action_label.add_theme_color_override("font_color", FULL_COLOR)
		return
	_action_background.modulate = Color.WHITE
	_action_icon.modulate = Color.WHITE
	match state:
		&"in_team":
			_action_background.texture = ACTION_ACTIVE
			_action_icon.texture = CHECK_ICON
			_action_icon.visible = true
			_action_label.text = "NA EQUIPE"
			_action_label.add_theme_color_override("font_color", ACTIVE_COLOR)
		&"add":
			_action_background.texture = ACTION_ADD
			_action_icon.texture = PLUS_ICON
			_action_icon.visible = true
			_action_label.text = "ADICIONAR À EQUIPE"
			_action_label.add_theme_color_override("font_color", ADD_COLOR)
		&"full":
			_action_background.texture = ACTION_ADD
			_action_background.modulate = FULL_COLOR
			_action_icon.texture = PLUS_ICON
			_action_icon.modulate = FULL_COLOR
			_action_icon.visible = true
			_action_label.text = "EQUIPE CHEIA"
			_action_label.add_theme_color_override("font_color", FULL_COLOR)
		_:
			_action_background.texture = ACTION_ADD
			_action_background.modulate = FULL_COLOR
			_action_icon.visible = false
			_action_label.text = "BLOQUEADO"
			_action_label.add_theme_color_override("font_color", FULL_COLOR)

func _set_bar(relative_path: String, value: float, maximum: float) -> void:
	var fill := get_node("../Conteudo/HeroScroll/ScrollContent/Atributos/%s" % relative_path) as TextureRect
	var bar := fill.get_parent() as Control
	fill.offset_left = 0.0
	fill.offset_right = bar.size.x * clampf(value / maximum, 0.0, 1.0)

func _portrait_texture(hero_id: StringName) -> Texture2D:
	return HeroVisuals.portrait(hero_id)


func _apply_modern_hero_layout(content: Control, scroll_content: Control) -> void:
	(content.get_node("heroes_screen") as Control).hide()
	var page := ColorRect.new()
	page.color = ModernDesign.BACKGROUND
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(page)
	content.move_child(page, 0)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heading := content.get_node("Titulo") as Control
	(heading.get_node("Emblema") as Control).hide()
	(heading.get_node("heroes_heading_rule") as Control).hide()
	var title := heading.get_node("Herois") as Label
	title.text = "Heróis"
	title.position.x = 21.6
	title.add_theme_font_override("font", NUNITO_EXTRA_BOLD)
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", ModernDesign.TEXT)
	var focus := scroll_content.get_node("Destaque") as Control
	(focus.get_node("EquipmentSubtitle") as Control).hide()
	var sanctuary := focus.get_node("Santuario") as Control
	_modern_sanctuary_finish(sanctuary)
	_modern_roster_finish(content.get_node("Escolha_Seu_Heroi") as Control)
	for child in focus.get_children():
		if child is Label and String(child.text).to_lower().contains("personagem"):
			child.text = "Personagem e Equipamentos"
			child.add_theme_font_size_override("font_size", 34)
			child.add_theme_color_override("font_color", ModernDesign.TEXT)
	var equipment := focus.get_node("EquipmentAction") as Control
	for child in equipment.get_children():
		if child is Label:
			child.text = "Equipamentos"
	var identity := focus.get_node("Identidade") as Control
	for action in [equipment, identity.get_node("Ver_Detalhes"), identity.get_node("SkillsVisualOnly")]:
		for child in action.get_children():
			if child is Label:
				child.add_theme_font_override("font", NUNITO_EXTRA_BOLD)
				child.add_theme_font_size_override("font_size", 33)
			elif child is TextureRect and child.visible:
				child.size = Vector2(54, 54)
				child.position.y = 16
		var action_icon: TextureRect
		var action_label: Label
		for child in action.get_children():
			if child is TextureRect and child.visible:
				action_icon = child
			elif child is Label:
				action_label = child
		if action_icon != null and action_label != null:
			if action == identity.get_node("Ver_Detalhes"):
				action_label.text = "Detalhes"
			elif action == identity.get_node("SkillsVisualOnly"):
				action_label.text = "Habilidades"
			_center_action_contents(action, action_icon, action_label)
	var hero_name := identity.get_node("Tigran") as Label
	hero_name.add_theme_font_size_override("font_size", 58)
	(hero_name).add_theme_color_override("font_color", ModernDesign.TEXT)
	(identity.get_node("Ver_Detalhes/Ver_detalhes") as Label).text = "Detalhes"
	for child in identity.get_node("SkillsVisualOnly").get_children():
		if child is Label:
			child.text = "Habilidades"
	var team := scroll_content.get_node("Minha_Equipe") as Control
	(team.get_node("Minha_equipe") as Label).text = "Equipe"
	for child in _team_manage_button.get_children():
		if child is Label:
			child.text = "Gerenciar equipe"
		elif child is TextureRect and child == _team_manage_button.get_child(0):
			child.hide()
	ModernDesign.rpg_frame(_team_manage_button, ModernDesign.ELEVATED, ModernDesign.ACTION_OUTLINE)
	_modern_symbol(_team_manage_button, "team", Rect2(18, 20, 48, 48))
	for child in _team_manage_button.get_children():
		if child is Label:
			child.position.x = 72
			child.size.x = _team_manage_button.size.x - 80
			child.add_theme_font_size_override("font_size", 29)
	var team_title := team.get_node("Minha_equipe") as Label
	_modern_symbol(team, "team", Rect2(team_title.position, Vector2(44, 44)))
	team_title.position.x += 56
	team_title.add_theme_font_size_override("font_size", 39)
	var class_label := identity.get_node("Guerreiro") as Label
	var level_label := identity.get_node("Nivel_1") as Label
	var class_row := HBoxContainer.new()
	class_row.name = "ClassRow"
	class_row.theme = preload("res://ui/components/modern/ModernTheme.tres")
	class_row.add_theme_constant_override("separation", 10)
	class_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.add_child(class_row)
	class_row.set_anchors_preset(Control.PRESET_TOP_LEFT)
	class_row.position = Vector2(0, 0)
	class_row.size = Vector2(345, 34)
	var icon_holder := Control.new()
	icon_holder.custom_minimum_size = Vector2(30, 34)
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	class_row.add_child(icon_holder)
	_modern_symbol(icon_holder, "sword", Rect2(0, 3, 28, 28))
	class_label.reparent(class_row, false)
	class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	class_label.add_theme_font_override("font", NUNITO_EXTRA_BOLD)
	class_label.add_theme_font_size_override("font_size", 25)
	level_label.reparent(class_row, false)
	level_label.add_theme_font_size_override("font_size", 24)
	hero_name.position = Vector2(0, 31)
	hero_name.size = Vector2(337, 56)
	for action in [equipment, identity.get_node("Ver_Detalhes"), identity.get_node("SkillsVisualOnly")]:
		for child in action.get_children():
			if child is Panel:
				child.add_theme_stylebox_override("panel", ModernDesign.action_surface())
	for child in equipment.get_children():
		if child is TextureRect and child.visible:
			child.texture = _equipment_svg(EQUIPMENT_SLOT_ICONS["Armadura"])

	var bonds := _make_action_button("Vínculos", "res://icons/heroes_bond.svg")
	bonds.name = "BondsAction"
	identity.add_child(bonds)
	var actions: Array[Control] = [identity.get_node("Ver_Detalhes") as Control, identity.get_node("SkillsVisualOnly") as Control, bonds]
	var start_x := 350.0
	var width := (identity.size.x - start_x - 20.0) / 3.0
	for index in actions.size():
		var action := actions[index]
		action.position = Vector2(start_x + index * (width + 10.0), 0.4)
		action.size = Vector2(width, 86.4)
		for child in action.get_children():
			if child is Label:
				child.add_theme_font_override("font", NUNITO_EXTRA_BOLD)
				child.add_theme_font_size_override("font_size", 28)
	for action in [equipment, actions[0], actions[1], bonds, _team_manage_button]:
		_mount_modern_button(action as Control)


func _mount_modern_button(action: Control) -> void:
	var caption: Label
	var artwork: TextureRect
	for child in action.get_children():
		if child is Label and child.visible:
			caption = child
		elif child is TextureRect and child.visible:
			artwork = child
	if caption == null:
		return
	var button := preload("res://ui/components/modern/ModernButton.tscn").instantiate() as Button
	button.name = "ModernButtonVisual"
	button.custom_minimum_size = Vector2.ZERO
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.focus_mode = Control.FOCUS_NONE
	var caption_size := mini(caption.get_theme_font_size("font_size"), 33)
	var caption_font := caption.get_theme_font("font")
	var artwork_texture: Texture2D = artwork.texture if artwork != null else null
	if artwork_texture != null:
		var available := action.size.x - 42.0 - 12.0 - 24.0
		while caption_size > 24 and caption_font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size).x > available:
			caption_size -= 1
	button.call("set_centered_content", caption.text, artwork_texture, caption_font, caption_size)
	for child in action.get_children():
		if child is CanvasItem:
			child.hide()
	action.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The parent remains the existing input and press-feedback target.



func _modern_sanctuary_finish(sanctuary: Control) -> void:
	var fade := TextureRect.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.size = sanctuary.size
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	gradient.colors = PackedColorArray([ModernDesign.BACKGROUND, Color(0.125, 0.102, 0.169, 0.42), Color(0.125, 0.102, 0.169, 0.0), Color(0.125, 0.102, 0.169, 0.42), ModernDesign.BACKGROUND])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	fade.texture = texture
	sanctuary.add_child(fade)
	sanctuary.move_child(fade, sanctuary.get_node("placeholder_tigran").get_index())
	var outline := Panel.new()
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := ModernDesign.surface(Color.TRANSPARENT, Color("#69546f"))
	style.set_border_width_all(3)
	outline.add_theme_stylebox_override("panel", style)
	outline.size = sanctuary.size
	sanctuary.add_child(outline)


func _modern_roster_finish(roster: Control) -> void:
	for index in HERO_IDS.size():
		var card := roster.get_node(PORTRAIT_NAMES[HERO_IDS[index]]) as Control
		card.position = Vector2(76 + index * 172, 8)
		card.size = Vector2(160, 136)
		var frame := card.get_child(0) as Control
		frame.position = Vector2(3, 0)
		frame.size = Vector2(154, 136)
		for child in card.get_children():
			if child is TextureRect and String(child.name).begins_with("placeholder_"):
				_set_ink_centered(child, Rect2(35, 6, 90, 90))
			elif child is Label and child.visible:
				child.position = Vector2(0, 99)
				child.size = Vector2(160, 32)
	for direction in [-1, 1]:
		var arrow := _new_label("‹" if direction < 0 else "›", 64, ModernDesign.GOLD, NUNITO_EXTRA_BOLD)
		arrow.name = "ModernArrow%d" % direction
		arrow.position = Vector2(4 if direction < 0 else 944, 40)
		arrow.size = Vector2(56, 80)
		arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		roster.add_child(arrow)
	for index in HERO_IDS.size():
		var dot := Panel.new()
		dot.name = "ModernDot%d" % index
		dot.position = Vector2(450 + index * 24, 153)
		dot.size = Vector2(14, 14)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roster.add_child(dot)
	_update_modern_roster_indicator(StringName(_roster.call("get_selected_hero_id")))


func _update_modern_roster_indicator(hero_id: StringName) -> void:
	for index in HERO_IDS.size():
		var dot := get_node_or_null("../Conteudo/Escolha_Seu_Heroi/ModernDot%d" % index) as Panel
		if dot != null:
			var style := StyleBoxFlat.new()
			style.bg_color = (Emerald.GOLD if HERO_IDS[index] == hero_id else Emerald.EDGE) if _emerald_enabled else (ModernDesign.GOLD if HERO_IDS[index] == hero_id else ModernDesign.BORDER)
			style.set_corner_radius_all(7)
			dot.add_theme_stylebox_override("panel", style)


func _modern_symbol_texture(kind: String) -> Texture2D:
	var art := {
		"heart": '<path fill="#e58b89" stroke="#9b535d" stroke-width="2" d="M16 29 4 17C-5 5 10 0 16 9 22 0 37 5 28 17Z"/>',
		"sword": '<path fill="#f1d4a2" stroke="#9e704c" stroke-width="2" d="M10 19 25 3 30 2 29 8 15 24Z"/><path stroke="#e5ac68" stroke-width="4" d="m6 17 12 12M11 23 3 31"/>',
		"shield": '<path fill="#c5a06b" stroke="#f1d4a2" stroke-width="2" d="M16 2 29 7 27 20 16 30 5 20 3 7Z"/><path fill="#80617b" d="M16 7 24 10 22 18 16 24Z"/>',
		"team": '<g fill="#e8bd80"><circle cx="12" cy="8" r="6"/><circle cx="25" cy="11" r="5"/><path d="M1 29v-6a11 11 0 0 1 22 0v6ZM25 29v-6a13 13 0 0 0-2-7 9 9 0 0 1 9 9v4Z"/></g>'
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 32 32">%s</svg>' % art[kind]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		return null
	return ImageTexture.create_from_image(image)


func _modern_symbol(parent: Control, kind: String, rect: Rect2) -> void:
	var icon := TextureRect.new()
	icon.texture = _modern_symbol_texture(kind)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	icon.position = rect.position
	icon.size = rect.size


func _on_modern_hero_progress_changed(hero_id: StringName) -> void:
	if hero_id == StringName(_roster.call("get_selected_hero_id")):
		_refresh_selection()

# Keep the team summary directly after the hero carousel, before the scrollable details.
func _build_emerald_summary() -> void:
	var parent := get_parent() as Control
	_emerald_summary = parent.get_node("EmeraldTeamSummary") as Control
	_emerald_summary.show()
	Emerald.rect(_emerald_summary, Rect2(37.8, Emerald.COMPACT_HEADER_HEIGHT + 296.0, 1004.4, 180))
	var bg := TextureRect.new()
	bg.texture = ScreenBackdrop.SANCTUARY
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.56, 0.76, 0.59, 0.9)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emerald_summary.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emerald_summary.clip_contents = true
	var shade := Panel.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_theme_stylebox_override("panel", EmeraldHeroes.textured_plate(EmeraldHeroes.LIGHT_PANEL, 24))
	_emerald_summary.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Emerald.label(_emerald_summary, "Heróis da equipe", Rect2(23, 4, 310, 44), 32)
	Type.label(title, Type.FONT_DISPLAY, 34, Type.INK)
	_emerald_count = Emerald.label(_emerald_summary, "", Rect2(326, 5, 158, 44), 27, Type.GOLD_INK)
	Type.label(_emerald_count, Type.FONT_NUMERIC, 27, Type.GOLD_INK)
	_emerald_manage = EmeraldHeroes.button(_emerald_summary, "Gerenciar equipe", Rect2(688, 5, 288, 44), 26)
	_emerald_manage.name = "ManageTeam"
	for i in range(2):
		var member := Control.new()
		member.name = "TeamMember%d" % i
		member.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_emerald_summary.add_child(member)
		Emerald.rect(member, Rect2(22 + i * 146, 51, 136, 121))
		var frame := TextureRect.new()
		frame.name = "Frame"
		frame.texture = EmeraldHeroes.AVAILABLE
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		member.add_child(frame)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var portrait := TextureRect.new()
		portrait.name = "Portrait"
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		member.add_child(portrait)
		Emerald.fit(portrait, Rect2(6, 3, 124, 89))
		var caption := Emerald.label(member, "", Rect2(3, 91, 130, 28), 25)
		caption.name = "Caption"
		Type.label(caption, Type.FONT_DISPLAY, 25)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var member_fx: Control = EmeraldHeroes.effects(member, "selection")
		member_fx.hide()
		_emerald_members.append(member)
	var bond_icon := TextureRect.new()
	bond_icon.texture = preload("res://icons/heroes_bond.svg")
	bond_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emerald_summary.add_child(bond_icon)
	Emerald.fit(bond_icon, Rect2(320, 65, 58, 58))
	var divider := ColorRect.new()
	divider.color = Color("#759480")
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emerald_summary.add_child(divider)
	Emerald.rect(divider, Rect2(310, 52, 2, 115))
	_emerald_bond_name = Emerald.label(_emerald_summary, "", Rect2(391, 52, 580, 36), 30, Type.GOLD_INK)
	Type.label(_emerald_bond_name, Type.FONT_TITLE, 30, Type.GOLD_INK)
	_emerald_bond_name.clip_text = true
	_emerald_bond_detail = Emerald.label(_emerald_summary, "", Rect2(391, 88, 580, 35), 26, Type.SECONDARY)
	_emerald_bond_detail.clip_text = true
	_emerald_bond_progress = ProgressBar.new()
	_emerald_bond_progress.name = "BondProgress"
	_emerald_bond_progress.show_percentage = false
	_emerald_bond_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emerald_bond_progress.add_theme_stylebox_override("background", EmeraldHeroes.textured_plate(preload("res://ui/emerald/bond_track.svg"), 5))
	_emerald_bond_progress.add_theme_stylebox_override("fill", EmeraldHeroes.textured_plate(preload("res://ui/emerald/bond_fill.svg"), 5))
	_emerald_summary.add_child(_emerald_bond_progress)
	Emerald.rect(_emerald_bond_progress, Rect2(391, 140, 580, 13))
	_emerald_action = EmeraldHeroes.button(_emerald_summary, "", Rect2(391, 127, 580, 43), 25)
	_emerald_action.name = "TeamAction"
	_emerald_action.hide()

func _on_emerald_bond_changed(_key: String) -> void:
	_refresh_emerald_summary()

func _refresh_emerald_summary() -> void:
	if not is_instance_valid(_emerald_summary):
		return
	var team: Array = _roster.call("get_team_ids")
	var selected := StringName(_roster.call("get_selected_hero_id"))
	_emerald_count.text = "%d/%d ativos" % [team.size(), int(_roster.call("get_max_team_size"))]
	for i in range(_emerald_members.size()):
		var member := _emerald_members[i]
		var image := member.get_node("Portrait") as TextureRect
		var caption := member.get_node("Caption") as Label
		var frame := member.get_node("Frame") as TextureRect
		if i < team.size():
			var id := StringName(team[i])
			var profile := _roster.call("get_profile", id) as HeroProfile
			image.texture = _emerald_portrait(id)
			caption.text = profile.display_name if profile != null else String(id)
			frame.texture = EmeraldHeroes.SELECTED if id == selected else EmeraldHeroes.AVAILABLE
			(member.get_node("EmeraldFX") as Control).visible = id == selected
		else:
			image.texture = null
			caption.text = "Vazio"
			frame.texture = EmeraldHeroes.AVAILABLE
			(member.get_node("EmeraldFX") as Control).hide()
	if team.size() == 2:
		var bond: Dictionary = get_node("/root/BondManager").call("describe", StringName(team[0]), StringName(team[1]))
		_emerald_bond_name.text = str(bond.get("name", "Vínculo Beastbond"))
		var bond_level: int = int(bond.get("level", 1))
		_emerald_bond_detail.text = "Nv. %d/5 · Potência +%s%%" % [bond_level, str(snappedf(float(bond.get("power", 0.0)) * 100.0, 0.1))]
		var thresholds: Array = preload("res://scripts/heroes/bond_catalog.gd").THRESHOLDS
		var lower: int = int(thresholds[clampi(bond_level - 1, 0, 4)])
		_emerald_bond_progress.max_value = maxf(1.0, float(bond.get("next_xp", 100)) - lower)
		_emerald_bond_progress.value = _emerald_bond_progress.max_value if bond_level >= 5 else clampf(float(bond.get("xp", 0)) - lower, 0, _emerald_bond_progress.max_value)
	else:
		_emerald_bond_name.text = "Vínculo Beastbond"
		_emerald_bond_detail.text = "Forme uma dupla para ativar"
	Type.fit_width(_emerald_bond_name, 576, 30, 22)
	Type.fit_width(_emerald_bond_detail, 576, 26, 20)
	_emerald_bond_progress.visible = team.size() == 2 and not _emerald_managing
	_emerald_manage.text = "Concluir" if _emerald_managing else "Gerenciar equipe"
	_emerald_action.visible = _emerald_managing
	var state := StringName(_roster.call("get_action_state", selected))
	var profile := _roster.call("get_profile", selected) as HeroProfile
	var display_name := profile.display_name if profile != null else String(selected)
	match state:
		&"in_team":
			_emerald_action.text = "Remover " + display_name
		&"add":
			_emerald_action.text = "Adicionar " + display_name
		&"full":
			_emerald_action.text = "Equipe cheia"
		_:
			_emerald_action.text = "Herói bloqueado"
	_emerald_action.disabled = state not in [&"in_team", &"add"]

func apply_emerald_layout(top: float, bottom: float) -> void:
	if not _emerald_enabled or not is_instance_valid(_scroll_container):
		return
	var content := get_node("../Conteudo") as Control
	content.scale = Vector2.ONE
	content.position = Vector2(0, Emerald.COMPACT_HEADER_HEIGHT + 12.0 + top)
	content.size = Vector2(1080, maxf(1.0, Emerald.NAV_TOP - bottom - content.position.y))
	var carousel := content.get_node("Escolha_Seu_Heroi") as Control
	var summary_top := carousel.position.y + carousel.size.y + 12.0
	var summary_height := _emerald_summary.size.y if is_instance_valid(_emerald_summary) else 180.0
	_scroll_container.position.y = summary_top + summary_height + 12.0
	_scroll_container.size.y = maxf(1.0, content.size.y - _scroll_container.position.y - 12.0)
	_scroll_track.position.y = _scroll_container.position.y
	_scroll_track.size.y = _scroll_container.size.y
	if is_instance_valid(_emerald_summary):
		_emerald_summary.position.y = content.position.y + summary_top
	_fit_emerald_bonds()
	_update_scroll_thumb()

func _fit_emerald_bonds() -> void:
	if not is_instance_valid(_bond_screen):
		return
	var factor := minf(1.0, _scroll_container.size.y / 1240.0)
	_bond_screen.scale = Vector2.ONE * factor
	_bond_screen.position = Vector2((1080.0 - PANEL_WIDTH * factor) * 0.5, _scroll_container.position.y)

# Crop only presentation portraits, never change the original sprites/atlases.
# Cache per controller, so refreshing hero stats does not re-read bitmaps.
func _emerald_portrait(id: StringName) -> Texture2D:
	if _emerald_portraits.has(id):
		return _emerald_portraits[id] as Texture2D
	var source := _portrait_texture(id)
	if source == null:
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		return source
	var used: Rect2i = image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return source
	var region := Rect2(used)
	region.size.y = maxf(1.0, region.size.y * 0.70)
	var cropped := AtlasTexture.new()
	cropped.atlas = source
	cropped.region = region
	cropped.filter_clip = true
	_emerald_portraits[id] = cropped
	return cropped
