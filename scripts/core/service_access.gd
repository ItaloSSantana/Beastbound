extends RefCounted
class_name ServiceAccess

## Presentation-side dependency lookup with a standalone-scene fallback.
## The composition root remains authoritative when the persistent shell exists.
static func resolve(owner: Node, service_name: StringName) -> Node:
	if owner == null:
		return null
	var composed := owner.get_node_or_null("/root/AppServices")
	if composed != null and composed.has_method("get_service"):
		var service := composed.call("get_service", service_name) as Node
		if service != null:
			return service
	return owner.get_node_or_null(NodePath("/root/" + String(service_name)))
