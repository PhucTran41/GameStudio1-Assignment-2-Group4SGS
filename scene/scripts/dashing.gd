extends TextureButton

@onready var bar: TextureProgressBar = $CooldownBar
@export var player_path: NodePath

var player: Node = null
var pulse_tween: Tween = null

func _ready() -> void:
	# Tìm player
	player = (get_node(player_path) if player_path != NodePath("") else get_tree().get_first_node_in_group("Player"))
	if player == null:
		push_warning("DashButton: Player not found.")
		disabled = true
		bar.visible = false
		return

	# Giá trị mặc định để khỏi bị 0/0
	bar.max_value = player.get_dash_cooldown_max() if player.has_method("get_dash_cooldown_max") else 1.0
	bar.value = 0.0
	bar.visible = false

	self.pressed.connect(_on_pressed)

func _process(_delta: float) -> void:
	_update_visual()

func _on_pressed() -> void:
	# Gọi dash qua action có sẵn của Player (tận dụng logic hiện tại)
	Input.action_press("ui_dash")
	await get_tree().process_frame
	Input.action_release("ui_dash")

func _update_visual() -> void:
	if player == null: return

	var cd_max: float = 1.0
	var cd: float = 0.0

	if player.has_method("get_dash_cooldown_max"):
		cd_max = float(player.get_dash_cooldown_max())
	if player.has_method("get_dash_cooldown"):
		cd = float(player.get_dash_cooldown())

	# Khi đang cooldown
	if cd > 0.0:
		disabled = true
		bar.max_value = cd_max
		bar.value = cd          # đếm ngược
		bar.visible = true
		_stop_pulse()
		self_modulate = Color(1,1,1,0.9)
		scale = Vector2.ONE
		return

	# Ready
	disabled = false
	bar.visible = false
	_start_pulse()
	if player == null: return
	cd_max = player.get_dash_cooldown_max() if player.has_method("get_dash_cooldown_max") else 1.0
	cd     = player.get_dash_cooldown()     if player.has_method("get_dash_cooldown")     else 0.0

	# Khi đang cooldown
	if cd > 0.0:
		disabled = true
		bar.max_value = cd_max
		bar.value = cd          # đếm ngược như nút Horse
		bar.visible = true
		_stop_pulse()
		self_modulate = Color(1,1,1,0.9)
		scale = Vector2.ONE
		return

	# Ready (không cooldown, không cần ActiveBar)
	disabled = false
	bar.visible = false
	_start_pulse()

func _start_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid(): return
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(self, "self_modulate", Color(1.1,1.1,1.1,1), 0.25)
	pulse_tween.tween_property(self, "self_modulate", Color(1,1,1,1), 0.25)
	pulse_tween.parallel().tween_property(self, "scale", Vector2(1.05,1.05), 0.25)
	pulse_tween.tween_property(self, "scale", Vector2.ONE, 0.25)

func _stop_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid(): pulse_tween.kill()
	pulse_tween = null
	self_modulate = Color(1,1,1,1)
	scale = Vector2.ONE
