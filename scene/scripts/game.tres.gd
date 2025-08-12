extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@export var pickups_scenes: Array[PackedScene] = []
@export var pets_scenes: Array[PackedScene] = []
@export var enemy_laser_scene: PackedScene

@onready var enemyTimer: Timer = $EnemySpawTimer
@onready var pickupsTimer: Timer = $PickupsSpawTimer

@onready var enemy_container = $EnemiesContainer
@onready var pickups_container = $PickupsContainer
@onready var laser_container = $LaserContainer

@onready var bg = $ParallaxBackground
@onready var spawn_begin: Node2D = $SpawnBegin
@onready var spawn_end: Node2D = $SpawnEnd
@onready var boss: CharacterBody2D = $Boss

@onready var gos = $UILayer/GameOverScreen
@onready var pickup_announcement: Label = $UILayer/PickupAnnouncement
@onready var pet_dialog: ConfirmationDialog = $UILayer/PetPickupDialog
@onready var pause_overlay: ColorRect = $UILayer/PauseOverlay

var player = null
var enemy_spawn_counter := 0
var next_wave_at := randi_range(10, 15) 
var scroll_speed = 100
var score: int = 0
var boss_phase_started := false

var _pet_decided := false
var _pet_ok := false

signal score_changed(new_score: int)

func _ready() -> void:
	player = get_tree().get_first_node_in_group("Player")
	player.killed.connect(_on_player_killed) 
	await get_tree().create_timer(2.0).timeout
	transition_to_boss_background()
	player.laser_shot.connect(_on_player_laser_shot)
	
	var m = _spawn_minmax()
	boss.visible = false
	boss.hold_position()
	boss.global_position = Vector2((m.minx + m.maxx) * 0.5, m.miny - 200.0)

	pet_dialog.confirmed.connect(_on_pet_pickup_dialog_confirmed)
	pet_dialog.canceled.connect(_on_pet_pickup_dialog_canceled)
	pet_dialog.close_requested.connect(_on_pet_pickup_dialog_canceled)
	pet_dialog.visibility_changed.connect(func ():
		if not pet_dialog.visible and not _pet_decided:
			_pet_ok = false
			_pet_decided = true )
	
func _on_player_laser_shot(laser_scene, location):
	var laser = laser_scene.instantiate()
	laser.global_position = location
	laser_container.add_child(laser)

func _process(delta: float):
	bg.scroll_offset.y += scroll_speed * 0.03
	if (bg.scroll_offset.y >= 960):
		bg.scroll_offset.y = 0

# =========================================
#            SPANWING FUNCTIONS
# =========================================

func _pick_enemy_scene() -> PackedScene:
	var pool_size := 1
	if score >= 65:
		pool_size = 4
	elif score >= 45:
		pool_size = 3
	elif score >= 20:
		pool_size = 2
	else:
		pool_size = 1
	# an toàn nếu mảng ngắn hơn kỳ vọng
	pool_size = clamp(pool_size, 1, enemy_scenes.size())
	var idx := randi_range(0, pool_size - 1)
	return enemy_scenes[idx]

func _spawn_minmax() -> Dictionary:
	var minx = min(spawn_begin.global_position.x, spawn_end.global_position.x)
	var maxx = max(spawn_begin.global_position.x, spawn_end.global_position.x)
	var miny = min(spawn_begin.global_position.y, spawn_end.global_position.y)
	var maxy = max(spawn_begin.global_position.y, spawn_end.global_position.y)
	return {"minx":minx, "maxx":maxx, "miny":miny, "maxy":maxy}

func _rand_in_spawn_rect() -> Vector2:
	var m = _spawn_minmax()
	return Vector2(randf_range(m.minx, m.maxx), randf_range(m.miny, m.maxy))

func _clamp_to_spawn_rect(p: Vector2) -> Vector2:
	var m = _spawn_minmax()
	return Vector2(clamp(p.x, m.minx, m.maxx), clamp(p.y, m.miny, m.maxy))
	
