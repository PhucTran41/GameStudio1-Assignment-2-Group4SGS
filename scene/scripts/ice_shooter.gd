extends Area2D

signal ice_shooter_killed

var max_health = 60
var current_health = 60
var is_active = false

# Shooting system
var can_shoot = true
var shoot_cooldown = 1.5

func _ready():
	visible = false
	current_health = max_health
	
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("ice_shooter_idle")

func activate_ice_shooter():
	visible = true
	is_active = true
	
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 90
		$AnimatedSprite2D.play("ice_shooter_idle")

func _process(delta):
	if is_active and can_shoot:
		shoot_ice()

func shoot_ice():
	can_shoot = false
	
	var ice_path = "res://scene/ice_bullet.tscn"  # Different bullet type
	if not ResourceLoader.exists(ice_path):
		print("No ice_bullet.tscn found!")
		can_shoot = true
		return
	
	var ice_scene = load(ice_path)
	var projectile = ice_scene.instantiate()
	
	if not projectile:
		print("Failed to create ice bullet!")
		can_shoot = true
		return
	
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, 25)
	
	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)
	
	print("Ice shooter fired ice bullet")
	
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
	print("Ice Shooter Health: ", current_health, "/", max_health)
	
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
	print("Ice Shooter destroyed!")
	is_active = false
	
	var death_tween = create_tween()
	death_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await death_tween.finished
	
	ice_shooter_killed.emit()
	queue_free()
