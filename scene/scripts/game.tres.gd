extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@export var pickups_scenes: Array[PackedScene] = []
@export var pets_scenes: Array[PackedScene] = []
@export var enemy_laser_scene: PackedScene

@onready var enemyTimer: Timer = $EnemySpawTimer
@onready var pickupsTimer: Timer = $PickupsSpawTimer

@onready var enemy_container = $EnemiesContainer
@onready var pickups_container = $PickupsContainer
@onready var laser_container = $LaserContainer

@onready var bg = $ParallaxBackground
@onready var spawn_begin: Node2D = $SpawnBegin
@onready var spawn_end: Node2D = $SpawnEnd
@onready var boss: CharacterBody2D = $Boss

@onready var gos = $UILayer/GameOverScreen
@onready var pickup_announcement: Label = $UILayer/PickupAnnouncement
@onready var pet_dialog: ConfirmationDialog = $UILayer/PetPickupDialog
@onready var pause_overlay: ColorRect = $UILayer/PauseOverlay

var player: Node = null
var enemy_spawn_counter := 0
var next_wave_at := randi_range(10, 15)
var scroll_speed := 100
var score: int = 0
var boss_phase_started := false

var _pet_decided := false
var _pet_ok := false

# FIX: trạng thái game over + giữ tween
var _is_game_over := false
var _bg_tween: Tween = null

signal score_changed(new_score: int)

func _ready() -> void:
	# FIX: lấy player an toàn + reconnect nếu cần sau khi respawn
	player = get_tree().get_first_node_in_group("Player")
	if player:
		if not player.killed.is_connected(_on_player_killed):
			player.killed.connect(_on_player_killed)
		if not player.laser_shot.is_connected(_on_player_laser_shot):
			player.laser_shot.connect(_on_player_laser_shot)
	else:
		push_warning("Game: Player not found at _ready().")

	# KHÔNG gọi transition ngay khi start (tạo race khi chết sớm)
	# await get_tree().create_timer(2.0).timeout
	# transition_to_boss_background()

	var m = _spawn_minmax()
	boss.visible = false
	if boss.has_method("hold_position"):
		boss.hold_position()
	boss.global_position = Vector2((m.minx + m.maxx) * 0.5, m.miny - 200.0)

	# FIX: kết nối signal hộp thoại chỉ 1 lần
	if not pet_dialog.confirmed.is_connected(_on_pet_pickup_dialog_confirmed):
		pet_dialog.confirmed.connect(_on_pet_pickup_dialog_confirmed)
	if not pet_dialog.canceled.is_connected(_on_pet_pickup_dialog_canceled):
		pet_dialog.canceled.connect(_on_pet_pickup_dialog_canceled)
	if not pet_dialog.close_requested.is_connected(_on_pet_pickup_dialog_canceled):
		pet_dialog.close_requested.connect(_on_pet_pickup_dialog_canceled)

	if not pet_dialog.visibility_changed.is_connected(_on_pet_dialog_visibility_changed):
		pet_dialog.visibility_changed.connect(_on_pet_dialog_visibility_changed)

func _on_pet_dialog_visibility_changed() -> void:
	if not pet_dialog.visible and not _pet_decided:
		_pet_ok = false
		_pet_decided = true

func _process(_delta: float) -> void:
	# FIX: nếu game over thì dừng update nền (tránh giật tween)
	if _is_game_over:
		return
	bg.scroll_offset.y += scroll_speed * 0.03
	if (bg.scroll_offset.y >= 960):
		bg.scroll_offset.y = 0

# =========================================
#            SPAWNING FUNCTIONS
# =========================================

func _pick_enemy_scene() -> PackedScene:
	var pool_size := 1
	if score >= 65:
		pool_size = 4
	elif score >= 45:
		pool_size = 3
	elif score >= 20:
		pool_size = 2
	else:
		pool_size = 1
	pool_size = clamp(pool_size, 1, enemy_scenes.size())
	var idx := randi_range(0, pool_size - 1)
	return enemy_scenes[idx]

func _spawn_minmax() -> Dictionary:
	var minx = min(spawn_begin.global_position.x, spawn_end.global_position.x)
	var maxx = max(spawn_begin.global_position.x, spawn_end.global_position.x)
	var miny = min(spawn_begin.global_position.y, spawn_end.global_position.y)
	var maxy = max(spawn_begin.global_position.y, spawn_end.global_position.y)
	return {"minx":minx, "maxx":maxx, "miny":miny, "maxy":maxy}

func _rand_in_spawn_rect() -> Vector2:
	var m = _spawn_minmax()
	return Vector2(randf_range(m.minx, m.maxx), randf_range(m.miny, m.maxy))

func _clamp_to_spawn_rect(p: Vector2) -> Vector2:
	var m = _spawn_minmax()
	return Vector2(clamp(p.x, m.minx, m.maxx), clamp(p.y, m.miny, m.maxy))

