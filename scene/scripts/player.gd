class_name  player extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const MOVE_VELOCITY = 300.0  # Vertical movement speed

func died():
	queue_free()

func _physics_process(delta: float) -> void:
	# Add the gravity. Uncomment if you need gravity
	# if not is_on_floor():
	#     velocity += get_gravity() * delta

	# Handle jump (vertical movement with up arrow)
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Handle vertical movement (up and down) with custom actions
	var vertical_direction := Input.get_axis("ui_up", "ui_down")
	if vertical_direction:
		velocity.y = vertical_direction * MOVE_VELOCITY
	else:
		velocity.y = move_toward(velocity.y, 0, MOVE_VELOCITY)

	# Get the input direction and handle horizontal movement (left and right)
	var horizontal_direction := Input.get_axis("ui_left", "ui_right")
	if horizontal_direction:
		velocity.x = horizontal_direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# Move the player using move_and_slide
	move_and_slide()
