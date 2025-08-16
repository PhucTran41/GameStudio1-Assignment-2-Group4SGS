extends Area2D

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
const TELEPORT_THRESHOLD = 300  # Distance before teleporting
const BEAM_CHARGE_TIME = 2.0
const BEAM_FIRE_TIME = 3.0

var current_state = BossState.PATROL
var state_timer = 0.0
var global_timer = 0.0  # Separate timer just for beam attacks
var direction := 1
var original_position = Vector2()
var player: CharacterBody2D

var active := false           
var patrol_min_x := 400.0
var patrol_max_x := 800.0

# Health system
var max_health = 1
var current_health = 1
var current_phase = BossPhase.PHASE_1
signal health_changed(new_health, max_health)
signal phase_changed(new_phase)
signal killed

# Projectile scenes (your designer will create these)
var beam_scene = preload("res://scene/boss_beam.tscn")  # Create this .tscn file
var bullet_scene = preload("res://scene/boss_bullet.tscn")  # Spread bullets
var simple_bullet_scene = preload("res://scene/boss_simple_bullet.tscn")  # Simple straight bullets
var circle_bomb_scene = preload("res://scene/boss_circle_bomb.tscn")  # Circle bombs for transition

# Attack timing
var next_beam_attack = 8.0  # First beam after 8 seconds
var beam_cooldown = 10.0    # Beam every 10 seconds
var next_bullet_attack = 2.0  # First bullets after 2 seconds
var bullet_cooldown = 2.0   # Bullets every 2 seconds (constant firing)
var is_shooting_bullets = false  # Prevent bullet spam

# Simple bullet timing (like player auto-shoot)
var simple_bullet_timer = 0.0
var simple_bullet_cooldown = 0.5  # Fire simple bullet every 0.5 seconds

# Transition phase timing
var transition_duration = 15.0  # 15 seconds of freeze
var circle_bomb_timer = 0.0
var circle_bomb_cooldown = 3.0  # Spawn circle bombs every 3 seconds
var has_fired_circle_bombs = false  # Prevent multiple firings per state

func _ready():
	original_position = global_position
	player = get_tree().get_first_node_in_group("Player")
	if not player:
		player = get_node("../player")  # Fallback to direct path
	# Connect damage detection
	area_entered.connect(_on_area_entered)
	
	# Emit initial health for UI
	health_changed.emit(current_health, max_health)

func hold_position() -> void:
	active = false

func activate_patrol(min_x: float = 400.0, max_x: float = 800.0) -> void:
	patrol_min_x = min_x
	patrol_max_x = max_x
	active = true
	_reset_timers_and_state(BossState.PATROL)

func activate_following() -> void:
	active = true
	_reset_timers_and_state(BossState.FOLLOWING)

func _reset_timers_and_state(start_state: BossState) -> void:
	# reset per-fight & per-state timers so schedules start fresh
	state_timer = 0.0
	# let global_timer keep counting if you want “scripted” schedule,
	# or reset it if you want schedules to start right now:
	global_timer = 0.0

	simple_bullet_timer = 0.0
	is_shooting_bullets = false
	has_fired_circle_bombs = false
	circle_bomb_timer = 0.0

	# restart attack schedules from now
	next_beam_attack = beam_cooldown
	next_bullet_attack = bullet_cooldown

	current_state = start_state

func gs1_intro_fly_in(from: Vector2, to: Vector2, duration := 1.5) -> void:
	visible = true
	active = false
	global_position = from
	var tw = create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", to, duration)
	await tw.finished
	emit_signal("intro_finished")
	
func _on_area_entered(area):
	
	if not active:
		return 
		

	if area.scene_file_path == "res://scene/player_laser.tscn":
		# Check if boss is invincible during transition
		if current_phase == BossPhase.TRANSITION:

			return  # Don't take damage
		

		take_damage(1)

