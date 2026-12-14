extends SceneTree

const Manager = preload("res://scripts/build_presets/build_preset_manager.gd")
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Profile = preload("res://scripts/heroes/hero_profile.gd")
const TEST_PATH := "user://build_presets_core_test.cfg"

class FakeRoster extends Node:
	var profiles: Dictionary = {}
	func get_profile(id: StringName) -> HeroProfile:
		return profiles.get(id) as HeroProfile

class FakeRewards extends Node:
	var equipped: Dictionary = {}
	var quantities: Dictionary = {}
	var currency_balance := 1000
	func get_equipment(hero_id: StringName) -> Dictionary:
		return (equipped.get(hero_id, {}) as Dictionary).duplicate(true)
	func get_item_quantity(item_id: StringName) -> int:
		return int(quantities.get(item_id, 0))
	func get_equipment_owner(item_id: StringName) -> StringName:
		for hero_id in equipped:
			if item_id in equipped[hero_id].values():
				return StringName(hero_id)
		return &""
	func get_currency_balance() -> int:
		return currency_balance

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var roster := FakeRoster.new()
	var rewards := FakeRewards.new()
	var hero := Profile.new(&"tigran", "Tigran", "Guerreiro", true, 100, 100, 12, 5, 1.0, 5)
	hero.equipped_skills = [&"brutal"]
	hero.skill_modes[&"brutal"] = false
	roster.profiles[&"tigran"] = hero
	rewards.equipped[&"tigran"] = {&"weapon": &"training_sword"}
	rewards.quantities[&"training_sword"] = 1
	var manager := Manager.new()
	manager.configure(roster, rewards, null, TEST_PATH)
	_check(manager.list_presets(&"tigran").is_empty(), "fresh store has no presets")
	_check(not bool(manager.create_from_current(&"tigran", "  ").get("ok", false)), "empty name rejected")
	var created := manager.create_from_current(&"tigran", " Lança ")
	_check(bool(created.get("ok", false)), "preset captures live references and hero build")
	var preset: Dictionary = created.get("preset", {})
	var preset_id := StringName(preset.get("preset_id", &""))
	_check(preset.get("equipment", {}).get(&"weapon") == &"training_sword", "equipment stored as item ID reference")
	_check(preset.get("talents", {}) == hero.talent_ranks and preset.get("skills", []).has(&"brutal"), "talent ranks and active skills captured")
	_check(preset.get("skill_modes", {}).get("brutal") == false, "skill mode captured")
	var before_stats := hero.effective_attributes()
	var before_equipment := rewards.get_equipment(&"tigran")
	var preview := manager.preview_apply(&"tigran", preset_id)
	_check(bool(preview.get("can_apply", false)) and preview.has("before") and preview.has("after"), "valid build produces an attribute preview")
	_check(hero.effective_attributes() == before_stats and rewards.get_equipment(&"tigran") == before_equipment, "preview leaves live stats and equipment unchanged")
	hero.invest_talent("force")
	var talent_preview := manager.preview_apply(&"tigran", preset_id)
	_check(int(talent_preview.get("changes", {}).get("talent_reset_cost", -1)) == 500, "talent difference reports existing roster reset cost")
	rewards.currency_balance = 100
	var insufficient_cost := manager.preview_apply(&"tigran", preset_id)
	_check(not bool(insufficient_cost.get("can_apply", true)) and insufficient_cost.get("errors", []).has("insufficient_talent_reset_currency:500:100"), "preview blocks talent reset when existing currency is insufficient")
	rewards.currency_balance = 1000
	_check(not bool(manager.apply_preset(&"tigran", preset_id).get("ok", false)), "apply refuses without atomic integration handler")
	var escaped := manager.get_preset(&"tigran", preset_id)
	escaped["name"] = "mutated copy"
	_check(manager.get_preset(&"tigran", preset_id)["name"] == "Lança", "read API returns defensive copies")
	var duplicated := manager.duplicate_preset(&"tigran", preset_id, "Cópia")
	_check(bool(duplicated.get("ok", false)) and duplicated["preset"]["preset_id"] != preset_id, "duplicate gets independent identity")
	var renamed := manager.rename_preset(&"tigran", StringName(duplicated["preset"]["preset_id"]), "Defesa")
	_check(bool(renamed.get("ok", false)) and renamed["preset"]["name"] == "Defesa", "preset can be renamed")
	var third := manager.create_from_current(&"tigran", "Atual")
	_check(bool(third.get("ok", false)) and manager.list_presets(&"tigran").size() == 3, "per-hero default limit is three")
	_check(not bool(manager.create_from_current(&"tigran", "Quarto").get("ok", false)), "fourth preset rejected")
	var reloaded := Manager.new()
	reloaded.configure(roster, rewards, null, TEST_PATH)
	_check(reloaded.list_presets(&"tigran").size() == 3, "presets persist and reload")
	_check(reloaded.delete_preset(&"tigran", StringName(duplicated["preset"]["preset_id"])) and reloaded.list_presets(&"tigran").size() == 2, "delete persists")
	rewards.equipped[&"tigran"] = {}
	rewards.quantities[&"training_sword"] = 0
	var unavailable := reloaded.preview_apply(&"tigran", preset_id)
	_check(not bool(unavailable.get("can_apply", false)) and unavailable.get("errors", []).has("equipment_unavailable_or_owned:training_sword"), "missing gear blocks the whole preset preview")
	_cleanup([roster, rewards])
	print("Build presets core: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: " + label)

func _cleanup(nodes: Array[Node]) -> void:
	for node in nodes:
		node.free()
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
