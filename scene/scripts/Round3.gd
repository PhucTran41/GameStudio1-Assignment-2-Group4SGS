class_name Round3 
extends ParallaxBackground

func _ready() -> void:
	_initialize_round_3()

func _process(delta: float) -> void:
	_update_round_3(delta)

func _initialize_round_3() -> void:
	print("Round 3 has started!")

	var momda = get_node_or_null("Momda")
	if momda:
		momda.visible = true  

func _update_round_3(delta: float) -> void:
	scroll_offset.y += 100 * delta  
