extends Area2D

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

@export var speed: float = 900.0
@export var damage: int = 1
@export var anim_name: String = "normal"

var direction: Vector2 = Vector2.UP

func _ready() -> void:
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(anim_name):
		anim.play(anim_name)

func setup(dir: Vector2, anim_to_use: String) -> void:
	direction = dir.normalized()
	anim_name = anim_to_use
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(anim_name):
		anim.play(anim_name)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()

func _on_area_entered(area):  # Fixed: _ not *	
	if area.scene_file_path == "res://scene/creep.tscn" or area.scene_file_path.contains("creep"):
		if area.has_method("take_damage"): 
			area.take_damage()
		queue_free()
	
	elif area.scene_file_path == "res://scene/angel_boss.tscn":
		area.take_damage(damage) 
		queue_free()
	
	# Hit creep lasers (destroy both projectiles)
	elif area.scene_file_path.contains("laser") and area != self:
		queue_free()  # Just destroy the player laser
