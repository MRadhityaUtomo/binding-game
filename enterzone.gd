extends Area2D
@export var one_use := true

func _ready() -> void:
	connect("body_entered", Callable(self, "_on_body_entered"))

func _on_body_entered(body: Node) -> void:
	if body == null or not body.has_node("PossessionManager"):
		return

	var dash_manager = body.get_node("DashManager")
	var possession_manager = body.get_node("PossessionManager")

	if dash_manager and dash_manager.is_dashing:
		possession_manager.possess(self)
