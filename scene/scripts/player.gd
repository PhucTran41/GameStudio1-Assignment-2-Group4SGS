class_name player extends CharacterBody2D
const SPEED = 300.0
const MOVE_VELOCITY = 300.0
const DASH_SPEED = 600.0
const DASH_DURATION = 0.2  
const DASH_COOLDOWN = 1.0  
@onready var muzzle = $Muzzle
var laser_scene = preload("res://scene/player_laser.tscn")
var health: int = 10000
var max_health: int = 100005
var shield: int = 1
var max_shield: int = 2
var power_speed_multiplier: float = 1.0
var power_duration: float = 0.0
var is_dashing: bool = false
var dash_time_left: float = 0.0
var dash_cooldown_left: float = 0.0
var dash_direction: Vector2 = Vector2.ZERO

# Auto-shoot variables
@export var fire_rate = 4.0  # shots per second
var shoot_cd = false
var auto_shoot_enabled = true

signal killed 
signal healthChanged
signal laser_shot(laser_scene, location)

func _ready():
	print("Auto-shoot started automatically")
	start_auto_shoot()  # Start shooting immediately when player spawns
	
func _process(delta):
	# Toggle auto-shoot when shoot button is pressed
	if Input.is_action_just_pressed("shoot"):
		auto_shoot_enabled = !auto_shoot_enabled
		if auto_shoot_enabled:
			print("Auto-shoot started")
			start_auto_shoot()
		else:
			print("Auto-shoot stopped")

func start_auto_shoot():
	if auto_shoot_enabled and !shoot_cd:
		shoot_cd = true
		shoot()
		await get_tree().create_timer(1.0 / fire_rate).timeout
		shoot_cd = false
		# Only continue if auto-shoot is still enabled
		if auto_shoot_enabled:
			start_auto_shoot()

func shoot():
	laser_shot.emit(laser_scene, muzzle.global_position)

func died():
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
	print("shield:", shield)

func boost_speed(multiplier: float, duration: float) -> void:
	power_speed_multiplier = multiplier
	power_duration = duration

func _physics_process(delta: float) -> void:
	# Power-up timer countdown
	if power_duration > 0:
		power_duration -= delta
		if power_duration <= 0:
			power_speed_multiplier = 1.0
	# Dash cooldown countdown
	if dash_cooldown_left > 0:
		dash_cooldown_left -= delta
	# Start dash
	if Input.is_action_just_pressed("ui_dash") and not is_dashing and dash_cooldown_left <= 0:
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
		if dash_time_left <= 0:
			is_dashing = false
	else:
		# Regular movement
		var input_vector = Vector2(
			Input.get_axis("ui_left", "ui_right"),
			Input.get_axis("ui_up", "ui_down")
		)
		if input_vector != Vector2.ZERO:
			velocity = input_vector.normalized() * SPEED * power_speed_multiplier
		else:
			velocity = velocity.move_toward(Vector2.ZERO, SPEED)
	move_and_slide()
