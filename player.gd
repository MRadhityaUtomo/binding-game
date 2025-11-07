extends CharacterBody2D

const WALK_SPEED := 300.0

@onready var dash_manager: Node = $DashManager
@onready var possession_manager: Node = $PossessionManager
@onready var sprite: Sprite2D = $Sprite2D

signal possessed(target)

# New: lock flag
var is_locked_out := false

func _ready() -> void:
	add_to_group("player")  # allow HUD to find the player
	dash_manager.player = self
	possession_manager.player = self
	possession_manager.connect("possessed", Callable(self, "_on_possessed"))

func _physics_process(delta: float) -> void:
	sprite.look_at(get_global_mouse_position())

	# Step 1: update cooldowns
	dash_manager.update_cooldown(delta)

	# Step 2: global inputs (only if not locked)
	if not is_locked_out:
		handle_global_inputs()

	# Step 3: select active state
	if possession_manager.is_possessing:
		possession_manager.process_possession(delta)
	elif dash_manager.is_dashing:
		dash_manager.process_dash(delta)
	elif dash_manager.is_exit_dashing:
		dash_manager.process_exit_dash(delta)
	else:
		process_movement(delta)

	move_and_slide()

func can_start_possession() -> bool:
	# Check if possession dash is allowed
	if dash_manager.must_exit_before_possession and not dash_manager.has_exited_since_last_possession:
		print("⚠ You must Exit Dash before another possession.")
		return false
	return true


func handle_global_inputs() -> void:
	if Input.is_action_just_pressed("dash") and not possession_manager.is_possessing:
		if can_start_possession():
			dash_manager.start_dash()

	if Input.is_action_just_pressed("exit_dash") and possession_manager.is_possessing:
		possession_manager.release_possession()
		dash_manager.start_exit_dash()

func process_movement(delta: float) -> void:
	var input_vector := Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	)

	if input_vector.length() > 0.0:
		velocity = input_vector.normalized() * WALK_SPEED
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 2000.0 * delta)

func _on_possessed(target):
	emit_signal("possessed", target)

# === External hooks from DashManager ===

# Called by DashManager when weak exit starts
func lock_actions_during_weak_exit(duration: float) -> void:
	if is_locked_out:
		return
	is_locked_out = true
	print("🔒 Locked out for %.2f seconds" % duration)
	await get_tree().create_timer(duration).timeout
	is_locked_out = false
	print("🔓 Lockout ended")
