extends Node2D

const Art = preload("res://art.gd")
const FloorTiles = preload("res://floor_tiles.gd")
const Updater = preload("res://updater.gd")
const Sound = preload("res://sound.gd")
const CURSOR_ATLAS = preload("res://assets/cursor_states.svg")
const GOLD := Color("#d9ad64")
const PALE := Color("#e8dac0")
const RED := Color("#b9474b")
const GREEN := Color("#7db79a")
const INK := Color("#13181d")
const WEAPONS = ["axe","staff","bow"]
const WEAPON_LABELS = ["Топор","Посох","Арбалет"]

var core
var state: Dictionary = {}
var font := ThemeDB.fallback_font
var last_bank := -1
var last_rank := -1
var save_path := "user://watch.cfg"
var clock: float = 0.0
var mode_started: float = 0.0
var hero_action: String = ""
var hero_started: float = 0.0
var hero_duration: float = 0.0
var hero_moving: bool = false
var enemy_actions: Dictionary = {}
var corpses: Array = []
var effects: Array = []
var broken: Array = []
var damage_numbers: Array = []
var hit_sparks: Array = []
var smoke_ticks: int = -1
var debug_hitboxes: bool = false
var floor_tiles := FloorTiles.new()
var updater := Updater.new()
var sound := Sound.new()
const SKIP_RECT := Rect2(620,389,162,36)
var cursor_frames: Array[Texture2D] = []
var cursor_index: int = -2
var fire_pressed: bool = false
var hitstop: float = 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not Art.validate():
		get_tree().quit(1)
		return
	if not ClassDB.class_exists("WatchCore"):
		push_error("WatchCore GDExtension missing. Build Rust library first.")
		get_tree().quit(1)
		return
	floor_tiles.build()
	core = ClassDB.instantiate("WatchCore")
	add_child(updater)
	add_child(sound)
	if "--smoke-test" in OS.get_cmdline_user_args():
		smoke_ticks = 0
		core.command("start")
	else:
		var image: Image = CURSOR_ATLAS.get_image()
		for i in range(5):
			var cell := image.get_region(Rect2i(i*128,0,128,128))
			cell.resize(32,32,Image.INTERPOLATE_LANCZOS)
			cursor_frames.append(ImageTexture.create_from_image(cell))
		var cfg := ConfigFile.new()
		if cfg.load(save_path) == OK:
			core.restore(int(cfg.get_value("meta", "bank", 0)), int(cfg.get_value("meta", "rank", 0)))
	refresh()
	if smoke_ticks<0:
		updater.acknowledge_startup()
		updater.check()

func refresh() -> void:
	var parsed = JSON.parse_string(core.snapshot())
	if not parsed is Dictionary:
		return
	var previous: Dictionary = state
	state = parsed
	update_visuals(previous)
	if smoke_ticks < 0 and (int(state.bank) != last_bank or int(state.rank) != last_rank):
		last_bank = int(state.bank)
		last_rank = int(state.rank)
		var cfg := ConfigFile.new()
		cfg.set_value("meta","bank",last_bank)
		cfg.set_value("meta","rank",last_rank)
		cfg.save(save_path)
	queue_redraw()

func read_movement() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if state.get("mode")=="hub" and updater.can_skip and SKIP_RECT.has_point(get_global_mouse_position()):
			updater.skip()
			get_viewport().set_input_as_handled()
			return
		fire_pressed = state.get("mode")=="run"

func _process(_delta: float) -> void:
	if updater.busy: queue_redraw()
	if cursor_frames.is_empty(): return
	var next := -1
	if state.get("mode")=="run":
		next=0
		var mouse := get_global_mouse_position()
		for e in state.enemies:
			if mouse.distance_to(v(e.p)+Vector2(0,-12)) < (35.0 if int(e.kind)>=2 else 23.0):
				next=1
				break
		for item in state.pickups:
			if int(item.kind)==1 and mouse.distance_to(v(item.p))<25.0:
				next=3
		var room: Dictionary = room_data()
		if int(room.get("kind",-1))==2 and mouse.distance_to(Vector2(480,260))<42.0: next=3
		if float(state.reload)>0.0: next=4
		elif state.attacking and absf(float(state.attack_phase)-float(state.weapon.release_phase))<0.10: next=2
	if next!=cursor_index:
		cursor_index=next
		if next<0:
			Input.set_custom_mouse_cursor(null)
		else:
			Input.set_custom_mouse_cursor(cursor_frames[next],Input.CURSOR_ARROW,Vector2(16,16))

