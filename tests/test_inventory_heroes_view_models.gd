extends SceneTree
const Inventory = preload("res://scripts/ui/inventory_view_model.gd")
const Heroes = preload("res://scripts/ui/heroes_view_model.gd")
class RewardsFixture extends Node:
	var locked := false
	func get_inventory() -> Dictionary:
		return {&"existing": 1}
	func get_reserved_inventory() -> Dictionary:
		return {&"new": 2}
	func get_inventory_capacity() -> int:
		return 2
	func get_inventory_used_slots() -> int:
		return 1
	func is_item_locked(id: StringName) -> bool:
		return id == &"locked" or (id == &"new" and locked)
	func equipped_count(id: StringName) -> int:
		return 1 if id == &"equipped" else 0
	func set_item_locked(_id: StringName, value: bool) -> bool:
		locked = value
		return true
class RosterFixture extends Node:
	signal selected_hero_changed(hero_id: StringName)
	signal team_changed
	signal hero_progress_changed(hero_id: StringName)
	var selected := &"first"
	var members: Array[StringName] = []
	func get_selected_hero_id() -> StringName:
		return selected
	func is_unlocked(id: StringName) -> bool:
		return id != &"locked"
	func select_hero(id: StringName) -> void:
		selected = id
		selected_hero_changed.emit(id)
	func get_action_state(id: StringName) -> StringName:
		return &"in_team" if members.has(id) else &"add"
	func add_to_team(id: StringName) -> void:
		members.append(id)
	func remove_from_team(id: StringName) -> void:
		members.erase(id)
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _run() -> void:
	var rewards := RewardsFixture.new()
	var inventory := Inventory.new()
	inventory.configure(rewards)
	_check(inventory.inventory(true).has(&"new"), "reserve query")
	_check(inventory.eligible_ids([&"new", &"locked", &"equipped"]) == [&"new"], "protected selection")
	_check(inventory.can_withdraw([&"existing", &"new"]), "withdraw uses distinct slots")
	_check(not inventory.can_withdraw([&"new", &"other"]), "capacity exceeded")
	_check(inventory.toggle_lock(&"new") and not inventory.eligible(&"new"), "lock delegated")
	var roster := RosterFixture.new()
	var heroes := Heroes.new()
	heroes.configure(roster)
	_check(not heroes.select(&"locked") and heroes.selected_id() == &"first", "locked hero not selected")
	_check(heroes.select(&"second"), "unlocked selection")
	heroes.apply_selected_action()
	_check(roster.members == [&"second"], "add delegated")
	heroes.apply_selected_action()
	_check(roster.members.is_empty(), "remove delegated")
	rewards.free()
	roster.free()
	quit(1 if failures else 0)
