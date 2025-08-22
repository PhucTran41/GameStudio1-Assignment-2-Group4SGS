extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@export var pickups_scenes: Array[PackedScene] = []
@export var pets_scenes: Array[PackedScene] = []
@export var rounds : Array[PackedScene] = []

@export var enemy_laser_scene: PackedScene

@onready var enemyTimer: Timer = $EnemySpawTimer
@onready var pickupsTimer: Timer = $PickupsSpawTimer
@onready var enemy_container = $EnemiesContainer
@onready var pickups_container = $PickupsContainer
@onready var laser_container = $LaserContainer

@onready var angel_boss: Area2D = $Map3_ParallaxBackground/Boss
@onready var uilayer: CanvasLayer = $UILayer
@onready var gos = $UILayer/GameOverScreen
@onready var pickup_announcement: Label = $UILayer/PickupAnnouncement
@onready var pet_dialog: ConfirmationDialog = $UILayer/PetPickupDialog
@onready var pause_overlay: ColorRect = $UILayer/PauseOverlay
@onready var pause_text = $UILayer/PauseOverlay/Label

var endless_mode := false
var endless_respawn_boss := true
var player: Node = null
var boss: Node = null

var score: int = 0
var current_round := 1
var boss_phase_started := false
var round_instance: Node = null
var spawn_begin: Node = null
var spawn_end: Node = null
var round2_boss_phase: Node = null
var	round2_normal_phase: ParallaxLayer = null
var enemy_spawn_counter := 0 
var next_wave_at := randi_range(10, 15)
var is_game_paused: bool = false 
var _pet_decided := false 
var _pet_ok := false
var bg: ParallaxBackground = null
var _bg_tween: Tween = null
var _is_game_over := false 
var _in_boss_transition := false
const MAX_ENEMIES := 15

signal score_changed(new_score: int)
signal game_over(final_score:int)

func _ready() -> void:
	$UILayer.layer = 100             
	pause_overlay.z_index = 9999

	if is_instance_valid(uilayer):
		uilayer.visible = false

	player = get_tree().get_first_node_in_group("Player")
	if player:
		player.visible = false

	if player:
		if player.has_signal("killed") and not player.killed.is_connected(_on_player_killed):
			player.killed.connect(_on_player_killed)
		if player.has_signal("laser_shot") and not player.laser_shot.is_connected(_on_player_laser_shot):
			player.laser_shot.connect(_on_player_laser_shot)
		if player.has_signal("dragonfire_cast") and not player.dragonfire_cast.is_connected(_on_player_dragonfire_cast):
			player.dragonfire_cast.connect(_on_player_dragonfire_cast)
		if player.has_signal("laser_fired") and not player.laser_fired.is_connected(_on_player_laser_fired):
			player.laser_fired.connect(_on_player_laser_fired)
	player.stop_auto_shoot()

	if pet_dialog:
		if not pet_dialog.confirmed.is_connected(_on_pet_pickup_dialog_confirmed):
			pet_dialog.confirmed.connect(_on_pet_pickup_dialog_confirmed)
		if not pet_dialog.canceled.is_connected(_on_pet_pickup_dialog_canceled):
			pet_dialog.canceled.connect(_on_pet_pickup_dialog_canceled)

	if enemyTimer: enemyTimer.stop()
	if pickupsTimer: pickupsTimer.stop()

	_is_game_over = false
	boss_phase_started = false
	score = 0

func start_game_from_menu(round_index: int, endless := false) -> void:
	if round_index < 1 or round_index > rounds.size():
		push_error("Invalid round index: %d" % round_index)
		return

	if is_instance_valid(uilayer):
		uilayer.visible = true

	player = get_tree().get_first_node_in_group("Player")
	if player:
		player.visible = true

	_is_game_over = false
	boss_phase_started = false
	score = 0

	current_round = round_index
	endless_mode = endless

	_start_round(current_round)
	_adjust_for_round()

	if endless_mode:
		player.has_phoenix = true
		player.has_horse = true
		player.has_dragon = true
		player.cd_phoenix =  0.0
		player.cd_horse =  0.0
		player.cd_dragon = 0.0
		player._emit_timers_changed()
		_spawn_boss_now()
		_play_music()  
		_start_endless_flow_after_boss() 

func _process(delta: float) -> void:
	var menu := get_node_or_null("MainMenu")
	
	if _in_boss_transition:
		return
		
	if Input.is_action_just_pressed("pause_game") and (menu == null or !menu.visible):
		if is_game_paused:
			unpause_game()
		else:
			pause_game()
		
