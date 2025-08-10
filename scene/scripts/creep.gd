class_name creep1 extends Area2D
@export var speed = 150
@export var hp = 1
@export var score = 1
@onready var player = get_node("/root/Game/player") 
var original_position = Vector2()

func _ready():
	original_position = global_position

func _physics_process(delta: float) -> void:  # Fixed underscores
	if player:
		var direction = (player.global_position - global_position).normalized()
		global_position += direction * speed * delta

func take_damage(amount = 1):
	print("Creep taking damage!")  # Debug print
	hp -= 1
	if hp <= 0:
		died()

func died():
	print("Creep died!")  # Debug print
	queue_free()

func _on_visible_on_screen_enabler_2d_screen_exited() -> void:  # Fixed underscores
	queue_free()

func _on_area_entered(area: Area2D) -> void:
	print("=== CREEP HIT ===")
	print("Hit by area: '", area.name, "'")
	print("Scene file: ", area.scene_file_path)
	print("Area position: ", area.global_position)
	print("Creep position: ", global_position)
	
	if area.scene_file_path == "res://scene/player_laser.tscn":
		print(">>> PLAYER LASER HIT! Taking damage <<<")
		take_damage()
	elif area.scene_file_path == "res://scene/creep_laser.tscn":
		print(">>> Creep laser hit, ignoring <<<")
	else:
		print(">>> Unknown projectile <<<")
	print("==================")

func _on_body_entered(body: Node2D) -> void:  # Keep this for player collision
	if body is player:
		if body.shield > 0:
			body.add_shield(-1)
		else:
			body.apply_damage(1)
		died()
