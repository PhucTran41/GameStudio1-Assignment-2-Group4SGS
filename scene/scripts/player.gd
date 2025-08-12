class_name player extends CharacterBody2D

# =======================
#          CONSTS
# =======================
# Movement / Dash
const SPEED              := 300.0
const DASH_SPEED         := 600.0
const DASH_DURATION      := 0.2
const DASH_COOLDOWN      := 5.0

# SKILL DURATIONS
const DUR_PHOENIX := 20.0
const DUR_DRAGON  := 20.0
const DUR_HORSE   := 15.0

# =======================
#         EXPORTS
# =======================
@onready var muzzle: Node2D = $Muzzle

# Weapons
@export var fire_rate := 4.0
@export var laser_scene: PackedScene = preload("res://scene/player_laser.tscn")
@export var explosive_laser_scene: PackedScene

# Cooldowns (có thể khác duration)
@export var CD_PHOENIX := 20.0
@export var CD_DRAGON  := 20.0
@export var CD_HORSE   := 15.0

# =======================
#         STATE
# =======================
# Shooting
var shoot_cd := false
var auto_shoot_enabled := true

# Health / Shield
var health      := 10
var max_health  := 10
var shield      := 1
var max_shield  := 2

# Legacy power (nếu còn dùng)
var power_speed_multiplier: float = 1.0
var power_duration: float = 0.0

# Dash
var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.ZERO

# SKILLS: unlock vĩnh viễn
var has_phoenix := false
var has_dragon  := false
var has_horse   := false

# Timers ACTIVE (đang bật)
var t_phoenix := 0.0
var t_dragon  := 0.0
var t_horse   := 0.0

# Timers COOLDOWN (đếm ngược sau khi hết active)
var cd_phoenix := 0.0
var cd_dragon  := 0.0
var cd_horse   := 0.0

# Ảnh hưởng khi active
var multi_beam := 1                 # Phoenix: bắn 3 tia
var health_drain_per_sec := 0       # Phoenix: trừ máu mỗi giây
var explosive_rounds := false       # Dragon: đạn nổ
var fire_rate_mul := 1.0            # Horse: tăng tốc bắn
var speed_mul := 1.0                # Horse: (ví dụ) giảm speed 30%

# Health drain tích lũy/giây cho Phoenix
var _hp_accum := 0.0

# =======================
#        SIGNALS
# =======================
signal killed
signal healthChanged
signal laser_shot(laser_scene: PackedScene, location: Vector2)
signal laser_shot_ex(laser_scene: PackedScene, location: Vector2, dir: Vector2)
signal request_spawn_rate_multiplier(mult: float)
# Giữ nguyên signature để không vỡ UI đang nghe
signal power_timers_changed(phoenix_time: float, dragon_time: float, horse_time: float)

# =======================
#        LIFECYCLE
# =======================
func _ready() -> void:
	start_auto_shoot()
	_emit_timers_changed()

func _process(delta: float) -> void:
	# Toggle auto-shoot
	if Input.is_action_just_pressed("shoot"):
		auto_shoot_enabled = !auto_shoot_enabled
		if auto_shoot_enabled:
			start_auto_shoot()

	# ==== INPUT KÍCH HOẠT SKILL (chỉ khi ready) ====
	if Input.is_action_just_pressed("activate_phoenix") and is_phoenix_ready():
		activate_phoenix()
	if Input.is_action_just_pressed("activate_dragon") and is_dragon_ready():
		activate_dragon()
	if Input.is_action_just_pressed("activate_horse") and is_horse_ready():
		activate_horse()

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

# =======================
#       SHOOTING
# =======================
func start_auto_shoot() -> void:
	if auto_shoot_enabled and !shoot_cd:
		shoot_cd = true
		shoot()
		await get_tree().create_timer(1.0 / (fire_rate * fire_rate_mul)).timeout
		shoot_cd = false
		if auto_shoot_enabled:
			start_auto_shoot()

func shoot() -> void:
	var scene_to_emit: PackedScene = explosive_laser_scene if (explosive_rounds and explosive_laser_scene != null) else laser_scene
	# Phoenix fan 3 tia ±8°
	if multi_beam > 1:
		var base_dir := Vector2(0, -1)
		var a := deg_to_rad(8.0)
		var dirs := [base_dir.rotated(-a), base_dir, base_dir.rotated(a)]
		var offs := [Vector2(-6, 0), Vector2(0, 0), Vector2(6, 0)]
		for i in range(3):
			laser_shot.emit(scene_to_emit, muzzle.global_position + offs[i])
			laser_shot_ex.emit(scene_to_emit, muzzle.global_position + offs[i], dirs[i])
		return

	laser_shot.emit(scene_to_emit, muzzle.global_position)
	laser_shot_ex.emit(scene_to_emit, muzzle.global_position, Vector2(0, -1))

# =======================
#         HEALTH
# =======================
func died() -> void:
	killed.emit()
	queue_free()

func apply_damage(amount: int) -> void:
	if shield > 0:
		shield -= 1
	else:
		health -= amount
		healthChanged.emit()
	if health <= 0:
		died()

func heal(amount: int) -> void:
	health = min(health + amount, max_health)
	healthChanged.emit()