func pause_game() -> void:
	if is_game_paused: return
	player.stop_auto_shoot()

	$UILayer.layer = 100
	$UILayer.process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	if pause_overlay:
		pause_overlay.visible = true
		if pause_text: pause_text.visible = true

	await get_tree().process_frame                 
	await RenderingServer.frame_post_draw           

	get_tree().paused = true
	is_game_paused = true
	
func unpause_game() -> void:
	get_tree().paused = false
	$UILayer.process_mode = Node.PROCESS_MODE_ALWAYS
	if pause_overlay:
		pause_overlay.visible = false
		pause_overlay.modulate.a = 1.0
	is_game_paused = false


func _start_endless_flow_after_boss() -> void:
	boss_phase_started = true
	_arm_round_timers(true)  
	_update_endless_spawn_rate()

func _start_round(round_index: int) -> void:
	if round_instance:
		round_instance.queue_free()
	round_instance = rounds[round_index - 1].instantiate()  
	add_child(round_instance)
	
	for s in $Sound.get_children():
		if s is AudioStreamPlayer: s.stop()	
	_initialize_round()
	_play_music()
	
func _play_music() -> void:
	
	if endless_mode:
		match current_round:
			1: $Sound/Map1_Creep .play() 
			2: $Sound/Map2_Boss.play()
			3: $Sound/Map3_Boss.play() 
		return

	if current_round == 1 and !boss_phase_started:
		$Sound/Map1_Creep.play()
	elif current_round == 2 and !boss_phase_started:
		$Sound/Map2_Creep.play()
	elif current_round == 3 and !boss_phase_started:
		$Sound/Map3_Creep.play()
		
func _initialize_round() -> void:
	player = get_tree().get_first_node_in_group("Player")

	if current_round == 1:
		spawn_begin = round_instance.get_node("Map1_ParallaxBackground/SpawnBegin")
		spawn_end   = round_instance.get_node("Map1_ParallaxBackground/SpawnEnd")
		boss        = round_instance.get_node("Boss")
		boss.visible = false
		bg          = round_instance.get_node("Map1_ParallaxBackground")

	elif current_round == 2:
		spawn_begin = round_instance.get_node("Map2_ParallaxBackground/SpawnBegin")
		spawn_end   = round_instance.get_node("Map2_ParallaxBackground/SpawnEnd")
		boss        = round_instance.get_node("Boss")
		bg          = round_instance.get_node("Map2_ParallaxBackground")
		round2_normal_phase = round_instance.get_node("Map2_ParallaxBackground/Map2_ParallaxLayerPurple")
		round2_boss_phase   = round_instance.get_node("Map2_ParallaxBackground/Map2_BossPhase")
		round2_boss_phase.visible = false

	elif current_round == 3:
		spawn_begin = round_instance.get_node("Map3_ParallaxBackground/SpawnBegin")
		spawn_end   = round_instance.get_node("Map3_ParallaxBackground/SpawnEnd")
		boss        = round_instance.get_node("Map3_ParallaxBackground/Boss")
		boss.visible = false
		bg          = round_instance.get_node("Map3_ParallaxBackground")
		if !endless_mode:
			_set_walkable_area(3)

	if boss:
		print('yes')
		if "endless_respawn" in boss:
			boss.endless_respawn = endless_mode
		if boss.has_signal("killed"):
			if endless_mode:
				if not boss.killed.is_connected(_on_endless_boss_killed):
					boss.killed.connect(_on_endless_boss_killed)
			else:
				if not boss.killed.is_connected(on_boss_round_killed):
					boss.killed.connect(on_boss_round_killed)
					print('yes')
					
		if boss.has_method("hold_position"):
			boss.hold_position()

	if endless_mode:	
		_customize_map_for_round(current_round)

func _customize_map_for_round(r: int) -> void:
	match r:
		1:
			var layer1 := bg.get_node_or_null("LayerBack") as ParallaxLayer
			var layer2 := bg.get_node_or_null("LayerMid")  as ParallaxLayer
			if layer1: layer1.motion_scale = Vector2(0.2, 0.2)
			if layer2: layer2.motion_scale = Vector2(0.4, 0.4)

			var fog := bg.get_node_or_null("Fog")
			if fog: fog.visible = true

			var tint := bg.get_node_or_null("ColorRect")
			if tint: tint.modulate = Color(1.0, 1.0, 1.0, 0.08)

		2:
			var Tentacle4 := round_instance.get_node("Map2_ParallaxBackground/Map2_ParallaxLayerPurple/Map2_Tentacle4")
			var Tentacle5 := round_instance.get_node("Map2_ParallaxBackground/Map2_ParallaxLayerPurple/Map2_Tentacle5")
			if Tentacle4: Tentacle4.visible = false
			if Tentacle5: Tentacle5.visible = false

		3:
			var momda := round_instance.get_node("Map3_ParallaxBackground/Momda")
			if momda:
				var tw_m := create_tween()
				tw_m.tween_property(momda, "position:y", momda.position.y + 600.0, 2) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				await tw_m.finished
				momda.visible = false
		_:
			pass

