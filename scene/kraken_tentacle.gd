extends Area2D

signal tentacle_killed

var max_health = 30
var current_health = 30
var is_active = false

# Projectile system
@export var projectile_scene: PackedScene
var can_shoot = true
var shoot_cooldown = 0.6
var last_frame = -1

func _ready():
	# Start invisible like the main boss
	visible = false
	current_health = max_health
	
	# Start tentacle animation
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("kraken_throw")
		$AnimatedSprite2D.frame_changed.connect(_on_frame_changed)

func activate_tentacle():
	# Called when boss phase starts
	visible = true
	is_active = true
	
	# Connect collision detection
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	
	# Ensure sprite visibility
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 90
		$AnimatedSprite2D.play("kraken_throw")

func _on_frame_changed():
	if not is_active or not can_shoot:
		return
	
	var current_frame = $AnimatedSprite2D.frame
	
	# Shoot projectile at frame 5
	if current_frame == 5 and last_frame != current_frame:
		shoot_projectile()
	
	last_frame = current_frame

func shoot_projectile():
	if not can_shoot:
		return
	
	can_shoot = false
	print("Attempting to shoot 2 projectiles from tentacle")
	
	# Create 2 projectiles
	for i in range(2):
		var projectile
		if projectile_scene:
			projectile = projectile_scene.instantiate()
		else:
			# Try to use kraken_bullet.tscn
			var bullet_path = "res://scene/kraken_bullet.tscn"
			if ResourceLoader.exists(bullet_path):
				var bullet_scene = load(bullet_path)
				projectile = bullet_scene.instantiate()
			else:
				print("No kraken_bullet.tscn found!")
				can_shoot = true
				return
		
		if not projectile:
			print("Failed to create projectile ", i)
			continue
		
		# Add to scene
		get_tree().current_scene.add_child(projectile)
		
		# Position at tentacle tip with slight offset for each bullet
		var tip_offset = Vector2(20, 45)  # Adjusted based on visual measurement
		var spread_offset = Vector2((i - 0.5) * 20, 0)  # Spread bullets horizontally
		
		# Debug: Draw a temporary marker at tip position (remove after finding correct offset)
		# var debug_marker = ColorRect.new()
		# debug_marker.size = Vector2(5, 5)
		# debug_marker.color = Color.RED
		# get_parent().add_child(debug_marker)
		# debug_marker.global_position = global_position + tip_offset
		
		if scale.y < 0:  # If tentacle is flipped vertically
			tip_offset.y = -60
		if scale.x < 0:  # If tentacle is flipped horizontally
			tip_offset.x = -tip_offset.x
			spread_offset.x = -spread_offset.x
			
		projectile.global_position = global_position + tip_offset + spread_offset
		print("Projectile ", i, " spawned at: ", projectile.global_position)
		
		# Set projectile direction toward player
		var player = get_tree().get_first_node_in_group("Player")
		if player:
			if projectile.has_method("set_target"):
				projectile.set_target(player.global_position)
			elif projectile.has_method("set_direction"):
				var direction = (player.global_position - projectile.global_position).normalized()
				projectile.set_direction(direction)
	
	print("Tentacle fired 2 projectiles at frame: ", $AnimatedSprite2D.frame)
	
	# Start cooldown
	var timer = Timer.new()
	timer.wait_time = shoot_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_shoot_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_shoot_cooldown_finished():
	can_shoot = true

func _on_area_entered(area):
	if not is_active:
		return
		
	if area.is_in_group("PlayerLaser"):
		take_damage(10)
		area.queue_free()

func _on_body_entered(body):
	if not is_active:
		return
		
	if body.is_in_group("PlayerLaser"):
		take_damage(10)
		body.queue_free()

func take_damage(damage):
	if not is_active:
		return
		
	current_health -= damage
	print("Tentacle Health: ", current_health, "/", max_health)
	
	# Flash damage effect
	flash_damage()
	
	if current_health <= 0:
		die()

func flash_damage():
	if $AnimatedSprite2D:
		var original_modulate = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color.RED
		
		var tween = create_tween()
		tween.tween_property($AnimatedSprite2D, "modulate", original_modulate, 0.1)

func die():
	print("Tentacle destroyed!")
	is_active = false
	
	# Death animation
	var death_tween = create_tween()
	death_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await death_tween.finished
	
	tentacle_killed.emit()
	queue_free()
