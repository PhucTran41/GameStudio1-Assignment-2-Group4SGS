extends Area2D

@export var speed = 600
@export var damage = 1
var is_player_laser = true

func _physics_process(delta):
	global_position.y += -speed * delta

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()

func _on_area_entered(area):
	if area is creep1 or area is creep2 or area is creep3 or area is creep4:
		area.take_damage(damage)
		queue_free()


func _on_visible_on_screen_enabler_2d_2_screen_exited() -> void:
	queue_free()
 # Replace with function body.
