extends Node2D

var core
var state: Dictionary = {}
var font := ThemeDB.fallback_font
var last_bank := -1
var last_rank := -1
var save_path := "user://watch.cfg"
const GOLD := Color("#d9ad64")
const PALE := Color("#e8dac0")
const RED := Color("#b9474b")
const GREEN := Color("#7db79a")
const INK := Color("#13181d")

func _ready() -> void:
	if not ClassDB.class_exists("WatchCore"):
		push_error("WatchCore GDExtension missing. Build Rust library first.")
		get_tree().quit(1)
		return
	core = ClassDB.instantiate("WatchCore")
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		core.restore(int(cfg.get_value("meta", "bank", 0)), int(cfg.get_value("meta", "rank", 0)))
	refresh()
	if "--smoke-test" in OS.get_cmdline_user_args():
		core.command("start")
		core.step(0.016, Vector2.ZERO, Vector2(700,300), true)
		refresh()
		get_tree().quit(0 if state.get("mode") == "run" and state.get("enemies", []).size() > 0 else 1)

func refresh() -> void:
	var parsed = JSON.parse_string(core.snapshot())
	if not parsed is Dictionary:
		return
	state = parsed
	if int(state.bank) != last_bank or int(state.rank) != last_rank:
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

func bar(p: Vector2, w: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(p,Vector2(w,8)),Color("#342a2b"))
	draw_rect(Rect2(p,Vector2(w*clampf(ratio,0,1),8)),color)

func _draw() -> void:
	draw_rect(Rect2(0,0,960,640),INK)
	if state.is_empty():
		txt("Загрузка дозора...",Vector2(350,320),22)
		return
	if state.mode != "run":
		draw_rect(Rect2(110,95,740,435),Color("#20292d"))
		draw_rect(Rect2(110,95,740,435),GOLD,false,2)
		for i in range(10):
			var x := 155+i*72
			draw_line(Vector2(x,120),Vector2(x+20,150),Color("#655541"),2)
			draw_line(Vector2(x+20,150),Vector2(x+40,120),Color("#655541"),2)
		txt("ПРОКЛЯТЫЙ ДОЗОР",Vector2(180,200),44,GOLD)
		txt("Я стою на страже проклятого мира.",Vector2(190,245),23)
		txt("Цель: уничтожить Темногоба.",Vector2(190,280),22)
		txt("Осколки: %d    Ранг: %d" % [int(state.bank),int(state.rank)],Vector2(190,326),22,GREEN)
		if state.mode == "hub":
			txt("Кузнец: U — улучшение за 15 осколков",Vector2(190,375),20)
			txt("Enter — отправиться в забег",Vector2(190,410),22,GOLD)
		else:
			txt("ПОБЕДА" if state.mode == "win" else "ТЫ ПАЛ",Vector2(190,375),28,GOLD if state.mode == "win" else RED)
			txt("Enter — вернуться к кузнецу",Vector2(190,410),22)
		txt("WASD • ЛКМ • 1/2/3 • Space • R • Q",Vector2(190,465),18)
		return
	var floor_colors := [Color("#303a35"),Color("#3a3536"),Color("#322c3e")]
	draw_rect(Rect2(38,108,884,450),floor_colors[int(state.floor)-1])
	for x in range(40,921,40):
		draw_line(Vector2(x,108),Vector2(x,558),Color(0,0,0,0.12))
	for y in range(108,559,40):
		draw_line(Vector2(38,y),Vector2(922,y),Color(0,0,0,0.12))
	draw_rect(Rect2(38,108,884,450),GOLD,false,3)
	for t in state.traps:
		var p := v(t)
		var hot := fmod(float(state.time),2.2)>1.3
		draw_circle(p,31,RED if hot else Color("#675343"))
		for i in range(8):
			var a := i*TAU/8
			var d := Vector2.from_angle(a)
			draw_line(p+d*8,p+d*25,PALE,2)
	for c in state.crates:
		var p := v(c.p)
		draw_rect(Rect2(p-Vector2(16,16),Vector2(32,32)),Color("#986b40"))
		draw_rect(Rect2(p-Vector2(16,16),Vector2(32,32)),GOLD,false,2)
		draw_line(p-Vector2(12,12),p+Vector2(12,12),GOLD,2)
	for s in state.shots:
		draw_circle(v(s.p),5,RED if s.hostile else (Color("#8fceff") if s.slow else GOLD))
	for e in state.enemies:
		var p := v(e.p)
		var radius := 31.0 if int(e.kind)>=2 else 17.0
		draw_circle(p+Vector2(3,5),radius,Color(0,0,0,0.4))
		draw_circle(p,radius,Color("#8e5778") if int(e.kind)>=2 else RED)
		draw_circle(p,radius,PALE,false,2)
		draw_circle(p+Vector2(-5,-4),3,PALE)
		draw_circle(p+Vector2(5,-4),3,PALE)
		bar(p-Vector2(radius,radius+12),radius*2,float(e.hp)/float(e.max),RED)
		if int(e.kind)>=2:
			txt("Темногоб" if int(e.kind)==3 else "Приспешник",p+Vector2(-45,-48),15,GOLD)
	var p := v(state.player)
	var aim := v(state.aim)
	draw_circle(p+Vector2(3,5),17,Color(0,0,0,0.5))
	draw_circle(p,16,GREEN if float(state.invuln)<=0 else PALE)
	draw_rect(Rect2(p-Vector2(7,7),Vector2(14,14)),Color("#d4c394"))
	draw_line(p,p+aim*30,GOLD,5)
	if float(state.swing)>0.0 and int(state.weapon)==0:
		draw_arc(p,72,aim.angle()-0.9,aim.angle()+0.9,18,GOLD,5,true)
	if state.cleared[int(state.room)]:
		var options := ""
		match int(state.room):
			0: options = "Z: святилище   X: кладовая (ключ)   C: путь без возврата"
			1,2: options = "E: забрать награду   B: назад"
			3: options = "C: к приспешнику / боссу"
			4: options = "C: следующий этаж / завершить"
		draw_rect(Rect2(44,520,872,35),Color("#191e22"))
		txt(options,Vector2(57,544),18,GOLD)
	txt("ЭТАЖ %d / 3  •  КОМНАТА %d  •  Осколки %d  •  Ключи %d" % [int(state.floor),int(state.room)+1,int(state.loot),int(state.keys)],Vector2(38,35),20,GOLD)
	bar(Vector2(40,48),270,float(state.hp)/float(state.max_hp),RED)
	txt("HP %d/%d" % [int(state.hp),int(state.max_hp)],Vector2(320,57),16)
	var weapons := ["Топор","Посох","Арбалет"]
	txt("%s T%d | Обереги %d | Отвар %d | Болты %d/6" % [weapons[int(state.weapon)],int(state.tier[int(state.weapon)]),int(state.passive),int(state.active),int(state.ammo)],Vector2(40,86),18)
	txt(str(state.message),Vector2(40,590),18,PALE)
	txt("WASD: ходьба   ЛКМ: атака   1/2/3: оружие   R: перезарядка   Space: рывок   Q: отвар",Vector2(40,620),15,GREEN)
