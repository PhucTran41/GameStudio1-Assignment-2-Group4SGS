class_name creep4 extends creep1

var move_dir = Vector2(1, 1)
const MIN_X = 288
const MAX_X = 808
const MIN_Y = 20
const MAX_Y = 600

@onready var muzzle = $Muzzle
signal laser_shot(location: Vector2)

var laser_scene: PackedScene = preload("res://scene/creep_laser.tscn")
var shoot_interval := 1.5
var time_since_last_shot := 0.0

# Thời gian "đứng yên" khi bắn (có thể coi như windup + recoil)
var shoot_freeze := 0.25

enum State { MOVING, SHOOTING }
var state := State.MOVING

func _ready():
	randomize()
	move_dir = Vector2(randf_range(-0.5, 0.5), 1).normalized()

func _physics_process(delta: float) -> void:
	if state == State.MOVING:
		global_position += move_dir * speed * delta
		# clamp X (và Y nếu cần)
		if global_position.x < MIN_X:
			global_position.x = MIN_X
		elif global_position.x > MAX_X:
			global_position.x = MAX_X
		# Nếu bạn cũng muốn chặn Y:
		# global_position.y = clamp(global_position.y, MIN_Y, MAX_Y)

func _process(delta: float) -> void:
	if state == State.MOVING:
		time_since_last_shot += delta
		if time_since_last_shot >= shoot_interval:
			_start_shoot()

func _start_shoot() -> void:
	state = State.SHOOTING
	time_since_last_shot = 0.0
	_emit_shot()

	await get_tree().create_timer(shoot_freeze).timeout
	state = State.MOVING

func _emit_shot():
	laser_shot.emit(muzzle.global_position)
