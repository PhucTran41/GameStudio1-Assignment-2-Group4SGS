class_name player extends CharacterBody2D

const SPEED              := 200.0
const DASH_SPEED         := 600.0
const DASH_DURATION      := 0.2
const DASH_COOLDOWN      := 5.0

const DUR_PHOENIX := 20.0
const DUR_DRAGON  := 20.0
const DUR_HORSE   := 15.0

@onready var normal = $Sprite2D
@onready var onpet = $AnimatedSprite2D

@onready var muzzle: Node2D = $Muzzle
@export var fire_rate := 4.0
@export var laser_scene: PackedScene = preload("res://scene/player_laser.tscn")
@export var dragonbeam_scene: PackedScene = preload("res://scene/player_dragonbeam.tscn")
@onready var sfx_phoenix = $"../Sound/PhoenixFire"
@onready var sfx_dragon = $"../Sound/DragonFire"
@onready var sfx_horse = $"../Sound/HorseSpeed" 
@onready var get_health = $"../Sound/Health"
@onready var normal_attack = $"../Sound/Normalattack"
@onready var unicorn_attack = $"../Sound/Wind-magic-4-378629"
@onready var got_dame = $"../Sound/MaleHurt7-48124"
@export var explosive_laser_scene: PackedScene
@export var walkable_area_node = null
@export var move_min_path: NodePath
@export var move_max_path: NodePath		
@export var CD_PHOENIX := 20.0
@export var CD_DRAGON  := 20.0
@export var CD_HORSE   := 15.0

enum Pet { NONE, PHOENIX, DRAGON, HORSE }
var active_pet: Pet = Pet.NONE
var _origin_captured := false
var _origin_pos := Vector2.ZERO
var _origin_health := 10
var _origin_max_health := 10
var _origin_shield := 1
var _origin_max_shield := 2

var shoot_cd := false
var auto_shoot_enabled := true

var health      := 10
var max_health  := 10
var shield      := 1
var max_shield  := 2

var power_speed_multiplier: float = 1.0
var power_duration: float = 0.0

var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.ZERO

var has_phoenix := false
var has_dragon  := false
var has_horse   := false

var t_phoenix := 0.0
var t_dragon  := 0.0
var t_horse   := 0.0

var cd_phoenix := 0.0
var cd_dragon  := 0.0
var cd_horse   := 0.0

var multi_beam := 1                 
var health_drain_per_sec := 0       
var explosive_rounds := false      
var fire_rate_mul := 1.0        
var speed_mul := 1.0               

var _hp_accum := 0.0

var _walk_enabled := true
var _walk_node: Polygon2D
var _poly_global: PackedVector2Array
var _walk_xform_cache: Transform2D
var _min_pos: Vector2
var _max_pos: Vector2

# =======================
#        SIGNALS
# =======================
signal killed
signal healthChanged
signal laser_shot(laser_scene: PackedScene, location: Vector2)
signal laser_shot_ex(laser_scene: PackedScene, location: Vector2, dir: Vector2)
signal request_spawn_rate_multiplier(mult: float)
signal power_timers_changed(phoenix_time: float, dragon_time: float, horse_time: float)
signal dragonfire_cast(damage: int, beam_scene: PackedScene, origin: Vector2)
signal laser_fired(scene: PackedScene, location: Vector2, dir: Vector2, anim: String)

# =======================
#        LIFECYCLE
# =======================
func _ready() -> void:
	if not _origin_captured:
		_origin_pos = global_position
		_origin_health = health
		_origin_max_health = max_health
		_origin_shield = shield
		_origin_max_shield = max_shield
		_origin_captured = true
	
	_reload_walk_polygon()
	_load_rect_bounds()
	start_auto_shoot()
	active_pet = Pet.NONE
	_use_normal_form()
	_emit_timers_changed()

