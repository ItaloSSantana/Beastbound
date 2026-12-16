extends RefCounted
## Deterministic clock calculation; caller commits the state and emits events.

static func refresh(balance: int, next_at: int, now: int, maximum: int, interval: int) -> Dictionary:
	if balance >= maximum:
		return {"balance": balance, "next_at": 0, "save": false, "changed": false}
	if next_at <= 0 or next_at > now + interval:
		return {"balance": balance, "next_at": now + interval, "save": true, "changed": false}
	if now < next_at:
		return {"balance": balance, "next_at": next_at, "save": false, "changed": false}
	var recovered := mini(maximum - balance, 1 + floori(float(now - next_at) / interval))
	balance += recovered
	return {"balance": balance, "next_at": 0 if balance >= maximum else next_at + recovered * interval, "save": true, "changed": true}
