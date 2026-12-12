extends SceneTree
const DT := 1.0/60.0

func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func step(scene, movement := Vector2.ZERO) -> void:
	scene.core.step(DT,movement,Vector2(500,300),false)
	scene.clock+=DT
	scene.refresh()

func run() -> void:
	for evade in [false,true]:
		var scene = load("res://main.tscn").instantiate()
		root.add_child(scene)
		scene.floor_audio_enabled = false
		scene.hit_audio_enabled = false
		scene.set_physics_process(false)
		scene.core.command("start:1A")
		# Start the encounter with an ordinary swing away from the enemies.
		scene.core.step(1.0/60.0,Vector2.ZERO,Vector2(480,600),true)
		scene.refresh()
		var mark := {}
		for tick in range(58):
			var nearest := Vector2.ZERO
			var player: Vector2 = scene.v(scene.state.player)
			var best := INF
			for e in scene.state.enemies:
				if int(e.kind)!=0: continue
				var p: Vector2 = scene.v(e.p)
				if e.get("melee")!=null:
					mark=e.melee
					break
				var dist := p.distance_squared_to(player)
				if dist<best:
					best=dist
					nearest=p
			if not mark.is_empty(): break
			step(scene,player.direction_to(nearest) if best>25.0*25.0 else Vector2.ZERO)
		if mark.is_empty() or scene.state.hp!=100.0: return fail("No melee warning before first damage")
		if not scene.has_method("first_combat_note") or not "дугу" in scene.first_combat_note():
			return fail("First melee windup targeting the player needs a step-out lesson")
		if scene.font.get_string_size(scene.first_combat_note(),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>890.0:
			return fail("A lesson cannot overflow the footer")
		if not scene.state.near_name and not scene.opening_prompt().is_empty():
			return fail("A distant Book label must not compete with combat")
		var points: PackedVector2Array = scene.melee_polygon(mark)
		var origin: Vector2 = scene.v(mark.origin)
		var aim: Vector2 = scene.v(mark.aim)
		if points.size()<12 or points[0]!=origin or absf(points[1].distance_to(origin)-float(mark.radius))>0.01:
			return fail("Shown area does not follow the core's attack")
		var target: Vector2 = scene.v(scene.state.player)
		if not Geometry2D.is_point_in_polygon(target,points):
			return fail("Visible zone should cover the captured player position")
		var args := OS.get_cmdline_user_args()
		if not evade and args.size()>=2 and args[0]=="--capture-melee":
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(args[1])!=OK:
				return fail("Could not capture the melee warning")
		# Follow the original attack only; the ranged enemy is still charging.
		if evade:
			var out := Vector2(-aim.y,aim.x)
			scene.core.command("dash:%f:%f" % [out.x,out.y])
			scene.refresh()
			if not scene.first_combat_note().is_empty():
				return fail("The lesson must clear immediately with the dash")

		for tick in range(ceili(float(mark.remaining)/DT)+1):
			step(scene)
		var expected := 100.0 if evade else 93.0
		if scene.state.hp!=expected:
			return fail("Actual damage mismatch; evade=%s HP=%s" % [evade,scene.state.hp])
		root.remove_child(scene)
		scene.queue_free()
	print("Seed 1A: melee lock; first hit stays inside marked sector; dash clears it.")
	quit(0)
