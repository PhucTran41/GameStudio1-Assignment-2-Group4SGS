extends Area2D #1

enum BossState {
	PATROL,
	FOLLOWING,
	SHOOTING_BULLETS,
	CHARGING_BEAM,
	FIRING_BEAM,
	TELEPORTING,
	TRANSITION_FREEZE,
	CHARGING_CIRCLE_BOMBS,
	FIRING_CIRCLE_BOMBS
}

enum BossPhase {
	PHASE_1,
	TRANSITION,
	PHASE_2
}

const SPEED = 100
const FOLLOW_SPEED = 150
const TELEPORT_THRESHOLD = 300
const BEAM_CHARGE_TIME = 2.0
const BEAM_FIRE_TIME = 3.0

var current_state = BossState.PATROL
var state_timer = 0.0
var global_timer = 0.0
var direction := 1
var original_position = Vector2()
var player: CharacterBody2D

var active := false
var patrol_min_x := 400.0
var patrol_max_x := 800.0

# Health system
var max_health = 120
var current_health = 120
var current_phase = BossPhase.PHASE_1
signal health_changed(new_health, max_health)
signal phase_changed(new_phase)
signal killed

# Projectile scenes
var beam_scene = preload("res://scene/boss_beam.tscn")
var bullet_scene = preload("res://scene/boss_bullet.tscn")
var simple_bullet_scene = preload("res://scene/boss_simple_bullet.tscn")
var circle_bomb_scene = preload("res://scene/boss_circle_bomb.tscn")

# Attack timing
var next_beam_attack = 8.0
var beam_cooldown = 10.0
var next_bullet_attack = 2.0
var bullet_cooldown = 2.0
var is_shooting_bullets = false

# Simple bullet timing
var simple_bullet_timer = 0.0
var simple_bullet_cooldown = 0.5

# Transition phase - bomb count system
var circle_bombs_fired = 0
var max_circle_bombs = 8
var circle_bomb_cooldown = 1.0
var has_fired_circle_bombs = false

func _ready():
	current_health = max_health
	original_position = global_position
	player = get_tree().get_first_node_in_group("Player")
	if not player:
		player = get_node("../player")
	print("Angel Boss initialized, player found: ", player != null)
	print("Boss health: ", current_health, "/", max_health)
	
	area_entered.connect(_on_area_entered)
	health_changed.emit(current_health, max_health)

func hold_position() -> void:
	active = false

func activate_patrol(min_x: float = 400.0, max_x: float = 800.0) -> void:
	print("Boss patrol bounds set to: ", min_x, " - ", max_x)
	patrol_min_x = min_x
	patrol_max_x = max_x
	active = true
	_reset_timers_and_state(BossState.PATROL)

func activate_following() -> void:
	active = true
	_reset_timers_and_state(BossState.FOLLOWING)

func _reset_timers_and_state(start_state: BossState) -> void:
	state_timer = 0.0
	global_timer = 0.0
	simple_bullet_timer = 0.0
	is_shooting_bullets = false
	has_fired_circle_bombs = false
	circle_bombs_fired = 0
	next_beam_attack = beam_cooldown
	next_bullet_attack = bullet_cooldown
	current_state = start_state

func gs1_intro_fly_in(from: Vector2, to: Vector2, duration := 8) -> void:
	visible = true
	active = false
	global_position = from
	var tw = create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", to, duration)
	await tw.finished
	emit_signal("intro_finished")

func _on_area_entered(area):
	if not active or not visible:
		return
		
	print("Something hit the boss: ", area.name, " from: ", area.scene_file_path)
	if area.scene_file_path == "res://scene/player_laser.tscn":
		if current_phase == BossPhase.TRANSITION:
			print("Boss is invincible during transition phase!")
			return
		
		print("Player laser hit boss!")
		take_damage(1)

