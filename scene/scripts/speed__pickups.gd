class_name speed_picksup extends Node2D

@onready var player = get_node("/root/Game/player") 
var original_position = Vector2()
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	original_position = global_position
 # Replace with function body.

var fall_speed = 100.0  # You can adjust this per pickup
func _physics_process(delta: float) -> void:
	global_position.y += fall_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body is player:
		body.boost_speed(1.5, 3.0)  
		var sound = get_tree().get_first_node_in_group("PowerUpSound")
		sound.play()
	queue_free()


func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free() # Replace with function body.