func _physics_process(delta: float) -> void:
	if core == null:
		return
	if hitstop>0.0 and smoke_ticks<0:
		hitstop=maxf(0.0,hitstop-delta)
		return
	clock += delta
	effects = effects.filter(func(item): return clock-float(item.started)<float(item.duration))
	corpses = corpses.filter(func(item): return clock-float(item.started)<float(item.duration))
	damage_numbers = damage_numbers.filter(func(item): return clock-float(item.started)<0.72)
	hit_sparks = hit_sparks.filter(func(item): return clock-float(item.started)<0.22)
	if smoke_ticks >= 0:
		core.step(delta,Vector2.RIGHT,Vector2(700,300),true)
		refresh()
		smoke_ticks += 1
		if smoke_ticks >= 12:
			get_tree().quit(0 if state.get("mode") == "run" and state.get("enemies", []).size() > 0 else 1)
		return
	var movement := read_movement()
	core.step(delta,movement,get_global_mouse_position(),fire_pressed or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	fire_pressed=false
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if core == null or not event is InputEventKey or not event.pressed or event.echo:
		return
	var action := ""
	match event.physical_keycode:
		KEY_ENTER:
			if updater.busy: return
			action = "start" if state.get("mode") == "hub" else "hub"
		KEY_R: action = "reload"
		KEY_SPACE:
			var movement := read_movement()
			action = "dash:%f:%f" % [movement.x,movement.y]
		KEY_Q: action = "active"
		KEY_E: action = "interact"
		KEY_F2: debug_hitboxes = not debug_hitboxes
		KEY_ESCAPE:
			if updater.busy:
				updater.skip()
			else:
				get_tree().quit()
	if action != "":
		core.command(action)
		refresh()

func v(obj: Dictionary) -> Vector2:
	return Vector2(float(obj.x),float(obj.y))

func txt(value: String, p: Vector2, size: int = 18, color: Color = PALE) -> void:
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func bar(p: Vector2, w: float, ratio: float, color: Color, h: float = 8.0) -> void:
	draw_rect(Rect2(p-Vector2(2,2),Vector2(w+4,h+4)),Color("#110e18"))
	draw_rect(Rect2(p,Vector2(w,h)),Color("#342a2b"))
	draw_rect(Rect2(p,Vector2(w*clampf(ratio,0,1),h)),color)

func enemy_sheet(e: Dictionary, floor_number: int) -> String:
	match int(e.kind):
		0: return ["scarecrow","skeleton","wolf"][clampi(floor_number-1,0,2)]
		1: return "spirit"
		2: return "lieutenant"
		_: return "temnogob"

func enemy_size(sheet: String) -> Vector2:
	match sheet:
		"lieutenant": return Vector2(142,105)
		"temnogob": return Vector2(180,125)
		"wolf": return Vector2(90,71)
		_: return Vector2(82,65)

func add_fx(clip: String, p: Vector2, size: Vector2, duration: float, angle: float = 0.0, flip: bool = false) -> void:
	effects.append({"clip":clip,"p":p,"size":size,"duration":duration,"started":clock,"angle":angle,"flip":flip})

func start_hero(clip: String, duration: float) -> void:
	hero_action = clip
	hero_started = clock
	hero_duration = duration

func update_visuals(previous: Dictionary) -> void:
	if previous.is_empty() or previous.get("mode") != state.get("mode"):
		mode_started = clock
		sound.set_running(state.get("mode")=="run")
		hero_action = ""
		hero_moving = false
		enemy_actions.clear()
		corpses.clear()
		effects.clear()
		broken.clear()
		damage_numbers.clear()
		hit_sparks.clear()
		return
	if state.mode != "run":
		return
	if previous.floor != state.floor or previous.room != state.room:
		hero_action = ""
		hero_moving = false
		enemy_actions.clear()
		corpses.clear()
		effects.clear()
		broken.clear()
		damage_numbers.clear()
		hit_sparks.clear()
		return
	var p := v(state.player)
	hero_moving = p.distance_to(v(previous.player)) > 0.2
	if int(state.release_id)!=int(previous.release_id):
		var weapon_kind := int(state.weapon.kind)
		sound.play_sound("heavy" if weapon_kind==0 and int(state.strike_combo)==3 else str(WEAPONS[weapon_kind]))
		if weapon_kind==1:
			add_fx("rune",v(state.strike_origin)+Vector2(0,10),Vector2(90,52),0.30)
		elif int(state.weapon.kind)==0:
			var dir := v(state.strike_aim)
			var stage := int(state.strike_combo)
			var reach := float(state.strike_range)
			add_fx("slash",v(state.strike_origin)+dir*reach*0.52,Vector2(reach*(1.65 if stage!=3 else 1.8),reach*0.94),0.25 if stage!=3 else 0.31,dir.angle(),stage==2)
			if not state.hits.is_empty():
				hitstop=0.055 if stage==3 else 0.025
				if stage==3:
					add_fx("impact",v(state.strike_origin)+dir*reach*0.68,Vector2(95,55),0.25)
	if float(state.dash)>float(previous.dash)+0.02:
		start_hero("dash",0.26)
		sound.play_sound("dash")
		add_fx("dash",v(previous.player),Vector2(115,66),0.35,v(state.dash_aim).angle())
	if float(state.hp)<float(previous.hp)-0.01:
		start_hero("hurt",0.27)
		sound.play_sound("hit")
		add_fx("impact",p,Vector2(68,39),0.22)
	if int(state.active)<int(previous.active):
		add_fx("heal",p,Vector2(112,64),0.65)
	if int(state.passive)>int(previous.passive) or state.weapon != previous.weapon:
		add_fx("pickup",p,Vector2(100,57),0.55)
		sound.play_sound("pickup")

	if float(state.time)>float(previous.time):
		if not state.hits.is_empty(): sound.play_sound("hit")
		for hit in state.hits:
			var hp := v(hit.p)
			damage_numbers.append({"p":hp,"damage":float(hit.damage),"started":clock,"killed":bool(hit.killed)})
			hit_sparks.append({"p":hp,"started":clock})
	var old_enemies: Dictionary = {}
	for e in previous.enemies:
		old_enemies[int(e.id)] = e
	var live: Dictionary = {}
	for e in state.enemies:
		var id: int = int(e.id)
		live[id] = true
		var ep := v(e.p)
		var sheet := enemy_sheet(e,int(state.floor))
		var old: Dictionary = old_enemies.get(id,{})
		if not old.is_empty():
			if float(e.windup)>0.0 and float(old.windup)<=0.0:
				sound.play_sound("warning")
			if int(e.attack_id)!=int(old.attack_id):
				var clip: String = enemy_attack_clip(sheet,int(e.pattern))
				enemy_actions[id] = {"clip":clip,"started":clock-0.18,"duration":0.36}
				sound.play_sound("enemy")
			if float(e.hp)<float(old.hp)-0.01:
				enemy_actions[id] = {"clip":"hurt","started":clock,"duration":0.22}
				add_fx("impact",ep,Vector2(80,46),0.24)
			if not enemy_actions.has(id):
				enemy_actions[id] = {"clip":"","started":clock,"duration":0.0}
			var current: Dictionary = enemy_actions[id]
			current["moving"] = ep.distance_to(v(old.p))>0.15
			enemy_actions[id] = current
	for id in old_enemies:
		if not live.has(id):
			var e: Dictionary = old_enemies[id]
			var sheet := enemy_sheet(e,int(state.floor))
			var ep := v(e.p)
			corpses.append({"sheet":sheet,"p":ep,"started":clock,"duration":1.1 if int(e.kind)>=2 else 0.72,"flip":ep.x>p.x})
			enemy_actions.erase(id)
			add_fx("impact",ep,Vector2(75,43),0.25)
	var live_crates: Dictionary = {}
	for c in state.crates:
		live_crates[v(c.p)] = true
	for c in previous.crates:
		var cp := v(c.p)
		if not live_crates.has(cp):
			broken.append(cp)
			add_fx("explosion",cp,Vector2(78,45),0.45)

func prop(name: String, p: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	Art.still(self,"environment",name,p,size,tint)

func icon(name: String, p: Vector2, size: float = 34.0, tint: Color = Color.WHITE) -> void:
	Art.still(self,"ui",name,p,Vector2(size,size),tint)

func draw_floor() -> void:
	var floor_number: int = clampi(int(state.get("floor",1)),1,3)
	floor_tiles.paint(self,floor_number-1,str(state.get("seed_text","")),int(state.get("room",0)))
	# Flat floor detail is always under actors.
	draw_rect(Rect2(38,108,884,450),Color(0.07,0.05,0.11,0.10))
	prop("skull",Vector2(870,497),Vector2(36,36))
	prop("foliage" if floor_number==1 else "mushrooms",Vector2(99,179),Vector2(36,36))

func room_data() -> Dictionary:
	return state.map[int(state.room)] if state.get("mode")=="run" and not state.map.is_empty() else {}

func wall_tint() -> Color:
	return [Color("#bbb4a7"),Color("#c2a8ab"),Color("#a99ab9")][clampi(int(state.get("floor",1))-1,0,2)]

func draw_wall(direction: int) -> void:
	var room := room_data()
	var exists: bool = not room.is_empty() and int(room.doors[direction])>=0
	var locked: bool = exists and bool(state.map[int(room.doors[direction])].locked)
	var open: bool = exists and bool(room.cleared)
	var column: int = Art.door_column(open,locked,exists)
	var tint: Color = wall_tint()
	if direction==0 or direction==2:
		var y: float = 105.0 if direction==0 else 577.0
		var cell_width: float = 884.0/9.0
		var wall_height: float = 73.0 if direction==0 else 68.0
		for i in range(9):
			var center := Vector2(38+(float(i)+0.5)*cell_width,y)
			if i==4 and exists:
				# Replace the central wall segment, never draw a door over a solid wall.
				var door_y: float = 112.0 if direction==0 else 570.0
				Art.doorway(self,direction,column,Vector2(480,door_y),Vector2(cell_width+8.0,104.0),tint)
			else:
				Art.doorway(self,direction,3,center,Vector2(cell_width+1.0,wall_height),tint)
	else:
		var x: float = 38.0 if direction==3 else 922.0
		for i in range(5):
			var center := Vector2(x,153.0+float(i)*90.0)
			if i==2 and exists:
				var door_x: float = 53.0 if direction==3 else 907.0
				Art.doorway(self,direction,column,Vector2(door_x,333),Vector2(88,111),tint)
			else:
				Art.doorway(self,direction,3,center,Vector2(60,91),tint)

func prop_at_feet(name: String, feet: Vector2, limit: Vector2, tint: Color = Color.WHITE) -> void:
	var size: Vector2 = Art.prop_size(name,limit)
	prop(name,feet+Vector2(0,-size.y*0.5),size,tint)

func world_props() -> Array:
	var result: Array = [
		{"y":210.0,"type":"prop","name":"pot","p":Vector2(112,210),"size":Vector2(47,55)},
		{"y":502.0,"type":"prop","name":"candles","p":Vector2(115,502),"size":Vector2(49,58)}
	]
	var room := room_data()
	if room.is_empty(): return result
	var rng := RandomNumberGenerator.new()
	rng.seed=FloorTiles.room_seed(str(state.seed_text),int(state.floor),int(state.room))
	for i in range(4):
		var side := 1.0 if i%2==0 else -1.0
		var p := Vector2(480.0+side*rng.randf_range(250.0,365.0),rng.randf_range(170.0,480.0))
		var names := ["debris","skull","mushrooms","foliage","pot"]
		result.append({"y":p.y,"type":"prop","name":names[rng.randi_range(0,names.size()-1)],"p":p,"size":Vector2(36,36)})
	match int(room.kind):
		1: result.append({"y":224.0,"type":"prop","name":"chest","p":Vector2(480,224),"size":Vector2(95,94)})
		2:
			result.append({"y":257.0,"type":"prop","name":"rune_totem","p":Vector2(424,257),"size":Vector2(66,95)})
			result.append({"y":260.0,"type":"merchant","p":Vector2(480,260)})
		3:
			if room.cleared: result.append({"y":215.0,"type":"prop","name":"stairs","p":Vector2(480,215),"size":Vector2(110,92)})
	return result

func draw_exits() -> void:
	var room := room_data()
	if room.is_empty(): return
	var centers := [Vector2(480,177),Vector2(854,333),Vector2(480,504),Vector2(106,333)]
	for d in range(4):
		var next: int = int(room.doors[d])
		if next < 0: continue
		var target: Dictionary = state.map[next]
		var p: Vector2 = centers[d]
		if target.locked: icon("key",p,25)
		elif int(target.kind)==3: icon("boss",p,26)
		elif int(target.kind)==2: icon("merchant",p,26)
		elif int(target.kind)==1: icon("chest",p,26)
	if int(room.kind)==2:
		txt("Кузнец",Vector2(447,174),17,GOLD)
		var label: String = "Улучшено" if room.upgraded else "E · %d осколков" % int(state.merchant_cost)
		txt(label,Vector2(425,293),16,PALE)
	elif int(room.kind)==3 and room.cleared:
		txt("Следующий этаж" if int(state.floor)<3 else "Победа",Vector2(415,270),17,GOLD)

func draw_pickup(item: Dictionary) -> void:
	var p := v(item.p)
	var kind: int = int(item.kind)
	var names := ["shard","axe","amulet","brew","key"]
	var bob: float = sin(clock*4.0+p.x*0.02)*3.0
	draw_ellipse_shadow(p,12.0)
	if kind==1:
		var colors := [PALE,GREEN,Color("#c787ff")]
		var tint: Color = colors[clampi(int(item.weapon.tier)-1,0,2)]
		draw_circle(p+Vector2(0,5),18.0,Color(tint.r,tint.g,tint.b,0.13))
		Art.weapon_sprite(self,int(item.weapon.kind),p+Vector2(0,-11+bob),49.0)
	else:
		icon(names[kind],p+Vector2(0,-7+bob),28)

func draw_pickup_label(item: Dictionary) -> void:
	var p := v(item.p)
	var kind: int = int(item.kind)
	if kind==1 and p.distance_to(v(state.player))<82.0:
		var colors := [PALE,GREEN,Color("#c787ff")]
		var tint: Color = colors[clampi(int(item.weapon.tier)-1,0,2)]
		draw_rect(Rect2(p+Vector2(-105,-83),Vector2(210,47)),Color(0.08,0.05,0.12,0.92))
		txt("%s · T%d" % [item.weapon.name,int(item.weapon.tier)],p+Vector2(-99,-63),14,tint)
		txt("E · %.1f урон / %.2f с" % [float(item.weapon.damage),float(item.weapon.cooldown)],p+Vector2(-99,-44),13,PALE)
	elif kind==0 and int(item.amount)>1:
		txt(str(int(item.amount)),p+Vector2(8,12),12,GOLD)

func draw_hero(p: Vector2) -> void:
	var clip: String = "walk" if hero_moving else "idle"
	var frame: int = Art.loop_frame("hero_native",clip,clock,10.0 if hero_moving else 5.0)
	var direction: Vector2 = v(state.attack_aim) if state.attacking else v(state.aim)
	if hero_action=="dash" and clock-hero_started<hero_duration and not state.attacking:
		direction=v(state.dash_aim)
	if hero_action=="hurt" and clock-hero_started<hero_duration:
		clip="hurt"
		frame=0
	elif hero_action=="dash" and clock-hero_started<hero_duration:
		clip="walk"
		frame=2
	var flip: bool = direction.x<0.0
	var tint: Color = Color.WHITE
	if float(state.invuln)>0.0 and int(clock*24.0)%2==0:
		tint = Color(1.0,0.75,0.76,0.82)
	if float(state.boost)>0.0:
		draw_circle(p+Vector2(0,9),23,Color(0.2,0.9,0.65,0.16))
	draw_ellipse_shadow(p,20.0)
	if state.attacking and int(state.weapon.kind)==0:
		var stage := int(state.combo)
		var phase := float(state.attack_phase)
		var release: float = float([0.5,0.44,0.48][clampi(stage-1,0,2)])
		# Preserve the original eight painted frames; anchor contact to the Rust release.
		var contact := 0.625 if stage==3 else 0.5
		var progress := lerpf(0.0,contact,phase/release) if phase<release else lerpf(contact,0.999,(phase-release)/(1.0-release))
		var sheet := "hero" if stage==1 else "axe_combo"
		var attack_clip := "axe" if stage==1 else ("reverse" if stage==2 else "crush")
		var attack_frame := Art.progress_frame(sheet,attack_clip,progress)
		Art.anim(self,sheet,attack_clip,attack_frame,p+Vector2(0,-11),Vector2(101,76),flip,tint)
		return
	var shift: Vector2 = Vector2.ZERO
	if state.attacking:
		var phase: float = float(state.attack_phase)
		shift=direction*(sin(phase*PI)*4.0)
	Art.anim(self,"hero_native",clip,frame,p+Vector2(0,-25)+shift,Vector2(82,82),flip,tint)
	draw_held_weapon(p,direction,tint)

func draw_held_weapon(p: Vector2, direction: Vector2, tint: Color) -> void:
	var w: Dictionary = state.weapon
	var kind: int = int(w.kind)
	var angle: float = direction.angle()
	var arm: float = 17.0
	var size: float = 43.0
	if state.attacking:
		var phase: float = float(state.attack_phase)
		if kind==0:
			var half: float = float(w.arc_half)
			angle+=lerpf(-half,half,clampf((phase-0.18)/0.64,0.0,1.0))
			arm=float(w.range)*0.63
			size=float(w.range)*0.65
		else:
			arm=21.0 if phase<float(w.release_phase) else 17.0
			size=50.0
	var center: Vector2 = p+Vector2.from_angle(angle)*arm+Vector2(0,-8)
	# The hand-held asset is separate, so it actually rotates with the mouse.
	Art.weapon_sprite(self,kind,center,size,angle+[1.0,1.0,0.6][kind],tint)

func draw_melee_sector() -> void:
	if int(state.weapon.kind)!=0 or float(state.swing)<=0.0: return
	var origin := v(state.strike_origin)
	var angle: float = v(state.strike_aim).angle()
	var radius: float = float(state.strike_range)
	var half: float = float(state.strike_half)
	var fade: float = clampf(float(state.swing)/0.13,0.0,1.0)
	var polygon := PackedVector2Array([origin])
	for i in range(41):
		polygon.append(origin+Vector2.from_angle(angle-half+2.0*half*float(i)/40.0)*radius)
	# Same center, reach and half-angle as Rust's in_attack_sector().
	draw_colored_polygon(polygon,Color(1.0,0.56,0.19,0.12*fade))
	for i in range(4):
		draw_arc(origin,radius-float(i)*2.1,angle-half,angle+half,40,Color(1.0,0.72+float(i)*0.05,0.35,fade*(1.0-float(i)*0.19)),2.0+float(i)*0.4,true)
	if debug_hitboxes:
		draw_line(origin,origin+Vector2.from_angle(angle-half)*radius,Color(0.3,1,0.5),1.5,true)
		draw_line(origin,origin+Vector2.from_angle(angle+half)*radius,Color(0.3,1,0.5),1.5,true)

func draw_ellipse_shadow(p: Vector2, radius: float) -> void:
	draw_set_transform(p+Vector2(0,10),0.0,Vector2(1.0,0.40))
	draw_circle(Vector2.ZERO,radius,Color(0.02,0.01,0.04,0.40))
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func enemy_attack_clip(sheet: String, pattern: int) -> String:
	if sheet=="temnogob": return "slam" if pattern==4 else "cast"
	return "attack"

func projectile_warning_end(p: Vector2, direction: Vector2) -> Vector2:
	# Same lifetime, speed and walls as the projectile simulation; do not skew the ray.
	var distance := 645.0
	if direction.x>0.0001: distance=minf(distance,(925.0-p.x)/direction.x)
	elif direction.x< -0.0001: distance=minf(distance,(35.0-p.x)/direction.x)
	if direction.y>0.0001: distance=minf(distance,(565.0-p.y)/direction.y)
	elif direction.y< -0.0001: distance=minf(distance,(105.0-p.y)/direction.y)
	return p+direction*maxf(0.0,distance)

func draw_telegraph(e: Dictionary) -> void:
	var remaining := float(e.windup)
	if remaining<=0.0: return
	var ratio := clampf(1.0-remaining/maxf(0.01,float(e.windup_total)),0.0,1.0)
	var p := v(e.p)
	var direction := v(e.attack_dir)
	var angle := direction.angle()
	var fill := Color(0.84,0.15,0.08,0.13+ratio*0.22)
	var edge := Color(1.0,0.43,0.22,0.64+ratio*0.30)
	match int(e.pattern):
		0:
			var sector := PackedVector2Array([p])
			for i in range(25):
				sector.append(p+Vector2.from_angle(angle-0.92+1.84*float(i)/24.0)*48.0)
			draw_colored_polygon(sector,fill)
			draw_arc(p,48.0,angle-0.92,angle+0.92,24,edge,2.0,true)
			draw_line(p,sector[1],edge,1.5,true)
			draw_line(p,sector[25],edge,1.5,true)
		2:
			var end := (p+direction*92.0).clamp(Vector2(54,124),Vector2(906,546))
			draw_line(p,end,fill,62.0,true)
			draw_circle(p,31.0,fill)
			draw_circle(end,31.0,fill)
			draw_line(p,end,edge,2.0,true)
			draw_arc(end,31.0,0,TAU,32,edge,1.5,true)
		4:
			draw_circle(p,88.0,fill)
			draw_arc(p,88.0,0,TAU,48,edge,2.0,true)
			draw_arc(p,88.0*ratio,0,TAU,40,edge,1.2,true)
		_:
			var spread := 1 if int(e.pattern)==3 else 0
			for i in range(-spread,spread+1):
				var end := projectile_warning_end(p,Vector2.from_angle(angle+float(i)*0.28))
				draw_line(p,end,fill,34.0,true)
				draw_line(p,end,edge,1.8,true)
	draw_arc(p,20.0 if int(e.kind)<2 else 32.0,-PI*0.5,-PI*0.5+TAU*ratio,32,edge,2.0,true)

func draw_enemy(e: Dictionary) -> void:
	var p := v(e.p)
	var sheet := enemy_sheet(e,int(state.floor))
	var size := enemy_size(sheet)
	var entry: Dictionary = enemy_actions.get(int(e.id),{})
	var clip: String = "walk" if bool(entry.get("moving",false)) else "idle"
	var frame: int = Art.loop_frame(sheet,clip,clock+float(e.id)*0.13,11.0 if clip=="walk" else 7.0)
	if not entry.is_empty() and str(entry.get("clip",""))!="" and clock-float(entry.started)<float(entry.duration):
		clip = str(entry.clip)
		frame = Art.progress_frame(sheet,clip,(clock-float(entry.started))/maxf(float(entry.duration),0.01))
	if float(e.windup)>0.0:
		clip=enemy_attack_clip(sheet,int(e.pattern))
		frame=Art.progress_frame(sheet,clip,clampf(1.0-float(e.windup)/maxf(0.01,float(e.windup_total)),0.0,1.0)*0.48)
	var flip: bool = v(e.attack_dir).x<0.0 if float(e.windup)>0.0 else p.x>float(state.player.x)
	var tint: Color = Color(0.6,0.85,1.0,1.0) if float(e.slow)>0.0 else Color.WHITE
	if float(e.hit)>0.0:
		tint = Color(1.0,0.35,0.32,1.0) if float(e.hit)>0.07 else Color(1.0,0.80,0.74,1.0)
	draw_ellipse_shadow(p,31.0 if int(e.kind)>=2 else 18.0)
	Art.anim(self,sheet,clip,frame,p+Vector2(0,-size.y*0.16),size,flip,tint)
	if debug_hitboxes:
		draw_circle(p,32.0 if int(e.kind)>=2 else 18.0,Color(0.3,1,0.5,0.75),false,1.0)

func draw_enemy_label(e: Dictionary) -> void:
	var p := v(e.p)
	var size := enemy_size(enemy_sheet(e,int(state.floor)))
	var radius: float = 31.0 if int(e.kind)>=2 else 17.0
	bar(p+Vector2(-radius,-size.y*0.53),radius*2.0,float(e.hp)/float(e.max),RED,5)
	if int(e.kind)>=2:
		txt("Темногоб" if int(e.kind)==3 else "Приспешник",p+Vector2(-45,-size.y*0.53-8),15,GOLD)

func draw_run() -> void:
	# 0 floor, 1 background walls/doors, 2 flat ground objects,
	# 3 all world sprites sorted by their contact point, 4 foreground walls,
	# 5 combat effects and labels, 6 HUD.
	draw_floor()
	for direction in [0,1,3]:
		draw_wall(direction)
	for t in state.traps:
		var p := v(t)
		var hot: bool = fmod(float(state.time),2.2)>1.3
		prop("trap_open" if hot else "trap_closed",p,Vector2(70,70))
	for cp in broken:
		prop("crate_broken",cp,Vector2(66,66))
	for e in state.enemies:
		draw_telegraph(e)
	var actors: Array = world_props()
	actors.append({"y":float(state.player.y)+10.0,"type":"hero","data":state.player})
	for c in state.crates:
		actors.append({"y":float(c.p.y)+10.0,"type":"crate","data":c})
	for e in state.enemies:
		actors.append({"y":float(e.p.y)+10.0,"type":"enemy","data":e})
	for item in state.pickups:
		actors.append({"y":float(item.p.y)+10.0,"type":"pickup","data":item})
	for c in corpses:
		actors.append({"y":float(c.p.y)+10.0,"type":"corpse","data":c})
	actors.sort_custom(func(a,b): return float(a.y)<float(b.y))
	for actor in actors:
		match str(actor.type):
			"hero": draw_hero(v(actor.data))
			"crate":
				prop_at_feet("crate",v(actor.data.p)+Vector2(0,10),Vector2(62,62))
			"enemy": draw_enemy(actor.data)
			"pickup": draw_pickup(actor.data)
			"prop": prop_at_feet(str(actor.name),actor.p,actor.size)
			"merchant": icon("merchant",actor.p+Vector2(0,-35),74)
			"corpse":
				var c: Dictionary = actor.data
				var size := enemy_size(str(c.sheet))
				var frame: int = Art.progress_frame(str(c.sheet),"death",(clock-float(c.started))/float(c.duration))
				Art.anim(self,str(c.sheet),"death",frame,c.p+Vector2(0,-size.y*0.16),size,bool(c.flip))
	draw_wall(2)
	draw_melee_sector()
	for s in state.shots:
		var clip: String = "enemy_fire" if bool(s.hostile) else ("wisp" if bool(s.slow) else "bolt")
		var angle: float = v(s.v).angle()+(PI if clip!="bolt" else 0.0)
		var tint: Color = Color(1.0,0.6,0.65,1.0) if bool(s.hostile) else Color.WHITE
		var frame: int = 1+posmod(int(clock*18.0),4)
		Art.anim(self,"effects",clip,frame,v(s.p),Vector2(51,29),false,tint,angle)
	for fx in effects:
		var frame: int = Art.progress_frame("effects",str(fx.clip),(clock-float(fx.started))/float(fx.duration))
		Art.anim(self,"effects",str(fx.clip),frame,fx.p,fx.size,bool(fx.get("flip",false)),Color.WHITE,float(fx.angle))
	for spark in hit_sparks:
		var t: float = clampf((clock-float(spark.started))/0.22,0.0,1.0)
		var center: Vector2 = spark.p + Vector2(0,-14)
		var color := Color(1.0,0.80,0.35,1.0-t)
		for k in range(7):
			var dir := Vector2.from_angle(float(k)*TAU/7.0)
			draw_line(center+dir*(5.0+12.0*t),center+dir*(18.0+22.0*t),color,2.5,true)
		draw_circle(center,7.0*(1.0-t),Color(1.0,0.92,0.67,1.0-t))
	for number in damage_numbers:
		var t: float = clampf((clock-float(number.started))/0.72,0.0,1.0)
		var p: Vector2 = number.p+Vector2(-12,-38-36*t)
		var color := Color(1.0,0.66,0.28,1.0-t) if number.killed else Color(1.0,0.94,0.78,1.0-t)
		var label: String = "%.1f" % float(number.damage)
		draw_string_outline(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,20,5,Color(0.05,0.02,0.04,1.0-t))
		txt(label,p,20,color)

	for e in state.enemies:
		draw_enemy_label(e)
	for item in state.pickups:
		draw_pickup_label(item)
	draw_exits()

func draw_minimap() -> void:
	var current: Dictionary = state.map[int(state.room)]
	var origin := Vector2(835,51)
	var cell: float = 12.0
	for i in range(state.map.size()):
		var room: Dictionary = state.map[i]
		var visible: bool = bool(room.visited) or current.doors.has(i)
		if not visible:
			continue
		var p := origin+Vector2(float(room.x-current.x),float(room.y-current.y))*cell
		for n in room.doors:
			if int(n)<0:
				continue
			var other: Dictionary = state.map[int(n)]
			if not other.visited and not current.doors.has(int(n)):
				continue
			var q := origin+Vector2(float(other.x-current.x),float(other.y-current.y))*cell
			draw_line(p,q,Color("#806d75"),2)
		var color := Color("#6a5a66") if not room.visited else (GREEN if room.cleared else RED)
		if int(room.kind)==1: color=GOLD
		if int(room.kind)==2: color=Color("#68bbd4")
		if int(room.kind)==3: color=Color("#c27aff")
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),color)
		if i==int(state.room):
			draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),PALE,false,2)