func _physics_process(delta: float) -> void:
	if not active:
		return
		
	state_timer += delta
	global_timer += delta
	simple_bullet_timer += delta
	
	# Fire simple bullets constantly (except during beam states, transition, and circle bomb states)
	if current_state != BossState.CHARGING_BEAM and current_state != BossState.FIRING_BEAM and current_state != BossState.TRANSITION_FREEZE and current_state != BossState.CHARGING_CIRCLE_BOMBS and current_state != BossState.FIRING_CIRCLE_BOMBS:
		if simple_bullet_timer >= simple_bullet_cooldown:
			fire_simple_bullet()
			simple_bullet_timer = 0.0
	
	# Handle transition phase circle bomb states
	if current_phase == BossPhase.TRANSITION:
		pass
	else:
		# Normal phase behavior
		if global_timer >= next_beam_attack and current_state != BossState.CHARGING_BEAM and current_state != BossState.FIRING_BEAM and current_state != BossState.SHOOTING_BULLETS:
			change_state(BossState.CHARGING_BEAM)
			next_beam_attack = global_timer + beam_cooldown
			return
		
		if global_timer >= next_bullet_attack and not is_shooting_bullets and current_state != BossState.CHARGING_BEAM and current_state != BossState.FIRING_BEAM:
			change_state(BossState.SHOOTING_BULLETS)
			next_bullet_attack = global_timer + bullet_cooldown
			is_shooting_bullets = true
			return
	
	match current_state:
		BossState.PATROL:
			handle_patrol_state(delta)
		BossState.FOLLOWING:
			handle_following_state(delta)
		BossState.SHOOTING_BULLETS:
			handle_shooting_bullets_state(delta)
		BossState.CHARGING_BEAM:
			handle_charging_beam_state(delta)
		BossState.FIRING_BEAM:
			handle_firing_beam_state(delta)
		BossState.TELEPORTING:
			handle_teleporting_state(delta)
		BossState.TRANSITION_FREEZE:
			pass
		BossState.CHARGING_CIRCLE_BOMBS:
			handle_charging_circle_bombs_state(delta)
		BossState.FIRING_CIRCLE_BOMBS:
			handle_firing_circle_bombs_state(delta)
	
	check_state_transitions()

func handle_patrol_state(delta: float):
	global_position.x += SPEED * direction * delta
	
	if global_position.x < patrol_min_x:
		global_position.x = patrol_min_x
		direction = 1
	elif global_position.x > patrol_max_x:
		global_position.x = patrol_max_x
		direction = -1

func handle_following_state(delta: float):
	if player:
		var target_x = player.global_position.x
		var current_x = global_position.x
		
		if abs(target_x - current_x) > 10:
			var move_direction = sign(target_x - current_x)
			global_position.x += FOLLOW_SPEED * move_direction * delta
			
		global_position.x = clamp(global_position.x, patrol_min_x, patrol_max_x)

func handle_shooting_bullets_state(delta: float):
	if state_timer < 0.1:
		fire_bullets()

func handle_charging_beam_state(delta: float):
	print("Charging beam... ", BEAM_CHARGE_TIME - state_timer, " seconds left")

func handle_firing_beam_state(delta: float):
	if state_timer < 0.1:
		fire_beam()

func handle_teleporting_state(delta: float):
	if state_timer > 0.5:
		teleport_to_player()
		change_state(BossState.FOLLOWING)

func handle_charging_circle_bombs_state(delta: float):
	print("Charging circle bomb wave ", circle_bombs_fired + 1, "/", max_circle_bombs)
	
	if state_timer >= circle_bomb_cooldown:
		change_state(BossState.FIRING_CIRCLE_BOMBS)

func handle_firing_circle_bombs_state(delta: float):
	print("=== HANDLE FIRING CIRCLE BOMBS - Bombs fired: ", circle_bombs_fired, "/", max_circle_bombs, " ===")
	
	if not has_fired_circle_bombs:
		print("About to call fire_circle_bombs()")
		fire_circle_bombs()
		has_fired_circle_bombs = true
		circle_bombs_fired += 1
		print("Circle bomb wave ", circle_bombs_fired, " fired!")
	
	if state_timer >= 0.2:
		if circle_bombs_fired >= max_circle_bombs:
			print("All ", max_circle_bombs, " circle bombs fired! Entering Phase 2")
			enter_phase_2()
		else:
			change_state(BossState.CHARGING_CIRCLE_BOMBS)

func check_state_transitions():
	if not player:
		return
	
	if current_state == BossState.SHOOTING_BULLETS and state_timer >= 0.5:
		is_shooting_bullets = false
		change_state(BossState.PATROL)
		return
	
	var distance_to_player = global_position.distance_to(player.global_position)
	print("Distance to player: ", distance_to_player, " Current state: ", BossState.keys()[current_state])
	
	match current_state:
		BossState.PATROL:
			if distance_to_player < 350:
				print("Player close! Switching to FOLLOWING")
				change_state(BossState.FOLLOWING)
		
		BossState.FOLLOWING:
			if distance_to_player > TELEPORT_THRESHOLD:
				print("Player too far! Teleporting")
				change_state(BossState.TELEPORTING)
		
		BossState.CHARGING_BEAM:
			if state_timer >= BEAM_CHARGE_TIME:
				change_state(BossState.FIRING_BEAM)
		
		BossState.FIRING_BEAM:
			if state_timer >= BEAM_FIRE_TIME:
				print("Beam finished, returning to PATROL")
				change_state(BossState.PATROL)
		
		BossState.CHARGING_CIRCLE_BOMBS:
			if state_timer >= circle_bomb_cooldown:
				change_state(BossState.FIRING_CIRCLE_BOMBS)

func change_state(new_state: BossState):
	print("Angel Boss: ", BossState.keys()[current_state], " -> ", BossState.keys()[new_state])
	
	if new_state == BossState.FIRING_CIRCLE_BOMBS:
		print("Resetting has_fired_circle_bombs flag to false")
		has_fired_circle_bombs = false
	
	current_state = new_state
	state_timer = 0.0

