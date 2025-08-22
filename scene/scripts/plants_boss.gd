extends Area2D

signal killed

# ======================
#        CONFIG
# ======================
@export var endless_respawn := false
var _respawn_delay := 1.2

const UI_GROUPS := ["FairyUI", "BossSkillUI", "BossUI"]
const RUNTIME_GROUPS := ["HealingFairy", "BossProjectile"]

var max_health := 100
var current_health := 100
var is_active := false

var can_boss_shoot := true
var boss_shoot_cooldown := 2.0

var can_heal := false
var heal_cooldown := 10.0
var heal_amount := 10

@onready var Fairy_sound: AudioStreamPlayer = get_node_or_null("/root/Game/Sound/FairyTime")
@onready var plant_dead: AudioStreamPlayer = get_node_or_null("/root/Game/Sound/PlantDeath")
@onready var plant_attack: AudioStreamPlayer = get_node_or_null("/root/Game/Sound/PlantAttack")
@onready var HealSound: AudioStreamPlayer = ($HealSound if has_node("HealSound") else null)

var body_dead: bool = false
var minion_alive: int = 0
var fight_finished: bool = false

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
		$AnimatedSprite2D.self_modulate = Color(1, 1, 1, 1)
		$AnimatedSprite2D.play("chomper_idle")

	z_index = 100
	is_active = true


	_enable_recyclable_minions(endless_respawn)

	activate_peashooters()
	activate_ice_shooters()
	activate_sunflowers()
	var initial_heal_timer := Timer.new()
	initial_heal_timer.wait_time = heal_cooldown
	initial_heal_timer.one_shot = true
	initial_heal_timer.timeout.connect(func(): can_heal = true)
	add_child(initial_heal_timer)
	initial_heal_timer.start()
	print(minion_alive)

func activate_patrol(min_x: float, max_x: float) -> void:
	is_active = true

func hold_position() -> void:
	is_active = false

func _process(delta: float) -> void:
	if not is_active:
		return

	var sp := get_node_or_null("AnimatedSprite2D")
	if sp is AnimatedSprite2D:
		if not sp.visible: sp.visible = true
		if not sp.is_playing(): sp.play("chomper_idle")

	if can_boss_shoot:
		shoot_big_orb()

	if can_heal:
		heal_boss()

# ======================
#        DAMAGE
# ======================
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
	print(current_health)
	if current_health <= 0:
		_on_body_depleted()

func flash_damage() -> void:
	if $AnimatedSprite2D:
		var orig = $AnimatedSprite2D.self_modulate
		$AnimatedSprite2D.self_modulate = Color(1, 0, 0, 1)
		create_tween().tween_property($AnimatedSprite2D, "self_modulate", orig, 0.2)

func _on_body_depleted() -> void:
	if fight_finished: return
	if body_dead == false:
		body_dead = true
		is_active = false
		can_boss_shoot = false
		can_heal = false

		if has_node("CollisionShape2D"):
			$CollisionShape2D.disabled = true
		if area_entered.is_connected(_on_area_entered):
			area_entered.disconnect(_on_area_entered)
		if body_entered.is_connected(_on_body_entered):
			body_entered.disconnect(_on_body_entered)

		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
		await tw.finished
		
	print(body_dead)	
	_try_finish()

func _try_finish() -> void:
	if fight_finished: return

	print(body_dead)
	if body_dead and minion_alive <= 0:
		fight_finished = true
		_cleanup_on_death()
		print('is dead')
		if plant_dead: plant_dead.play()
		if endless_respawn:
			killed.emit()
			await _respawn_if_endless()
		else:
			killed.emit()
			queue_free()

# ======================
#       SHOOT / HEAL
# ======================
func shoot_big_orb() -> void:
	can_boss_shoot = false

	var orb_path := "res://scene/plant_orb.tscn"
	if not ResourceLoader.exists(orb_path):
		_reset_orb_cooldown(); return

	var scn := load(orb_path)
	var projectile = scn.instantiate()
	if plant_attack: plant_attack.play()
	if not projectile:
		_reset_orb_cooldown(); return

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = Vector2(930, 270)
	projectile.add_to_group("BossProjectile")

	if projectile.has_method("set_direction"):
		projectile.set_direction(Vector2.DOWN)

	_reset_orb_cooldown()

func _reset_orb_cooldown() -> void:
	var t := Timer.new()
	t.wait_time = boss_shoot_cooldown
	t.one_shot = true
	t.timeout.connect(func(): can_boss_shoot = true)
	add_child(t)
	t.start()

func heal_boss() -> void:
	can_heal = false
	spawn_healing_fairy()
	var t := Timer.new()
	t.wait_time = heal_cooldown
	t.one_shot = true
	t.timeout.connect(func(): can_heal = true)
	add_child(t)
	t.start()