func _on_enemy_spaw_timer_timeout() -> void:
	if _is_game_over: return
	enemy_spawn_counter += 1
	var spawn_wave = enemy_spawn_counter >= next_wave_at
	var is_w_pattern = randf() > 0.5
	var creep_count = 5 if spawn_wave else 1

	var selected_enemy_scene = _pick_enemy_scene()
	var m = _spawn_minmax()

	if spawn_wave:
		enemy_spawn_counter = 0
		next_wave_at = randi_range(10, 15)

		if is_w_pattern:
			for i in range(creep_count):
				var e = selected_enemy_scene.instantiate()
				var x = m.minx + i * 80
				var y = m.miny + ((-1) ** i) * 30
				e.global_position = _clamp_to_spawn_rect(Vector2(x, y))
				enemy_container.add_child(e)
				_wire_enemy(e)
		else:
			var fixed_y = randf_range(m.miny, min(m.miny + 50, m.maxy))
			for i in range(creep_count):
				var e = selected_enemy_scene.instantiate()
				var x = m.minx + i * 100
				e.global_position = _clamp_to_spawn_rect(Vector2(x, fixed_y))
				enemy_container.add_child(e)
				_wire_enemy(e)
	else:
		var e = selected_enemy_scene.instantiate()
		e.global_position = _rand_in_spawn_rect()
		enemy_container.add_child(e)
		_wire_enemy(e)

func _on_creep_laser_shot(location: Vector2) -> void:
	if _is_game_over: return
	var laser := enemy_laser_scene.instantiate()
	laser.global_position = location
	laser.add_to_group("EnemyLaser")
	laser_container.add_child(laser)

func _wire_enemy(e: Node) -> void:
	e.add_to_group("Enemy")
	if e.has_signal("laser_shot") and not e.laser_shot.is_connected(_on_creep_laser_shot):
		e.laser_shot.connect(_on_creep_laser_shot)
	if e.has_signal("died_with_score") and not e.died_with_score.is_connected(_on_enemy_died_with_score):
		e.died_with_score.connect(_on_enemy_died_with_score)

var selected_pickup_scene : PackedScene
func _on_pickups_spaw_timer_timeout() -> void:
	if _is_game_over: return
	var pickups_to_spawn = 1
	selected_pickup_scene = pickups_scenes.pick_random()
	for i in range(pickups_to_spawn):
		var pickup = selected_pickup_scene.instantiate()
		pickup.global_position = _rand_in_spawn_rect()
		pickups_container.add_child(pickup)

# =========================================
#             SCORING FUNCTIONS
# =========================================

func _on_player_killed():
	# FIX: chặn mọi transition/tween/timer khi chết
	_is_game_over = true
	enemyTimer.stop()
	pickupsTimer.stop()
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()
		_bg_tween = null
	# dọn enemy laser đang bay (tránh kẹt wait)
	_force_clear_enemies_gs1()
	await get_tree().create_timer(0.5).timeout
	gos.visible = true

func _on_player_laser_shot(laser_scene, location):
	if _is_game_over: return
	var laser = laser_scene.instantiate()
	laser.global_position = location
	laser.add_to_group("PlayerLaser")
	laser_container.add_child(laser)

func _on_enemy_died_with_score(points: int) -> void:
	if _is_game_over: return
	add_score(points)
	# player có thể đã bị free
	if player == null or !is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
	if player and player.has_method("on_enemy_killed"):
		player.on_enemy_killed()

func add_score(points: int) -> void:
	if _is_game_over: return
	score += points
	emit_signal("score_changed", score)

	# FIX: debounce boss phase
	if not boss_phase_started and score >= 10:
		boss_phase_started = true
		_begin_boss_phase_gs1()
		return

	# FIX: không spawn pet nếu đang boss phase
	if boss_phase_started:
		return

	if score % 50 == 0:
		var available := []
		if player and player.has_method("has_phoenix_unlocked") and not player.has_phoenix_unlocked():
			available.append("phoenix")
		if player and player.has_method("has_dragon_unlocked") and not player.has_dragon_unlocked():
			available.append("dragon")
		if player and player.has_method("has_horse_unlocked") and not player.has_horse_unlocked():
			available.append("horse")

		if not available.is_empty():
			var kind = available.pick_random()
			var scene = _find_pet_scene_by_kind(kind)
			if scene:
				var egg = scene.instantiate()
				egg.global_position = _rand_in_spawn_rect()
				pickups_container.add_child(egg)

# =========================================
#             Transition FUNCTIONS
# =========================================

func transition_to_boss_background() -> void:
	# FIX: lấy node an toàn, thoát nếu thiếu (tránh lỗi Node not found)
	var purple_sprite := get_node_or_null("ParallaxBackground/ParallaxLayerPurple/Purple")
	var blue_sprite   := get_node_or_null("ParallaxBackground/ParallaxLayerBlue/Blue")
	if purple_sprite == null or blue_sprite == null:
		push_warning("Boss BG transition: required layers missing, abort.")
		return
	if _is_game_over or !is_inside_tree():
		return

	# Tạo tween sau khi chắc chắn có node
	if _bg_tween and _bg_tween.is_valid():
		_bg_tween.kill()
	_bg_tween = create_tween()
	if _bg_tween == null:
		return
	_bg_tween.tween_property(blue_sprite, "modulate:a", 1.0, 0.5)
	_bg_tween.tween_property(purple_sprite, "modulate:a", 0.0, 0.5)

