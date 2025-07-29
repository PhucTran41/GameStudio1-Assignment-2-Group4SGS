class_name creep1 extends Area2D

@export var speed = 150
@export var hp = 10

@onready var player = get_node("/root/Game/player")  # Correct the path if needed

var original_position = Vector2()

func _ready():
	original_position = global_position

func _physics_process(delta: float) -> void:
	if player:
		# Move directly towards the player
		var direction = (player.global_position - global_position).normalized()
		global_position += direction * speed * delta  # Move in the direction of the player

func hitted():
	hp -= 1
	if hp == 0:
		died()

func died():
	queue_free()

func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		# If player has shield, just absorb the hit (no HP loss)
		if body.shield > 0:
			body.add_shield(-1)  # reduce shield by 1
		else:
			body.apply_damage(1)  # apply 1 damage to HP
		died()