func _arm_round_timers(start_now := true) -> void:
	match current_round:
		1:
			enemyTimer.wait_time   = ( _endless_spawn_wait_time() if endless_mode else 1.8)
			pickupsTimer.wait_time = 2.0
		2:
			enemyTimer.wait_time   = (_endless_spawn_wait_time() if endless_mode else 1.2)
			pickupsTimer.wait_time = 2.5
		3:
			enemyTimer.wait_time   = (_endless_spawn_wait_time() if endless_mode else 1.0)
			pickupsTimer.wait_time = 2.5

	if start_now:
		if not enemyTimer.is_stopped(): enemyTimer.stop()
		if not pickupsTimer.is_stopped(): pickupsTimer.stop()
		enemyTimer.start()
		pickupsTimer.start()
	else:
		if enemyTimer: enemyTimer.stop()
		if pickupsTimer: pickupsTimer.stop()

func _adjust_for_round() -> void:
	var should_start_now := true
	if endless_mode and not boss_phase_started:
		should_start_now = false
	_arm_round_timers(should_start_now)

	if current_round == 1: 
		pickupsTimer.start(3)
		enemyTimer.start(1.6)
		
	if current_round == 2: 
		pickupsTimer.start(4.5)
		enemyTimer.start(1.3)
		
	if current_round == 3: 
		pickupsTimer.start(5)
		enemyTimer.start(1)
		
func _set_walkable_area(round: int) -> void:
	if round_instance == null or !is_instance_valid(round_instance):
		push_warning("Round instance not ready when setting walkable area")
		return

	if player == null or !is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player == null:
		push_warning("Player not found when setting walkable area")
		return

	var walkable_area_path := ""
	match round:
		1:
			walkable_area_path = "Map1_ParallaxBackground/WalkArea"
		2:
			walkable_area_path = "Map2_ParallaxBackground/WalkArea"
		3:
			walkable_area_path = "Map3_ParallaxBackground/WalkArea"
		_:
			return 

	if walkable_area_path == "":
		return

	var walkable_area_node := round_instance.get_node_or_null(walkable_area_path) as Polygon2D
	if walkable_area_node == null:
		push_warning("WalkArea node not found at: " + walkable_area_path)
		return

	player._walk_node = walkable_area_node
	if player.has_method("set_walkable_area_enabled"):
		player.set_walkable_area_enabled(true)

	if "._walk_node" in player:
		player._walk_node = walkable_area_node
	if player.has_method("set_walkable_area_enabled"):
		player.set_walkable_area_enabled(true)

func changing_round():
	print('yeh')
	player.stop_auto_shoot
	var middle_x = get_viewport().size.x * 0.5
	var target_y = 800
	var tw := create_tween()
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player, "global_position", Vector2(middle_x, target_y), 3.0)
	await tw.finished
	_on_player_move_finished()
	
func _on_player_move_finished() -> void:
	if current_round > 2: current_round = 2
	current_round += 1
	_start_round(current_round)
	_adjust_for_round() 
	
func on_boss_round_killed():
	score += 100 * current_round
	emit_signal("score_changed", score)	

	if endless_mode: 
		return
	
	print('yes')	
	player.stop_auto_shoot()
	
	for s in $Sound.get_children():
		if s is AudioStreamPlayer: s.stop()
		
	$"Sound/Game-level-complete".play()	
	
	if current_round == 3:
				
		if enemyTimer: enemyTimer.stop()
		if pickupsTimer: pickupsTimer.stop()

		for e in enemy_container.get_children(): e.queue_free()
		for l in laser_container.get_children(): l.queue_free()
		for p in pickups_container.get_children(): p.queue_free()

		for n in get_tree().get_nodes_in_group("PetPickup"):
			if n.is_inside_tree(): n.queue_free()
		for n in get_tree().get_nodes_in_group("PetCompanion"):
			if n.is_inside_tree(): n.queue_free()
		
		if is_instance_valid(pet_dialog):
			pet_dialog.hide()
			_pet_decided = true
			_pet_ok = false

		for s in $Sound.get_children():
			if s is AudioStreamPlayer: s.stop()

		player = get_tree().get_first_node_in_group("Player")
		
		if player and player.has_method("reset_powers"):
			player.reset_powers(true)  
			
		if player.has_method("reset_stats_and_position"):
				player.reset_stats_and_position()

		
		if is_instance_valid(uilayer): uilayer.visible = false
		if player and player.is_inside_tree(): player.visible = false
		
		if round_instance and round_instance.is_inside_tree():
			round_instance.queue_free()
			round_instance = null

		get_tree().paused = false
		var panel := $Victory
		if panel:
			panel.show_with_score(score)
			
		_is_game_over = false
		boss_phase_started = false
		score = 0
		emit_signal("score_changed", score)	
		enemy_spawn_counter = 0
		next_wave_at = randi_range(10, 15)
	
		player.stop_auto_shoot()
		
	else:
		boss_phase_started = false
		await changing_round()
		
