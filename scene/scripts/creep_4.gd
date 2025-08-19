class_name creep4
extends creep1

@onready var muzzle: Node2D = $Muzzle
signal laser_shot(location: Vector2)

var laser_scene: PackedScene = preload("res://scene/creep_laser.tscn")

# Bắn
var shoot_interval := 1.5
var time_since_last_shot := 0.0
var shoot_freeze := 0.25

# Di chuyển
var x_dir := 1               # -1 hoặc 1
var x_speed := 120.0         # tốc độ ngang
var y_speed := 180.0         # tốc độ dọc (luôn đi xuống)

enum State { MOVING, SHOOTING }
var state := State.MOVING

# Fallback nếu không tìm thấy 2 mốc
const FALLBACK_MIN_X := 288.0
const FALLBACK_MAX_X := 808.0
const FALLBACK_MIN_Y := 20.0
const FALLBACK_MAX_Y := 200.0  # chỉ dùng để chọn vị trí spawn ban đầu

var min_x := FALLBACK_MIN_X
var max_x := FALLBACK_MAX_X
var min_y := FALLBACK_MIN_Y
var max_y := FALLBACK_MAX_Y

# Khi ra khỏi màn hình (theo chiều dọc) thì xóa
var offscreen_pad := 64.0

func _ready() -> void:
	randomize()
	x_dir = -1 if randf() < 0.5 else 1

	# Lấy 2 mốc (hai góc hình chữ nhật để spawn)
	var spawn_begin := get_tree().get_first_node_in_group("SpawnBegin")
	var spawn_end := get_tree().get_first_node_in_group("SpawnEnd")
	if spawn_begin and spawn_end:
		var a = spawn_begin.global_position
		var b = spawn_end.global_position
		min_x = min(a.x, b.x)
		max_x = max(a.x, b.x)
		min_y = min(a.y, b.y)
		max_y = max(a.y, b.y)

	# Đảm bảo spawn BÊN TRONG hình chữ nhật (random vị trí nếu đang đứng ngoài)
	if not _point_in_rect(global_position, Vector2(min_x, min_y), Vector2(max_x, max_y)):
		var spawn_x := randf_range(min_x, max_x)
		var spawn_y := randf_range(min_y, max_y)
		global_position = Vector2(spawn_x, spawn_y)

func _physics_process(delta: float) -> void:
	if state != State.MOVING:
		return

	# Luôn đi xuống
	global_position.y += y_speed * delta

	# Chỉ bật theo X trong [min_x, max_x]
	global_position.x += x_speed * x_dir * delta
	if global_position.x < min_x:
		global_position.x = min_x
		x_dir = 1
	elif global_position.x > max_x:
		global_position.x = max_x
		x_dir = -1

	# Ra khỏi màn hình theo chiều dọc thì xóa (không phụ thuộc SpawnEnd/Begin)
	var screen_h := get_viewport_rect().size.y
	if global_position.y > screen_h + offscreen_pad:
		queue_free()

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

func _emit_shot() -> void:
	laser_shot.emit(muzzle.global_position)

# utils
func _point_in_rect(p: Vector2, top_left: Vector2, bottom_right: Vector2) -> bool:
	return p.x >= top_left.x and p.x <= bottom_right.x \
		and p.y >= top_left.y and p.y <= bottom_right.y
