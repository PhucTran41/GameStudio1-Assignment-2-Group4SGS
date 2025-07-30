extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@export var pickups_scenes: Array[PackedScene] = []

@onready var enemyTimer = $EnemySpawnTimer
@onready var pickupsTimer = $PickupsSpawTimer
@onready var enemy_container = $EnemiesContainer
@onready var pickups_container = $PickupsContainer
@onready var gos = $UILayer/GameOverScreen
@onready var bg = $ParallaxBackground

var player = null
var scroll_speed = 100
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player")
	player.killed.connect(_on_player_killed) 
	await get_tree().create_timer(2.0).timeout
	transition_to_boss_background()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float):
	bg.scroll_offset.y += scroll_speed * 0.03
	if ( 	bg.scroll_offset.y >= 960) :
		bg.scroll_offset.y = 0
	
func _on_enemy_spaw_timer_timeout() -> void:
	var e = enemy_scenes.pick_random().instantiate() 
	e.global_position = Vector2(randf_range(0, 540),50)
	enemy_container.add_child(e)
	if e is creep2:
		e.laser_shot.connect(_on_creep_laser_shot)

			
func _on_creep_laser_shot(laser_scene, location):
	var laser = laser_scene.instantiate()  # Instantiate the laser
	laser.global_position = location  # Set the laser's position to the given location
	enemy_container.add_child(laser)  # Add the laser to the container

func _on_pickups_spaw_timer_timeout() -> void:
	var pickup = pickups_scenes.pick_random().instantiate()
	pickup.global_position = Vector2(randf_range(0, 540), 0)  # Spawn at top
	pickups_container.add_child(pickup) # Replace with function body.

func _on_player_killed():
	await get_tree().create_timer(0.5).timeout
	gos.visible = true
	
func transition_to_boss_background():
	var purple_sprite = $ParallaxBackground/ParallaxLayerPurple/Purple
	var blue_sprite = $ParallaxBackground/ParallaxLayerBlue/Blue
	var tween = create_tween()
	tween.tween_property(blue_sprite, "modulate:a", 1.0, 2.0)  # Fade in blue
	tween.tween_property(purple_sprite, "modulate:a", 0.0, 2.0)  # Fade out purple
