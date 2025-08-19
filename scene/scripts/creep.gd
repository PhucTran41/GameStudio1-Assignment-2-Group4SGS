class_name creep1 extends Area2D
@export var speed = 150
@export var hp = 1
@export var score = 1
@onready var player = get_node("/root/Game/player") 
@onready var die_sound =  get_node("/root/Game/Sound/Creep_die")
@onready var take_damage_sound = get_node("/root/Game/Sound/Enemydamage")
var original_position = Vector2()

signal died_with_score(points: int)

func _ready():
	original_position = global_position

func _physics_process(delta: float) -> void:  
	if player:
		var direction = (player.global_position - global_position).normalized()
		global_position += direction * speed * delta

func take_damage(amount = 1):
	hp -= 1
	if hp <= 0:
		died()
	else:
		take_damage_sound.play()

func died():
	emit_signal("died_with_score", score)
	die_sound.play()
	queue_free()

func _on_visible_on_screen_enabler_2d_screen_exited() -> void: 
	queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.scene_file_path == "res://scene/player_laser.tscn":
		take_damage()

func _on_body_entered(body: Node2D) -> void: 
	if body is player:
		if body.shield > 0:
			body.add_shield(-1)
		else:
			body.apply_damage(1)
	died()
