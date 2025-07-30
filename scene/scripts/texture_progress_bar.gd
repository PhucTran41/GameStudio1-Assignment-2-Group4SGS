extends TextureProgressBar

@onready var player = get_node("/root/Game/player") 

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player.healthChanged.connect(update)
	update()

func update():
	value = player.health * 100 / player.max_health
