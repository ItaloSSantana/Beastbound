extends SceneTree

const Effects = preload("res://scripts/combat/status_effects.gd")

func _initialize() -> void:
	var statuses := Effects.new()
	if statuses.apply(&"stun", 5.0, 1.0, &"hero", 1.0, 0.5):
		_fail("resistência total")
		return
	if not statuses.apply(&"stun", 5.0, 1.0, &"hero", 0.0, 0.5):
		_fail("aplicação")
		return
	for index in 5:
		statuses.apply(&"stun", 20.0, 1.0, &"hero", 0.0, 0.5)
	if statuses.effects[&"stun"]["stacks"] != 3 or statuses.effects[&"stun"]["remaining"] != 10.0:
		_fail("limites")
		return
	statuses.advance(9.0)
	if not statuses.has(&"stun"):
		_fail("duração")
		return
	statuses.advance(1.0)
	if statuses.has(&"stun"):
		_fail("expiração")
		return
	var hero := CharacterCatalog.create_profile(&"tigran").create_combatant()
	hero.status_effects.apply(&"slow", 2.0, 0.5, &"enemy", 0.0, 0.5)
	hero.status_effects.apply(&"blind", 2.0, 0.4, &"enemy", 0.0, 0.5)
	var affected := hero.attributes()
	if not is_equal_approx(float(affected["speed"]), hero.attack_speed * 0.5) or not is_equal_approx(float(affected["accuracy"]), 0.6):
		_fail("lentidão e cegueira")
		return
	hero.status_effects.advance(2.0)
	if not is_equal_approx(float(hero.attributes()["speed"]), hero.attack_speed):
		_fail("restauração após expiração")
		return
	var periodic := Effects.new()
	periodic.apply(&"burn", 2.5, 8.0, &"hero", 0.0, 0.5)
	if periodic.advance(0.5).size() != 0 or periodic.advance(2.0).size() != 2 or periodic.has(&"burn"):
		_fail("pulsos periódicos e expiração")
		return
	print("PASS: resistência, acúmulo e expiração")
	quit(0)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