func reset_stats_and_position() -> void:

	velocity = Vector2.ZERO
	is_dashing = false
	dash_time_left = 0.0
	dash_cooldown_left = 0.0

	max_health = _origin_max_health
	health     = _origin_health
	max_shield = _origin_max_shield
	shield     = _origin_shield
	healthChanged.emit() 

	global_position = _origin_pos

	_walk_enabled = false
	_reload_walk_polygon()
	
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("shoot"):
		auto_shoot_enabled = !auto_shoot_enabled
		if auto_shoot_enabled:
			start_auto_shoot()

	if Input.is_action_just_pressed("activate_phoenix") and is_phoenix_ready():
		activate_phoenix()
		sfx_phoenix.play()
		
	if Input.is_action_just_pressed("activate_dragon") and is_dragon_ready():
		activate_dragon()
		sfx_dragon.play()
		
	if Input.is_action_just_pressed("activate_horse") and is_horse_ready():
		activate_horse()
		sfx_horse.play()

	var changed := false

	# ===== ACTIVE TIMERS =====
	if t_phoenix > 0.0:
		t_phoenix -= delta
		_health_drain_tick(delta)
		if t_phoenix <= 0.0:
			_end_phoenix()
			cd_phoenix = CD_PHOENIX
		changed = true

	if t_dragon > 0.0:
		t_dragon -= delta
		if t_dragon <= 0.0:
			_end_dragon()
			cd_dragon = CD_DRAGON
		changed = true

	if t_horse > 0.0:
		t_horse -= delta
		if t_horse <= 0.0:
			_end_horse()
			cd_horse = CD_HORSE
		changed = true

	# ===== COOLDOWN TIMERS =====
	if cd_phoenix > 0.0:
		cd_phoenix -= delta
		if cd_phoenix < 0.0: cd_phoenix = 0.0
		changed = true

	if cd_dragon > 0.0:
		cd_dragon -= delta
		if cd_dragon < 0.0: cd_dragon = 0.0
		changed = true

	if cd_horse > 0.0:
		cd_horse -= delta
		if cd_horse < 0.0: cd_horse = 0.0
		changed = true

	if changed:
		_emit_timers_changed()
	
	if _walk_enabled and _walk_node != null:
		
		if _walk_node.get_global_transform() != _walk_xform_cache:
			reload_walk_polygon()
		var target := global_position + velocity * delta
		if Geometry2D.is_point_in_polygon(target, _poly_global):
			move_and_slide()
		else:
			var clipped := _closest_point_on_polygon(target, _poly_global)
			velocity = (clipped - global_position) / max(delta, 0.000001)
			move_and_slide()
	else:
		move_and_slide()
		global_position.x = clamp(global_position.x, min(_min_pos.x, _max_pos.x), max(_min_pos.x, _max_pos.x))
		global_position.y = clamp(global_position.y, min(_min_pos.y, _max_pos.y), max(_min_pos.y, _max_pos.y))

func _load_rect_bounds() -> void:
	var min_node = get_node_or_null(move_min_path)
	var max_node = get_node_or_null(move_max_path)
	if min_node and max_node:
		_min_pos = min_node.global_position
		_max_pos = max_node.global_position
		
func set_walkable_area_enabled(on: bool) -> void:
	_walk_enabled = on
	_reload_walk_polygon()

func reload_walk_polygon() -> void:
	if _walk_node == null: return
	var xf := _walk_node.get_global_transform()
	_poly_global = []
	for v in _walk_node.polygon:
		_poly_global.append(xf * v)
	_walk_xform_cache = xf

func _use_normal_form() -> void:
	normal.visible = true
	onpet.visible = false
	onpet.stop() 

func _use_pet_form(which: Pet) -> void:
	active_pet = which
	normal.visible = false
	onpet.visible = true
	match which:
		Pet.PHOENIX: onpet.play("phoenix")
		Pet.DRAGON:  onpet.play("dragon")
		Pet.HORSE:   onpet.play("horse")
	
# =======================
#       SHOOTING
# =======================

func stop_auto_shoot() -> void:
	auto_shoot_enabled = !auto_shoot_enabled
	
func start_auto_shoot() -> void:
	if auto_shoot_enabled and !shoot_cd:
		shoot_cd = true
		shoot()
		await get_tree().create_timer(1.0 / (fire_rate * fire_rate_mul)).timeout
		shoot_cd = false
		if auto_shoot_enabled:
			start_auto_shoot()

func shoot() -> void:
	var scene_to_emit: PackedScene = (explosive_rounds and explosive_laser_scene != null) \
		if explosive_laser_scene else laser_scene
	var anim := _current_bullet_anim()

	if multi_beam > 1:
		var base_dir := Vector2(0, -1)
		var a := deg_to_rad(12.0)
		var dirs := [base_dir.rotated(-a), base_dir, base_dir.rotated(a)]
		var offs := [Vector2(-30, 0), Vector2(0, 0), Vector2(30, 0)]
		sfx_phoenix.play()

		for i in range(3):
			var start_pos = muzzle.global_position + offs[i]
			laser_fired.emit(scene_to_emit, start_pos, dirs[i], anim)  
		return

	if t_horse > 0.0: unicorn_attack.play() 
	else: normal_attack.play()
	laser_fired.emit(scene_to_emit, muzzle.global_position, Vector2(0, -1), anim)
		
# =======================
#         HEALTH
# =======================

func died() -> void:
	killed.emit()
	queue_free()

