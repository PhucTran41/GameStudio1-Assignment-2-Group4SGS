extends Area2D
@export var speed = 600
@export var damage = 1

func _physics_process(delta):  # Fixed: _ not *
	global_position.y += -speed * delta

func _on_visible_on_screen_notifier_2d_screen_exited():  # Fixed: _ not *
	queue_free()

func _on_area_entered(area):  # Fixed: _ not *	
	if area.scene_file_path == "res://scene/creep.tscn" or area.scene_file_path.contains("creep"):
		if area.has_method("take_damage"):  # Safe check
			area.take_damage()
		queue_free()
	
	elif area.scene_file_path == "res://scene/angel_boss.tscn":
		area.take_damage(damage)  # We know boss has this method
		queue_free()
	
	# Hit creep lasers (destroy both projectiles)
	elif area.scene_file_path.contains("laser") and area != self:
		queue_free()  # Just destroy the player laser