func spawn_healing_fairy() -> void:
	var fairy_path := "res://scene/healing_fairy.tscn"
	if not ResourceLoader.exists(fairy_path):
		apply_healing(); return

	var scn := load(fairy_path)
	var fairy = scn.instantiate()
	if not fairy:
		apply_healing(); return

	get_tree().current_scene.add_child(fairy)
	fairy.add_to_group("HealingFairy")

	if fairy.has_node("AnimatedSprite2D"):
		var sp = fairy.get_node("AnimatedSprite2D")
		if sp is AnimatedSprite2D:
			sp.play("fairy_fly"); sp.z_index = 900

	var vp = get_viewport().size
	#fairy.global_position = Vector2(vp.x + 50, 150)
	if Fairy_sound: Fairy_sound.play()

	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fairy, "global_position", Vector2(-50, 150), 2.0)
	tw.tween_callback(apply_healing).set_delay(1.0)
	tw.finished.connect(func():
		if is_instance_valid(fairy): fairy.queue_free()
	)

func apply_healing() -> void:
	if HealSound: HealSound.play()
	current_health = min(current_health + heal_amount, max_health)
	if $AnimatedSprite2D:
		var orig = $AnimatedSprite2D.self_modulate
		$AnimatedSprite2D.self_modulate = Color(0, 1, 0, 1)
		create_tween().tween_property($AnimatedSprite2D, "self_modulate", orig, 0.3)

# ======================
#      MINIONS / UI
# ======================
func activate_peashooters() -> void:
	for child in get_children():
		if child.has_method("activate_peashooter"):
			child.activate_peashooter()
			_connect_minion(child, true)

func activate_ice_shooters() -> void:
	for child in get_children():
		if child.has_method("activate_ice_shooter"):
			child.activate_ice_shooter()
			_connect_minion(child, true)

func activate_sunflowers() -> void:
	for child in get_children():
		if child.name.to_lower().begins_with("sunflower"):
			child.visible = true
			if child.has_node("AnimatedSprite2D"):
				var sp := child.get_node("AnimatedSprite2D")
				if sp is AnimatedSprite2D:
					sp.visible = true
					sp.z_index = 85
					sp.play("sunflower_idle")
			if not child.is_in_group("BossDecor"):
				child.add_to_group("BossDecor")

func _connect_minion(node: Node, count_in_finish: bool) -> void:
	if not node.is_in_group("BossMinion"):
		node.add_to_group("BossMinion")

	if count_in_finish:
		minion_alive += 1
		minion_alive = min(minion_alive, 4)
		if node.has_signal("killed") and not node.killed.is_connected(_on_minion_killed):
			node.killed.connect(_on_minion_killed)
		elif node.has_signal("peashooter_killed") and not node.peashooter_killed.is_connected(_on_minion_killed):
			node.peashooter_killed.connect(_on_minion_killed)
		elif node.has_signal("ice_shooter_killed") and not node.ice_shooter_killed.is_connected(_on_minion_killed):
			node.ice_shooter_killed.connect(_on_minion_killed)

func _on_minion_killed() -> void:
	minion_alive -= 1
	if (minion_alive <= 0):
		current_health = 5
	print("plant:" , minion_alive)
	_try_finish()

# ======================
#   CLEANUP & RESPAWN
# ======================
func _cleanup_on_death() -> void:
	print('here')
	can_boss_shoot = false
	can_heal = false
	is_active = false

	for c in get_children():
		if c is Timer: (c as Timer).stop()

	for child in get_children():
		if child.has_method("deactivate_peashooter"):
			child.deactivate_peashooter()
		if child.has_method("deactivate_ice_shooter"):
			child.deactivate_ice_shooter()

	if not endless_respawn:
		for n in get_children():
			if n.name.to_lower().begins_with("sunflower") or n.is_in_group("BossDecor"):
				if is_instance_valid(n): n.queue_free()

	for g in UI_GROUPS:
		for ui in get_tree().get_nodes_in_group(g):
			if ui is CanvasItem: (ui as CanvasItem).visible = false

	for r in get_tree().get_nodes_in_group("BossProjectile"):
		if is_instance_valid(r): r.queue_free()
	for r in get_tree().get_nodes_in_group("HealingFairy"):
		if is_instance_valid(r): r.queue_free()

	if HealSound and HealSound.playing: HealSound.stop()
	if Fairy_sound and Fairy_sound.playing: Fairy_sound.stop()

func _enable_recyclable_minions(enable: bool) -> void:
	for c in get_children():
		if c and (c.has_method("set_recyclable")):
			c.set_recyclable(true)

func _respawn_if_endless() -> void:
	hide()
	await get_tree().create_timer(10.0).timeout

	body_dead = false
	fight_finished = false
	is_active = true
	can_boss_shoot = true
	current_health = max_health
	modulate.a = 1.0
	show()

	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_enable_recyclable_minions(true) 
	activate_peashooters()
	activate_ice_shooters()
	activate_sunflowers()
