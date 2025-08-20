extends Area2D

@export var speed = 400  
@export var damage = 1  

var direction = Vector2.DOWN 

func _ready():
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()

func set_target(target_pos: Vector2):
	direction = (target_pos - global_position).normalized()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		body.apply_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.scene_file_path == "res://scene/player_laser.tscn":
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
