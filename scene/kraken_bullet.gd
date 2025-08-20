extends Area2D

@export var speed = 250
@export var damage = 1
var direction = Vector2.DOWN

func _ready():
	# Connect collision signals
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Auto-destroy after 5 seconds if it doesn't hit anything
	var timer = Timer.new()
	timer.wait_time = 5.0
	timer.one_shot = true
	timer.timeout.connect(queue_free)
	add_child(timer)
	timer.start()

func _physics_process(delta: float) -> void:
	# Move bullet in direction
	global_position += direction * speed * delta

func set_target(target_pos: Vector2):
	# Calculate direction toward target
	direction = (target_pos - global_position).normalized()

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		print("Kraken bullet hit player!")
		body.apply_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	# Destroyed by player laser
	if area.is_in_group("PlayerLaser"):
		print("Kraken bullet destroyed by player laser!")
		queue_free()
