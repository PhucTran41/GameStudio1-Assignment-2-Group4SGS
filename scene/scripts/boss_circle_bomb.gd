extends Area2D
@export var damage = 2
@export var charge_time = 1.5  # 2.5 seconds to charge
@export var explosion_time = 1.5  # 1.5 seconds explosion duration
@export var final_radius = 150  # Final explosion radius

@onready var sprite = $Sprite2D
@onready var collision_shape = $CollisionShape2D
@onready var timer = $Timer

var is_charging = true
var is_exploded = false
var start_radius = 15.0  # Starting small radius

func _ready():
	print("=== CIRCLE BOMB CREATED ===")
	print("Bomb position: ", global_position)
	print("Sprite found: ", sprite != null)
	print("Timer found: ", timer != null)
	
	# Connect signals (but don't enable damage yet)
	timer.timeout.connect(_on_timer_timeout)
	
	# Disable collision during charge phase
	collision_shape.disabled = true
	
	# Set up initial visual (light shade) - make it more visible for testing
	if sprite:
		sprite.scale = Vector2(1.0, 1.0)  # Bigger starting size for testing
		sprite.modulate = Color(1.0, 1.0, 0.0, 0.8)  # Bright yellow, more opaque
		print("Sprite setup complete")
	else:
		print("ERROR: Sprite2D not found!")
	
	# Start charging timer
	timer.wait_time = charge_time
	timer.start()
	print("Circle bomb charging for ", charge_time, " seconds at: ", global_position)

func _process(delta):
	if is_charging:
		# Calculate charge progress (0 to 1)
		var charge_progress = (charge_time - timer.time_left) / charge_time
		
		# Grow the bomb visually during charge
		var current_scale = 1.0 + (1.0 * charge_progress)  # Grow from 1.0 to 2.0 scale
		sprite.scale = Vector2(current_scale, current_scale)
		
		# Visual warning - gets more opaque as it charges
		var alpha = 0.5 + (0.5 * charge_progress)  # From 50% to 100% opacity
		sprite.modulate = Color(1.0, 1.0 - charge_progress, 0.0, alpha)  # Yellow to red

func _on_timer_timeout():  # FIXED: _ not *
	print("Timer timeout! Is charging: ", is_charging)
	if is_charging:
		explode()
	else:
		# Explosion finished, cleanup
		print("Circle bomb cleanup")
		queue_free()

func explode():
	print("Circle bomb EXPLODED at: ", global_position)
	is_charging = false
	is_exploded = true
	
	# Visual change - full opacity, bright color when dangerous
	if sprite:
		sprite.modulate = Color(1.0, 0.0, 0.0, 1.0)  # Bright red, full opacity
		sprite.scale = Vector2(4.0, 4.0)  # Even bigger explosion visual
	
	# Make collision shape bigger for explosion
	if collision_shape.shape is CircleShape2D:
		collision_shape.shape.radius = 80  # Bigger damage radius
	
	# Enable collision damage
	collision_shape.disabled = false
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Set explosion duration timer
	timer.wait_time = explosion_time
	timer.start()

func _on_body_entered(body: Node2D) -> void:  # FIXED: _ not *
	print("Circle bomb hit body: ", body.name)
	if is_exploded and body.has_method("apply_damage"):
		print("Circle bomb damaged player!")
		body.apply_damage(damage)

func _on_area_entered(area: Area2D) -> void:  # FIXED: _ not *
	print("Circle bomb hit area: ", area.name)
	if is_exploded and area.has_method("apply_damage"):
		area.apply_damage(damage)
