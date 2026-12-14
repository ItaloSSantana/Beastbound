extends RefCounted

static func prepare(tree: SceneTree) -> void:
	var tutorial := tree.root.get_node("TutorialManager")
	tutorial.call("start_onboarding", true)
	tutorial.call("skip_tutorial")
