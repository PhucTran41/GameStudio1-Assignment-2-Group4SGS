extends Area2D

@onready var tentacle_animated_sprite: AnimatedSprite2D = $Tentacle_AnimatedSprite2D
@onready var tentacle_collision_shape = $Tantacle_CollisionShape2D
@onready var player = get_tree().get_first_node_in_group("Player")  
@onready var attack_timer = Timer.new()  

const ATTACK_RANGE = 200 
const ATTACK_DAMAGE = 2  

var attack_count = 0
const MAX_ATTACKS = 2 
const RESET_TIME = 4.0  

func _ready() -> void:
	tentacle_animated_sprite.play("holding") 
	
	add_child(attack_timer)
	attack_timer.wait_time = RESET_TIME
	attack_timer.one_shot = true  
	attack_timer.connect("timeout", Callable(self, "_on_attack_timer_timeout"))

func _on_body_entered(body: Node) -> void:
	if body == player:
		if tentacle_animated_sprite.animation == "holding":
			tentacle_animated_sprite.play("attack") 
			attack_timer.start()
		elif tentacle_animated_sprite.animation == "attack":
			apply_damage_to_player()

func apply_damage_to_player() -> void:
	if player:
		player.apply_damage(ATTACK_DAMAGE)  
		attack_count += 1  

		if attack_count >= MAX_ATTACKS:
			attack_count = 0  
			tentacle_animated_sprite.play("holding") 

func _on_attack_timer_timeout() -> void:
	tentacle_animated_sprite.play("holding")
