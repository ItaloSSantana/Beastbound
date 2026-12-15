class_name StatusEffects
extends RefCounted

const VALID := [&"stun", &"freeze", &"silence", &"slow", &"bleed", &"burn", &"poison", &"root", &"blind", &"curse"]
const MAX_DURATION := 10.0
const MAX_STACKS := 3
var effects: Dictionary = {}
var revision := 0

func apply(kind: StringName, duration: float, potency: float, source: StringName, resistance: float, roll: float) -> bool:
	if kind not in VALID or duration <= 0.0 or roll < clampf(resistance, 0.0, 1.0):
		return false
	var prior: Dictionary = effects.get(kind, {})
	effects[kind] = {"remaining": maxf(float(prior.get("remaining", 0.0)), minf(duration, MAX_DURATION)), "potency": maxf(float(prior.get("potency", 0.0)), maxf(0.0, potency)), "stacks": mini(MAX_STACKS, int(prior.get("stacks", 0)) + 1), "source": source, "elapsed": float(prior.get("elapsed", 0.0))}
	revision += 1
	return true

func advance(delta: float) -> Array[Dictionary]:
	var ticks: Array[Dictionary] = []
	if delta <= 0.0:
		return ticks
	for kind in effects.keys():
		var effect: Dictionary = effects[kind]
		if kind in [&"bleed", &"burn", &"poison"]:
			var elapsed := float(effect.get("elapsed", 0.0)) + minf(delta, float(effect["remaining"]))
			var count := floori(elapsed)
			effect["elapsed"] = elapsed - count
			for tick in count:
				ticks.append({"kind": kind, "potency": float(effect["potency"]) * int(effect["stacks"]), "source": effect["source"]})
		effect["remaining"] = float(effect["remaining"]) - delta
		if float(effect["remaining"]) <= 0.0:
			effects.erase(kind)
			revision += 1
	return ticks

# Balance Lab only. Return the exact number of ticks before the first
# expiry or periodic damage. Match advance's arithmetic and comparisons.
# Never mutate effects or revision while calculating the horizon.
func lab_quiet_horizon(limit: int, delta: float) -> int:
	var safe := maxi(0, limit)
	if delta <= 0.0:
		return safe
	for kind in effects:
		var effect: Dictionary = effects[kind]
		var remaining := float(effect["remaining"])
		var elapsed := float(effect.get("elapsed", 0.0))
		var periodic: bool = kind in [&"bleed", &"burn", &"poison"]
		var count := 0
		while count < safe:
			if periodic:
				elapsed += minf(delta, remaining)
				if floori(elapsed) > 0:
					break
			remaining -= delta
			if remaining <= 0.0:
				break
			count += 1
		safe = count
		if safe == 0:
			break
	return safe

func has(kind: StringName) -> bool:
	return effects.has(kind)

func potency(kind: StringName) -> float:
	return float((effects.get(kind, {}) as Dictionary).get("potency", 0.0))

func remove(kind: StringName) -> void:
	if effects.erase(kind):
		revision += 1

func clear() -> void:
	if not effects.is_empty():
		effects.clear()
		revision += 1
