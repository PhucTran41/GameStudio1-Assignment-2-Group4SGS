extends Area2D

@export var speed = 200
@export var damage = 2
var health = 3  # Takes 3 hits to destroy

var direction = Vector2.DOWN

func _ready():
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Auto-destroy after 6 seconds
	var timer = Timer.new()
	timer.wait_time = 6.0
	timer.one_shot = true
	timer.timeout.connect(queue_free)
	add_child(timer)
	timer.start()

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		print("Plant orb hit player!")
		body.apply_damage(damage)
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("PlayerLaser"):
		health -= 1
		area.queue_free()
		
		# Flash effect when hit
		if $Sprite2D:
			var original_modulate = $Sprite2D.modulate
			$Sprite2D.modulate = Color.RED
			var tween = create_tween()
			tween.tween_property($Sprite2D, "modulate", original_modulate, 0.1)
		
		if health <= 0:
			print("Plant orb destroyed after 3 hits!")
			queue_free()
		else:
			print("Plant orb hit, health remaining: ", health)
