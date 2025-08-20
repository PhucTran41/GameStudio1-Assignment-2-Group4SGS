extends Area2D

signal peashooter_killed

var max_health = 60
var current_health = 60
var is_active = false

# Shooting system
var can_shoot = true
var shoot_cooldown = 1

func _ready():
	# Start invisible like the main boss
	visible = false
	current_health = max_health
	
	# Start peashooter animation
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("peashooter_idle")

func activate_peashooter():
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
		$AnimatedSprite2D.play("peashooter_idle")

func _process(delta):
	if is_active and can_shoot:
		shoot_pea()

func shoot_pea():
	can_shoot = false
	
	var pea_path = "res://scene/plant_pea.tscn"
	if not ResourceLoader.exists(pea_path):
		print("No plant_pea.tscn found!")
		can_shoot = true
		return
	
	var pea_scene = load(pea_path)
	var projectile = pea_scene.instantiate()
	
	if not projectile:
		print("Failed to create pea!")
		can_shoot = true
		return
	
	get_tree().current_scene.add_child(projectile)
	
	# Spawn pea from peashooter position
	projectile.global_position = global_position + Vector2(0, 25)
	
	# Shoot straight down
	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)
	
	print("Peashooter fired pea")
	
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
	print("Peashooter Health: ", current_health, "/", max_health)
	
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
	print("Peashooter destroyed!")
	is_active = false
	
	var death_tween = create_tween()
	death_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await death_tween.finished
	
	peashooter_killed.emit()
	queue_free()
