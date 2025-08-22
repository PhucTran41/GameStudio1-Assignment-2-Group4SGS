extends Area2D
signal ice_shooter_killed
@export var projectile_scene: PackedScene

var max_health := 100
var current_health := 100
var is_active := false

var can_shoot := true
var shoot_cooldown := 1.5
var recyclable := false

func _ready() -> void:
	visible = false
	current_health = max_health
	add_to_group("BossMinion")
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("ice_shooter_idle")

func activate_ice_shooter() -> void:
	visible = true
	is_active = true
	can_shoot = true
	current_health = max_health
	modulate.a = 1.0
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
	visible = false

func _process(delta: float) -> void:
	if is_active and can_shoot:
		shoot_ice()

func shoot_ice() -> void:
	if not is_active: return
	can_shoot = false
	var scene := projectile_scene if projectile_scene else load("res://scene/ice_bullet.tscn")
	if not scene: return
	var projectile = scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, 25)
	projectile.add_to_group("BossProjectile")
	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)
	var t := Timer.new()
	t.wait_time = shoot_cooldown
	t.one_shot = true
	t.timeout.connect(func(): can_shoot = true)
	add_child(t)
	t.start()

func _on_area_entered(area: Area2D) -> void:
	if not is_active: return
	if area.is_in_group("PlayerLaser"):
		take_damage(10); area.queue_free()

func _on_body_entered(body: Node) -> void:
	if not is_active: return
	if body.is_in_group("PlayerLaser"):
		take_damage(10); body.queue_free()

func take_damage(dmg: int) -> void:
	if not is_active: return
	current_health -= dmg
	flash_damage()
	if current_health <= 0: die()

func flash_damage():
	if $AnimatedSprite2D:
		var orig = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color.RED
		create_tween().tween_property($AnimatedSprite2D, "modulate", orig, 0.2)

func set_recyclable(on: bool) -> void:
	recyclable = on

func die() -> void:
	is_active = false
	if recyclable:
		visible = false
		modulate.a = 1.0
		if area_entered.is_connected(_on_area_entered):
			area_entered.disconnect(_on_area_entered)
		if body_entered.is_connected(_on_body_entered):
			body_entered.disconnect(_on_body_entered)
		ice_shooter_killed.emit()
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	await tw.finished
	ice_shooter_killed.emit()
	queue_free()
