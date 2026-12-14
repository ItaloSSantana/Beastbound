extends SceneTree

const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const TransferModal = preload("res://scripts/ui/equipment_transfer_modal.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var rewards := root.get_node("RewardManager")
	var roster := root.get_node("HeroRoster")
	var path := "user://.equipment_transfer_modal.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	rewards.set("persistence_test_path", path)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91277
	var item_id: StringName = Catalog.generate_reforged(rng, 10, 91277, Catalog.TEMPLATES[6], 0)
	rewards.set("_inventory", {item_id: 1, &"training_armor": 1})
	rewards.set("_reserved_inventory", {})
	rewards.set("_locked_items", {})
	rewards.set("_equipped", {&"tigran": {&"armor": item_id}, &"fyra": {&"armor": &"training_armor"}})
	rewards.call("_refresh_equipment", &"tigran")
	rewards.call("_refresh_equipment", &"fyra")
	var modal := TransferModal.new()
	modal.item_id = item_id
	modal.source_hero_id = &"tigran"
	root.add_child(modal)
	await process_frame
	_check(modal.get_node_or_null("EquipmentTransferPanel") != null, "modal de transferência cria o painel bloqueante")
	var target_button := modal.find_child("Destination_fyra", true, false) as Button
	_check(target_button != null, "modal lista herói desbloqueado como destino")
	if target_button != null:
		target_button.pressed.emit()
	_check(modal.get("_confirm_button").disabled == false, "selecionar destino habilita confirmação após prévia real")
	var preview_label := modal.get("_preview_label") as Label
	_check(preview_label != null and preview_label.text.contains("Origem") and preview_label.text.contains("Destino"), "modal exibe comparação da origem e destino")
	var confirm := modal.get("_confirm_button") as Button
	if confirm != null:
		confirm.pressed.emit()
	await process_frame
	_check(not is_instance_valid(modal), "confirmação executa a transferência e fecha o modal")
	_check(StringName(rewards.call("get_equipment", &"fyra").get(&"armor", &"")) == item_id, "equipamento chega ao herói selecionado sem duplicação")
	_check(StringName(rewards.call("get_equipment", &"tigran").get(&"armor", &"")) != item_id and int(rewards.call("get_item_quantity", &"training_armor")) == 1, "item substituído permanece pertencendo ao jogador")
	Catalog.instances.erase(item_id)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Equipment transfer modal: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	checks += 1
	print("%s %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		failures += 1
		push_error(label)