func apply_damage(amount: int) -> void:
	got_dame.play()
	if shield > 0:
		shield -= 1
	else:
		health -= amount
		healthChanged.emit()
	if health <= 0:
		died()

func apply_slow_effect(slow_factor: float, duration: float) -> void:
	print("Player slowed! Factor: ", slow_factor, " Duration: ", duration)
	
	# Apply the slow effect by reducing speed_mul
	speed_mul = slow_factor
	
	# Create a timer to restore normal speed after duration
	var slow_timer = Timer.new()
	slow_timer.wait_time = duration
	slow_timer.one_shot = true
	slow_timer.timeout.connect(_on_slow_effect_finished)
	add_child(slow_timer)
	slow_timer.start()

func _on_slow_effect_finished() -> void:
	# Restore normal speed (unless Horse skill is active)
	if t_horse > 0.0:
		speed_mul = 0.6  # Horse skill speed reduction
	else:
		speed_mul = 1.0  # Normal speed
	
	print("Slow effect ended, speed restored")

func heal(amount: int) -> void:
	health = min(health + amount, max_health)
	get_health.play()
	healthChanged.emit()

func add_shield(amount: int) -> void:
	get_health.play()
	shield = min(shield + amount, max_shield)

func boost_speed(multiplier: float, duration: float) -> void:
	power_speed_multiplier = multiplier
	power_duration = duration

func _health_drain_tick(delta: float) -> void:
	if health_drain_per_sec <= 0: return
	_hp_accum += delta
	while _hp_accum >= 1.0:
		_hp_accum -= 1.0
		apply_damage(health_drain_per_sec)

func on_enemy_killed() -> void:
	if t_phoenix > 0.0:
		heal(1)

# =======================
#        PICKUPS
# =======================

func grant_power(kind: String) -> void:
	match kind:
		"phoenix": has_phoenix = true
		"dragon":  has_dragon  = true
		"horse":   has_horse   = true
	_emit_timers_changed() 

# =======================
#      SKILL LOGIC
# =======================

# --- Phoenix ---
func is_phoenix_ready() -> bool:
	return has_phoenix and t_phoenix <= 0.0 and cd_phoenix <= 0.0

func activate_phoenix() -> void:
	if not is_phoenix_ready(): return
	if active_pet == Pet.NONE: 	_use_pet_form(Pet.PHOENIX)
	t_phoenix = DUR_PHOENIX
	multi_beam = 3
	health_drain_per_sec = 0.5
	_emit_timers_changed()

func _end_phoenix() -> void:
	multi_beam = 1
	health_drain_per_sec = 0
	active_pet = Pet.NONE
	_use_normal_form()

# --- Dragon ---
func is_dragon_ready() -> bool:
	return has_dragon and t_dragon <= 0.0 and cd_dragon <= 0.0

func activate_dragon() -> void:
	if not is_dragon_ready(): return
	if active_pet == Pet.NONE: 	_use_pet_form(Pet.DRAGON)
	t_dragon = DUR_DRAGON
	explosive_rounds = true
	emit_signal("request_spawn_rate_multiplier", 1.4)
	_emit_timers_changed()

	var dmg := 10
	dragonfire_cast.emit(dmg, dragonbeam_scene, muzzle.global_position)


func _end_dragon() -> void:
	explosive_rounds = false
	emit_signal("request_spawn_rate_multiplier", 1.0)
	active_pet = Pet.NONE
	_use_normal_form()

# --- Horse ---
func is_horse_ready() -> bool:
	return has_horse and t_horse <= 0.0 and cd_horse <= 0.0

func activate_horse() -> void:
	if not is_horse_ready(): return
	if active_pet == Pet.NONE: 	_use_pet_form(Pet.HORSE)
	t_horse = DUR_HORSE
	fire_rate_mul = 2.0
	speed_mul = 0.6
	_emit_timers_changed()

func _end_horse() -> void:
	fire_rate_mul = 1.0
	speed_mul = 1.0
	active_pet = Pet.NONE
	_use_normal_form()
# =======================
#     PHYSICS / MOVE
# =======================

func _reload_walk_polygon() -> void:
	if _walk_node == null: return
	
	var xf = _walk_node.get_global_transform()
	_poly_global = []
	for v in _walk_node.polygon:
		_poly_global.append(xf * v)
	_walk_xform_cache = xf
	
