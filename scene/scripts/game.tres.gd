extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@export var pickups_scenes: Array[PackedScene] = []
@export var enemy_laser_scene: PackedScene

@onready var enemyTimer = $EnemySpawnTimer
@onready var pickupsTimer = $PickupsSpawTimer
@onready var enemy_container = $EnemiesContainer
@onready var pickups_container = $PickupsContainer
@onready var gos = $UILayer/GameOverScreen
@onready var bg = $ParallaxBackground
@onready var laser_container = $LaserContainer

var player = null
var enemy_spawn_counter := 0
var next_wave_at := randi_range(10, 15) 
var scroll_speed = 100

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player")
	player.killed.connect(_on_player_killed) 
	await get_tree().create_timer(2.0).timeout
	transition_to_boss_background()
	player.laser_shot.connect(_on_player_laser_shot)
	
func _on_player_laser_shot(laser_scene, location):
	var laser = laser_scene.instantiate()
	laser.global_position = location
	laser_container.add_child(laser)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float):
	bg.scroll_offset.y += scroll_speed * 0.03
	if (bg.scroll_offset.y >= 960):
		bg.scroll_offset.y = 0

func _on_enemy_spaw_timer_timeout() -> void:
	
	enemy_spawn_counter += 1
	var spawn_wave = enemy_spawn_counter >= next_wave_at
	var is_w_pattern = randf() > 0.5
	var creep_count = 5 if spawn_wave else 1

	var base_x = 290
	var max_x = 808
	var base_y = 30
	var max_y = 100

	# Chọn 1 loại enemy duy nhất cho cả wave
	var selected_enemy_scene = enemy_scenes.pick_random()

	if spawn_wave:
		enemy_spawn_counter = 0  # reset counter
		next_wave_at = randi_range(10, 15)  # random cho lần sau

		if is_w_pattern:
			# W-pattern: zig-zag như chữ W
			for i in range(creep_count):
				var e = selected_enemy_scene.instantiate()
				var x = base_x + i * 80
				var y = base_y + ((-1) ** i) * 30
				e.global_position = Vector2(clamp(x, base_x, max_x), clamp(y, base_y, max_y))
				enemy_container.add_child(e)
				if e is creep2 or e is creep4:
					e.laser_shot.connect(_on_creep_laser_shot)
		else:
			# Hàng ngang
			var fixed_y = randf_range(base_y, base_y + 50)
			for i in range(creep_count):
				var e = selected_enemy_scene.instantiate()
				var x = base_x + i * 100
				e.global_position = Vector2(clamp(x, base_x, max_x), fixed_y)
				enemy_container.add_child(e)
				if e is creep2 or e is creep4:
					e.laser_shot.connect(_on_creep_laser_shot)
	else:
		var e = selected_enemy_scene.instantiate()
		e.global_position = Vector2(randf_range(base_x, max_x), randf_range(base_y, base_y + 50))
		enemy_container.add_child(e)
		if e is creep2 or e is creep4:
			e.laser_shot.connect(_on_creep_laser_shot)
			
func _on_creep_laser_shot(location: Vector2) -> void:
	var laser := enemy_laser_scene.instantiate()
	laser.global_position = location
	laser_container.add_child(laser)

var selected_pickup_scene : PackedScene
func _on_pickups_spaw_timer_timeout() -> void:
	var pickups_to_spawn = 1  # Spawn 1 pickup at a time (adjust if you want more)

	# Randomly pick a pickup type for this wave
	selected_pickup_scene = pickups_scenes.pick_random()  # Choose one random pickup scene

	# Spawn the pickup within the specified area (x = 288 to 540 and y = 2 to 400)
	for i in range(pickups_to_spawn):
		var pickup = selected_pickup_scene.instantiate()
		# Spawn the pickup within the allowed x range (288 to 540) and y range (2 to 400)
		pickup.global_position = Vector2(randf_range(288, 540), randf_range(2, 400))  
		pickups_container.add_child(pickup)

func _on_player_killed():
	await get_tree().create_timer(0.5).timeout
	gos.visible = true

func transition_to_boss_background():
	var purple_sprite = $ParallaxBackground/ParallaxLayerPurple/Purple
	var blue_sprite = $ParallaxBackground/ParallaxLayerBlue/Blue
	var tween = create_tween()
	tween.tween_property(blue_sprite, "modulate:a", 1.0, 2.0)  # Fade in blue
	tween.tween_property(purple_sprite, "modulate:a", 0.0, 2.0)  # Fade out purple