func fire_circle_bombs():
	print("=== FIRING CIRCLE BOMBS FUNCTION CALLED ===")
	print("Circle bomb scene exists: ", circle_bomb_scene != null)
	
	if circle_bomb_scene and player:
		print("Creating 4 circle bombs around player...")
		var player_pos = player.global_position
		
		for i in range(4):
			print("Creating bomb ", i+1)
			var bomb = circle_bomb_scene.instantiate()
			get_parent().add_child(bomb)
			
			var angle = (i * PI / 2)
			var distance = randf_range(30, 50)
			
			var bomb_x = player_pos.x + cos(angle) * distance
			var bomb_y = player_pos.y + sin(angle) * distance
			
			bomb_x = clamp(bomb_x, patrol_min_x, patrol_max_x)
			bomb_y = clamp(bomb_y, 50, 1000)
			
			bomb.global_position = Vector2(bomb_x, bomb_y)
			
			print("Circle bomb ", i+1, " spawned at: ", bomb.global_position, " (around player at: ", player_pos, ")")
	else:
		print("ERROR: boss_circle_bomb.tscn not found or no player!")

func fire_simple_bullet():
	if simple_bullet_scene:
		var bullet = simple_bullet_scene.instantiate()
		get_parent().add_child(bullet)
		
		bullet.global_position = Vector2(global_position.x, global_position.y + 30)
		
		if bullet.has_method("set_direction"):
			bullet.set_direction(Vector2.DOWN)
		elif bullet.has_method("set_target"):
			var target_pos = Vector2(global_position.x, global_position.y + 1000)
			bullet.set_target(target_pos)

func fire_bullets():
	print("=== FIRING BULLETS ===")
	if bullet_scene and player:
		for i in range(3):
			var bullet = bullet_scene.instantiate()
			get_parent().add_child(bullet)
			
			var spread_offset = (i - 1) * 80
			bullet.global_position = Vector2(global_position.x + spread_offset, global_position.y + 50)
			
			var angle_spread = (i - 1) * 0.3
			var direction_to_player = (player.global_position - bullet.global_position).normalized()
			var rotated_direction = direction_to_player.rotated(angle_spread)
			
			if bullet.has_method("set_direction"):
				bullet.set_direction(rotated_direction)
			elif bullet.has_method("set_target"):
				var target_pos = bullet.global_position + rotated_direction * 1000
				bullet.set_target(target_pos)
			
			print("Bullet ", i+1, " spawned at: ", bullet.global_position)
	else:
		print("ERROR: boss_bullet.tscn not found or no player target!")

func fire_beam():
	print("Angel Boss firing divine beam!")
	if beam_scene:
		var beam = beam_scene.instantiate()
		get_parent().add_child(beam)
		beam.global_position = Vector2(global_position.x, global_position.y + 50)
		print("Beam spawned at: ", beam.global_position)
	else:
		print("ERROR: boss_beam.tscn not found!")

func teleport_to_player():
	if player:
		print("Angel Boss teleporting!")
		var offset_x = randf_range(-150, 150)
		var new_x = player.global_position.x + offset_x
		
		new_x = clamp(new_x, patrol_min_x, patrol_max_x)
		global_position.x = new_x
		
		print("Teleported to position: ", global_position)

func take_damage(amount: int):
	print("Boss taking ", amount, " damage!")
	
	if current_health <= 0:
		boss_died()
		return
	
	if current_health <= 60 and current_phase == BossPhase.PHASE_1:
		print("=== PHASE TRANSITION TRIGGERED ===")
		trigger_phase_transition()
		return
	
	if current_phase == BossPhase.TRANSITION:
		print("Boss is invincible during transition phase!")
		return
	
	current_health -= amount
	current_health = max(0, current_health)
	
	print("Boss health: ", current_health, "/", max_health)
	health_changed.emit(current_health, max_health)
	
	if current_health <= 0:
		boss_died()

func trigger_phase_transition():
	current_phase = BossPhase.TRANSITION
	phase_changed.emit(current_phase)
	circle_bombs_fired = 0
	change_state(BossState.CHARGING_CIRCLE_BOMBS)
	print("Boss entering transition phase! Will fire ", max_circle_bombs, " circle bombs")

func enter_phase_2():
	current_phase = BossPhase.PHASE_2
	phase_changed.emit(current_phase)
	
	bullet_cooldown = 1.5
	beam_cooldown = 8.0
	simple_bullet_cooldown = 0.3
	
	is_shooting_bullets = false 
	next_bullet_attack = global_timer + bullet_cooldown
	next_beam_attack = global_timer + beam_cooldown
	
	change_state(BossState.PATROL)
	print("Boss entered Phase 2 - attacks are now more frequent!")

func boss_died() -> void:
	print("=== BOSS DEFEATED ===")
	killed.emit()
	queue_free()
