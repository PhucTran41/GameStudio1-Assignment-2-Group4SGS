class_name creep_laser extends Area2D

@export var speed = 100
@onready var player = get_node("/root/Game/player") 
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta) :
	global_position.y += speed * delta

func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free() # Replace with function body.


func _on_body_entered(body: Node2D) -> void:
	if body is player:
		if body.shield > 0:
			body.add_shield(-1)  # reduce shield by 1
		else:
			body.apply_damage(1)  
			
	queue_free()
 # Replace with function body.
