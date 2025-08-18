extends Label

@onready var game = get_tree().get_first_node_in_group("game")

func _ready():
	if game == null:
		await get_tree().process_frame
		game = get_tree().get_first_node_in_group("game")

	if game:
		game.score_changed.connect(_on_score_changed)
		_on_score_changed(game.score) 
	else:
		push_warning("ScoreLabel: Game node not found (check group 'Game').")

func _on_score_changed(new_score: int) -> void:
	text = "Score: %d" % new_score