# =========================================
#            SPAWNING FUNCTIONS
# =========================================

func _enemy_live_count() -> int:
	return get_tree().get_nodes_in_group("Enemy").size()	

func _remaining_slots() -> int:
	return max(0, MAX_ENEMIES - _enemy_live_count())
	
func _pick_enemy_scene() -> PackedScene:
	var pool_size := 1
	if score >= 60:
		pool_size = 4
	elif score >= 45:
		pool_size = 3
	elif score >= 20:
		pool_size = 2
	else:
		pool_size = 1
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

func _endless_spawn_wait_time() -> float:
	var base := 2.0
	var steps := int(score / 50)       
	var wt := base - 0.25 * steps
	return max(wt, 1.0)                

func _update_endless_spawn_rate() -> void:
	if endless_mode and enemyTimer:
		var new_wait := _endless_spawn_wait_time()
		if abs(enemyTimer.wait_time - new_wait) > 0.001:
			enemyTimer.wait_time = new_wait
			
func _on_enemy_spaw_timer_timeout() -> void:
	if _is_game_over: return
	
	var remain := _remaining_slots()
	if remain <= 0:
		return

	enemy_spawn_counter += 1
	var spawn_wave := enemy_spawn_counter >= next_wave_at
	var is_w_pattern := randf() > 0.5
	var creep_count := 5 if spawn_wave else 1

	var selected_enemy_scene := _pick_enemy_scene()
	var m := _spawn_minmax()

	if spawn_wave:
		enemy_spawn_counter = 0
		next_wave_at = randi_range(10, 15)

		var to_spawn = min(creep_count, _remaining_slots())
		if to_spawn <= 0: return

		if is_w_pattern:
			for i in range(to_spawn):
				var e = selected_enemy_scene.instantiate()
				var x = m.minx + i * 80
				var y = m.miny + ((-1) ** i) * 30
				e.global_position = _clamp_to_spawn_rect(Vector2(x, y))
				enemy_container.add_child(e)
				_wire_enemy(e)
		else:
			var fixed_y := randf_range(m.miny, min(m.miny + 50, m.maxy))
			for i in range(to_spawn):
				var e = selected_enemy_scene.instantiate()
				var x = m.minx + i * 100
				e.global_position = _clamp_to_spawn_rect(Vector2(x, fixed_y))
				enemy_container.add_child(e)
				_wire_enemy(e)
	else:
		var multi_spawn_chance := 0.35
		if randf() < multi_spawn_chance:
			var n := randi_range(2, 3)
			var to_spawn = min(n, _remaining_slots())
			if to_spawn <= 0: return

			var min_dist := 70.0
			var attempts := 24
			var y := randf_range(m.miny, min(m.miny + 80.0, m.maxy))
			var points: Array[Vector2] = []

			while points.size() < to_spawn and attempts > 0:
				attempts -= 1
				var x := randf_range(m.minx, m.maxx)
				var p := _clamp_to_spawn_rect(Vector2(x, y))
				var ok := true
				for q in points:
					if p.distance_to(q) < min_dist:
						ok = false
						break
				if ok:
					points.append(p)

			while points.size() < to_spawn:
				var i := points.size()
				points.append(_clamp_to_spawn_rect(Vector2(m.minx + i * min_dist, y)))

			for p in points:
				var e = selected_enemy_scene.instantiate()
				e.global_position = p
				enemy_container.add_child(e)
				_wire_enemy(e)
		else:
			if _remaining_slots() <= 0: return
			var e = selected_enemy_scene.instantiate()
			e.global_position = _rand_in_spawn_rect()
			enemy_container.add_child(e)
			_wire_enemy(e)


func _apply_round_skin(e: Node) -> void:
	if e.has_method("set_round_theme"):
		e.set_round_theme(current_round)
		return

	if e.has_node("AnimatedSprite2D"):
		var s: AnimatedSprite2D = e.get_node("AnimatedSprite2D")
		var anim_name := "round_%d" % current_round
		if s.sprite_frames and s.sprite_frames.has_animation(anim_name):
			s.play(anim_name)
			
func _on_creep_laser_shot(location: Vector2) -> void:
	if _is_game_over: return
	var laser := enemy_laser_scene.instantiate()
	laser.global_position = location
	laser.add_to_group("EnemyLaser")
	$Sound/Enemyshoot.play()
	laser_container.add_child(laser)