func draw_hud() -> void:
	draw_rect(Rect2(0,0,960,106),Color("#191521"))
	draw_rect(Rect2(0,103,960,3),Color("#68513d"))
	draw_rect(Rect2(0,560,960,80),Color("#191521"))
	draw_rect(Rect2(0,560,960,2),Color("#68513d"))
	txt("ЭТАЖ %d / 3  •  КОМНАТА %d/%d" % [int(state.floor),int(state.room)+1,state.map.size()],Vector2(35,24),17,GOLD)
	bar(Vector2(38,35),235,float(state.hp)/float(state.max_hp),RED,11)
	txt("HP %d/%d" % [int(state.hp),int(state.max_hp)],Vector2(38,67),15)
	txt("SID: "+str(state.seed_text),Vector2(38,90),13,PALE)
	icon("shard",Vector2(307,38),33)
	txt(str(int(state.loot)),Vector2(328,44),17,GOLD)
	icon("key",Vector2(307,78),33)
	txt(str(int(state.keys)),Vector2(328,84),17,GOLD)
	var weapon: Dictionary = state.weapon
	Art.weapon_sprite(self,int(weapon.kind),Vector2(392,45),57.0)
	txt("%s · T%d" % [weapon.name,int(weapon.tier)],Vector2(425,31),17,GOLD)
	txt("%.1f урон · %.2f с · %d дальн." % [float(weapon.damage),float(weapon.cooldown),int(weapon.range)],Vector2(425,55),14,PALE)
	if int(weapon.magazine)>0:
		txt("R · Болты %d/%d" % [int(state.ammo),int(weapon.magazine)],Vector2(425,80),14,GREEN)
	icon("amulet",Vector2(660,35),37)
	txt(str(int(state.passive)),Vector2(651,76),15,GOLD)
	icon("brew",Vector2(708,35),37)
	txt("Q / %d" % int(state.active),Vector2(689,76),13,GOLD)
	icon("dash",Vector2(754,35),37,Color.WHITE if float(state.dash)<=0.0 else Color(0.45,0.45,0.52,1))
	txt("Space",Vector2(735,76),12,PALE)
	draw_minimap()
	txt(str(state.message),Vector2(40,588),18,PALE)
	txt("WASD: движение / двери    ЛКМ: атака    E: оружие / NPC    R: перезарядка    Space: рывок    Q: отвар    F2: хитбоксы",Vector2(40,620),12,GREEN)

