class_name creep2 extends "res://scene/scripts/creep.gd"

@onready var muzzle = $Muzzle

signal laser_shot(location: Vector2)

var laser_scene: PackedScene = preload("res://scene/creep_laser.tscn")
var shoot_interval = 0.5
var time_since_last_shot = 0.0 
var direction := 1 

# Giới hạn x
var min_x := 0.0
var max_x := 0.0

func _ready() -> void:
	# Tìm SpawnBegin/SpawnEnd trong scene cha
	var spawn_begin = get_tree().get_first_node_in_group("SpawnBegin")
	var spawn_end = get_tree().get_first_node_in_group("SpawnEnd")
	if spawn_begin and spawn_end:
		min_x = min(spawn_begin.global_position.x, spawn_end.global_position.x)
		max_x = max(spawn_begin.global_position.x, spawn_end.global_position.x)

func _physics_process(delta: float) -> void:
	global_position.x += speed * direction * delta
	# Đảo chiều khi chạm biên
	if global_position.x < min_x:
		global_position.x = min_x
		direction = 1	
	elif global_position.x > max_x:
		global_position.x = max_x
		direction = -1
		
func _process(delta: float) -> void:
	time_since_last_shot += delta
	if time_since_last_shot >= shoot_interval:
		shoot()
		shoot()
		time_since_last_shot = 0.0

func shoot():
	laser_shot.emit(muzzle.global_position)