func _wire_enemy(e: Node) -> void:
	e.add_to_group("Enemy")
	if e.has_signal("laser_shot") and not e.laser_shot.is_connected(_on_creep_laser_shot):
		e.laser_shot.connect(_on_creep_laser_shot)
	if e.has_signal("died_with_score") and not e.died_with_score.is_connected(_on_enemy_died_with_score):
		e.died_with_score.connect(_on_enemy_died_with_score)
		
	_apply_round_skin(e) 
var selected_pickup_scene : PackedScene

func _on_pickups_spaw_timer_timeout() -> void:
	if _is_game_over: return
	var pickups_to_spawn = 1
	selected_pickup_scene = pickups_scenes.pick_random()
	for i in range(pickups_to_spawn):
		var pickup = selected_pickup_scene.instantiate()
		pickup.global_position = _rand_in_spawn_rect()
		pickups_container.add_child(pickup)

func _spawn_boss_now() -> void:
	if current_round == 1:
		boss = round_instance.get_node("Boss")
	elif current_round == 2:
		boss = round_instance.get_node("Boss")
	else:
		boss = round_instance.get_node("Map3_ParallaxBackground/Boss")

	if boss == null:
		push_warning("Endless: boss not found for round %d" % current_round)
		return
	if boss is CanvasItem:
		boss.modulate = Color(1,1,1,1)     

	var sp := boss.get_node_or_null("AnimatedSprite2D")
	if sp and sp is AnimatedSprite2D:
		sp.visible = true
		sp.modulate = Color(1,1,1,1)
		sp.self_modulate = Color(1,1,1,1)

	var col := boss.get_node_or_null("CollisionShape2D")
	if col and col is CollisionShape2D:
		col.disabled = false

	boss.show()
	var m := _spawn_minmax()
	var center := Vector2((m.minx + m.maxx) * 0.5, m.miny + 180.0)
	var from   := Vector2(center.x, m.miny - 200.0)
	if current_round == 3:
		center.y = m.miny + 100

	if "endless_respawn" in boss:
		boss.endless_respawn = endless_mode
	if endless_mode:
		_apply_endless_boss_settings(boss)             
		if boss.has_method("_soft_reset_for_respawn"):  
			boss._soft_reset_for_respawn()

	if current_round == 2:
		var VISUAL_OFFSET_X := -90.0
		center.x += VISUAL_OFFSET_X
		from = Vector2(center.x, m.miny - 120.0)

	boss_phase_started = true
	if boss.has_method("gs1_intro_fly_in"):
		await boss.gs1_intro_fly_in(from, center, (1.6 if current_round == 2 else 1.5))
	else:
		boss.global_position = center
		boss.visible = true

	if boss.has_method("activate_patrol") and current_round == 3:
		boss.activate_patrol(m.minx, m.maxx)
	elif boss.has_method("activate_patrol") and current_round != 3:
		boss.activate_patrol(m.minx, m.maxx)

	if endless_mode:
		if endless_respawn_boss and not boss.killed.is_connected(_on_endless_boss_killed):
			boss.killed.connect(_on_endless_boss_killed)
	else:
		if not boss.killed.is_connected(on_boss_round_killed):
			boss.killed.connect(on_boss_round_killed)


func _apply_endless_boss_settings(b: Node) -> void:
	if "max_health" in b and "current_health" in b:
		b.max_health = int(b.max_health + 50)
		b.current_health = b.max_health
		if b.has_signal("health_changed"):
			b.health_changed.emit(b.current_health, b.max_health)
			
func _on_endless_boss_killed() -> void:
	score += 100 * current_round
	emit_signal("score_changed", score)	
	if _is_game_over or not endless_mode:
		return
		
	for g in ["BossProjectile", "HealingFairy", "BossDecor"]:
		for n in get_tree().get_nodes_in_group(g):
			if is_instance_valid(n):
				n.queue_free()

	for m in get_tree().get_nodes_in_group("BossMinion"):
		if is_instance_valid(m):
			if "deactivate_peashooter" in m:
				m.deactivate_peashooter()
			elif "deactivate_ice_shooter" in m:
				m.deactivate_ice_shooter()
			m.visible = false

	await get_tree().create_timer(10.0).timeout
	_spawn_boss_now()
	
# =========================================
#             SCORING FUNCTIONS
# =========================================

