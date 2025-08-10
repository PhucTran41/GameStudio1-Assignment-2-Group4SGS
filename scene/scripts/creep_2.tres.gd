class_name creep2 extends "res://scene/scripts/creep.gd"

@onready var muzzle = $Muzzle
signal laser_shot(location: Vector2)

var laser_scene: PackedScene = preload("res://scene/creep_laser.tscn")
var shoot_interval = 0.5
var time_since_last_shot = 0.0 
var direction := 1 

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	global_position.x += speed * direction * delta
	# Đảo chiều khi chạm biên
	if global_position.x < 288:
		global_position.x = 288
		direction = 1
	elif global_position.x > 808:
		global_position.x = 808
		direction = -1
		
func _process(delta: float) -> void:
	time_since_last_shot += delta  # Increment the time since last shot
	
	if time_since_last_shot >= shoot_interval:
		shoot() 
		shoot() 
		time_since_last_shot = 0.0  # Reset the shot timer

func shoot():
	laser_shot.emit(muzzle.global_position)  # Emit the laser shot signal
