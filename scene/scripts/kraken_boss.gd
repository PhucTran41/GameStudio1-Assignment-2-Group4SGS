extends Area2D

signal killed

var max_health = 100
var current_health = 100
var is_active = false
var patrol_min_x = 400.0
var patrol_max_x = 800.0
var movement_speed = 50.0
var direction = 1

# Boss shooting system
var can_boss_shoot = true
var boss_shoot_cooldown = 4.0

func _ready():
	# Don't connect collision signals yet - boss shouldn't take damage during creep phase
	# area_entered.connect(_on_area_entered)
	# body_entered.connect(_on_body_entered)
	
	# Start kraken animation
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("kraken_idle")
	
	# Boss should be invisible during creep phase
	visible = false

func gs1_intro_fly_in(from_pos: Vector2, to_pos: Vector2, duration: float):
	print("Boss moving from: ", from_pos, " to: ", to_pos)
	print("Boss current position before override: ", global_position)
	# global_position = to_pos  # Comment this out to keep manual positioning
	visible = true
	
	# NOW connect collision detection - boss phase has started
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	
	# Force sprite visibility and bring to front
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 100  # Bring sprite to front
		$AnimatedSprite2D.modulate = Color.WHITE
		# Don't override scale - let manual editor changes stick
		$AnimatedSprite2D.play("default")  # Use correct animation name
		print("Sprite setup - visible: ", $AnimatedSprite2D.visible, " z_index: ", $AnimatedSprite2D.z_index)
	
	# Also bring the boss node itself to front
	z_index = 100
	
	# Activate all child tentacles
	activate_tentacles()
	
	print("Boss final position: ", global_position, " visible: ", visible, " z_index: ", z_index)
	is_active = true

# Required method for game.gd
func activate_patrol(min_x: float, max_x: float):
	patrol_min_x = min_x
	patrol_max_x = max_x
	is_active = true

func hold_position():
	is_active = false

func _process(delta):
	if is_active:
		# Check if AnimatedSprite2D node still exists
		var sprite = get_node_or_null("AnimatedSprite2D")
		if not sprite:
			print("CRITICAL: AnimatedSprite2D node has been removed!")
			return
		
		# Check if it's the same node we set up
		if sprite != $AnimatedSprite2D:
			print("CRITICAL: AnimatedSprite2D node has been replaced!")
			return
		
		# Force sprite to stay visible every frame
		if not sprite.visible:
			print("SPRITE BECAME INVISIBLE - forcing back to visible")
			sprite.visible = true
		
		# Check for other properties being changed
		if sprite.modulate.a < 1.0:
			print("SPRITE ALPHA CHANGED TO: ", sprite.modulate.a, " - forcing back to 1.0")
			sprite.modulate.a = 1.0
		
		# Don't force scale - let manual editor changes stick
		# if sprite.scale.x <= 0 or sprite.scale.y <= 0:
		#	print("SPRITE SCALE CHANGED TO: ", sprite.scale, " - forcing back to (1,1)")
		#	sprite.scale = Vector2(1, 1)
		
		# Force animation to keep playing
		if not sprite.is_playing():
			print("Animation stopped, restarting")
			sprite.play("kraken_idle")
		
		# Boss shooting system - shoots straight down
		if can_boss_shoot:
			shoot_boss_projectile()

func shoot_boss_projectile():
	can_boss_shoot = false
	
	# Create boss projectile
	var bullet_path = "res://scene/kraken_bullet.tscn"
	if not ResourceLoader.exists(bullet_path):
		print("No kraken_bullet.tscn found for boss!")
		can_boss_shoot = true
		return
	
	var bullet_scene = load(bullet_path)
	var projectile = bullet_scene.instantiate()
	
	if not projectile:
		print("Failed to create boss projectile!")
		can_boss_shoot = true
		return
	
	# Add to scene
	get_tree().current_scene.add_child(projectile)
	
	# Position at boss center, slightly below
	projectile.global_position = global_position + Vector2(0, 40)
	
	# Set straight down direction (no player targeting)
	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)
	elif projectile.has_method("set_target"):
		# Set target far below boss for straight down movement
		var target_pos = global_position + Vector2(0, 1000)
		projectile.set_target(target_pos)
	
	print("Boss fired straight-down projectile")
	
	# Start longer cooldown
	var timer = Timer.new()
	timer.wait_time = boss_shoot_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_boss_shoot_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_boss_shoot_cooldown_finished():
	can_boss_shoot = true  # Explicitly specify animation name  # Play whatever animation is set

# Handle player bullet collisions
func _on_area_entered(area):
	if area.is_in_group("PlayerLaser"):
		take_damage(10)
		area.queue_free()

func _on_body_entered(body):
	if body.is_in_group("PlayerLaser"):
		take_damage(10)
		body.queue_free()

func take_damage(damage):
	current_health -= damage
	print("Kraken Boss Health: ", current_health)
	
	if current_health <= 0:
		die()

func die():
	print("Kraken Boss defeated!")
	killed.emit()
	queue_free()

func activate_tentacles():
	# Find and activate all child tentacle nodes
	for child in get_children():
		if child.has_method("activate_tentacle"):
			child.activate_tentacle()
			print("Activated tentacle: ", child.name)
