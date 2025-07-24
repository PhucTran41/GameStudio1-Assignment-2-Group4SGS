extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@onready var enemyTimer = $EnemySpawnTimer
@onready var enemy_container = $EnemiesContainer
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_enemy_spaw_timer_timeout() -> void:
	var e = enemy_scenes.pick_random().instantiate() 
	e.global_position = Vector2(randf_range(0, 540),50)
	enemy_container.add_child(e)
	if e is creep2:
		# Connect laser shot signal of Creep2 to the main function
		e.laser_shot.connect(_on_creep_laser_shot)
		
func _on_creep_laser_shot(laser_scene, location):
	var laser = laser_scene.instantiate()  # Instantiate the laser
	laser.global_position = location  # Set the laser's position to the given location
	enemy_container.add_child(laser)  # Add the laser to the container
