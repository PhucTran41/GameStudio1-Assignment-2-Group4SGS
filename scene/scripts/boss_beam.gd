extends Area2D
@export var damage = 3
@export var beam_duration = 3.0

func _ready():
	# Connect collision signals
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Auto-destroy after duration
	await get_tree().create_timer(beam_duration).timeout
	queue_free()

func _on_body_entered(body: Node2D) -> void:  # Fixed: _ not *
	if body.has_method("apply_damage"):
		print("Boss beam hit player!")
		body.apply_damage(damage)

func _on_area_entered(area: Area2D) -> void:  # Fixed: _ not *
	if area.has_method("apply_damage"):
		area.apply_damage(damage)