func _on_enemy_spaw_timer_timeout() -> void:
	enemy_spawn_counter += 1
	var spawn_wave = enemy_spawn_counter >= next_wave_at
	var is_w_pattern = randf() > 0.5
	var creep_count = 5 if spawn_wave else 1

	var selected_enemy_scene = _pick_enemy_scene()
	var m = _spawn_minmax()

	if spawn_wave:
		enemy_spawn_counter = 0
		next_wave_at = randi_range(10, 15)

		if is_w_pattern:
			for i in range(creep_count):
				var e = selected_enemy_scene.instantiate()
				var x = m.minx + i * 80
				var y = m.miny + ((-1) ** i) * 30
				e.global_position = _clamp_to_spawn_rect(Vector2(x, y))
				enemy_container.add_child(e)
				_wire_enemy(e)
		else:
			var fixed_y = randf_range(m.miny, min(m.miny + 50, m.maxy))
			for i in range(creep_count):
				var e = selected_enemy_scene.instantiate()
				var x = m.minx + i * 100
				e.global_position = _clamp_to_spawn_rect(Vector2(x, fixed_y))
				enemy_container.add_child(e)
				_wire_enemy(e)
	else:
		var e = selected_enemy_scene.instantiate()
		e.global_position = _rand_in_spawn_rect()
		enemy_container.add_child(e)
		_wire_enemy(e)
			
func _on_creep_laser_shot(location: Vector2) -> void:
	var laser := enemy_laser_scene.instantiate()
	laser.global_position = location
	laser.add_to_group("EnemyLaser")     
	laser_container.add_child(laser)

func _wire_enemy(e: Node) -> void:
	e.add_to_group("Enemy") 
	if e.has_signal("laser_shot"):
		e.laser_shot.connect(_on_creep_laser_shot)
	# điểm
	if e.has_signal("died_with_score"):
		e.died_with_score.connect(_on_enemy_died_with_score)

var selected_pickup_scene : PackedScene
func _on_pickups_spaw_timer_timeout() -> void:
	
	var pickups_to_spawn = 1
	selected_pickup_scene = pickups_scenes.pick_random()

	for i in range(pickups_to_spawn):
		var pickup = selected_pickup_scene.instantiate()
		pickup.global_position = _rand_in_spawn_rect()
		pickups_container.add_child(pickup)

# =========================================
#             SCORING FUNCTIONS
# =========================================

func _on_player_killed():
	await get_tree().create_timer(0.5).timeout
	gos.visible = true

func _on_enemy_died_with_score(points: int) -> void:
	add_score(points)
	if player and player.has_method("on_enemy_killed"):
		player.on_enemy_killed()
	
func add_score(points: int) -> void:
	score += points
	emit_signal("score_changed", score)
	
	if not boss_phase_started and score >= 10:
		boss_phase_started = true
		_begin_boss_phase_gs1()
	
	if score % 5 == 0: # every 50 points
		var available := []
		if not player.has_phoenix_unlocked():
			available.append("phoenix")
		if not player.has_dragon_unlocked():
			available.append("dragon")
		if not player.has_horse_unlocked():
			available.append("horse")

		if not available.is_empty():
			var kind = available.pick_random()
			var scene = _find_pet_scene_by_kind(kind)
			if scene:
				var egg = scene.instantiate()
				egg.global_position = _rand_in_spawn_rect()
				pickups_container.add_child(egg)

# =========================================
#             Transition FUNCTIONS
# =========================================

func transition_to_boss_background():
	var purple_sprite = $ParallaxBackground/ParallaxLayerPurple/Purple
	var blue_sprite = $ParallaxBackground/ParallaxLayerBlue/Blue
	var tween = create_tween()
	tween.tween_property(blue_sprite, "modulate:a", 1.0, 2.0)  # Fade in blue
	tween.tween_property(purple_sprite, "modulate:a", 0.0, 2.0)  # Fade out purple

func _begin_boss_phase_gs1() -> void:
	
	enemyTimer.stop()
	pickupsTimer.stop()

	transition_to_boss_background()
	await _wait_clear_enemies_gs1()
	await _summon_boss_gs1()

