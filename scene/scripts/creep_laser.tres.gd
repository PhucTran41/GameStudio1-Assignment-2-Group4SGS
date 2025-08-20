class_name creep_laser extends Area2D
@export var speed = 100
@onready var player = get_node("/root/Game/player") 

func _physics_process(delta): 
	global_position.y += speed * delta

func _on_visible_on_screen_enabler_2d_screen_exited() -> void:  
	queue_free()

func _on_area_entered(area: Area2D) -> void:  
	if area.has_method("apply_damage"):
		if area.has_method("add_shield") and area.shield > 0:
			area.add_shield(-1) 
		else:
			area.apply_damage(1)
		queue_free()
	
	elif area.scene_file_path == "res://scene/player_laser.tscn":
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		if body.has_method("add_shield") and body.shield > 0:
			body.add_shield(-1)
		else:
			body.apply_damage(1)
		queue_free()
