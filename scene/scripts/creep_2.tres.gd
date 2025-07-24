class_name creep2 extends "res://scene/scripts/creep.gd"

@onready var muzzle = $Muzzle
signal laser_shot(laser_scene, location)

var laser_scene = preload("res://scene/creep_laser.tscn")
var shoot_interval = 0.5  # Interval in seconds between each shot
var time_since_last_shot = 0.0  # Time elapsed since the last shot

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Optional: You can initialize anything here, like setting the muzzle position.
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	time_since_last_shot += delta  # Increment the time since last shot
	
	if time_since_last_shot >= shoot_interval:
		shoot()  # Call the shoot function when the interval has passed
		time_since_last_shot = 0.0  # Reset the shot timer

func shoot():
	laser_shot.emit(laser_scene, muzzle.global_position)  # Emit the laser shot signal
