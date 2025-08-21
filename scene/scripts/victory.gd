extends Control

@onready var info: Label = $Victory
var _tween: Tween

func _ready() -> void:
	visible = false
	modulate.a = 0.0
	scale = Vector2(0.9, 0.9)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_with_score(final_score: int) -> void:
	var rows := Highscore.top_scores()
	var best = int(rows[0].get("score", 0)) if rows.size() > 0 else 0
	if final_score > best:
		best = final_score

	info.text  = "Score: %d\nBest: %d" % [final_score, best]

	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	_tween.parallel().tween_property(self, "scale", Vector2(1.05, 1.05), 0.18)
	await _tween.finished

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)

func hide_panel() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, 0.12)
	await _tween.finished
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_reset_button_pressed() -> void:
	get_tree().reload_current_scene() 
