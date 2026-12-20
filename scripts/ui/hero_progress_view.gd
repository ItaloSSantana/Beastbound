extends Node
const Services = preload("res://scripts/core/service_access.gd")
# HeroesController owns level and XP presentation. Only the standalone header
# needs this adapter; the persistent shell owns its own currency label.
@onready var _root: Control = get_parent() as Control
@onready var _reward_manager: Node = Services.resolve(self, &"RewardManager")
var _currency_label: Label

func _ready() -> void:
	_currency_label = _root.get_node_or_null("Cabecalho/Recursos/Moedas/12_450") as Label
	if _currency_label == null:
		return
	_reward_manager.connect("currency_changed", Callable(self, "_refresh_currency"))
	_refresh_currency(_reward_manager.call("get_currency_balance"))

func _refresh_currency(balance: int) -> void:
	if is_instance_valid(_currency_label):
		_currency_label.text = str(_reward_manager.call("format_currency", balance))