func add_shield(amount: int) -> void:
	shield = min(shield + amount, max_shield)

# Legacy boost (nếu còn dùng)
func boost_speed(multiplier: float, duration: float) -> void:
	power_speed_multiplier = multiplier
	power_duration = duration

# Phoenix trừ máu/giây mượt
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
# Gọi khi player chạm pickup: player.grant_power("phoenix"/"dragon"/"horse")
func grant_power(kind: String) -> void:
	match kind:
		"phoenix": has_phoenix = true
		"dragon":  has_dragon  = true
		"horse":   has_horse   = true
	_emit_timers_changed() # để UI có thể hiển thị "Ready"

# =======================
#      SKILL LOGIC
# =======================
# --- Phoenix ---
func is_phoenix_ready() -> bool:
	return has_phoenix and t_phoenix <= 0.0 and cd_phoenix <= 0.0

func activate_phoenix() -> void:
	if not is_phoenix_ready(): return
	t_phoenix = DUR_PHOENIX
	multi_beam = 3
	health_drain_per_sec = 2
	_emit_timers_changed()

func _end_phoenix() -> void:
	multi_beam = 1
	health_drain_per_sec = 0

# --- Dragon ---
func is_dragon_ready() -> bool:
	return has_dragon and t_dragon <= 0.0 and cd_dragon <= 0.0

func activate_dragon() -> void:
	if not is_dragon_ready(): return
	t_dragon = DUR_DRAGON
	explosive_rounds = true
	emit_signal("request_spawn_rate_multiplier", 1.4) # ví dụ tăng spawn 40%
	_emit_timers_changed()

func _end_dragon() -> void:
	explosive_rounds = false
	emit_signal("request_spawn_rate_multiplier", 1.0)

# --- Horse ---
func is_horse_ready() -> bool:
	return has_horse and t_horse <= 0.0 and cd_horse <= 0.0

func activate_horse() -> void:
	if not is_horse_ready(): return
	t_horse = DUR_HORSE
	fire_rate_mul = 2.0
	speed_mul = 0.6
	_emit_timers_changed()

func _end_horse() -> void:
	fire_rate_mul = 1.0
	speed_mul = 1.0

# =======================
#     PHYSICS / MOVE
# =======================
func _physics_process(delta: float) -> void:
	# Legacy power countdown
	if power_duration > 0.0:
		power_duration -= delta
		if power_duration <= 0.0:
			power_speed_multiplier = 1.0

	# Dash cooldown
	if dash_cooldown_left > 0.0:
		dash_cooldown_left -= delta

	# Start dash
	if Input.is_action_just_pressed("ui_dash") and not is_dashing and dash_cooldown_left <= 0.0:
		var input_dir = Vector2(
			Input.get_axis("ui_left", "ui_right"),
			Input.get_axis("ui_up", "ui_down")
		).normalized()
		if input_dir != Vector2.ZERO:
			is_dashing = true
			dash_time_left = DASH_DURATION
			dash_direction = input_dir
			dash_cooldown_left = DASH_COOLDOWN

	# Dash movement
	if is_dashing:
		velocity = dash_direction * DASH_SPEED
		dash_time_left -= delta
		if dash_time_left <= 0.0:
			is_dashing = false
	else:
		# Movement chịu ảnh hưởng Horse + legacy boost
		var input_vector = Vector2(
			Input.get_axis("ui_left", "ui_right"),
			Input.get_axis("ui_up", "ui_down")
		)
		if input_vector != Vector2.ZERO:
			velocity = input_vector.normalized() * SPEED * power_speed_multiplier * speed_mul
		else:
			velocity = velocity.move_toward(Vector2.ZERO, SPEED)

	move_and_slide()

# =======================
#       UI HELPERS
# =======================
func _emit_timers_changed() -> void:
	# Giữ nguyên signature cũ để tương thích
	emit_signal("power_timers_changed", t_phoenix, t_dragon, t_horse)

# Cho UI đọc timers + cooldowns nếu cần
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

# Phoenix getters cho UI progress bar
func get_phoenix_timer() -> float: return t_phoenix
func get_phoenix_max() -> float: return DUR_PHOENIX
func get_phoenix_cooldown() -> float: return cd_phoenix
func get_phoenix_cooldown_max() -> float: return CD_PHOENIX
func has_phoenix_unlocked() -> bool: return has_phoenix

# Dragon getters
func get_dragon_timer() -> float: return t_dragon
func get_dragon_max() -> float: return DUR_DRAGON
func get_dragon_cooldown() -> float: return cd_dragon
func get_dragon_cooldown_max() -> float: return CD_DRAGON
func has_dragon_unlocked() -> bool: return has_dragon

# Horse getters
func get_horse_timer() -> float: return t_horse
func get_horse_max() -> float: return DUR_HORSE
func get_horse_cooldown() -> float: return cd_horse
func get_horse_cooldown_max() -> float: return CD_HORSE
func has_horse_unlocked() -> bool: return has_horse

func get_dash_cooldown() -> float: return max(dash_cooldown_left, 0.0)
func get_dash_cooldown_max() -> float: return DASH_COOLDOWN
