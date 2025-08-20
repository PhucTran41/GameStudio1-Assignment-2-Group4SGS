extends Node2D
@export var duration := 0.5
@onready var sprite := $Sprite2D 

func _ready():
	var vp_h := get_viewport_rect().size.y
	if sprite:
		var base_h := 256.0
		var s = max(vp_h / base_h, 1.0)
		sprite.scale.y = s
	await get_tree().create_timer(duration).timeout
	queue_free()
