extends Node

@onready var _root: Control = get_parent() as Control
@onready var _hero_roster: Node = get_node("/root/HeroRoster")
@onready var _reward_manager: Node = get_node("/root/RewardManager")

var _level_experience_label: Label
var _currency_label: Label

func _ready() -> void:
	_level_experience_label = _root.get_node("Conteudo/HeroScroll/ScrollContent/Destaque/Identidade/Nivel_1") as Label
	_currency_label = _root.get_node_or_null("Cabecalho/Recursos/Moedas/12_450") as Label
	if _level_experience_label != null:
		_level_experience_label.offset_right = 996.0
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
	_level_experience_label.text = "NÍVEL %d · XP %d/%d" % [
		profile.level,
		profile.experience,
		required_xp,
	]

func _on_hero_progress_changed(hero_id: StringName) -> void:
	if hero_id == StringName(_hero_roster.call("get_selected_hero_id")):
		_refresh_hero(hero_id)

func _refresh_currency(balance: int) -> void:
	if _currency_label == null:
		return
	_currency_label.text = str(_reward_manager.call("format_currency", balance))
