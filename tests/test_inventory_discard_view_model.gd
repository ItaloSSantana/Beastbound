extends SceneTree
const VM = preload("res://scripts/ui/inventory_view_model.gd")
class RewardsFixture extends Node:
	var quantity := 3
	var locked := false
	var calls := 0
	func get_item_quantity(_id: StringName) -> int:
		return quantity
	func get_reserved_item_quantity(_id: StringName) -> int:
		return quantity
	func is_item_locked(_id: StringName) -> bool:
		return locked
	func discard_item(_id: StringName, amount: int) -> bool:
		calls += 1
		quantity -= amount
		return true
	func discard_items(_ids: Array) -> bool:
		calls += 1
		return true
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _run() -> void:
	var rewards := RewardsFixture.new()
	var vm := VM.new()
	vm.configure(rewards)
	var entries := [{"id": &"test", "quantity": 2, "reserve": false}]
	_check(not vm.confirm_discard(entries, true, false), "storage mismatch rejected")
	_check(not vm.confirm_discard(entries, false, true), "changed bulk quantity rejected")
	rewards.locked = true
	_check(not vm.confirm_discard(entries, false, false), "new lock rejected")
	_check(rewards.calls == 0, "no transaction on rejection")
	rewards.locked = false
	_check(vm.confirm_discard(entries, false, false) and rewards.quantity == 1, "confirmed quantity discarded")
	_check(not vm.confirm_discard(entries, false, false), "stale confirmation rejected")
	rewards.free()
	quit(1 if failures else 0)
