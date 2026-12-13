extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func event(code: Key, pressed: bool, echo: bool=false) -> void:
	var key := InputEventKey.new()
	key.physical_keycode=code
	key.pressed=pressed
	key.echo=echo
	root.push_input(key,true)

func tap(code: Key) -> void:
	event(code,true)
	event(code,false)

func fresh(scene) -> void:
	scene.core=ClassDB.instantiate("WatchCore")
	scene.refresh()
	scene.core.command("start:1A")
	scene.refresh()

func tick(scene, frames: int) -> void:
	for i in frames: scene._physics_process(0.05)

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	scene.save_path=""
	scene.audio_preferences_path=""
	scene.display_preferences_path=""
	root.add_child(scene)
	scene.set_physics_process(false)
	fresh(scene)
	tap(KEY_J)
	tick(scene,1)
	if not scene.state.attacking or scene.state.hearth_shelter!=null or scene.v(scene.state.attack_aim).dot(Vector2.RIGHT)<0.999:
		return fail("A fast J tap must attack to the right before the first step")
	fresh(scene)
	scene.core.step(0.01,Vector2(-1,-1),Vector2(700,400),false)
	scene.refresh()
	tap(KEY_J)
	tick(scene,1)
	var expected := Vector2(-1,-1).normalized()
	if not scene.state.attacking or scene.v(scene.state.attack_aim).dot(expected)<0.999:
		return fail("J must use the previous diagonal step, not the mouse")
	fresh(scene)
	event(KEY_J,true)
	tick(scene,24)
	if int(scene.state.release_id)<2: return fail("A deliberate J hold must repeat using the regular cooldown")
	event(KEY_J,false)
	tick(scene,16)
	var stopped := int(scene.state.release_id)
	tick(scene,16)
	if int(scene.state.release_id)!=stopped: return fail("Releasing J must stop starting new attacks")
	for modal: Key in [KEY_ESCAPE,KEY_TAB,KEY_B,KEY_F1]:
		fresh(scene)
		event(KEY_J,true)
		tap(modal)
		event(KEY_J,true,true)
		tap(KEY_ESCAPE)
		if scene.paused: tap(KEY_ESCAPE)
		tick(scene,2)
		if scene.state.attacking or scene.state.hearth_shelter==null:
			return fail("A buffered or held J must not pass through modal %d" % modal)
		event(KEY_J,false)
		tap(KEY_J)
		tick(scene,1)
		if not scene.state.attacking: return fail("A fresh J press must work after closing %d" % modal)
	fresh(scene)
	event(KEY_J,true)
	scene._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if scene.paused: tap(KEY_ESCAPE)
	tick(scene,1)
	if scene.state.attacking: return fail("Focus loss must clear the keyboard attack latch")
	event(KEY_J,false)
	fresh(scene)
	tap(KEY_J)
	scene.fire_pending=true
	var from: Vector2=scene.v(scene.state.player)
	var mouse: Vector2=scene.get_local_mouse_position()
	tick(scene,1)
	# Mouse priority is meaningful only when the pointer is not exactly on the hero.
	if from.distance_to(mouse)>2.0 and scene.v(scene.state.attack_aim).dot(from.direction_to(mouse))<0.999:
		return fail("Simultaneous keyboard and mouse inputs must use the one mouse aim")
	tick(scene,16)
	if int(scene.state.release_id)!=1: return fail("Simultaneous inputs must not cause a second attack")
	print("KEYBOARD_COMBAT_OK: tap, previous diagonal, hold/release, modal/focus isolation and mouse priority")
	scene.queue_free()
	await process_frame
	quit(0)
