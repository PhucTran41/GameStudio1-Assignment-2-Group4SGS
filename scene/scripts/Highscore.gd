extends Node

const SAVE_PATH := "user://highscores.json"
const LIMIT := 5

var _scores: Array = []

func _ready() -> void:
	load_scores()

func add_score(score: int, mode: String = "normal") -> void:
	var entry := {
		"score": int(score),
		"mode": mode,
		"ts": Time.get_datetime_string_from_system() 
	}
	_scores.append(entry)
	_scores.sort_custom(func(a, b): return a["score"] > b["score"])
	if _scores.size() > LIMIT:
		_scores.resize(LIMIT)
	save_scores()

func top_scores() -> Array:
	return _scores.duplicate()

func clear_all() -> void:
	_scores.clear()
	save_scores()

func save_scores() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_scores))
		f.close()

func load_scores() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_scores = []
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		_scores = []
		return
	var content := f.get_as_text()
	f.close()
	var data = JSON.parse_string(content)
	if typeof(data) == TYPE_ARRAY:
		_scores = data
	else:
		_scores = []