func _physics_process(delta: float) -> void:
	if not active:
		return 
		
	state_timer += delta
	global_timer += delta  # This timer never resets
	simple_bullet_timer += delta  # Timer for simple bullets
	
	# Fire simple bullets constantly (except during beam states, transition, and circle bomb states)
	if current_state != BossState.CHARGING_BEAM and current_state != BossState.FIRING_BEAM and current_state != BossState.TRANSITION_FREEZE and current_state != BossState.CHARGING_CIRCLE_BOMBS and current_state != BossState.FIRING_CIRCLE_BOMBS:
		if simple_bullet_timer >= simple_bullet_cooldown:
			fire_simple_bullet()
			simple_bullet_timer = 0.0
	
	# Handle transition phase and circle bomb states
	if current_phase == BossPhase.TRANSITION:
		handle_transition_phase(delta)
		# Don't return here - let the match statement handle circle bomb states
		if current_state == BossState.TRANSITION_FREEZE:
			check_state_transitions()
			return
	else:
		# Normal phase behavior
		# Check for beam attack FIRST - using global_timer instead of state_timer
		if global_timer >= next_beam_attack and current_state != BossState.CHARGING_BEAM and current_state != BossState.FIRING_BEAM and current_state != BossState.SHOOTING_BULLETS:
			change_state(BossState.CHARGING_BEAM)
			next_beam_attack = global_timer + beam_cooldown
			return
		
		# Check for bullet attack SECOND (only if not already shooting bullets)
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
			handle_transition_freeze_state(delta)
		BossState.CHARGING_CIRCLE_BOMBS:
			handle_charging_circle_bombs_state(delta)
		BossState.FIRING_CIRCLE_BOMBS:
			handle_firing_circle_bombs_state(delta)
	
	# Check for state transitions
	check_state_transitions()

func handle_patrol_state(delta: float):
	# Your original patrol movement
	global_position.x += SPEED * direction * delta
	
	if global_position.x < 400:
		global_position.x = 400
		direction = 1
	elif global_position.x > 800:
		global_position.x = 800
		direction = -1

func handle_following_state(delta: float):
	if player:
		# Slowly move towards player's X position
		var target_x = player.global_position.x
		var current_x = global_position.x
		
		if abs(target_x - current_x) > 10:  # Dead zone to prevent jittering
			var move_direction = sign(target_x - current_x)
			global_position.x += FOLLOW_SPEED * move_direction * delta
			
		# Keep within bounds
		global_position.x = clamp(global_position.x, 400, 800)

func handle_shooting_bullets_state(delta: float):
	# Stay still and shoot bullets (no velocity for Area2D)
	if state_timer < 0.1:  # Fire bullets once at start
		fire_bullets()

func handle_charging_beam_state(delta: float):
	print("Charging beam... ", BEAM_CHARGE_TIME - state_timer, " seconds left")

func handle_firing_beam_state(delta: float):
	# Stay still and fire beam (no velocity for Area2D)
	if state_timer < 0.1:  # Fire beam once at start
		fire_beam()

func handle_teleporting_state(delta: float):
	# Brief pause, then teleport (no velocity for Area2D)
	if state_timer > 0.5:  # Half second delay
		teleport_to_player()
		change_state(BossState.FOLLOWING)

func handle_transition_freeze_state(delta: float):
	# Boss is frozen, do nothing except wait
	print("Boss frozen in transition... ", transition_duration - state_timer, " seconds left")

func handle_charging_circle_bombs_state(delta: float):
	# Charging circle bomb attack
	print(" circle bombs...")

func handle_firing_circle_bombs_state(delta: float):
	# Fire circle bombs only once per state entry

	if not has_fired_circle_bombs:
		fire_circle_bombs()
		has_fired_circle_bombs = true


func handle_transition_phase(delta: float):
	circle_bomb_timer += delta
	
	# Spawn circle bombs every 3 seconds during transition
	if circle_bomb_timer >= circle_bomb_cooldown:
		change_state(BossState.CHARGING_CIRCLE_BOMBS)
		circle_bomb_timer = 0.0

func check_state_transitions():
	if not player:
		return
	
	# Handle shooting bullets state (MOST IMPORTANT - must be first)
	if current_state == BossState.SHOOTING_BULLETS and state_timer >= 0.5:
		is_shooting_bullets = false
		change_state(BossState.PATROL)
		return
	
	var distance_to_player = global_position.distance_to(player.global_position)
	
	# Handle other states
	match current_state:
		BossState.PATROL:
			if distance_to_player < 350:
				change_state(BossState.FOLLOWING)
		
		BossState.FOLLOWING:
			if distance_to_player > TELEPORT_THRESHOLD:
				change_state(BossState.TELEPORTING)
		
		BossState.CHARGING_BEAM:
			if state_timer >= BEAM_CHARGE_TIME:
				change_state(BossState.FIRING_BEAM)
		
		BossState.FIRING_BEAM:
			if state_timer >= BEAM_FIRE_TIME:
				change_state(BossState.PATROL)
		
		BossState.TRANSITION_FREEZE:
			if state_timer >= transition_duration:
				enter_phase_2()
		
		BossState.CHARGING_CIRCLE_BOMBS:
			if state_timer >= 2.0:  # 2 second charge time
				change_state(BossState.FIRING_CIRCLE_BOMBS)
		
		BossState.FIRING_CIRCLE_BOMBS:
			if state_timer >= 1.0:  # 1 second firing time
				change_state(BossState.TRANSITION_FREEZE)

