class_name Round3 
extends ParallaxBackground

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Initialize round-specific elements
	_initialize_round_3()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	# Update round-specific behavior
	_update_round_3(delta)

func _initialize_round_3() -> void:
	print("Round 3 has started!")

	var momda = get_node_or_null("Momda")
	if momda:
		momda.visible = true  

func _update_round_3(delta: float) -> void:
	scroll_offset.y += 100 * delta  
