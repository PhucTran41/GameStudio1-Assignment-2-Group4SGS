extends CharacterBody2D


const SPEED = 100
const JUMP_VELOCITY = -400.0

var direction := 1  
var original_position = Vector2()

func _ready():
	original_position = global_position
	
func _physics_process(delta: float) -> void:
	global_position.x += SPEED * direction * delta
	# Đảo chiều khi chạm biên
	if global_position.x < 400:
		global_position.x = 400
		direction = 1
	elif global_position.x > 800:
		global_position.x = 800
		direction = -1

	move_and_slide()
