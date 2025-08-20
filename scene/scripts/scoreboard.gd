extends Control
@export var show_mode := true
@export var limit := 5

var _list: VBoxContainer

func _ready() -> void:
	_make_ui_if_needed()
	refresh_scores()

func _make_ui_if_needed() -> void:
	if not has_node("Title"):
		var title := Label.new()
		title.name = "Title"
		title.text = "HIGH SCORES"
		title.autowrap_mode = TextServer.AUTOWRAP_WORD
		add_child(title)

	_list = get_node_or_null("List")
	if _list == null:
		_list = VBoxContainer.new()
		_list.name = "List"
		_list.custom_minimum_size = Vector2(260, 0)
		_list.add_theme_constant_override("separation", 6)
		add_child(_list)

	if size == Vector2.ZERO:
		custom_minimum_size = Vector2(280, 180)

func refresh_scores() -> void:
	if _list == null:
		_make_ui_if_needed()

	for c in _list.get_children():
		c.queue_free()

	var rows := Highscore.top_scores()
	if rows.is_empty():
		var none := Label.new()
		none.text = "Not score yet."
		_list.add_child(none)
		return

	var n = min(rows.size(), limit)
	for i in range(n):
		var r = rows[i]
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_BEGIN

		var rank := Label.new()
		rank.text = str(i + 1) + "."
		rank.custom_minimum_size = Vector2(22, 0)

		var sc := Label.new()
		sc.text = str(int(r.get("score", 0)))
		sc.custom_minimum_size = Vector2(80, 0)

		line.add_child(rank)
		line.add_child(sc)

		if show_mode:
			var mode := Label.new()
			mode.text = str(r.get("mode", ""))
			mode.modulate = Color(0.8, 0.8, 0.95)
			line.add_child(mode)

		_list.add_child(line)
