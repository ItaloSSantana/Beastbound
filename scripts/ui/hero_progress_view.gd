extends Node

@onready var _root: Control = get_parent() as Control
@onready var _hero_roster: Node = get_node("/root/HeroRoster")
@onready var _reward_manager: Node = get_node("/root/RewardManager")

var _level_experience_label: Label
var _currency_label: Label
var _attribute_experience_label: Label

func _ready() -> void:
	_level_experience_label = _root.get_node("Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/Nivel_1") as Label
	_currency_label = _root.get_node_or_null("Cabecalho/Recursos/Moedas/12_450") as Label
	_attribute_experience_label = _root.get_node("Conteudo/HeroScroll/ScrollContent/Atributos/ExperienceLabel") as Label
	_hero_roster.connect("selected_hero_changed", Callable(self, "_refresh_hero"))
	_hero_roster.connect("hero_progress_changed", Callable(self, "_on_hero_progress_changed"))
	_reward_manager.connect("currency_changed", Callable(self, "_refresh_currency"))
	_refresh_hero(_hero_roster.call("get_selected_hero_id"))
	_refresh_currency(_reward_manager.call("get_currency_balance"))

func _refresh_hero(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null or _level_experience_label == null:
		return
	var required_xp := profile.experience_needed_for_next_level()
	_attribute_experience_label.text = "Experiência · %d / %d" % [profile.experience, required_xp]
	_level_experience_label.text = "NÍVEL %d" % profile.level
	var fill := _root.get_node_or_null("Conteudo/HeroScroll/ScrollContent/Atributos/ExperienceTrackA31/ExperienceFillA31") as Control
	if fill != null:
		fill.size.x = 961.2 * clampf(float(profile.experience) / float(maxi(required_xp, 1)), 0.0, 1.0)
	_center_identity_meta()

func _center_identity_meta() -> void:
	var identity := _level_experience_label.get_parent() as Control
	var class_label := identity.get_node("Guerreiro") as Label
	var diamond := identity.get_node("heroes_diamond") as TextureRect
	var class_width := class_label.get_theme_font("font").get_string_size(class_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, class_label.get_theme_font_size("font_size")).x
	var level_width := _level_experience_label.get_theme_font("font").get_string_size(_level_experience_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _level_experience_label.get_theme_font_size("font_size")).x
	var gap := 15.0
	var start := 0.0
	class_label.position = Vector2(start, 0.0)
	class_label.size.x = class_width
	diamond.position = Vector2(start + class_width + gap, 0.0)
	_level_experience_label.position = Vector2(start + class_width + gap, 0.0)
	_level_experience_label.size.x = level_width + 4.0

func _on_hero_progress_changed(hero_id: StringName) -> void:
	if hero_id == StringName(_hero_roster.call("get_selected_hero_id")):
		_refresh_hero(hero_id)

func _refresh_currency(balance: int) -> void:
	if _currency_label == null:
		return
	_currency_label.text = str(_reward_manager.call("format_currency", balance))
