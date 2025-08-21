extends Control

@onready var game: Node = get_parent()
@onready var ui_layer: CanvasLayer = game.get_node("UILayer")
@onready var player: Node = get_tree().get_first_node_in_group("Player")

@onready var round_panel: Control = $Round_chosen
@onready var btn_r1: Button = $Round_chosen/Round1_button
@onready var btn_r2: Button = $Round_chosen/Round2_button
@onready var btn_r3: Button = $Round_chosen/Round3_button
@onready var back: Button = $Round_chosen/Back
@onready var main_panel: Control = $MainContainer
@onready var btn_new: Button = $MainContainer/Newgame
@onready var btn_choose: Button = $MainContainer/Chooseround
@onready var btn_exit: Button = $MainContainer/Exit
@onready var scoreboard = $Scoreboard

func reset_to_origin() -> void:
	visible = true
	_show_main()
	_hide_round()
	if ui_layer: ui_layer.visible = false
	player = get_tree().get_first_node_in_group("Player")
	if player: player.visible = false

	get_tree().paused = false
	$"../Sound/Ssvid_net--persona-4-golden-main-menu-4k-60fps-pc".play()
	if btn_new: btn_new.grab_focus()

	if is_instance_valid(scoreboard) and scoreboard.has_method("refresh_scores"):
		scoreboard.refresh_scores()

func _show_main(): if main_panel: main_panel.visible = true
func _hide_main(): if main_panel: main_panel.visible = false
func _show_round(): if round_panel: round_panel.visible = true
func _hide_round(): if round_panel: round_panel.visible = false

func _ready() -> void:
	reset_to_origin()

	btn_new.pressed.connect(func(): _start_game(1, false))
	btn_choose.pressed.connect(func():
		_hide_main()
		_show_round()
	)
	btn_exit.pressed.connect(func(): get_tree().quit())

	btn_r1.pressed.connect(func(): _start_game(1, true))
	btn_r2.pressed.connect(func(): _start_game(2, true))
	btn_r3.pressed.connect(func(): _start_game(3, true))
	
	back.pressed.connect(func():
		_hide_round()
		_show_main()
	)
	if game and game.has_signal("game_over"):
		game.game_over.connect(func(_final:int):
			if is_instance_valid(scoreboard) and scoreboard.has_method("refresh_scores"):
				scoreboard.refresh_scores()
		)

func _start_game(round_index: int, endless := false) -> void:
	visible = false
	$"../Sound/Ssvid_net--persona-4-golden-main-menu-4k-60fps-pc".stop()
	if ui_layer: ui_layer.visible = true

	if game.has_method("unpause_game"): game.unpause_game()
	else: get_tree().paused = false

	if game.has_method("start_game_from_menu"):
		game.start_game_from_menu(round_index, endless)
	else:
		if game.has_variable("score"): game.score = 0
		if game.has_variable("boss_phase_started"): game.boss_phase_started = false
		if game.has_variable("_is_game_over"): game._is_game_over = false
		if game.has_variable("current_round"): game.current_round = round_index
		if game.has_method("_start_round"): game.call_deferred("_start_round", round_index)
		if game.has_method("_adjust_for_round"): game.call_deferred("_adjust_for_round")
		if game.has_method("_play_music"): game.call_deferred("_play_music")


	
