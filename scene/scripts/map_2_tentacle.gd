extends Area2D

# References to relevant nodes
@onready var tentacle_animated_sprite: AnimatedSprite2D = $Tentacle_AnimatedSprite2D
@onready var tentacle_collision_shape = $Tantacle_CollisionShape2D
@onready var player = get_tree().get_first_node_in_group("Player")  # Ensure this is the correct reference to the player
@onready var attack_timer = Timer.new()  # Timer for the 3-second wait

const ATTACK_RANGE = 200  # Adjust the range as needed
const ATTACK_DAMAGE = 2   # Set the damage value

# Tracking number of attacks
var attack_count = 0
const MAX_ATTACKS = 2  # The number of times the tentacle can attack before resetting
const RESET_TIME = 4.0  # Time to wait before resetting to "holding" animation if no player interaction

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	tentacle_animated_sprite.play("holding") 
	
	add_child(attack_timer)
	attack_timer.wait_time = RESET_TIME
	attack_timer.one_shot = true  
	attack_timer.connect("timeout", Callable(self, "_on_attack_timer_timeout"))

# Called when another object enters the Area2D's collision shape
func _on_body_entered(body: Node) -> void:
	if body == player:
		if tentacle_animated_sprite.animation == "holding":
			tentacle_animated_sprite.play("attack") 
			attack_timer.start()
		elif tentacle_animated_sprite.animation == "attack":
			apply_damage_to_player()

# Function to apply damage to the player
func apply_damage_to_player() -> void:
	if player:
		player.apply_damage(ATTACK_DAMAGE)  
		print("Damage applied to player!")
		attack_count += 1  

		if attack_count >= MAX_ATTACKS:
			print("Max attacks reached, transitioning to holding...")
			attack_count = 0  
			tentacle_animated_sprite.play("holding") 

func _on_attack_timer_timeout() -> void:
	print("3 seconds passed, switching back to holding animation...")
	tentacle_animated_sprite.play("holding")  # Switch to holding animation after the timer expires
