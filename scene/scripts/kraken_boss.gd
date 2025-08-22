extends Area2D

signal killed
@export var endless_respawn := false
@onready var take_damage_sound = get_node("/root/Game/Sound/Enemydamage")
@onready var kraken_dead = get_node("/root/Game/Sound/KrakenDeath")
@onready var kraken_attack = get_node("/root/Game/Sound/KrakenAttack")

@export var water_y: float = 320.0
@export var depth: float = 220.0

var max_health = 150
var current_health = 150
var is_active = false
var patrol_min_x = 400.0
var patrol_max_x = 800.0
var movement_speed = 50.0
var direction = 1

var can_boss_shoot = true
var boss_shoot_cooldown = 2.5
var boss_shoot_timer: Timer

var tentacle_alive: int = 0
var body_dead: bool = false
var fight_finished: bool = false

func _ready():
	if $AnimatedSprite2D:
		$AnimatedSprite2D.play("kraken_idle")
	visible = false
	add_to_group("Boss")

func gs1_intro_fly_in(from_pos: Vector2, to_pos: Vector2, duration: float):
	var start_pos := Vector2(to_pos.x, water_y + depth)
	visible = true
	is_active = false
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = true

	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 100
		$AnimatedSprite2D.modulate = Color.WHITE
		$AnimatedSprite2D.play("default")

	z_index = 100
	global_position = start_pos

	var tw := create_tween()
	tw.tween_property(self, "global_position", to_pos, duration)\
	  .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished

	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false

	if not is_connected("area_entered", _on_area_entered):
		area_entered.connect(_on_area_entered)
	if not is_connected("body_entered", _on_body_entered):
		body_entered.connect(_on_body_entered)

	activate_tentacles()
	_enable_recyclable_tentacles(endless_respawn)
	for c in get_children():
		if c and c.is_in_group("BossTentacle"):
			if c.has_method("activate_tentacle"):
				c.activate_tentacle()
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
		if not sprite: return
		if sprite != $AnimatedSprite2D: return
		if not sprite.visible:
			sprite.visible = true
		if sprite.modulate.a < 1.0:
			sprite.modulate.a = 1.0
		if not sprite.is_playing():
			sprite.play("kraken_idle")

		if can_boss_shoot:
			shoot_slow_bullet()

func _on_area_entered(area):
	if area.is_in_group("PlayerLaser"):
		take_damage(1)
		area.queue_free()

func _on_body_entered(body):
	if body.is_in_group("PlayerLaser"):
		take_damage(1)
		body.queue_free()

func take_damage(damage):
	take_damage_sound.play()
	current_health -= damage

	flash_damage()
	if current_health <= 0 and not body_dead:
		_on_body_depleted()

func flash_damage():
	if $AnimatedSprite2D:
		var original_modulate = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color.RED
		var tween = create_tween()
		tween.tween_property($AnimatedSprite2D, "modulate", original_modulate, 0.2)

func _on_body_depleted():
	if fight_finished:
		return
		
	body_dead = true
	is_active = false
	can_boss_shoot = false

	if boss_shoot_timer and is_instance_valid(boss_shoot_timer):
		boss_shoot_timer.stop()
		boss_shoot_timer.queue_free()
	boss_shoot_timer = null

	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = true
	if is_connected("area_entered", _on_area_entered):
		area_entered.disconnect(_on_area_entered)
	if is_connected("body_entered", _on_body_entered):
		body_entered.disconnect(_on_body_entered)

	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	await tw.finished
	
	if endless_respawn:
		for c in get_children():
			if c and c.is_in_group("BossTentacle"):
				if "set_recyclable" in c:
					c.set_recyclable(true)
				c.visible = false
				if "is_active" in c:
					c.is_active = false
					
	_try_finish()

func _try_finish():
	if fight_finished:
		return

	if body_dead and tentacle_alive <= 0:
		fight_finished = true

		for p in get_tree().get_nodes_in_group("BossProjectile"):
			if is_instance_valid(p):
				p.queue_free()
		kraken_dead.play()
		killed.emit()
		
		if endless_respawn:
			hide()
			is_active = false
			can_boss_shoot = false
			current_health = max_health
		else:
			queue_free()
			
func _enable_recyclable_tentacles(enable: bool) -> void:
	for c in get_children():
		if c and c.is_in_group("BossTentacle"):
			if "set_recyclable" in c:
				c.set_recyclable(enable)

func activate_tentacles():
	tentacle_alive = 0
	for child in get_children():
		if child and child.has_method("activate_tentacle"):
			if not child.is_in_group("BossTentacle"):
				child.add_to_group("BossTentacle")
			child.activate_tentacle()

			if child.has_signal("tentacle_killed"):
				if not child.tentacle_killed.is_connected(_on_tentacle_killed):
					child.tentacle_killed.connect(_on_tentacle_killed)
				tentacle_alive += 1

	var g = get_tree().get_nodes_in_group("BossTentacle")
	if tentacle_alive < g.size():
		tentacle_alive = g.size()

func _on_tentacle_killed():
	tentacle_alive -= 1
	if ( tentacle_alive <= 0):
		current_health = 3
	_try_finish()

func shoot_slow_bullet():
	can_boss_shoot = false

	var bullet_path = "res://scene/kraken_slow_bullet.tscn"
	if not ResourceLoader.exists(bullet_path):
		can_boss_shoot = true
		return

	var bullet_scene = load(bullet_path)
	var projectile = bullet_scene.instantiate()
	kraken_attack.play()
	if not projectile:
		can_boss_shoot = true
		return

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, 40)
	projectile.add_to_group("BossProjectile")

	var player = get_tree().get_first_node_in_group("Player")
	if player and projectile.has_method("set_target"):
		projectile.set_target(player.global_position)

	boss_shoot_timer = Timer.new()
	boss_shoot_timer.wait_time = boss_shoot_cooldown
	boss_shoot_timer.one_shot = true
	boss_shoot_timer.timeout.connect(_on_slow_bullet_cooldown_finished)
	add_child(boss_shoot_timer)
	boss_shoot_timer.start()

func _on_slow_bullet_cooldown_finished():
	can_boss_shoot = true