func _on_player_killed():
	_is_game_over = true
	for s in $Sound.get_children():
		if s is AudioStreamPlayer: s.stop()
		
	$Sound/FastGameOver.play()
	
	enemyTimer.stop()
	pickupsTimer.stop()
	
	for e in enemy_container.get_children(): e.queue_free()
	for l in laser_container.get_children(): l.queue_free()
	for p in pickups_container.get_children(): p.queue_free()
	
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()
		_bg_tween = null
	
	await get_tree().create_timer(3).timeout
		
	$Sound/FastGameOver.stop()
	
	if player and player.is_inside_tree(): player.visible = false

	if round_instance and round_instance.is_inside_tree():
		round_instance.queue_free()
		round_instance = null
	
	var mode :=  "endless" if endless_mode else "normal"
	Highscore.add_score(score, mode)
	emit_signal("game_over", score)
	
	_is_game_over = false
	boss_phase_started = false
	enemy_spawn_counter = 0
	next_wave_at = randi_range(10, 15)
	
	gos.visible = true
	$"Sound/Game-over-ost-ashen".play()

func _on_player_laser_shot(laser_scene, location):
	if _is_game_over: return
	var laser = laser_scene.instantiate()
	laser.global_position = location
	laser.add_to_group("PlayerLaser")
	laser_container.add_child(laser)

func _on_player_laser_fired(scene: PackedScene, location: Vector2, dir: Vector2, anim: String) -> void:
	if _is_game_over or scene == null: return
	var bullet = scene.instantiate()
	bullet.global_position = location
	bullet.add_to_group("PlayerLaser")
#
	if bullet.has_method("setup"):
		bullet.setup(dir, anim)
	else:
		if "direction" in bullet: bullet.direction = dir.normalized()
		if "anim_name" in bullet: bullet.anim_name = anim
		if bullet.has_node("AnimatedSprite2D"):
			var s: AnimatedSprite2D = bullet.get_node("AnimatedSprite2D")
			if s.sprite_frames.has_animation(anim): s.play(anim)

	laser_container.add_child(bullet)

func _on_enemy_died_with_score(points: int) -> void:
	
	if _is_game_over: return
	
	add_score(points)
	
	if player == null or !is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player and player.has_method("on_enemy_killed"):
		player.on_enemy_killed()

func add_score(points: int) -> void:
	if _is_game_over: return
	
	score += points
	emit_signal("score_changed", score)	
	
	if endless_mode:
		_update_endless_spawn_rate()
		return 
		
	if not boss_phase_started and score >= 100 and current_round == 1: 
		round1_begin_boss_phase_gs1()
		return 
		
	if not boss_phase_started and score >= 301 and current_round == 2: 
		round2_begin_boss_phase_gs1()
		return 
		
	if not boss_phase_started and score >= 550 and current_round == 3: 
		round3_begin_boss_phase_gs1()
		return

	if boss_phase_started:
		return

	if score % 40 == 0:		
		var available := []
		
		if player and player.has_method("has_phoenix_unlocked") and not player.has_phoenix_unlocked():
			available.append("phoenix")
		if player and player.has_method("has_dragon_unlocked") and not player.has_dragon_unlocked():
			available.append("dragon")
		if player and player.has_method("has_horse_unlocked") and not player.has_horse_unlocked():
			available.append("horse")

		if not available.is_empty():
			var kind = available.pick_random()
			var scene = _find_pet_scene_by_kind(kind)
			if scene:
				var egg = scene.instantiate()
				egg.global_position = _rand_in_spawn_rect()
				pickups_container.add_child(egg)

# =========================================
#             Round 1 FUNCTIONS
# =========================================

func round1_begin_boss_phase_gs1() -> void:
	if _is_game_over: return
	if endless_mode: return

	_in_boss_transition = true
	enemyTimer.stop()
	pickupsTimer.stop()
	await _wait_clear_enemies_gs1()

	if not player or !is_instance_valid(player): 
		player = get_tree().get_first_node_in_group("Player")
	if not player: 
		return

	player.stop_auto_shoot()

	var viewport_size = get_viewport().size
	var center_x = viewport_size.x * 0.5
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector2(center_x, 900), 3.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	
	boss_phase_started = true
	await round1_summon_boss_gs1()
	_in_boss_transition = false

func round1_summon_boss_gs1() -> void:
	if _is_game_over: return
	if not boss or !is_instance_valid(boss): 
		return

	var viewport_size = get_viewport().size
	var center := Vector2(viewport_size.x * 0.5, 200.0)
	var from := Vector2(center.x, -100.0)

	if boss.has_method("gs1_intro_fly_in"):
		boss.visible = true           
		await boss.gs1_intro_fly_in(from, center, 1.6)

	if boss.has_method("activate_patrol"):
		boss.activate_patrol(center.x - 200, center.x + 200)

# =========================================
#             Round 3 FUNCTIONS
# =========================================

