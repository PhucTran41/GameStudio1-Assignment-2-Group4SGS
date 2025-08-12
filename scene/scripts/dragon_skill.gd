extends TextureButton

@onready var bar: TextureProgressBar =  $TextureProgressBar    # cooldown bar
@onready var ActiveBar: TextureProgressBar = $AccitveProccess # active-time bar

@export var player_path: NodePath

var player: Node = null
var pulse_tween: Tween = null

func _ready() -> void:
	player = (get_node(player_path) if player_path != NodePath("") else get_tree().get_first_node_in_group("Player"))
	if player == null:
		push_warning("DragonButton: Player not found."); disabled = true; return

	if player.has_signal("power_timers_changed"):
		player.power_timers_changed.connect(_on_power_timers_changed)

	_update_visual()
	self.pressed.connect(_on_pressed)

func _on_pressed() -> void:
	# only when unlocked + NOT active + NOT cooldown
	if player.has_method("has_dragon_unlocked") and player.has_dragon_unlocked():
		var t: float = player.get_dragon_timer() if player.has_method("get_dragon_timer") else 0.0
		var cd: float = player.get_dragon_cooldown() if player.has_method("get_dragon_cooldown") else 0.0
		if t <= 0.0 and cd <= 0.0:
			if player.has_method("activate_dragon"):
				player.activate_dragon()

func _on_power_timers_changed(phoenix: float, dragon: float, horse: float) -> void:
	_update_visual()

func _update_visual() -> void:
	if player == null: return
	var unlocked: bool = player.has_method("has_dragon_unlocked") and player.has_dragon_unlocked()
	var t: float = player.get_dragon_timer() if player.has_method("get_dragon_timer") else 0.0
	var cd: float = player.get_dragon_cooldown() if player.has_method("get_dragon_cooldown") else 0.0
	var dur: float = player.get_dragon_max() if player.has_method("get_dragon_max") else 20.0
	var cd_max: float = player.get_dragon_cooldown_max() if player.has_method("get_dragon_cooldown_max") else dur

	# Locked
	if not unlocked:
		disabled = true
		_stop_pulse()
		bar.visible = false
		ActiveBar.visible = false
		self_modulate = Color(1,1,1,0.5)
		scale = Vector2.ONE
		return

	# Active
	if t > 0.0:
		disabled = true
		_start_pulse()
		ActiveBar.max_value = dur
		ActiveBar.value = t
		ActiveBar.visible = true

		bar.visible = false
		return

	# Cooldown
	if cd > 0.0:
		disabled = true
		_stop_pulse()
		bar.max_value = cd_max
		bar.value = cd
		bar.visible = true

		ActiveBar.visible = false
		self_modulate = Color(1,1,1,0.9)
		scale = Vector2.ONE
		return

	# Ready
	disabled = false
	_stop_pulse()
	bar.visible = false
	ActiveBar.visible = false
	self_modulate = Color(1,1,1,1)
	scale = Vector2.ONE

func _start_pulse() -> void:
	_stop_pulse()
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(self, "self_modulate", Color(1.15,1.15,1.15,1), 0.25)
	pulse_tween.tween_property(self, "self_modulate", Color(1,1,1,1), 0.25)
	pulse_tween.parallel().tween_property(self, "scale", Vector2(1.06,1.06), 0.25)
	pulse_tween.tween_property(self, "scale", Vector2.ONE, 0.25)

func _stop_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid(): pulse_tween.kill()
	pulse_tween = null
	self_modulate = Color(1,1,1,1)
	scale = Vector2.ONE
