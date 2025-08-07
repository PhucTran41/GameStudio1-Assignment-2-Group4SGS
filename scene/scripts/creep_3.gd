class_name creep3 extends creep1


func _physics_process(delta: float) -> void:
	global_position.y += speed * delta
	
