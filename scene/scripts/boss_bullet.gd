extends Area2D

@export var speed = 300
@export var damage = 1

var direction = Vector2.DOWN  # Default direction
var target_position = Vector2()

func _ready():
	# Connect collision signals
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	# Move bullet toward target or straight down
	global_position += direction * speed * delta

func set_target(target_pos: Vector2):
	# Calculate direction toward target
	direction = (target_pos - global_position).normalized()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		print("Boss bullet hit player!")
		body.apply_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	# Hit player laser or other objects
	if area.scene_file_path == "res://scene/player_laser.tscn":
		print("Boss bullet destroyed by player laser!")
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
