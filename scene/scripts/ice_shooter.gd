extends Area2D
signal ice_shooter_killed

const GROUP_PROJECTILE := "BossProjectile"

var max_health := 100
var current_health := 100
var is_active := false

var can_shoot := true
var shoot_cooldown := 1.5

func _ready() -> void:
	visible = false
	current_health = max_health
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("ice_shooter_idle")

func activate_ice_shooter() -> void:
	visible = true
	is_active = true
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 90
		$AnimatedSprite2D.play("ice_shooter_idle")

func deactivate_ice_shooter() -> void:
	is_active = false
	can_shoot = false
	for c in get_children():
		if c is Timer:
			(c as Timer).stop()
	visible = false
	set_process(false)
	set_physics_process(false)

func _process(delta: float) -> void:
	if is_active and can_shoot:
		shoot_ice()

func shoot_ice() -> void:
	if not is_active:
		return
	can_shoot = false

	var ice_path := "res://scene/ice_bullet.tscn"
	if not ResourceLoader.exists(ice_path):
		can_shoot = true
		return

	var ice_scene := load(ice_path)
	var projectile = ice_scene.instantiate()
	if not projectile:
		can_shoot = true
		return

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, 25)
	projectile.add_to_group(GROUP_PROJECTILE)

	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)

	var timer := Timer.new()
	timer.wait_time = shoot_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_shoot_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_shoot_cooldown_finished() -> void:
	can_shoot = true

func _on_area_entered(area: Area2D) -> void:
	if not is_active: return
	if area.is_in_group("PlayerLaser"):
		take_damage(10)
		area.queue_free()

func _on_body_entered(body: Node) -> void:
	if not is_active: return
	if body.is_in_group("PlayerLaser"):
		take_damage(10)
		body.queue_free()

func take_damage(dmg: int) -> void:
	if not is_active: return
	current_health -= dmg
	flash_damage()
	if current_health <= 0:
		die()

func flash_damage() -> void:
	if $AnimatedSprite2D:
		var original = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color(1, 0, 0, 1)
		create_tween().tween_property($AnimatedSprite2D, "modulate", original, 0.2)

func die() -> void:
	deactivate_ice_shooter()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	await t.finished
	ice_shooter_killed.emit()
	queue_free()
