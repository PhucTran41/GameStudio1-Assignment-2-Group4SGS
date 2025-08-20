extends ProgressBar

@onready var player = get_node("/root/Game/player") 

func _ready() -> void:
	player.healthChanged.connect(update)
	update()

func update():
	value = player.health * 100 / player.max_health
