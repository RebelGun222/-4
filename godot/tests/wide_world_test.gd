extends SceneTree

func _initialize() -> void:
	call_deferred("run")
	create_timer(10.0).timeout.connect(func(): quit(1))

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)

func outside_pixels(img: Image, where: int, from_y: int, until_y: int) -> int:
	var illuminated := 0
	for x in range(where-22,where+22,2):
		for y in range(from_y,until_y,3):
			var p := img.get_pixel(x,y)
			if maxf(p.r,maxf(p.g,p.b))>0.028: illuminated+=1
	return illuminated

func click(scene, point: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=scene.get_global_transform_with_canvas()*point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		scene._input(event)

func frame() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func save_frame(img: Image, file: String) -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): img.save_png(str(args[0]).path_join(file+".png"))

func run() -> void:
	if DisplayServer.get_name()=="headless":
		fail("Wide-world verification must read actual rendered pixels")
		return
	var scene=load("res://main.tscn").instantiate()
	scene.save_path="user://qa-wide-%d.cfg"%OS.get_process_id()
	scene.display_preferences_path="user://qa-wide-display-%d.cfg"%OS.get_process_id()
	root.add_child(scene)
	scene.floor_audio_enabled=false
	scene.set_physics_process(false)
	var args := OS.get_cmdline_user_args()
	var dimensions := str(args[1] if args.size()>=2 else "1920x1080").split("x")
	var requested := Vector2i(int(dimensions[0]),int(dimensions[1]))
	var title := await frame()
	if root.size!=requested:
		fail("Expected an actual %s window, got %s"%[requested,root.size]); return
	if title.get_size()!=root.size:
		fail("Empty sidebars leave only %s rendered pixels in a %s window"%[title.get_size(),root.size]); return
	var total_margin := float(root.size.x)-float(root.size.y)*960.0/704.0
	var inset := roundi(total_margin*0.21)
	var probes := [inset,root.size.x-inset]
	var top := roundi(float(root.size.y)*0.09)
	var bottom := roundi(float(root.size.y)*0.935)
	var lit_limit := roundi(float(root.size.y)*2.12)
	if outside_pixels(title,probes[0],top,bottom)<lit_limit or outside_pixels(title,probes[1],top,bottom)<lit_limit:
		fail("The big screen still shows empty sidebars around the title scene"); return
	save_frame(title,"wide-title")
	var offset: float=scene.position.x
	if absf(offset-(float(requested.x)*704.0/float(requested.y)-960.0)/2.0)>1.0:
		fail("The fixed menu anchor must remain centered"); return
	click(scene,Vector2(-60,450))
	if scene.state.mode!="hub": fail("Left scenery must not open a run"); return
	click(scene,scene.menu_action_rect().get_center())
	if scene.state.mode!="run" or scene.fire_pending:
		fail("Centered Start must accept pointer controls without attacking"); return
	var board := await frame()
	save_frame(board,"wide-first-room")
	for outer in probes:
		if outside_pixels(board,outer,top,bottom)<lit_limit:
			fail("Wide first room did not render scenery to both edges"); return
	var unchanged: String=scene.core.snapshot()
	for scene_x in [-offset*0.55,960.0+offset*0.55]:
		click(scene,Vector2(scene_x,330))
		if not scene.fire_pending or scene.state.get("attacking") or scene.core.snapshot()!=unchanged:
			fail("New playable edges must receive attacks"); return
		scene.fire_pending=false
	var cam:Transform2D=scene.world_camera()
	var visible:Rect2=cam.affine_inverse()*scene.screen_rect()
	if not scene.RoomView.BOUNDS.grow(0.1).encloses(visible):
		fail("Camera leaked scenery outside the floor"); return
	click(scene,cam*scene.HEARTH_LABEL.get_center())
	if not scene.state.get("book_open") or scene.fire_pending:
		fail("A centered marker must still open the Book without attacking"); return
	var modal := await frame()
	save_frame(modal,"wide-book")
	for outer in probes:
		var line := roundi(float(root.size.y)*0.55)
		var a: Color=board.get_pixel(outer,line)
		var b: Color=modal.get_pixel(outer,line)
		if b.get_luminance()>=a.get_luminance():
			fail("Book must also shade side scenery"); return
	click(scene,Vector2(-offset*0.55,450))
	if not scene.state.get("book_open"): fail("Clicking the gutter moved the Book"); return
	root.size=Vector2i(799,585)
	await create_timer(0.25).timeout
	var narrow := await frame()
	if absf(scene.position.x)>1.0 or narrow.get_width()<790 or narrow.get_height()<580:
		fail("Shrinking the window must restore stock framing without clipping"); return
	save_frame(narrow,"compact-book")
	click(scene,scene.BOOK_RETURN.get_center())
	if scene.state.get("book_open") or scene.state.get("name_fate")!="return":
		fail("The Book must accept the intended click after resize"); return
	root.size=requested
	await create_timer(0.25).timeout
	var initial: Dictionary=scene.state.duplicate(true)
	for floor_number in [2,3]:
		scene.state.floor=floor_number
		scene.queue_redraw()
		var next := await frame()
		for outer in probes:
			if outside_pixels(next,outer,top,bottom)<lit_limit:
				fail("Lower floor has an empty gutter"); return
		save_frame(next,"wide-lower-%d"%floor_number)
	scene.state=initial
	scene.queue_free()
	await process_frame
	print("WIDE_WORLD_OK: native %s image, centered actions, edge attacks, three floors, modal dimming and compact resize"%requested)
	quit(0)
