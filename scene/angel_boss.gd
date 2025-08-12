extends CharacterBody2D

@export var SPEED := 100.0
var direction := 1
var active := false           # false => đứng yên
var patrol_min_x := 400.0
var patrol_max_x := 800.0

signal intro_finished

func activate_patrol(min_x: float, max_x: float) -> void:
	patrol_min_x = min_x
	patrol_max_x = max_x
	active = true

func hold_position() -> void:
	active = false

# HÀM INTRO "ĐẶC THÙ" (đặt tên rõ ràng để khỏi trùng)
func gs1_intro_fly_in(from: Vector2, to: Vector2, duration := 1.5) -> void:
	visible = true
	active = false
	global_position = from
	var tw = create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", to, duration)
	await tw.finished
	emit_signal("intro_finished")

func _physics_process(delta: float) -> void:
	if active:
		global_position.x += SPEED * direction * delta
		if global_position.x < patrol_min_x:
			global_position.x = patrol_min_x
			direction = 1
		elif global_position.x > patrol_max_x:
			global_position.x = patrol_max_x 
			direction = -1
	move_and_slide()