func round3_begin_boss_phase_gs1() -> void:
	if _is_game_over: return
	if endless_mode: return
	_in_boss_transition = true
	enemyTimer.stop()
	pickupsTimer.stop()
	await _wait_clear_enemies_gs1()
	$Sound/Map3_Creep.stop()
	$Sound/Map3_Boss.play()
	if _is_game_over: return

	var player_tween = create_tween()
	player.stop_auto_shoot()
	var middle_x = (spawn_begin.global_position.x + spawn_end.global_position.x) / 2
	player_tween.tween_property(player, "global_position", Vector2(middle_x, 900), 3.0)
	await player_tween.finished 		
	var momda := round_instance.get_node("Map3_ParallaxBackground/Momda")
	
	if momda:
		var tw_m := create_tween()
		tw_m.tween_property(momda, "position:y", momda.position.y + 600.0, 2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_m.finished
		momda.visible = false
	if player and player.has_method("set_walk_area_enabled"):
		player.set_walk_area_enabled(false)
		player.stop_auto_shoot()
	if player and player.has_method("force_mount_phoenix"):
		player.force_mount_phoenix()

	_remove_walk_area_nodes()
	var ann = $UILayer/FinalBossAnnoucement
	ann.visible = true
	
	boss_phase_started = true
	await get_tree().create_timer(5.0).timeout
	
	var tw := create_tween()
	tw.tween_property(ann, "position:x", ann.position.x + 600, 1.5) \
		.set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_IN_OUT)
	
	await tw.finished
	ann.visible = false
	await round3_summon_boss_gs1()
	_in_boss_transition = false


func _remove_walk_area_nodes() -> void:
	var found := false
	for n in get_tree().get_nodes_in_group("WalkArea"):
		if n and n.is_inside_tree():
			n.queue_free()
			found = true
	if found:
		return

func _wait_clear_enemies_gs1() -> void:
	var timeout := 10.0
	var timer := 0.0

	while true:
		if _is_game_over:
			return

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

		if timer >= timeout:
			for n in get_tree().get_nodes_in_group("Enemy"):
				if n.is_inside_tree() and not n.is_queued_for_deletion():
					n.queue_free()
			for l in get_tree().get_nodes_in_group("EnemyLaser"):
				if l.is_inside_tree() and not l.is_queued_for_deletion():
					l.queue_free()
			break

		await get_tree().process_frame
		timer += get_process_delta_time()

func round3_summon_boss_gs1() -> void:
	if _is_game_over: return
	var m = _spawn_minmax()
	var center = Vector2((m.minx + m.maxx) * 0.5, (m.miny + m.maxy))
	var from = Vector2(center.x, m.miny - 100.0)
	if boss.has_method("gs1_intro_fly_in"):
		await boss.gs1_intro_fly_in(from, center, 4)
	if boss.has_method("activate_patrol"):
		boss.activate_patrol(m.minx, m.maxx)
	boss.visible = true

# =========================================
#             Round 2 FUNCTIONS
# =========================================

func round2_begin_boss_phase_gs1() -> void:
	if _is_game_over: return
	if endless_mode: return
	_in_boss_transition = true
	enemyTimer.stop()
	pickupsTimer.stop()
	await _wait_clear_enemies_gs1()
	$Sound/Map2_Creep.stop()	
	$Sound/Map2_Boss.play()
	var player_tween = create_tween()
	player.stop_auto_shoot()
	var middle_x = (spawn_begin.global_position.x + spawn_end.global_position.x) / 2
	player_tween.tween_property(player, "global_position", Vector2(middle_x, 900), 3.0)
	player_tween.finished.connect(Callable(self, "_on_player_movement_finished"))
	
func _on_player_movement_finished() -> void:

	var fade_out_tween = create_tween()
	fade_out_tween.tween_property(round2_normal_phase, "modulate:a", 0.0, 1.0)
	fade_out_tween.set_trans(Tween.TRANS_SINE)  
	fade_out_tween.set_ease(Tween.EASE_IN_OUT)  
	fade_out_tween.finished.connect(Callable(self, "_on_fade_out_finished"))
	var walkable_area_tween = create_tween()
	walkable_area_tween.tween_property(player._walk_node, "global_position:y", spawn_begin.global_position.y + 200, 3.0)

func _on_fade_out_finished() -> void:

	var fade_in_tween = create_tween()
	fade_in_tween.tween_property(round2_boss_phase, "modulate:a", 1.0, 1.0)
	fade_in_tween.set_trans(Tween.TRANS_SINE)
	fade_in_tween.set_ease(Tween.EASE_IN_OUT)    
	fade_in_tween.finished.connect(Callable(self, "_on_fade_in_finished"))

