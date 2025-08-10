extends CharacterBody2D

enum BossState {
	PATROL,
	FOLLOWING,
	SHOOTING_BULLETS,
	CHARGING_BEAM,
	FIRING_BEAM,
	TELEPORTING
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

# Projectile scenes (your designer will create these)
var beam_scene = preload("res://scene/boss_beam.tscn")  # Create this .tscn file
var bullet_scene = preload("res://scene/boss_bullet.tscn")  # Spread bullets
var simple_bullet_scene = preload("res://scene/boss_simple_bullet.tscn")  # Simple straight bullets

# Attack timing
var next_beam_attack = 8.0  # First beam after 8 seconds
var beam_cooldown = 10.0    # Beam every 10 seconds
var next_bullet_attack = 2.0  # First bullets after 2 seconds
var bullet_cooldown = 2.0   # Bullets every 2 seconds (constant firing)
var is_shooting_bullets = false  # Prevent bullet spam

# Simple bullet timing (like player auto-shoot)
var simple_bullet_timer = 0.0
var simple_bullet_cooldown = 0.5  # Fire simple bullet every 0.5 seconds

func _ready():
	original_position = global_position
	player = get_tree().get_first_node_in_group("Player")
	if not player:
		player = get_node("../player")  # Fallback to direct path
	print("Angel Boss initialized, player found: ", player != null)

func _physics_process(delta: float) -> void:
	state_timer += delta
	global_timer += delta  # This timer never resets
	simple_bullet_timer += delta  # Timer for simple bullets
	
	# Fire simple bullets constantly (except during beam states)
	if current_state != BossState.CHARGING_BEAM and current_state != BossState.FIRING_BEAM:
		if simple_bullet_timer >= simple_bullet_cooldown:
			fire_simple_bullet()
			simple_bullet_timer = 0.0
	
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
	
	# Check for state transitions
	check_state_transitions()
	move_and_slide()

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
	# Stay still and shoot bullets
	velocity = Vector2.ZERO
	if state_timer < 0.1:  # Fire bullets once at start
		fire_bullets()

func handle_charging_beam_state(delta: float):
	# Stop moving and prepare beam
	velocity = Vector2.ZERO
	print("Charging beam... ", BEAM_CHARGE_TIME - state_timer, " seconds left")
	# You can add visual effects here later

func handle_firing_beam_state(delta: float):
	# Stay still and fire beam
	velocity = Vector2.ZERO
	if state_timer < 0.1:  # Fire beam once at start
		fire_beam()

func handle_teleporting_state(delta: float):
	# Brief pause, then teleport
	velocity = Vector2.ZERO
	if state_timer > 0.5:  # Half second delay
		teleport_to_player()
		change_state(BossState.FOLLOWING)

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

func change_state(new_state: BossState):
	print("Angel Boss: ", BossState.keys()[current_state], " -> ", BossState.keys()[new_state])
	current_state = new_state
	state_timer = 0.0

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
	print("=== FIRING BULLETS ===")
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
			
			print("Bullet ", i+1, " spawned at: ", bullet.global_position)
	else:
		print("ERROR: boss_bullet.tscn not found or no player target!")

func fire_beam():
	print("Angel Boss firing divine beam!")
	if beam_scene:
		var beam = beam_scene.instantiate()
		get_parent().add_child(beam)
		# Position beam directly under the boss
		beam.global_position = Vector2(global_position.x, global_position.y + 50)  # 50 pixels below boss
		print("Beam spawned at: ", beam.global_position)
	else:
		print("ERROR: boss_beam.tscn not found! Designer needs to create this file.")

func teleport_to_player():
	if player:
		print("Angel Boss teleporting!")
		# Teleport near player with some offset
		var offset_x = randf_range(-150, 150)
		var new_x = player.global_position.x + offset_x
		
		# Keep within screen bounds
		new_x = clamp(new_x, 400, 800)
		global_position.x = new_x
		
		print("Teleported to position: ", global_position)
