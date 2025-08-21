extends Area2D

signal killed

# ======================
#        CONFIG
# ======================
const UI_GROUPS := ["FairyUI", "BossSkillUI", "BossUI"]    
const RUNTIME_GROUPS := ["HealingFairy", "BossProjectile"]   
var max_health := 200
var current_health := 200
var is_active := false

var can_boss_shoot := true
var boss_shoot_cooldown := 3.0

var can_heal := false
var heal_cooldown := 10.0
var heal_amount := 10

@onready var Fairy_sound: AudioStreamPlayer = get_node_or_null("/root/Game/Sound/FairyTime")
@onready var HealSound: AudioStreamPlayer = $HealSound if has_node("HealSound") else null

func _ready() -> void:
	visible = false
	current_health = max_health

func gs1_intro_fly_in(from_pos: Vector2, to_pos: Vector2, duration: float) -> void:

	visible = true

	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	if $AnimatedSprite2D:
		$AnimatedSprite2D.visible = true
		$AnimatedSprite2D.z_index = 100
		$AnimatedSprite2D.modulate = Color(1, 1, 1, 1)
		$AnimatedSprite2D.play("chomper_idle")
	z_index = 100
	is_active = true

	activate_peashooters()
	activate_ice_shooters()
	activate_sunflowers()

	var initial_heal_timer := Timer.new()
	initial_heal_timer.wait_time = heal_cooldown
	initial_heal_timer.one_shot = true
	initial_heal_timer.timeout.connect(_on_initial_heal_ready)
	add_child(initial_heal_timer)
	initial_heal_timer.start()

func _on_initial_heal_ready() -> void:
	can_heal = true

func activate_patrol(min_x: float, max_x: float) -> void:
	is_active = true

func hold_position() -> void:
	is_active = false

func _process(delta: float) -> void:
	if not is_active:
		return

	var sprite := get_node_or_null("AnimatedSprite2D")
	if sprite and sprite is AnimatedSprite2D:
		if not sprite.visible:
			sprite.visible = true
		if not (sprite as AnimatedSprite2D).is_playing():
			(sprite as AnimatedSprite2D).play("chomper_idle")

	if can_boss_shoot:
		shoot_big_orb()

	if can_heal:
		heal_boss()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("PlayerLaser"):
		take_damage(10)
		area.queue_free()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("PlayerLaser"):
		take_damage(10)
		body.queue_free()

func take_damage(dmg: int) -> void:
	current_health -= dmg
	flash_damage()
	if current_health <= 0:
		die()

func flash_damage() -> void:
	if $AnimatedSprite2D:
		var original_modulate = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color(1, 0, 0, 1)
		var t := create_tween()
		t.tween_property($AnimatedSprite2D, "modulate", original_modulate, 0.2)

func die() -> void:
	_cleanup_boss_effects_on_death()
	killed.emit()
	queue_free()

# ======================
#       SHOOT / HEAL
# ======================
func shoot_big_orb() -> void:
	can_boss_shoot = false

	var orb_path := "res://scene/plant_orb.tscn"
	if not ResourceLoader.exists(orb_path):
		_reset_orb_cooldown()
		return

	var orb_scene := load(orb_path)
	var projectile = orb_scene.instantiate()
	if not projectile:
		_reset_orb_cooldown()
		return

	get_tree().current_scene.add_child(projectile)

	var spawn_pos := Vector2(930, 270)
	projectile.global_position = spawn_pos

	projectile.add_to_group("BossProjectile")

	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)

	_reset_orb_cooldown()

func _reset_orb_cooldown() -> void:
	var timer := Timer.new()
	timer.wait_time = boss_shoot_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_orb_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_orb_cooldown_finished() -> void:
	can_boss_shoot = true

func heal_boss() -> void:
	can_heal = false
	spawn_healing_fairy()
	var timer := Timer.new()
	timer.wait_time = heal_cooldown
	timer.one_shot = true
	timer.timeout.connect(_on_heal_cooldown_finished)
	add_child(timer)
	timer.start()

func _on_heal_cooldown_finished() -> void:
	can_heal = true

func spawn_healing_fairy() -> void:
	var fairy_path := "res://scene/healing_fairy.tscn"
	if not ResourceLoader.exists(fairy_path):
		apply_healing()
		return

	var fairy_scene := load(fairy_path)
	var fairy = fairy_scene.instantiate()
	if not fairy:
		apply_healing()
		return

	get_tree().current_scene.add_child(fairy)
	fairy.add_to_group("HealingFairy")

	if fairy.has_node("AnimatedSprite2D"):
		var sprite = fairy.get_node("AnimatedSprite2D")
		if sprite is AnimatedSprite2D:
			(sprite as AnimatedSprite2D).play("fairy_fly")
			(sprite as AnimatedSprite2D).z_index = 900

	var viewport_size = get_viewport().size
	fairy.global_position = Vector2(viewport_size.x + 50, 150)
	if Fairy_sound:
		Fairy_sound.play()

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fairy, "global_position", Vector2(-50, 150), 2.0)
	tween.tween_callback(apply_healing).set_delay(1.0)
	tween.finished.connect(func(): if is_instance_valid(fairy): fairy.queue_free())

func apply_healing() -> void:
	if HealSound:
		HealSound.play()
	current_health = min(current_health + heal_amount, max_health)
	if $AnimatedSprite2D:
		var original = $AnimatedSprite2D.modulate
		$AnimatedSprite2D.modulate = Color(0, 1, 0, 1)
		create_tween().tween_property($AnimatedSprite2D, "modulate", original, 0.3)

# ======================
#      MINIONS / UI
# ======================
func activate_peashooters() -> void:
	for child in get_children():
		if child.has_method("activate_peashooter"):
			child.activate_peashooter()

func activate_ice_shooters() -> void:
	for child in get_children():
		if child.has_method("activate_ice_shooter"):
			child.activate_ice_shooter()

func activate_sunflowers() -> void:
	for child in get_children():
		if child.name.begins_with("sunflower") or child.name.begins_with("Sunflower"):
			child.visible = true
			if child.has_node("AnimatedSprite2D"):
				var sp := child.get_node("AnimatedSprite2D")
				if sp is AnimatedSprite2D:
					sp.visible = true
					sp.z_index = 85
					sp.play("sunflower_idle")

# ======================
#      CLEANUP ON DIE
# ======================
func _cleanup_boss_effects_on_death() -> void:
	can_boss_shoot = false
	can_heal = false
	is_active = false

	for c in get_children():
		if c is Timer:
			(c as Timer).stop()

	for child in get_children():
		if child.has_method("deactivate_peashooter"):
			child.deactivate_peashooter()
		if child.has_method("deactivate_ice_shooter"):
			child.deactivate_ice_shooter()
		if child.name.begins_with("sunflower") or child.name.begins_with("Sunflower"):
			child.visible = false

	for g in UI_GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			if n is CanvasItem:
				(n as CanvasItem).visible = false

	for g in RUNTIME_GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			if is_instance_valid(n):
				n.queue_free()

	if HealSound and HealSound.playing:
		HealSound.stop()
	if Fairy_sound and Fairy_sound.playing:
		Fairy_sound.stop()
