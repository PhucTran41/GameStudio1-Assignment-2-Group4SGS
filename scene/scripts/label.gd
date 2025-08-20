extends Label

@onready var game = get_tree().get_first_node_in_group("game")

var _last_score: int = 0

func _ready() -> void:
	if game == null:
		await get_tree().process_frame
		game = get_tree().get_first_node_in_group("game")

	if game:
		if game.has_signal("score_changed"):
			game.score_changed.connect(_on_score_changed)
			_on_score_changed(game.score)

		if game.has_signal("game_over"):
			game.game_over.connect(func(final_score:int):
				_last_score = final_score
				_refresh_highscores()
			)
	else:
		push_warning("ScoreLabel: Game node not found (group 'game').")

func _on_score_changed(new_score: int) -> void:
	_last_score = new_score
	_refresh_highscores()

func _refresh_highscores() -> void:
	var rows := Highscore.top_scores()
	var best = int(rows[0].get("score", 0)) if rows.size() > 0 else 0

	var s := "Score: %d\nBest: %d" % [_last_score, best]

	if rows.size() > 0:
		s += "\n\nTop 3:"
		var limit = min(rows.size(), Highscore.LIMIT if "LIMIT" in Highscore else 3)
		for i in range(limit):
			var r = rows[i]
			var rank := i + 1
			var sc := int(r.get("score", 0))
			var mode := str(r.get("mode", "")) 
			if mode.is_empty():
				s += "\n%d) %d" % [rank, sc]
			else:
				s += "\n%d) %d (%s)" % [rank, sc, mode]
	text = s
