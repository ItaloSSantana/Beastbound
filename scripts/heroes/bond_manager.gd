extends Node

const SavePaths = preload("res://scripts/persistence/save_path_repository.gd")

signal bond_changed(key: String)
const Catalog = preload("res://scripts/heroes/bond_catalog.gd")
const TestMode = preload("res://scripts/heroes/talent_test_mode.gd")
var persistence_test_path := ""
var _xp: Dictionary = {}
var _timed: Dictionary = {}
var _charges: Dictionary = {}
var _phase_awarded := false
var _simulation_effects_enabled := true

# Only headless script experiments may suppress effects; XP still accrues.
func set_simulation_effects_enabled(enabled: bool) -> void:
	if OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s"):
		_simulation_effects_enabled = enabled
		clear_combat()

var _account_initialized := false

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--auth-scoped-dev"):
		var bootstrap := get_node_or_null("/root/AuthBootstrap")
		if bootstrap == null or not bool(bootstrap.call("is_account_prepared")):
			return
	initialize_account_runtime()

func initialize_account_runtime() -> void:
	if _account_initialized:
		return
	_account_initialized = true
	if TestMode.enabled():
		persistence_test_path = "user://beastbond_talent_test.cfg"
	_load_progress()
	# Explicit opt-in, only inside the already isolated debug sandbox.
	if TestMode.enabled() and OS.get_cmdline_user_args().has("--bond-test"):
		for key in Catalog.DEFINITIONS:
			_xp[key] = int(Catalog.THRESHOLDS[-1])
		_save_progress()

func get_xp(key: String) -> int:
	return int(_xp.get(key, 0))

func describe(first: StringName, second: StringName) -> Dictionary:
	var key := Catalog.pair_key(first, second)
	if key.is_empty():
		return {}
	var result: Dictionary = Catalog.DEFINITIONS[key].duplicate()
	var xp := get_xp(key)
	var level := Catalog.level_for_xp(xp)
	result.merge({"key": key, "xp": xp, "level": level, "power": Catalog.power(key, xp), "next_xp": int(Catalog.THRESHOLDS[mini(level, 4)])})
	return result

func begin_battle() -> void:
	_phase_awarded = false
	clear_combat()

func clear_combat() -> void:
	_timed.clear()
	_charges.clear()

func award_phase(party: Array, total_waves: int, boss: bool = false) -> int:
	# Only called from campaign victory. A fresh attempt resets the guard.
	if party.size() != 2 or total_waves <= 0 or _phase_awarded:
		return 0
	var first := party[0] as CombatantData
	var second := party[1] as CombatantData
	if first == null or second == null or first.is_enemy or second.is_enemy:
		return 0
	var key := Catalog.pair_key(first.species_id, second.species_id)
	if key.is_empty():
		return 0
	_phase_awarded = true
	var previous := get_xp(key)
	var next := mini(int(Catalog.THRESHOLDS[-1]), previous + Catalog.phase_xp(total_waves, boss))
	if next != previous:
		if not _commit_bond(key, next):
			_phase_awarded = false
			return 0
	return next - previous

## Applies affinity for already completed offline phases as one batched save.
## The caller derives completed runs from confirmed live performance samples.
func award_offline_phase(hero_ids: Array, amount: int) -> bool:
	if hero_ids.size() != 2 or amount <= 0:
		return false
	var first_id := StringName(hero_ids[0])
	var second_id := StringName(hero_ids[1])
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null:
		return false
	for hero_id in [first_id, second_id]:
		var profile: Variant = roster.call("get_profile", hero_id)
		if profile == null or not bool(profile.is_unlocked):
			return false
	var key := Catalog.pair_key(first_id, second_id)
	if key.is_empty():
		return true
	var previous := get_xp(key)
	var next := mini(int(Catalog.THRESHOLDS[-1]), previous + amount)
	if next == previous:
		return true
	return _commit_bond(key, next)

func _commit_bond(key: String, next: int) -> bool:
	var previous := _xp.duplicate(true)
	var operation := func() -> bool:
		_xp[key] = next
		if not _save_progress():
			return false
		bond_changed.emit(key)
		return true
	var saver := get_node_or_null("/root/SaveManager")
	var script_fixture := OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s")
	if saver == null or bool(saver.call("is_transaction_active")) or (script_fixture and not OS.get_cmdline_user_args().has("--quality-transactions")):
		var ok := bool(operation.call())
		if not ok:
			_xp = previous
		return ok
	if not _save_progress():
		return false
	var paths: PackedStringArray = saver.call("_domain_files")
	var result: Dictionary = saver.call("transaction", "bond:" + key, paths, operation)
	if bool(result.get("ok", false)):
		return true
	_xp = previous
	for entry in [["PermanentProgressManager", "load_state"], ["CollectionManager", "_load_state"]]:
		var consumer := get_node_or_null("/root/" + String(entry[0]))
		if consumer != null:
			consumer.call(String(entry[1]))
	return false

func active(party: Array) -> Dictionary:
	if not _simulation_effects_enabled or party.size() != 2:
		return {}
	var first := party[0] as CombatantData
	var second := party[1] as CombatantData
	if first == null or second == null or first.is_enemy or second.is_enemy or not first.is_alive() or not second.is_alive():
		clear_combat()
		return {}
	return describe(first.species_id, second.species_id)