func _wait_clear_enemies_gs1() -> void:
	var start_ms := Time.get_ticks_msec()
	while true:
		var has_enemy := false
		for n in get_tree().get_nodes_in_group("Enemy"):
			if n.is_inside_tree() and not n.is_queued_for_deletion():
				has_enemy = true
				break

		var has_laser := false
		for l in get_tree().get_nodes_in_group("EnemyLaser"):
			if l.is_inside_tree() and not l.is_queued_for_deletion():
				has_laser = true
				break

		if not has_enemy and not has_laser:
			break

		# watchdog: tránh kẹt vĩnh viễn, 8s thì ép dọn
		if Time.get_ticks_msec() - start_ms > 10000:
			_force_clear_enemies_gs1()
			break

		await get_tree().process_frame

func _force_clear_enemies_gs1() -> void:
	for n in enemy_container.get_children():
		if n and n.is_inside_tree():
			n.queue_free()
	for l in laser_container.get_children():
		if l and l.is_inside_tree():
			l.queue_free()

func _summon_boss_gs1() -> void:
	var m = _spawn_minmax()
	var center = Vector2((m.minx + m.maxx) * 0.5, (m.miny + m.maxy) )

	var target_y = lerp(m.miny, m.maxy, 0.6)

	var from   = Vector2(center.x, m.miny - 100.0)   
	await boss.gs1_intro_fly_in(from, center, 1.6)
	#boss.hold_position()
	boss.activate_patrol(m.minx, m.maxx)

# =========================================
#               PET FUNCTIONS
# =========================================

func _find_pet_scene_by_kind(kind: String) -> PackedScene:
	for s in pets_scenes:
		if s == null: continue
		var tmp = s.instantiate()
		var ok := (
			(kind == "phoenix" and tmp is Phoenix) or
			(kind == "dragon"  and tmp is Dragon) or  
			(kind == "horse"   and tmp is Horse)
		)
		tmp.queue_free()
		if ok:
			print('here')
			return s
	return null

func ask_pick_pet(title_text: String, body_text: String, pause_game := true) -> bool:
	pet_dialog.title = title_text
	pet_dialog.dialog_text = body_text
	pet_dialog.get_ok_button().text = "Activate"
	pet_dialog.get_cancel_button().text = "Skip"

	_pet_decided = false
	_pet_ok = false

	var was_paused := get_tree().paused
	var prev_ui := $UILayer.process_mode

	if pause_game:
		$UILayer.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		get_tree().paused = true
		# (optional overlay)
		if has_node("UILayer/PauseOverlay"):
			var overlay: ColorRect = $UILayer/PauseOverlay
			overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
			overlay.visible = true
			overlay.modulate.a = 0.0
			var tw_in = create_tween()
			tw_in.tween_property(overlay, "modulate:a", 1.0, 0.12)

	pet_dialog.confirmed.connect(func():
		_pet_ok = true
		_pet_decided = true
	, CONNECT_ONE_SHOT)
	pet_dialog.canceled.connect(func():
		_pet_ok = false
		_pet_decided = true
	, CONNECT_ONE_SHOT)
	pet_dialog.close_requested.connect(func():
		_pet_ok = false
		_pet_decided = true
	, CONNECT_ONE_SHOT)

	pet_dialog.popup_centered()

	while not _pet_decided:
		await get_tree().process_frame

	if pause_game:
		# fade out overlay if present
		if has_node("UILayer/PauseOverlay"):
			var overlay: ColorRect = $UILayer/PauseOverlay
			if overlay.visible:
				var tw_out = create_tween()
				tw_out.tween_property(overlay, "modulate:a", 0.0, 0.12)
				await tw_out.finished
				overlay.visible = false
		get_tree().paused = was_paused
		$UILayer.process_mode = prev_ui

	return _pet_ok

func _on_pet_pickup_dialog_canceled() -> void:
	_pet_ok = false
	_pet_decided = true
	get_tree().paused = false

func _on_pet_pickup_dialog_confirmed() -> void:
	_pet_ok = true
	_pet_decided = true
	get_tree().paused = false