func _begin_boss_phase_gs1() -> void:
	if _is_game_over: return
	enemyTimer.stop()
	pickupsTimer.stop()
	transition_to_boss_background()
	await _wait_clear_enemies_gs1()

	# 1) MOMDA rơi xuống (tween), rồi ẩn
	var momda := get_node_or_null("ParallaxBackground/Momda")
	if momda:
		var tw_m := create_tween()
		# rơi xuống 600px trong 1.2s (điều chỉnh tuỳ map)
		tw_m.tween_property(momda, "position:y", momda.position.y + 600.0, 1.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw_m.finished
		momda.visible = false

	# 2) Tắt giới hạn đi lại ở Player
	if player and player.has_method("set_walk_area_enabled"):
		player.set_walk_area_enabled(false)

	# 3) Xoá WalkArea khỏi scene (xem mục B để đảm bảo node được gắn group)
	_remove_walk_area_nodes()

	await _summon_boss_gs1()

func _remove_walk_area_nodes() -> void:
	# Ưu tiên tìm theo group 'walk_area' (ổn định nhất)
	var found := false
	for n in get_tree().get_nodes_in_group("walk_area"):
		if n and n.is_inside_tree():
			n.queue_free()
			found = true
	if found:
		return

	# Fallback: nếu bạn đặt tên node là "WalkArea" mà chưa gắn group
	var wa := get_node_or_null("WalkArea")
	if wa:
		wa.queue_free()
func _wait_clear_enemies_gs1() -> void:
	var start_ms := Time.get_ticks_msec()
	while true:
		if _is_game_over:
			return
		var has_enemy := false
		for n in get_tree().get_nodes_in_group("Enemy"):
			if n.is_inside_tree() and not n.is_queued_for_deletion():
				has_enemy = true
				break

		var has_laser := false
		for l in get_tree().get_nodes_in_group("EnemyLaser"):
			if l.is_inside_tree() and not l.is_queued_for_deletion():
				has_laser = true
				break

		if not has_enemy and not has_laser:
			break

		if Time.get_ticks_msec() - start_ms > 10000:
			_force_clear_enemies_gs1()
			break

		await get_tree().process_frame

func _force_clear_enemies_gs1() -> void:
	for n in enemy_container.get_children():
		if n and n.is_inside_tree():
			n.queue_free()
	for l in laser_container.get_children():
		if l and l.is_inside_tree():
			l.queue_free()

func _summon_boss_gs1() -> void:
	if _is_game_over: return
	var m = _spawn_minmax()
	var center = Vector2((m.minx + m.maxx) * 0.5, (m.miny + m.maxy))
	var from = Vector2(center.x, m.miny - 100.0)
	if boss.has_method("gs1_intro_fly_in"):
		await boss.gs1_intro_fly_in(from, center, 1.6)
	if boss.has_method("activate_patrol"):
		boss.activate_patrol(m.minx, m.maxx)
	boss.visible = true

# =========================================
#               PET FUNCTIONS
# =========================================

func _find_pet_scene_by_kind(kind: String) -> PackedScene:
	for s in pets_scenes:
		if s == null: continue
		var tmp = s.instantiate()
		var ok := (
			(kind == "phoenix" and tmp is Phoenix) or
			(kind == "dragon"  and tmp is Dragon) or
			(kind == "horse"   and tmp is Horse)
		)
		tmp.queue_free()
		if ok:
			return s
	return null

func ask_pick_pet(title_text: String, body_text: String, pause_game := true) -> bool:
	if _is_game_over: return false
	pet_dialog.title = title_text
	pet_dialog.dialog_text = body_text
	pet_dialog.get_ok_button().text = "Activate"
	pet_dialog.get_cancel_button().text = "Skip"

	_pet_decided = false
	_pet_ok = false

	var was_paused := get_tree().paused
	var prev_ui := $UILayer.process_mode

	if pause_game:
		$UILayer.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		get_tree().paused = true
		if pause_overlay:
			pause_overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
			pause_overlay.visible = true
			pause_overlay.modulate.a = 0.0
			var tw_in = create_tween()
			tw_in.tween_property(pause_overlay, "modulate:a", 1.0, 0.12)

	pet_dialog.popup_centered()

	while not _pet_decided:
		await get_tree().process_frame
		if _is_game_over:
			break

	if pause_game:
		if pause_overlay and pause_overlay.visible:
			var tw_out = create_tween()
			tw_out.tween_property(pause_overlay, "modulate:a", 0.0, 0.12)
			await tw_out.finished
			pause_overlay.visible = false
		get_tree().paused = was_paused
		$UILayer.process_mode = prev_ui

	return _pet_ok

func _on_pet_pickup_dialog_canceled() -> void:
	_pet_ok = false
	_pet_decided = true
	get_tree().paused = false

func _on_pet_pickup_dialog_confirmed() -> void:
	_pet_ok = true
	_pet_decided = true
	get_tree().paused = false
