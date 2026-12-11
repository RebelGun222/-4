extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func key(scene, code, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	scene._unhandled_key_input(event)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	key(scene, KEY_ENTER)
	key(scene, KEY_B)
	if not scene.state.get("book_open", false):
		push_error("B at the first hearth must open the Book")
		quit(1)
		return
	key(scene, KEY_ESCAPE)
	key(scene, KEY_B)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not scene.paused or scene.state.book_open or scene.state.name_fate != "found":
		quit(1)
		return
	key(scene, KEY_ESCAPE)
	key(scene, KEY_B)
	key(scene, KEY_1, true)
	if not scene.state.book_open:
		quit(1)
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	key(scene, KEY_2)
	var before = scene.state.release_id
	for tick in 30:
		scene._physics_process(0.016)
	if scene.state.name_fate != "return" or scene.state.release_id != before or scene.state.attacking:
		quit(1)
		return
	print("Name book scene checks passed")
	quit(0)
