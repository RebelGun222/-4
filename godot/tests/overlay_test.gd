extends "res://tests/full_run_test.gd"

func fail(reason:String)->void:
	push_error(reason)
	quit(1)

func screen(scene,title:String)->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless": return
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(title+".png"))

func run()->void:
	var scene=load("res://main.tscn").instantiate()
	scene.save_path="user://overlay-%d.cfg"%Time.get_ticks_usec()
	scene.display_preferences_path=scene.save_path+".display"
	root.add_child(scene)
	scene.set_physics_process(false)
	key(scene,KEY_L)
	if scene.rites.modal!="home": return fail("Cannot open home from the title")
	await screen(scene,"home")
	key(scene,KEY_ESCAPE)
	scene.core.command("start:1A")
	scene.refresh()
	await screen(scene,"opening")
	var before:String=scene.core.snapshot()
	click(scene,scene.overlay.inventory_rect(scene.screen_rect()).get_center())
	if scene.rites.modal!="book" or scene.fire_pending: return fail("Inventory click leaked into attacks")
	key(scene,KEY_SPACE)
	key(scene,KEY_X)
	scene._physics_process(DT)
	if scene.core.snapshot()!=before: return fail("Inventory must freeze movement, dash and lamp")
	await screen(scene,"inventory")
	key(scene,KEY_I)
	if scene.rites.modal!="": return fail("I did not close inventory")
	key(scene,KEY_I)
	if scene.rites.modal!="book": return fail("I did not open inventory")
	key(scene,KEY_ESCAPE)
	var hero=scene.state.player
	scene.state.player={"x":905.0,"y":129.0}
	var right:Rect2=scene.minimap_panel()
	if not scene.overlay.busy(scene,right): return fail("Map did not yield to the player")
	click(scene,right.get_center())
	if scene.floor_chart_open or not scene.fire_pending: return fail("Hidden map stole attack")
	scene.fire_pending=false
	await screen(scene,"right")
	scene.state.player={"x":58.0,"y":147.0}
	await screen(scene,"left")
	scene.state.player=hero
	scene.refresh()
	key(scene,KEY_TAB)
	if not scene.floor_chart_open: return fail("Tab must still work")
	await screen(scene,"map")
	key(scene,KEY_TAB)
	var event:=InputEventMouseButton.new()
	event.position=scene.get_global_transform_with_canvas()*(scene.screen_rect().position+Vector2(4,277))
	event.button_index=MOUSE_BUTTON_RIGHT
	event.pressed=true
	scene._input(event)
	scene._physics_process(DT)
	if scene.state.rites.charge!=0 or scene.state.hearth_shelter!=null:
		return fail("Right click at the extreme left must trigger the lantern")
	for i in 6: scene._physics_process(DT)
	await screen(scene,"lamp")
	if DisplayServer.get_name()!="headless":
		for size in [Vector2i(1024,768),Vector2i(1680,720),Vector2i(1280,720)]:
			root.size=size
			await create_timer(0.18).timeout
			var camera:Transform2D=scene.world_camera()
			var visible:Rect2=camera.affine_inverse()*scene.screen_rect()
			if not scene.RoomView.BOUNDS.grow(0.01).encloses(visible):
				return fail("Outside world visible at %s"%size)
			await screen(scene,"aspect-%d"%size.x)
	scene.floor_ambience.sync(0)
	await create_timer(0.08).timeout
	scene.queue_free()
	await process_frame
	print("OVERLAY_OK inventory freeze, map fallback, edge cast, responsive camera")
	quit(0)