func change_state(new_state: BossState):
	
	# Reset circle bomb flag when entering firing state
	if new_state == BossState.FIRING_CIRCLE_BOMBS:
		has_fired_circle_bombs = false
	
	current_state = new_state
	state_timer = 0.0

func fire_circle_bombs():

	
	if circle_bomb_scene and player:
		var player_pos = player.global_position
		
		# Spawn 4 circle bombs in a pattern around the player
		for i in range(4):
			var bomb = circle_bomb_scene.instantiate()
			get_parent().add_child(bomb)
			
			# Create bombs in a cross/diamond pattern around player
			var angle = (i * PI / 2)  # 0, 90, 180, 270 degrees
			var distance = randf_range(40, 90)  # Random distance from player
			
			var bomb_x = player_pos.x + cos(angle) * distance
			var bomb_y = player_pos.y + sin(angle) * distance
			
			# Keep bombs within screen bounds
			bomb_x = clamp(bomb_x, 50, 1100)
			bomb_y = clamp(bomb_y, 50, 600)
			
			bomb.global_position = Vector2(bomb_x, bomb_y)


func fire_simple_bullet():
	# Fire a simple straight-down bullet (like player laser but downward)
	if simple_bullet_scene:
		var bullet = simple_bullet_scene.instantiate()
		get_parent().add_child(bullet)
		
		# Position bullet directly below boss
		bullet.global_position = Vector2(global_position.x, global_position.y + 30)
		
		# Set straight down direction
		if bullet.has_method("set_direction"):
			bullet.set_direction(Vector2.DOWN)  # Straight down
		elif bullet.has_method("set_target"):
			# Set target far below boss for straight down movement
			var target_pos = Vector2(global_position.x, global_position.y + 1000)
			bullet.set_target(target_pos)

func fire_bullets():
	if bullet_scene and player:
		# Fire 3 bullets in a spread pattern
		for i in range(3):
			var bullet = bullet_scene.instantiate()
			get_parent().add_child(bullet)
			
			# Position bullets with wider spread
			var spread_offset = (i - 1) * 80  # -80, 0, +80 pixel spread (wider)
			bullet.global_position = Vector2(global_position.x + spread_offset, global_position.y + 50)
			
			# Calculate different angles for each bullet
			var angle_spread = (i - 1) * 0.3  # -0.3, 0, +0.3 radian spread
			var direction_to_player = (player.global_position - bullet.global_position).normalized()
			var rotated_direction = direction_to_player.rotated(angle_spread)
			
			# Set bullet direction (if bullet has this method)
			if bullet.has_method("set_direction"):
				bullet.set_direction(rotated_direction)
			elif bullet.has_method("set_target"):
				# Calculate target position based on rotated direction
				var target_pos = bullet.global_position + rotated_direction * 1000
				bullet.set_target(target_pos)

func fire_beam():
	if beam_scene:
		var beam = beam_scene.instantiate()
		get_parent().add_child(beam)
		# Position beam directly under the boss
		beam.global_position = Vector2(global_position.x, global_position.y + 50)  # 50 pixels below boss

func teleport_to_player():
	if player:
		# Teleport near player with some offset
		var offset_x = randf_range(-150, 150)
		var new_x = player.global_position.x + offset_x
		
		# Keep within screen bounds
		new_x = clamp(new_x, 400, 800)
		global_position.x = new_x
		
func take_damage(amount: int):
	print('yes')
	print(current_health)
	if current_health == 1:
		print('HE DIED!!!!')
		boss_died()

func trigger_phase_transition():
	current_phase = BossPhase.TRANSITION
	phase_changed.emit(current_phase)
	change_state(BossState.TRANSITION_FREEZE)

func enter_phase_2():
	current_phase = BossPhase.PHASE_2
	phase_changed.emit(current_phase)
	
	# Make attacks more frequent in phase 2
	bullet_cooldown = 1.5  # Faster bullets (was 2.0)
	beam_cooldown = 8.0   # Faster beams (was 10.0)
	simple_bullet_cooldown = 0.3  # Much faster simple bullets (was 0.5)
	
	is_shooting_bullets = false
	next_bullet_attack = global_timer + bullet_cooldown
	next_beam_attack = global_timer + beam_cooldown
	
	change_state(BossState.PATROL)

func boss_died() -> void:
	killed.emit()
	queue_free()