func _on_fade_in_finished() -> void:
	
	round2_normal_phase.visible = false
	round2_boss_phase.visible = true
	
	_set_walkable_area(2)
	
	player.set_walkable_area_enabled(true)
	
	var m = _spawn_minmax()

	var center := Vector2((m.minx + m.maxx) * 0.5, 180)
	var VISUAL_OFFSET_X := -90.0   
	center.x += VISUAL_OFFSET_X
	var from   := Vector2(center.x, m.miny - 120.0)  
	boss_phase_started = true
	if boss.has_method("gs1_intro_fly_in"):
		await boss.gs1_intro_fly_in(from, center, 1.6)
	boss.visible = true
	_in_boss_transition = false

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
			return s
	return null

func ask_pick_pet(title_text: String, body_text: String, pause_game := true) -> bool:
	if _is_game_over: return false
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
		$UILayer.layer = 100                
		get_tree().paused = true
		
		player.stop_auto_shoot()

		if pause_overlay:
			player.stop_auto_shoot()
			pause_overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
			pause_overlay.visible = true
			pause_overlay.modulate.a = 0.0
			var tw_in = create_tween()
			tw_in.tween_property(pause_overlay, "modulate:a", 1.0, 0.12)
			

	pet_dialog.popup_centered()

	while not _pet_decided:
		await get_tree().process_frame
		if _is_game_over:
			break

	if pause_game:
		if pause_overlay and pause_overlay.visible:
			var tw_out = create_tween()
			tw_out.tween_property(pause_overlay, "modulate:a", 0.0, 0.12)
			await tw_out.finished
			pause_overlay.visible = false
		get_tree().paused = was_paused
		$UILayer.process_mode = prev_ui

	return _pet_ok

func _on_player_dragonfire_cast(dmg: int, beam_scene: PackedScene, origin: Vector2) -> void:
	if _is_game_over:
		return	

	for n in get_tree().get_nodes_in_group("Enemy"):
		if n and n.is_inside_tree() and not n.is_queued_for_deletion():
			if n.has_method("take_damage"):
				n.take_damage(dmg)
			elif n.has_method("apply_damage"):
				n.apply_damage(dmg)

	if boss and boss.is_inside_tree() and not boss.is_queued_for_deletion() and boss_phase_started:
		if boss.has_method("take_damage"):
			boss.take_damage(dmg)
		elif boss.has_method("apply_damage"):
			boss.apply_damage(dmg)

	if beam_scene:
		if _is_game_over: return
		if not beam_scene: return
		
		var beam = beam_scene.instantiate()
		beam.global_position = origin
		beam.rotation_degrees = 0
		beam.z_index = 1000
		if is_instance_valid(laser_container):
			laser_container.add_child(beam)
		else:
			add_child(beam)
		
func _on_pet_pickup_dialog_canceled() -> void:
	_pet_ok = false
	_pet_decided = true
	get_tree().paused = false

func _on_pet_pickup_dialog_confirmed() -> void:
	_pet_ok = true
	_pet_decided = true
	$Sound/Unlockpet.play()
	get_tree().paused = false
	
func _on_label_pressed() -> void:
	unpause_game()  

func _on_label_2_pressed() -> void:

	if enemyTimer: enemyTimer.stop()
	if pickupsTimer: pickupsTimer.stop()

	for e in enemy_container.get_children(): e.queue_free()
	for l in laser_container.get_children(): l.queue_free()
	for p in pickups_container.get_children(): p.queue_free()

	for n in get_tree().get_nodes_in_group("PetPickup"):
		if n.is_inside_tree(): n.queue_free()
	for n in get_tree().get_nodes_in_group("PetCompanion"):
		if n.is_inside_tree(): n.queue_free()
	
	if is_instance_valid(pet_dialog):
		pet_dialog.hide()
		_pet_decided = true
		_pet_ok = false

	for s in $Sound.get_children():
		if s is AudioStreamPlayer: s.stop()

	player = get_tree().get_first_node_in_group("Player")
	
	if player and player.has_method("reset_powers"):
		player.reset_powers(true)  
		
	if player.has_method("reset_stats_and_position"):
			player.reset_stats_and_position()

	player.stop_auto_shoot()
	
	if is_instance_valid(uilayer): uilayer.visible = false
	if player and player.is_inside_tree(): player.visible = false
	if boss and boss.is_inside_tree():
		boss.queue_free()
		boss = null
		
	if round_instance and round_instance.is_inside_tree():
		round_instance.queue_free()
		round_instance = null

	_is_game_over = false
	boss_phase_started = false
	score = 0
	emit_signal("score_changed", score)	
	enemy_spawn_counter = 0
	next_wave_at = randi_range(10, 15)

	get_tree().paused = false
	var menu := get_node_or_null("MainMenu")
	if menu and menu.has_method("reset_to_origin"):
		menu.reset_to_origin()
