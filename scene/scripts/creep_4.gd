class_name creep4 extends creep1

var move_dir = Vector2(1, 1)  
const MIN_X = 288
const MAX_X = 808
const MIN_Y = 20
const MAX_Y = 600 

@onready var muzzle = $Muzzle
signal laser_shot(laser_scene, location)

var laser_scene = preload("res://scene/creep_laser.tscn")
var shoot_interval = 1.5
var time_since_last_shot = 0.0  
	
func _ready():
	randomize()
	move_dir = Vector2(randf_range(-0.5, 0.5), 1).normalized()

func _physics_process(delta: float) -> void:
	global_position += move_dir * speed * delta
	if global_position.x < MIN_X:
		global_position.x = MIN_X
	elif global_position.x > MAX_X:
		global_position.x = MAX_X

func _process(delta: float) -> void:
	time_since_last_shot += delta
	if time_since_last_shot >= shoot_interval:
		shoot()  
		time_since_last_shot = 0.0 

func shoot():
	laser_shot.emit(laser_scene, muzzle.global_position)  
