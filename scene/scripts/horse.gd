class_name Horse
extends Area2D

@export var kind: String = "horse"                    # "phoenix" | "dragon" | "horse"
@export var display_name: String = "Unicorn"
@export_multiline var good_text := "Double fire rate for 15s."
@export_multiline var bad_text  := "Movement speed reduced by 40%."
@export var fall_speed := 100.0
@export var pickup_radius := 22.0                     # fallback trigger distance

@onready var player = get_tree().get_first_node_in_group("Player")
@onready var game = get_node("/root/Game")

var _picked := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	# fall
	global_position.y += fall_speed * delta
	# distance fallback in case body_entered/layers are off
	if not _picked and player and player.global_position.distance_to(global_position) <= pickup_radius:
		_on_body_entered(player)

func _on_body_entered(body: Node2D) -> void:
	if _picked or body != player:
		return
	_picked = true

	# stop retriggers + hide immediately
	set_deferred("monitoring", false)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	visible = false

	# already owned?
	if player.has_phoenix_unlocked():
		_show_toast("You already own the %s!" % display_name)
		queue_free()
		return

	# ask through Game (Game handles pause & signals)
	var title = "Pick up the %s?" % display_name
	var desc  = "GOOD: %s\nBAD: %s\nActivate now?" % [good_text, bad_text]
	var ok: bool = await game.ask_pick_pet(title, desc, true)

	if ok:
		player.grant_power(kind)
		if player.is_phoenix_ready():
			player.activate_phoenix()
		_show_toast("Obtained %s!" % display_name)

	queue_free()

func _show_toast(text: String, hold := 1.4) -> void:
	# Simple inline toast using a temporary label so we don't rely on Game helpers
	var label := Label.new()
	label.text = text
	label.modulate.a = 0.0
	add_child(label)
	label.position = Vector2(0, -24)  # above the egg's last position
	var tw = create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.15)
	tw.tween_interval(hold)
	tw.tween_property(label, "modulate:a", 0.0, 0.3)
	await tw.finished
	label.queue_free()
