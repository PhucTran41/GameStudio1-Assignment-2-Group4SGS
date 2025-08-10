extends TextureProgressBar

@onready var player = get_tree().get_first_node_in_group("Player")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if player == null:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("Player")

	if player:
		player.healthChanged.connect(_on_health_changed)
		_on_health_changed() 
	else:
		push_warning("HealthBar: player not found. Check group 'Player' or scene order.")

func _on_health_changed() -> void:
	print(player.health)
	value = float(player.health) / float(player.max_health) * 100.0
