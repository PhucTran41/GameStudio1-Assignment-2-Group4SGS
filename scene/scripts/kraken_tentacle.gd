extends Area2D

signal tentacle_killed
@export var projectile_scene: PackedScene

var max_health = 80
var current_health = 80
var is_active = false
var can_shoot = true
var shoot_cooldown = 0.6
var last_frame = -1
var recyclable := false 

func _ready():
	visible = false
	current_health = max_health
	add_to_group("BossTentacle")
	
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("kraken_throw")
		$AnimatedSprite2D.frame_changed.connect(_on_frame_changed)

func activate_tentacle():
	visible = true
	is_active = true
	current_health = max_health       
	modulate.a = 1.0                   
	last_frame = -1                   
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 90
		$AnimatedSprite2D.play("kraken_throw")

func _on_frame_changed():
	if not is_active or not can_shoot:
		return
	
	var current_frame = $AnimatedSprite2D.frame
	
	if current_frame == 5 and last_frame != current_frame:
		shoot_projectile()
	
	last_frame = current_frame

func shoot_projectile():
	if not can_shoot:
		return
	
	can_shoot = false
	
	for i in range(2):
		var projectile
		if projectile_scene:
			projectile = projectile_scene.instantiate()
		else:
			var bullet_path = "res://scene/kraken_bullet.tscn"
			if ResourceLoader.exists(bullet_path):
				var bullet_scene = load(bullet_path)
				projectile = bullet_scene.instantiate()
			else:
				can_shoot = true
				return
		
		if not projectile:
			continue
		
		get_tree().current_scene.add_child(projectile)
		projectile.add_to_group("BossProjectile")
		
		var tip_offset = Vector2(20, 45) 
		var spread_offset = Vector2((i - 0.5) * 20, 0)  
		
		if scale.y < 0: 
			tip_offset.y = -60
		if scale.x < 0: 
			tip_offset.x = -tip_offset.x
			spread_offset.x = -spread_offset.x
			
		projectile.global_position = global_position + tip_offset + spread_offset
		
		var player = get_tree().get_first_node_in_group("Player")
		if player:
			if projectile.has_method("set_target"):
				projectile.set_target(player.global_position)
			elif projectile.has_method("set_direction"):
				var direction = (player.global_position - projectile.global_position).normalized()
				projectile.set_direction(direction)
		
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
	
	flash_damage()
	
	if current_health <= 0:
		die()

func flash_damage():
	if $AnimatedSprite2D:
		var original_modulate = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color.RED
		
		var tween = create_tween()
		tween.tween_property($AnimatedSprite2D, "modulate", original_modulate, 0.1)

func set_recyclable(on: bool) -> void:
	recyclable = on
	
func die():
	is_active = false

	if recyclable:
		visible = false
		modulate.a = 1.0
		if area_entered.is_connected(_on_area_entered):
			area_entered.disconnect(_on_area_entered)
		if body_entered.is_connected(_on_body_entered):
			body_entered.disconnect(_on_body_entered)

		tentacle_killed.emit()
		return
		
	var death_tween = create_tween()
	death_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await death_tween.finished
	tentacle_killed.emit()
	queue_free()
