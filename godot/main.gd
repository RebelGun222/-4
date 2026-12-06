extends Node2D

const Art = preload("res://art.gd")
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
var smoke_ticks: int = -1

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not Art.validate():
		get_tree().quit(1)
		return
	if not ClassDB.class_exists("WatchCore"):
		push_error("WatchCore GDExtension missing. Build Rust library first.")
		get_tree().quit(1)
		return
	core = ClassDB.instantiate("WatchCore")
	if "--smoke-test" in OS.get_cmdline_user_args():
		smoke_ticks = 0
		core.command("start")
	else:
		var cfg := ConfigFile.new()
		if cfg.load(save_path) == OK:
			core.restore(int(cfg.get_value("meta", "bank", 0)), int(cfg.get_value("meta", "rank", 0)))
	refresh()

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

func _physics_process(delta: float) -> void:
	if core == null:
		return
	clock += delta
	effects = effects.filter(func(item): return clock-float(item.started)<float(item.duration))
	corpses = corpses.filter(func(item): return clock-float(item.started)<float(item.duration))
	if smoke_ticks >= 0:
		core.step(delta,Vector2.RIGHT,Vector2(700,300),true)
		refresh()
		smoke_ticks += 1
		if smoke_ticks >= 12:
			get_tree().quit(0 if state.get("mode") == "run" and state.get("enemies", []).size() > 0 else 1)
		return
	var movement := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	core.step(delta,movement,get_global_mouse_position(),Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if core == null or not event is InputEventKey or not event.pressed or event.echo:
		return
	var action := ""
	match event.physical_keycode:
		KEY_ENTER: action = "start" if state.get("mode") == "hub" else "hub"
		KEY_U: action = "upgrade"
		KEY_1: action = "axe"
		KEY_2: action = "staff"
		KEY_3: action = "bow"
		KEY_R: action = "reload"
		KEY_SPACE: action = "dash"
		KEY_Q: action = "active"
		KEY_Z: action = "left"
		KEY_X: action = "right"
		KEY_C: action = "forward"
		KEY_B: action = "back"
		KEY_E: action = "reward"
		KEY_ESCAPE: get_tree().quit()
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

func add_fx(clip: String, p: Vector2, size: Vector2, duration: float, angle: float = 0.0) -> void:
	effects.append({"clip":clip,"p":p,"size":size,"duration":duration,"started":clock,"angle":angle})

func start_hero(clip: String, duration: float) -> void:
	hero_action = clip
	hero_started = clock
	hero_duration = duration

func update_visuals(previous: Dictionary) -> void:
	if previous.is_empty() or previous.get("mode") != state.get("mode"):
		mode_started = clock
		hero_action = ""
		hero_moving = false
		enemy_actions.clear()
		corpses.clear()
		effects.clear()
		broken.clear()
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
		return
	var p := v(state.player)
	var aim := v(state.aim)
	hero_moving = p.distance_to(v(previous.player)) > 0.2
	if float(state.attack)>float(previous.attack)+0.01:
		var weapon: int = int(state.weapon)
		start_hero(WEAPONS[weapon],[0.37,0.48,0.16][weapon])
		if weapon == 0:
			add_fx("slash",p+aim*48.0,Vector2(156,89),0.25,aim.angle())
		elif weapon == 1:
			add_fx("rune",p+Vector2(0,10),Vector2(100,58),0.36)
	if float(state.dash)>float(previous.dash)+0.02:
		start_hero("dash",0.26)
		add_fx("dash",v(previous.player),Vector2(115,66),0.35,aim.angle())
	if float(state.hp)<float(previous.hp)-0.01:
		start_hero("hurt",0.27)
		add_fx("impact",p,Vector2(68,39),0.22)
	if int(state.active)<int(previous.active):
		add_fx("heal",p,Vector2(112,64),0.65)
	if int(state.passive)>int(previous.passive) or state.tier != previous.tier:
		add_fx("pickup",p,Vector2(100,57),0.55)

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
			if float(e.cd)>float(old.cd)+0.01:
				var clip: String = "cast" if sheet == "temnogob" else "attack"
				enemy_actions[id] = {"clip":clip,"started":clock,"duration":0.48}
			if float(e.hp)<float(old.hp)-0.01:
				enemy_actions[id] = {"clip":"hurt","started":clock,"duration":0.22}
				add_fx("impact",ep,Vector2(56,32),0.21)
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
	var shade: Color = [Color("#acb9a2"),Color("#cba8aa"),Color("#aa9ac6")][floor_number-1]
	draw_rect(Rect2(38,108,884,450),Color("#25232c"))
	var width: float = 884.0/12.0
	var height: float = 450.0/6.0
	for y in range(6):
		for x in range(12):
			var variant: int = (x*17+y*23+floor_number*3)%11
			var tile: int = variant%5 if variant<6 else 0
			if floor_number==3 and variant==8:
				tile=5
			prop("floor"+str(tile),Vector2(38+(float(x)+0.5)*width,108+(float(y)+0.5)*height),Vector2(width+2,height+2),shade)
	draw_rect(Rect2(38,108,884,450),Color("#181520"),false,5)
	for x in range(6):
		prop("wall",Vector2(111+x*147,112),Vector2(168,96),shade)
	prop("pillar",Vector2(55,166),Vector2(82,82),shade)
	prop("pillar",Vector2(905,166),Vector2(82,82),shade)
	prop("candles",Vector2(72,510),Vector2(60,60))
	prop("skull",Vector2(884,504),Vector2(53,53))
	prop("foliage" if floor_number==1 else "mushrooms",Vector2(884,190),Vector2(52,52))
	prop("pot",Vector2(76,190),Vector2(50,50))

func draw_exits() -> void:
	var room: int = int(state.room)
	var clear: bool = bool(state.cleared[room])
	var tint: Color = Color.WHITE if clear else Color(0.55,0.49,0.53,1.0)
	match room:
		0:
			prop("door",Vector2(180,144),Vector2(112,112),tint)
			prop("locked" if not state.cleared[2] else "door",Vector2(780,144),Vector2(112,112),tint)
			prop("red_portal",Vector2(480,144),Vector2(112,112),tint)
			if clear:
				txt("Z",Vector2(175,200),16,GOLD)
				txt("X",Vector2(775,200),16,GOLD)
				txt("C",Vector2(475,200),16,GOLD)
		1,2:
			prop("rune_totem" if room==1 else "chest",Vector2(480,265),Vector2(118,118))
			prop("portal",Vector2(480,144),Vector2(100,100))
			if not state.reward[room]:
				Art.anim(self,"effects","pickup",Art.loop_frame("effects","pickup",clock,10),Vector2(480,230),Vector2(100,57))
				txt("E",Vector2(475,335),18,GOLD)
		3:
			prop("red_portal",Vector2(480,144),Vector2(112,112),tint)
		4:
			prop("stairs",Vector2(480,144),Vector2(112,112),tint)

func draw_hero(p: Vector2) -> void:
	var clip: String = "walk" if hero_moving else "idle"
	var frame: int = Art.loop_frame("hero",clip,clock,13.0 if hero_moving else 7.0)
	if hero_action != "" and clock-hero_started<hero_duration:
		clip = hero_action
		frame = Art.progress_frame("hero",clip,(clock-hero_started)/maxf(hero_duration,0.01))
	elif int(state.weapon)==2 and float(state.reload)>0.0:
		clip = "bow"
		frame = clampi(5+int((1.1-float(state.reload))*3.0),5,7)
	var flip: bool = float(state.aim.x)<0.0
	var tint: Color = Color.WHITE
	if float(state.invuln)>0.0 and clip!="dash" and int(clock*24.0)%2==0:
		tint = Color(1.0,0.75,0.76,0.78)
	if float(state.boost)>0.0:
		draw_circle(p+Vector2(0,9),23,Color(0.2,0.9,0.65,0.16))
	draw_ellipse_shadow(p,20.0)
	Art.anim(self,"hero",clip,frame,p+Vector2(0,-11),Vector2(101,76),flip,tint)
	# Exact aim is shown independently of the mirrored character frames.
	draw_line(p+v(state.aim)*20.0,p+v(state.aim)*31.0,Color(1.0,0.84,0.52,0.8),2.0,true)

func draw_ellipse_shadow(p: Vector2, radius: float) -> void:
	draw_set_transform(p+Vector2(0,10),0.0,Vector2(1.0,0.40))
	draw_circle(Vector2.ZERO,radius,Color(0.02,0.01,0.04,0.40))
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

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
	var flip: bool = p.x>float(state.player.x)
	var tint: Color = Color(0.6,0.85,1.0,1.0) if float(e.slow)>0.0 else Color.WHITE
	draw_ellipse_shadow(p,31.0 if int(e.kind)>=2 else 18.0)
	Art.anim(self,sheet,clip,frame,p+Vector2(0,-size.y*0.16),size,flip,tint)
	var radius: float = 31.0 if int(e.kind)>=2 else 17.0
	bar(p+Vector2(-radius,-size.y*0.53),radius*2.0,float(e.hp)/float(e.max),RED,5)
	if int(e.kind)>=2:
		txt("Темногоб" if int(e.kind)==3 else "Приспешник",p+Vector2(-45,-size.y*0.53-8),15,GOLD)

func draw_run() -> void:
	draw_floor()
	draw_exits()
	for t in state.traps:
		var p := v(t)
		var phase: float = fmod(float(state.time),2.2)
		var hot: bool = phase>1.3
		prop("trap_open" if hot else "trap_closed",p,Vector2(70,70))
		if hot:
			draw_arc(p,32,0,TAU,32,Color(1,0.22,0.28,0.7),2,true)
	for cp in broken:
		prop("crate_broken",cp,Vector2(66,66))
	for c in corpses:
		var size := enemy_size(str(c.sheet))
		var frame: int = Art.progress_frame(str(c.sheet),"death",(clock-float(c.started))/float(c.duration))
		Art.anim(self,str(c.sheet),"death",frame,c.p+Vector2(0,-size.y*0.16),size,bool(c.flip))
	var actors: Array = [{"y":float(state.player.y),"type":"hero","data":state.player}]
	for c in state.crates:
		actors.append({"y":float(c.p.y),"type":"crate","data":c})
	for e in state.enemies:
		actors.append({"y":float(e.p.y),"type":"enemy","data":e})
	actors.sort_custom(func(a,b): return float(a.y)<float(b.y))
	for actor in actors:
		match str(actor.type):
			"hero": draw_hero(v(actor.data))
			"crate":
				prop("crate",v(actor.data.p)+Vector2(0,-7),Vector2(62,62))
			"enemy": draw_enemy(actor.data)
	for s in state.shots:
		var clip: String = "enemy_fire" if bool(s.hostile) else ("wisp" if bool(s.slow) else "bolt")
		var angle: float = v(s.v).angle()+(PI if clip!="bolt" else 0.0)
		var tint: Color = Color(1.0,0.6,0.65,1.0) if bool(s.hostile) else Color.WHITE
		var frame: int = 1+posmod(int(clock*18.0),4)
		Art.anim(self,"effects",clip,frame,v(s.p),Vector2(51,29),false,tint,angle)
	for fx in effects:
		var frame: int = Art.progress_frame("effects",str(fx.clip),(clock-float(fx.started))/float(fx.duration))
		Art.anim(self,"effects",str(fx.clip),frame,fx.p,fx.size,false,Color.WHITE,float(fx.angle))
	if state.cleared[int(state.room)]:
		var options := ""
		match int(state.room):
			0: options = "Z: святилище   X: кладовая (ключ)   C: путь без возврата"
			1,2: options = "E: забрать награду   B: назад"
			3: options = "C: к приспешнику / боссу"
			4: options = "C: следующий этаж / завершить"
		draw_rect(Rect2(44,520,872,35),Color(0.07,0.06,0.09,0.92))
		txt(options,Vector2(57,544),18,GOLD)

func draw_hud() -> void:
	draw_rect(Rect2(0,0,960,106),Color("#191521"))
	draw_rect(Rect2(0,103,960,3),Color("#68513d"))
	draw_rect(Rect2(0,560,960,80),Color("#191521"))
	draw_rect(Rect2(0,560,960,2),Color("#68513d"))
	txt("ЭТАЖ %d / 3  •  КОМНАТА %d" % [int(state.floor),int(state.room)+1],Vector2(36,28),19,GOLD)
	bar(Vector2(38,43),258,float(state.hp)/float(state.max_hp),RED,13)
	txt("HP %d/%d" % [int(state.hp),int(state.max_hp)],Vector2(38,77),16)
	icon("shard",Vector2(338,53),40)
	txt(str(int(state.loot)),Vector2(363,59),19,GOLD)
	icon("key",Vector2(425,53),40)
	txt(str(int(state.keys)),Vector2(450,59),19,GOLD)
	for i in range(3):
		var center := Vector2(526+i*60,42)
		var active: bool = i==int(state.weapon)
		icon(WEAPONS[i],center,49,Color.WHITE if active else Color(0.63,0.63,0.69,1))
		if active:
			draw_rect(Rect2(center-Vector2(25,25),Vector2(50,50)),GOLD,false,2)
		txt("%d / T%d" % [i+1,int(state.tier[i])],center+Vector2(-20,42),13,GOLD if active else PALE)
	icon("amulet",Vector2(720,42),42)
	txt(str(int(state.passive)),Vector2(715,84),16,GOLD)
	icon("brew",Vector2(772,42),42)
	txt("Q / %d" % int(state.active),Vector2(750,84),13,GOLD)
	icon("dash",Vector2(824,42),42,Color.WHITE if float(state.dash)<=0.0 else Color(0.45,0.45,0.52,1))
	txt("Space",Vector2(804,84),13,PALE)
	txt("Болты",Vector2(865,33),14,PALE)
	for i in range(6):
		draw_rect(Rect2(865+i*12,43,9,16),GOLD if i<int(state.ammo) else Color("#4b3b4b"))
	txt("R",Vector2(888,83),14,GOLD)
	txt(str(state.message),Vector2(40,588),18,PALE)
	txt("WASD: ходьба   ЛКМ: атака   1/2/3: оружие   R: перезарядка   Space: рывок   Q: отвар",Vector2(40,620),15,GREEN)

func draw_menu() -> void:
	draw_floor()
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
	var frame: int = Art.progress_frame("hero",clip,(clock-mode_started)/1.1) if dead else Art.loop_frame("hero",clip,clock,7.0)
	Art.anim(self,"hero",clip,frame,Vector2(275,361),Vector2(280,210))
	icon("merchant",Vector2(723,365),125)
	txt("Осколки: %d    Ранг: %d" % [int(state.bank),int(state.rank)],Vector2(425,295),19,GREEN)
	if state.mode == "hub":
		txt("Кузнец: U — улучшение",Vector2(425,340),19)
		txt("15 осколков",Vector2(425,365),17,GOLD)
		txt("Enter — в забег",Vector2(425,410),23,GOLD)
	else:
		txt("ПОБЕДА" if state.mode=="win" else "ТЫ ПАЛ",Vector2(425,350),31,GOLD if state.mode=="win" else RED)
		txt("Enter — вернуться",Vector2(425,410),20)
	txt("WASD • ЛКМ • 1/2/3 • Space • R • Q",Vector2(192,513),18)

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
