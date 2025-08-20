extends Area2D

signal killed

var max_health = 100
var current_health = 100
var is_active = false
var patrol_min_x = 400.0
var patrol_max_x = 800.0
var movement_speed = 50.0
var direction = 1

# Slow bullet shooting system
var can_boss_shoot = true
var boss_shoot_cooldown = 2.5  # Longer cooldown than tentacles

func _ready():
	# Don't connect collision signals yet - boss shouldn't take damage during creep phase
	
	# Start kraken animation
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("kraken_idle")
	
	# Boss should be invisible during creep phase
	visible = false

func gs1_intro_fly_in(from_pos: Vector2, to_pos: Vector2, duration: float):
	print("Boss moving from: ", from_pos, " to: ", to_pos)
	print("Boss current position before override: ", global_position)
	visible = true
	
	# NOW connect collision detection - boss phase has started
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	
	# Force sprite visibility and bring to front
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 100
		$AnimatedSprite2D.modulate = Color.WHITE
		$AnimatedSprite2D.play("default")
		print("Sprite setup - visible: ", $AnimatedSprite2D.visible, " z_index: ", $AnimatedSprite2D.z_index)
	
	z_index = 100
	activate_tentacles()
	
	print("Boss final position: ", global_position, " visible: ", visible, " z_index: ", z_index)
	is_active = true

func activate_patrol(min_x: float, max_x: float):
	patrol_min_x = min_x
	patrol_max_x = max_x
	is_active = true

func hold_position():
	is_active = false

func _process(delta):
	if is_active:
		var sprite = get_node_or_null("AnimatedSprite2D")
		if not sprite:
			print("CRITICAL: AnimatedSprite2D node has been removed!")
			return
		
		if sprite != $AnimatedSprite2D:
			print("CRITICAL: AnimatedSprite2D node has been replaced!")
			return
		
		if not sprite.visible:
			print("SPRITE BECAME INVISIBLE - forcing back to visible")
			sprite.visible = true
		
		if sprite.modulate.a < 1.0:
			print("SPRITE ALPHA CHANGED TO: ", sprite.modulate.a, " - forcing back to 1.0")
			sprite.modulate.a = 1.0
		
		if not sprite.is_playing():
			print("Animation stopped, restarting")
			sprite.play("kraken_idle")
		
		# Slow bullet shooting system
		if can_boss_shoot:
			shoot_slow_bullet()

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
	for child in get_children():
		if child.has_method("activate_tentacle"):
			child.activate_tentacle()
			print("Activated tentacle: ", child.name)

func shoot_slow_bullet():
	can_boss_shoot = false
	
	var bullet_path = "res://scene/kraken_slow_bullet.tscn"
	if not ResourceLoader.exists(bullet_path):
		print("No kraken_slow_bullet.tscn found for boss!")
		can_boss_shoot = true
		return
	
	var bullet_scene = load(bullet_path)
	var projectile = bullet_scene.instantiate()
	
	if not projectile:
		print("Failed to create slow bullet!")
		can_boss_shoot = true
		return
	
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, 40)
	
	# Target the player
	var player = get_tree().get_first_node_in_group("Player")
	if player and projectile.has_method("set_target"):
		projectile.set_target(player.global_position)
	
	print("Boss fired slow bullet toward player")
	
	var timer = Timer.new()
	timer.wait_time = boss_shoot_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_slow_bullet_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_slow_bullet_cooldown_finished():
	can_boss_shoot = true
