class_name GameOverScreen extends Control


func _ready() -> void:
	pass 

func _process(delta: float) -> void:
	pass

func _on_reset_button_pressed() -> void:
	get_tree().reload_current_scene() 
