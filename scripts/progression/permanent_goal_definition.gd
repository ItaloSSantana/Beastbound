class_name PermanentGoalDefinition
extends Resource

## Data for a permanent achievement or long-term collection objective.
@export var goal_id: StringName = &""
@export var title := ""
@export_multiline var description := ""
@export var category: StringName = &"campaign"
@export_enum("achievement", "objective") var kind := "achievement"
@export var icon_path := ""
@export var secret := false
@export var prerequisites: Array[StringName] = []
## Each dictionary is a separate permanent tier: metric ID -> required total.
@export var milestones: Array[Dictionary] = []
## Intentionally empty until game-design approves permanent rewards.
@export var rewards: Dictionary = {}