func _physics_process(delta: float) -> void:
	if power_duration > 0.0:
		power_duration -= delta
		if power_duration <= 0.0:
			power_speed_multiplier = 1.0
	if dash_cooldown_left > 0.0:
		dash_cooldown_left -= delta
		
	var input_vec := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	)

	if Input.is_action_just_pressed("ui_dash") and not is_dashing and dash_cooldown_left <= 0.0:
		var dir := input_vec.normalized()
		if dir != Vector2.ZERO:
			is_dashing = true
			dash_time_left = DASH_DURATION
			dash_direction = dir
			dash_cooldown_left = DASH_COOLDOWN

	if is_dashing:
		velocity = dash_direction * DASH_SPEED
		dash_time_left -= delta
		if dash_time_left <= 0.0:
			is_dashing = false
	else:
		if input_vec != Vector2.ZERO:
			velocity = input_vec.normalized() * SPEED * power_speed_multiplier * speed_mul
		else:
			velocity = velocity.move_toward(Vector2.ZERO, SPEED)

	var need_clamp := _walk_enabled and _walk_node != null

	if need_clamp and _walk_node.get_global_transform() != _walk_xform_cache:
		reload_walk_polygon()

	if need_clamp and velocity != Vector2.ZERO:
		var target := global_position + velocity * delta

		if Geometry2D.is_point_in_polygon(target, _poly_global):
			move_and_slide()
		else:
			var clipped := _closest_point_on_polygon(target, _poly_global)
			velocity = (clipped - global_position) / max(delta, 0.000001)
			move_and_slide()
	else:
		move_and_slide()

func _closest_point_on_polygon(p: Vector2, poly: PackedVector2Array) -> Vector2:
	var best := poly[0]
	var best_d2 := INF
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d2 := p.distance_squared_to(q)
		if d2 < best_d2:
			best_d2 = d2
			best = q
	return best
	
# =======================
#       UI HELPERS
# =======================

func _emit_timers_changed() -> void:
	emit_signal("power_timers_changed", t_phoenix, t_dragon, t_horse)

func get_power_timers() -> Dictionary:
	return {
		"phoenix": t_phoenix,
		"dragon":  t_dragon,
		"horse":   t_horse,
		"cd_phoenix": cd_phoenix,
		"cd_dragon":  cd_dragon,
		"cd_horse":   cd_horse,
		"has_phoenix": has_phoenix,
		"has_dragon":  has_dragon,
		"has_horse":   has_horse
	}

func get_phoenix_timer() -> float: return t_phoenix
func get_phoenix_max() -> float: return DUR_PHOENIX
func get_phoenix_cooldown() -> float: return cd_phoenix
func get_phoenix_cooldown_max() -> float: return CD_PHOENIX
func has_phoenix_unlocked() -> bool: return has_phoenix

func get_dragon_timer() -> float: return t_dragon
func get_dragon_max() -> float: return DUR_DRAGON
func get_dragon_cooldown() -> float: return cd_dragon
func get_dragon_cooldown_max() -> float: return CD_DRAGON
func has_dragon_unlocked() -> bool: return has_dragon

func get_horse_timer() -> float: return t_horse
func get_horse_max() -> float: return DUR_HORSE
func get_horse_cooldown() -> float: return cd_horse
func get_horse_cooldown_max() -> float: return CD_HORSE
func has_horse_unlocked() -> bool: return has_horse

func get_dash_cooldown() -> float: return max(dash_cooldown_left, 0.0)
func get_dash_cooldown_max() -> float: return DASH_COOLDOWN

func reset_powers(full := true) -> void:

	t_phoenix = 0.0
	t_dragon  = 0.0
	t_horse   = 0.0
	cd_phoenix = 0.0
	cd_dragon  = 0.0
	cd_horse   = 0.0

	multi_beam = 1
	health_drain_per_sec = 0
	explosive_rounds = false
	fire_rate_mul = 1.0
	speed_mul = 1.0
	_hp_accum = 0.0

	if full:
		has_phoenix = false
		has_dragon  = false
		has_horse   = false

	active_pet = Pet.NONE
	_use_normal_form()
	_emit_timers_changed()

var is_mounting := false

func mount_phoenix_visual() -> void:
	if is_mounting: return
	is_mounting = true
	# chỉ đổi hiển thị
	normal.visible = false
	onpet.visible = true
	onpet.play("phoenix")  

func unmount_visual() -> void:
	if not is_mounting: return
	is_mounting = false
	if typeof(active_pet) != TYPE_NIL and active_pet != Pet.NONE:
		_use_pet_form(active_pet)
	else:
		_use_normal_form()

func _current_bullet_anim() -> String:
	match active_pet:
		Pet.DRAGON:
			return "dragon"
		Pet.PHOENIX:
			return "phoenix"
		Pet.HORSE:
			return "unicorn"  
		_:
			return "phoenix"   
