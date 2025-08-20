extends Area2D
@export var damage = 2
@export var charge_time = 1.5 
@export var explosion_time = 1.5  
@export var final_radius = 150 

@onready var sprite = $Sprite2D
@onready var collision_shape = $CollisionShape2D
@onready var timer = $Timer

var is_charging = true
var is_exploded = false
var start_radius = 15.0 

func _ready():
	
	timer.timeout.connect(_on_timer_timeout)
	
	collision_shape.disabled = true
	
	if sprite:
		sprite.scale = Vector2(1.0, 1.0)  
		sprite.modulate = Color(1.0, 1.0, 0.0, 0.8) 
	else:
		print("ERROR: Sprite2D not found!")
	
	timer.wait_time = charge_time
	timer.start()

func _process(delta):
	if is_charging:
		var charge_progress = (charge_time - timer.time_left) / charge_time
		
		var current_scale = 1.0 + (1.0 * charge_progress)
		sprite.scale = Vector2(current_scale, current_scale)
		
		var alpha = 0.5 + (0.5 * charge_progress) 
		sprite.modulate = Color(1.0, 1.0 - charge_progress, 0.0, alpha) 

func _on_timer_timeout():  
	if is_charging:
		explode()
	else:
		queue_free()

func explode():
	is_charging = false
	is_exploded = true
	
	if sprite:
		sprite.modulate = Color(1.0, 0.0, 0.0, 1.0) 
		sprite.scale = Vector2(4.0, 4.0)  
	
	if collision_shape.shape is CircleShape2D:
		collision_shape.shape.radius = 80 
	
	collision_shape.disabled = false
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	timer.wait_time = explosion_time
	timer.start()

func _on_body_entered(body: Node2D) -> void: 
	if is_exploded and body.has_method("apply_damage"):
		body.apply_damage(damage)

func _on_area_entered(area: Area2D) -> void: 
	if is_exploded and area.has_method("apply_damage"):
		area.apply_damage(damage)
