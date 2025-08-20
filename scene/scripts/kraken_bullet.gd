extends Area2D

@export var speed = 200
@export var damage = 1
var direction = Vector2.DOWN

func _ready():
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	var timer = Timer.new()
	timer.wait_time = 5.0
	timer.one_shot = true
	timer.timeout.connect(queue_free)
	add_child(timer)
	timer.start()

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func set_target(target_pos: Vector2):
	direction = (target_pos - global_position).normalized()

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		body.apply_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("PlayerLaser"):
		queue_free()