func advance(delta: float) -> void:
	if _timed.is_empty():
		return
	for key in _timed.keys():
		_timed[key] = float(_timed[key]) - maxf(0.0, delta)
		if float(_timed[key]) <= 0.0:
			_timed.erase(key)

func _mark(key: String, unit: CombatantData, duration: float) -> void:
	_timed[key + ":" + String(unit.id)] = duration

func _marked(key: String, unit: CombatantData) -> bool:
	return _timed.has(key + ":" + String(unit.id))

func _in_party(party: Array, unit: CombatantData) -> bool:
	return unit != null and unit in party and not unit.is_enemy and unit.is_alive()

func defense_scale(party: Array, attacker: CombatantData, target: CombatantData) -> float:
	var bond := active(party)
	if bond.get("kind") == "armor_break" and _in_party(party, attacker) and target.is_enemy and _marked("armor", target):
		return 1.0 - float(bond["power"])
	return 1.0

func modify_hit(party: Array, attacker: CombatantData, target: CombatantData, result: Dictionary) -> Dictionary:
	var bond := active(party)
	var power := float(bond.get("power", 0.0))
	if power <= 0.0 or int(result.get("damage", 0)) <= 0:
		return result
	var kind := str(bond["kind"])
	if attacker.is_enemy and _in_party(party, target) and target.species_id == &"brutus" and bool(result.get("blocked", false)):
		match kind:
			"block_charge": _charges["maeron"] = true
			"armor_break": _mark("armor", attacker, 5.0)
			"block_critical": _mark("critical", attacker, 5.0)
	if not _in_party(party, attacker) or not target.is_enemy:
		return result
	var bonus := 0.0
	match kind:
		"block_charge":
			if attacker.species_id == &"tigran" and _charges.erase("maeron"):
				bonus = power
		"direct_damage":
			bonus = power
		"heal_damage":
			if _marked("heal", attacker):
				bonus = power
		"execution":
			if float(target.current_hp) / float(maxi(1, target.max_hp)) < 0.30:
				bonus = power
		"block_critical":
			if bool(result.get("critical", false)) and _marked("critical", target):
				bonus = power
		"afflicted_damage":
			if not target.status_effects.effects.is_empty():
				bonus = power
		"critical_mark":
			if _marked("vulnerable", target):
				bonus = power
			if attacker.species_id == &"niko" and bool(result.get("critical", false)):
				_mark("vulnerable", target, 4.0)
	if bonus > 0.0:
		result["damage"] = maxi(1, roundi(float(result["damage"]) * (1.0 + bonus)))
		for key in ["physical", "magic"]:
			if result.has(key):
				result[key] = float(result[key]) * (1.0 + bonus)
		var elemental: Dictionary = result.get("elemental", {})
		for key in elemental:
			elemental[key] = float(elemental[key]) * (1.0 + bonus)
	return result

func on_heal(party: Array, caster: CombatantData, recipient: CombatantData) -> void:
	var bond := active(party)
	if float(bond.get("power", 0.0)) <= 0.0 or not _in_party(party, caster) or not _in_party(party, recipient) or caster.species_id != &"luma":
		return
	match str(bond["kind"]):
		"heal_damage": _mark("heal", recipient, 5.0)
		"heal_retaliation": _charges["bramor"] = true

func retaliation_multiplier(party: Array, guardian: CombatantData) -> float:
	var bond := active(party)
	if bond.get("kind") == "heal_retaliation" and _in_party(party, guardian) and guardian.species_id == &"brutus" and _charges.erase("bramor"):
		return 1.0 + float(bond["power"])
	return 1.0

func effect_multiplier(party: Array, caster: CombatantData) -> float:
	var bond := active(party)
	if bond.get("kind") == "effect_power" and _in_party(party, caster):
		return 1.0 + float(bond["power"])
	return 1.0

func _save_path() -> String:
	return SavePaths.resolve("user://beastbond.cfg") if persistence_test_path.is_empty() else persistence_test_path

func _persistence_enabled() -> bool:
	return not persistence_test_path.is_empty() or (not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s"))

func _save_progress() -> bool:
	if not _persistence_enabled():
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("beastbond", "version", 1)
	cfg.set_value("beastbond", "xp", _xp)
	var target := _save_path()
	var saver := get_node_or_null("/root/SaveManager")
	var saved := bool(saver.call("save_config_atomic", cfg, target)) if saver != null else cfg.save(target) == OK
	if not saved:
		push_error("Beastbond save failed: %s" % target)
	return saved

func _load_progress() -> void:
	_xp.clear()
	if not _persistence_enabled():
		return
	var cfg := ConfigFile.new()
	if cfg.load(_save_path()) != OK or cfg.get_value("beastbond", "version", 0) != 1:
		return
	var saved: Variant = cfg.get_value("beastbond", "xp", {})
	if saved is Dictionary:
		for key in Catalog.DEFINITIONS:
			var value: Variant = saved.get(key, 0)
			if value is int:
				_xp[key] = clampi(value, 0, int(Catalog.THRESHOLDS[-1]))