func draw_menu() -> void:
	draw_floor()
	for direction in [0,1,2,3]:
		draw_wall(direction)
	draw_rect(Rect2(0,0,960,640),Color(0.05,0.03,0.08,0.65))
	draw_rect(Rect2(110,85,740,470),Color("#211b2a"))
	draw_rect(Rect2(110,85,740,470),GOLD,false,2)
	prop("candles",Vector2(152,520),Vector2(72,72))
	prop("candles",Vector2(808,520),Vector2(72,72))
	txt("ПРОКЛЯТЫЙ ДОЗОР",Vector2(173,160),44,GOLD)
	txt("Я стою на страже проклятого мира.",Vector2(192,202),23)
	txt("Цель: уничтожить Темногоба.",Vector2(192,234),21)
	var dead: bool = state.mode=="dead"
	var clip: String = "death" if dead else "idle"
	var frame: int = Art.progress_frame("hero_native",clip,(clock-mode_started)/1.1) if dead else Art.loop_frame("hero_native",clip,clock,5.0)
	Art.anim(self,"hero_native",clip,frame,Vector2(275,355),Vector2(220,220))
	prop("portal",Vector2(723,365),Vector2(150,150))
	txt("Осколки: %d    Ранг: %d" % [int(state.bank),int(state.rank)],Vector2(425,295),19,GREEN)
	if state.mode == "hub":
		txt("Начальное оружие: топор",Vector2(425,340),19)
		txt("Найди кузнеца на этаже",Vector2(425,365),17,GOLD)
		txt("Обновление..." if updater.busy else "Enter — в забег",Vector2(425,410),23,GOLD)
		if updater.expected_bytes>0:
			bar(Vector2(425,447),350,updater.progress(),GOLD,9)
			txt("%d%%" % int(updater.progress()*100.0),Vector2(425,440),14,GOLD)
		if updater.can_skip:
			draw_rect(SKIP_RECT,Color("#3a2830"))
			draw_rect(SKIP_RECT,GOLD,false,1)
			txt("Пропустить · Esc",SKIP_RECT.position+Vector2(10,23),15,PALE)
		if not updater.status.is_empty():
			txt(updater.status,Vector2(145,480),14,PALE)
	else:
		txt("ПОБЕДА" if state.mode=="win" else "ТЫ ПАЛ",Vector2(425,350),31,GOLD if state.mode=="win" else RED)
		txt("Enter — вернуться",Vector2(425,410),20)
	txt("WASD • ЛКМ • E • Space • R • Q",Vector2(192,513),18)

func _draw() -> void:
	draw_rect(Rect2(0,0,960,640),INK)
	if state.is_empty():
		txt("Загрузка дозора...",Vector2(350,320),22)
		return
	if state.mode == "run":
		draw_run()
		draw_hud()
	else:
		draw_menu()
