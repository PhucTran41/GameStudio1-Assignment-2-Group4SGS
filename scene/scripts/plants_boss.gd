extends Area2D

signal killed

var max_health = 100
var current_health = 100
var is_active = false

# Boss shooting system - big orbs, slower rate
var can_boss_shoot = true
var boss_shoot_cooldown = 3.0

# Healing system
var can_heal = false  # Start disabled
var heal_cooldown = 10.0
var heal_amount = 10

@onready var Fairy_sound = get_node("/root/Game/Sound/FairyTime")

func _ready():
	# Force position to center immediately when scene loads
	position = Vector2(0, 0)  # Reset local position to origin
	
	# Start invisible during creep phase
	visible = false
	current_health = max_health

func gs1_intro_fly_in(from_pos: Vector2, to_pos: Vector2, duration: float):
	print("Plant Boss activating at position: ", global_position)
	
	visible = true
	
	# Connect collision detection
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	
	# Setup sprite
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 100
		$AnimatedSprite2D.modulate = Color.WHITE
		$AnimatedSprite2D.play("chomper_idle")
		print("AnimatedSprite2D setup complete")
	
	z_index = 100
	is_active = true
	
	# Activate peashooters
	activate_peashooters()
	
	# Activate ice shooters  
	activate_ice_shooters()
	
	# Activate sunflowers
	activate_sunflowers()
	
	# Start healing timer after 10 seconds
	var initial_heal_timer = Timer.new()
	initial_heal_timer.wait_time = heal_cooldown
	initial_heal_timer.one_shot = true
	initial_heal_timer.timeout.connect(_on_initial_heal_ready)
	add_child(initial_heal_timer)
	initial_heal_timer.start()
	
	print("Boss using scene editor position: ", global_position)

func _on_initial_heal_ready():
	can_heal = true
	
func activate_patrol(min_x: float, max_x: float):
	is_active = true

func hold_position():
	is_active = false

func _process(delta):
	if is_active:
		# Keep sprite visible and animated
		var sprite = get_node_or_null("AnimatedSprite2D")
		if sprite:
			if not sprite.visible:
				sprite.visible = true
			if not sprite.is_playing():
				sprite.play("chomper_idle")
		
		# Boss shooting system
		if can_boss_shoot:
			shoot_big_orb()
		
		# Boss healing system
		if can_heal:
			heal_boss()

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
	print("Plant Boss Health: ", current_health, "/", max_health)
	
	# Flash damage effect
	flash_damage()
	
	if current_health <= 0:
		die()

func flash_damage():
	if $AnimatedSprite2D:
		var original_modulate = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color.RED
		
		var tween = create_tween()
		tween.tween_property($AnimatedSprite2D, "modulate", original_modulate, 0.2)
		
func die():
	print("Plant Boss defeated!")
	killed.emit()
	queue_free()

func shoot_big_orb():
	can_boss_shoot = false
	
	var orb_path = "res://scene/plant_orb.tscn"
	if not ResourceLoader.exists(orb_path):
		print("No plant_orb.tscn found!")
		can_boss_shoot = true
		return
	
	var orb_scene = load(orb_path)
	var projectile = orb_scene.instantiate()
	
	if not projectile:
		print("Failed to create plant orb!")
		can_boss_shoot = true
		return
	
	get_tree().current_scene.add_child(projectile)
	
	# Force spawn at fixed screen position where boss appears visually
	var spawn_pos = Vector2(930, 270)  # Adjust these coordinates to match boss mouth
	projectile.global_position = spawn_pos
	
	# Shoot straight down
	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)
	
	print("Plant boss fired orb from fixed position: ", spawn_pos)
	
	var timer = Timer.new()
	timer.wait_time = boss_shoot_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_orb_cooldown_finished)
	add_child(timer)
	timer.start()

func activate_peashooters():
	# Find and activate all peashooter nodes
	for child in get_children():
		if child.has_method("activate_peashooter"):
			child.activate_peashooter()
			print("Activated peashooter: ", child.name)

func activate_ice_shooters():
	for child in get_children():
		if child.has_method("activate_ice_shooter"):
			child.activate_ice_shooter()
			print("Activated ice shooter: ", child.name)
			
func activate_sunflowers():
	for child in get_children():
		if child.name.begins_with("sunflower") or child.name.begins_with("Sunflower"):
			child.visible = true
			if child.has_node("AnimatedSprite2D"):
				var sprite = child.get_node("AnimatedSprite2D")
				sprite.visible = true
				sprite.z_index = 85
				sprite.play("sunflower_idle")
			print("Activated sunflower: ", child.name)
	
func heal_boss():
	can_heal = false
	
	# Spawn and animate fairy
	spawn_healing_fairy()
	
	# Start healing cooldown
	var timer = Timer.new()
	timer.wait_time = heal_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_heal_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_heal_cooldown_finished():
	can_heal = true

func _on_orb_cooldown_finished():
	can_boss_shoot = true
	
func spawn_healing_fairy():
	var fairy_path = "res://scene/healing_fairy.tscn"
	if not ResourceLoader.exists(fairy_path):
		print("No healing_fairy.tscn found!")
		apply_healing()
		return
	
	var fairy_scene = load(fairy_path)
	var fairy = fairy_scene.instantiate()
	
	if not fairy:
		print("Failed to create fairy!")
		apply_healing()
		return
	
	get_tree().current_scene.add_child(fairy)
	
	# Start fairy animation
	if fairy.has_node("AnimatedSprite2D"):
		var sprite = fairy.get_node("AnimatedSprite2D")
		sprite.play("fairy_fly")
		sprite.z_index = 110
	
	# Position fairy off-screen RIGHT and higher up
	var viewport_size = get_viewport().size
	fairy.global_position = Vector2(viewport_size.x + 50, 150)  # Higher position
	
	Fairy_sound.play()
	# Animate fairy flying RIGHT TO LEFT
	var tween = create_tween()
	tween.tween_property(fairy, "global_position", Vector2(-50, 150), 2.0)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_callback(apply_healing).set_delay(1.0)
	tween.finished.connect(func(): fairy.queue_free())

func apply_healing():
	# Play healing sound effect
	if $HealSound:
		$HealSound.play()
	
	# Heal the boss
	current_health = min(current_health + heal_amount, max_health)
	print("Boss healed by fairy! Health: ", current_health, "/", max_health)
	
	# Visual healing effect
	if $AnimatedSprite2D:
		var original_modulate = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color.GREEN
		var tween = create_tween()
		tween.tween_property($AnimatedSprite2D, "modulate", original_modulate, 0.3)
