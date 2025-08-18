extends Node2D
@export var duration := 0.5
@onready var sprite := $Sprite2D 

func _ready():
	# scale chiều cao theo viewport nếu muốn thành “cột lửa”
	var vp_h := get_viewport_rect().size.y
	if sprite:
		# ví dụ: sprite gốc cao 256, scale lên
		var base_h := 256.0
		var s = max(vp_h / base_h, 1.0)
		sprite.scale.y = s
	await get_tree().create_timer(duration).timeout
	queue_free()
