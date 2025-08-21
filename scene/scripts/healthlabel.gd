extends Label

@onready var player = get_tree().get_first_node_in_group("Player")

func _ready() -> void:
	if player == null:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("Player")

	if player:
		player.healthChanged.connect(_on_stats_changed)
		player.shieldChanged.connect(_on_stats_changed)
		_on_stats_changed()
	else:
		push_warning("HealthLabel: player not found. Check group 'Player'.")

func _on_stats_changed() -> void:
	text = "Health: %d / %d   
	Shield: %d / %d" % [
		player.health, player.max_health, player.shield, player.max_shield
	]
