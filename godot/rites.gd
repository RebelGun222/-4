extends RefCounted

const Atlas = preload("res://assets/rites.webp")
const KEY_ART = preload("res://assets/last_lantern.webp")
const HEAD = preload("res://assets/NotoSerifDisplay-Bold.ttf")
const INK := Color("#071419")
const GOLD := Color("#efbd73")
const MILK := Color("#fff1d4")
const MINT := Color("#91d8cb")
const SILVER := Color("#b7c8c8")
const NIGHT := Rect2(67,355,402,50)
const HEAL := Rect2(306,479,348,42)
const CLOSE := Rect2(373,546,214,36)
const NAMES := ["Жар-птица","Быстрина","Живица","Щит заката","Двоегласие","Горицвет","Полудница","Песок времён","Звериный след","Водоворот","Ледостав","Треба ворону"]
const KITS := ["Топор","Жезл","Арбалет"]
const STYLE := ["Широкий удар по нескольким врагам","Повторный удар раскалывает иней","Дальний бой   ·   6 болтов   ·   R перезарядка"]
const TINT := ["#ffab69","#94ddd0","#acd784","#f1b373","#97cdff","#ff975a","#ffd083","#73d5cf","#ff9281","#91d5ea","#afe3ff","#ff9882"]
var modal := ""
var focus := 0
var pressed := -1
var deferred := false
var hold := 0.0
var waves := []
var last_award := ""
var award_until := -1.0
var glow: GradientTexture2D
var time := 0.0

func _init() -> void:
	var g := Gradient.new()
	g.offsets=PackedFloat32Array([0.0,0.18,0.45,0.72,1.0])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.78),Color(1,1,1,0.36),Color(1,1,1,0.10),Color(1,1,1,0.0)])
	glow=GradientTexture2D.new()
	glow.width=192
	glow.height=192
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1.0,0.5)
	glow.gradient=g

func soft(c: CanvasItem, at: Vector2, width: float, height: float, color: Color) -> void:
	var size:=Vector2(width,height)
	c.draw_texture_rect(glow,Rect2(at-size*0.5,size),false,color)

func fade(c: CanvasItem, rect: Rect2, a: Color, b: Color, vertical:=false) -> void:
	var colors:=[a,a,b,b] if vertical else [a,b,b,a]
	c.draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray(colors))

func diamond(c: CanvasItem, p: Vector2, scale: float, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*scale,p+Vector2.RIGHT*scale*0.72,p+Vector2.DOWN*scale,p+Vector2.LEFT*scale*0.72]),color)

func line(c: CanvasItem, pos: Vector2, w: float, col: Color=GOLD) -> void:
	c.draw_line(pos+Vector2(6,0),pos+Vector2(w-6,0),Color(col,0.55),1,true)
	diamond(c,pos,4.0,col)
	diamond(c,pos+Vector2(w,0),4.0,col)

func panel(c: CanvasItem, r: Rect2, accent: Color, selected:=false) -> void:
	c.draw_rect(r,Color("#051116f7"))
	fade(c,r,Color(accent,0.19 if selected else 0.075),Color(accent,0.01),true)
	c.draw_rect(r,Color(accent,0.93 if selected else 0.44),false,1.1,true)
	for corner in [r.position,r.end]:
		var d:=1.0 if corner==r.position else -1.0
		c.draw_line(corner,corner+Vector2(17*d,0),accent,1.6,true)
		c.draw_line(corner,corner+Vector2(0,8*d),accent,1.6,true)

func label(c, value: String, p: Vector2, size: int, color: Color, centered:=false, ornate:=false, max_w:=1200.0) -> void:
	var font: Font=HEAD if ornate else c.font
	var w:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	while w>max_w and size>11:
		size-=1
		w=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if centered: p.x-=w*0.5
	c.draw_string(font,p.round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func kit_box(i:int)->Rect2:
	return Rect2(67+136*i,261,130,54)

func card(i:int)->Rect2:
	return Rect2(84+269*i,132,254,321)

func icon(c: CanvasItem,id:int,center:Vector2,size:float)->void:
	var cell:=Atlas.get_size()/Vector2(4,3)
	var tile:=Vector2(id%4,floori(id/4.0))
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 44:
		var v:=Vector2.from_angle(i*TAU/44.0)
		pts.append(center+v*size*0.5)
		uv.append((tile+Vector2.ONE*0.5+v*0.49)*cell/Atlas.get_size())
	c.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,Atlas)
	c.draw_arc(center,size*0.5,0,TAU,48,Color(GOLD,0.42),1.0,true)

func describe(id:int,lv:int)->String:
	match id:
		0: return "Рывок обжигает врагов\nна пути на %d ед."%(7*lv)
		1: return "Попадание оружием\nускоряет откат рывка\nна %.2f с."%(0.12*lv)
		2: return "Максимум здоровья\n+%d. Сразу вернёт\n12 ед. здоровья."%(12*lv)
		3: return "После зачистки щит\nпоглощает до %d ед.\nпервого удара."%(4*lv)
		4: return "Каждое 3-е попадание\nоружием бьёт молнией\nсоседа на %d ед."%(7*lv)
		5: return "Павший враг взрывается\nи наносит %d ед. урона\nв радиусе 104."%(8*lv)
		6: return "Вспышка фонаря\n+%d к урону\n+%d к радиусу."%[6*lv,32*lv]
		7: return "Попадание оружием\nдаёт ещё %d ед.\nзаряда фонаря."%(3*lv)
		8: return "После рывка урон\nоружия растёт на %d%%\nна 1,1 с."%(25*lv)
		9: return "Притягивает добычу\nв радиусе %d. Оружие\nостаётся на земле."%(34+100*lv)
		10: return "Задень врага фонарём\nи получи неуязвимость\nна %.2f с."%(0.45*lv)
	return "Каждый павший враг\nвозвращает %d ед.\nздоровья."%lv

func set_modal(c, what:String)->void:
	modal=what
	confirm=-1
	receipt=""
	pressed=-1
	focus=0
	c.hearth_press=false
	c.fire_pending=false
	c.clear_keyboard_attack()
	c.suppress_fire=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	c.queue_redraw()

func sync(c,prev:Dictionary)->void:
	var s: Dictionary=c.state
	if s.mode=="hub" and prev.get("mode")=="hub": return
	if s.mode!="run" or prev.get("mode")!=s.mode or prev.get("room")!=s.room or prev.get("floor")!=s.floor:
		modal=""
		waves.clear()
		deferred=false
		last_award=""
		hold=0.0
		return
	if float(s.time)<=float(prev.time): return
	waves=waves.filter(func(w): return c.clock-w.at<0.44)
	for w in s.rites.waves:
		waves.append({"wave":w,"at":c.clock})
	if s.rites.clears!=prev.rites.clears:
		hold=0.32
		deferred=false

func after_step(c,dt:float)->void:
	if c.state.mode!="run" or c.state.rites.offer.is_empty() or deferred: return
	hold-=dt
	if hold<=0.0:
		set_modal(c,"pick")

func choose(c,i:int)->void:
	if i<0: return
	if i==4:
		deferred=true
		set_modal(c,"")
		return
	if modal!="pick" or (i!=3 and i>=c.state.rites.offer.size()): return
	if i==3 and c.state.hp>=c.state.max_hp: return
	last_award="Силы восстановлены" if i==3 else NAMES[int(c.state.rites.offer[i])]
	award_until=c.clock+2.0
	c.core.command("rite:%d"%i)
	set_modal(c,"")
	c.refresh()
	c.add_fx("pickup",c.v(c.state.player),Vector2(108,70),0.48)

func handle_pointer(c,event:InputEventMouseButton,p:Vector2)->bool:
	var s:Dictionary=c.state
	if c.paused or s.get("book_open",false) or c.title_settings_open: return false
	if modal!="":
		if event.button_index!=MOUSE_BUTTON_LEFT: return true
		var idx:=-1
		if modal in STORE_NAMES:
			for i in stock(c).size():
				if store_row(i).has_point(p): idx=i
			if STORE_CLOSE.has_point(p): idx=4
		elif modal=="pick":
			for i in s.rites.offer.size():
				if card(i).has_point(p): idx=i
			if HEAL.has_point(p) and s.hp<s.max_hp: idx=3
		if modal not in STORE_NAMES and CLOSE.has_point(p): idx=4
		if event.pressed:
			pressed=idx if not event.double_click else -1
		elif idx>=0 and idx==pressed:
			if modal in STORE_NAMES: trade(c,idx)
			else: choose(c,idx)
		else: pressed=-1
		return true
	if s.mode=="hub" and event.button_index==MOUSE_BUTTON_LEFT:
		if HOME.has_point(p):
			if event.pressed: set_modal(c,"home")
			return true
		for i in 4:
			var r:=kit_box(i) if i<3 else NIGHT
			if not r.has_point(p): continue
			if event.pressed and not event.double_click:
				c.core.command("kit:%d"%i if i<3 else "night")
				c.refresh()
			return true
	if s.mode=="run" and event.button_index==MOUSE_BUTTON_RIGHT:
		if event.pressed and c.screen_rect().has_point(p): c.core.command("lamp")
		return true
	return false

func handle_key(c,code:Key)->bool:
	var s:Dictionary=c.state
	if c.paused or s.book_open or c.title_settings_open: return false
	if modal in STORE_NAMES:
		if code in [KEY_ESCAPE,KEY_L]: set_modal(c,"")
		elif code in [KEY_1,KEY_2,KEY_3,KEY_4]: trade(c,int(code)-KEY_1)
		return true
	if s.mode=="hub":
		if code==KEY_L:
			set_modal(c,"home")
			return true
		if code in [KEY_1,KEY_2,KEY_3,KEY_LEFT,KEY_RIGHT,KEY_N]:
			var i:=int(code)-KEY_1
			if code in [KEY_LEFT,KEY_RIGHT]: i=posmod(int(s.rites.kit)+(1 if code==KEY_RIGHT else -1),3)
			c.core.command("night" if code==KEY_N else "kit:%d"%i)
			c.refresh()
			return true
	if s.mode!="run": return false
	if modal!="":
		if code in [KEY_C,KEY_I,KEY_ESCAPE]:
			choose(c,4)
		elif modal=="pick":
			match code:
				KEY_1,KEY_2,KEY_3: choose(c,int(code)-KEY_1)
				KEY_LEFT,KEY_RIGHT,KEY_TAB: focus=posmod(focus+(-1 if code==KEY_LEFT else 1),s.rites.offer.size())
				KEY_ENTER,KEY_KP_ENTER: choose(c,focus)
				KEY_Q: choose(c,3)
		return true
	if code==KEY_L and s.stall!=null and s.stall.near and not s.stall.used:
		set_modal(c,s.stall.kind)
		return true
	if code in [KEY_C,KEY_I]:
		set_modal(c,"pick" if code==KEY_C and not s.rites.offer.is_empty() else "book")
		return true
	if code==KEY_X:
		c.core.command("lamp")
		return true
	return false

func title(c)->void:
	var margin:float=c.position.x
	var full:Rect2=c.screen_rect()
	var width:=maxf(full.size.x,full.size.y*KEY_ART.get_width()/KEY_ART.get_height())
	var size:=Vector2(width,width*KEY_ART.get_height()/KEY_ART.get_width())
	var origin:=full.position+(full.size-size)*Vector2(0.80,0.36)
	c.draw_texture_rect(KEY_ART,Rect2(origin,size),false)
	fade(c,Rect2(full.position,Vector2(642+margin,full.size.y)),Color("#051017fc"),Color("#05101700"))
	fade(c,Rect2(-margin,390,full.size.x,282),Color("#030b1000"),Color("#030b10d4"),true)
	soft(c,origin+size*Vector2(0.692,0.308),180,180,Color(1.0,0.48,0.06,0.14+sin(time*4.5)*0.03))
	for i in 58:
		var point:=Vector2(490+fmod(i*113.+time*9.,480+margin),630.-fposmod(time*(7+i%9)+i*83.,690.))
		point.x+=sin(time*0.6+i)*16.
		c.draw_circle(point,0.65+0.4*(i%3),Color(1,0.69,0.28,0.38+0.31*sin(time*1.6+i)))
	var r:Dictionary=c.state.rites
	line(c,Vector2(70,50),76)
	label(c,"Х Р О Н И К И    П Е Р Е В О З Ч И К А",Vector2(163,55),12,GOLD)
	label(c,"Подпечье",Vector2(62,145),85,MILK,false,true,460)
	label(c,"В деревне забыли имена мёртвых.",Vector2(69,185),19,SILVER)
	label(c,"Спустись к Печи и реши, кому гореть.",Vector2(69,211),19,SILVER)
	label(c,"ОРУЖИЕ ПЕРЕВОЗЧИКА",Vector2(69,248),12,GOLD)
	var mouse:Vector2=c.get_local_mouse_position()
	for i in 3:
		var rect:=kit_box(i)
		var on:=int(r.kit)==i
		panel(c,rect,GOLD if on else SILVER,on or rect.has_point(mouse))
		c.Art.weapon_sprite(c,i,rect.position+Vector2(26,27),36.0)
		label(c,KITS[i],rect.position+Vector2(46,34),16,MILK if on else SILVER)
		label(c,str(i+1),rect.position+Vector2(113,15),11,GOLD if on else SILVER)
		if on: diamond(c,rect.get_center()+Vector2(0,27),5,GOLD)
	label(c,STYLE[int(r.kit)],Vector2(68,339),15,MILK)
	var color:=Color("#ff967a") if r.night else MINT
	panel(c,NIGHT,color,NIGHT.has_point(mouse))
	label(c,"N   /   Затмение   ·   "+("вкл." if r.night else "выкл."),Vector2(81,376),16,color)
	label(c,"Круг преследует тебя   ·   +1 осколок за врага",Vector2(81,396),14,SILVER)
	var go:Rect2=c.HUB_ACTION
	var over:=go.has_point(mouse)
	fade(c,go,Color("#ffdb91") if over else Color("#edbe76"),Color("#d7914f"),true)
	c.draw_rect(go.grow(4),Color(GOLD,0.72),false)
	label(c,"Спуститься",go.position+Vector2(23,38),25,INK,false,true)
	label(c,"ENTER   ›",go.end-Vector2(96,21),16,INK)
	for i in 2:
		var rect:Rect2=[c.HUB_MAP_CODE,c.HUB_SETTINGS][i]
		panel(c,rect,SILVER,rect.has_point(mouse))
		label(c,["Код карты","Настройки"][i],rect.position+Vector2(14,25),16,MILK)
		label(c,["T","F10"][i],rect.end-Vector2(29,13),13,SILVER,true)
	panel(c,HOME,GOLD,HOME.has_point(mouse))
	label(c,"L   ·   Дом у пристани",Vector2(81,580),16,GOLD)
	label(c,"Запас  %d"%int(c.state.bank),Vector2(392,580),15,MILK,true)
	label(c,"F11    "+("В окно" if c.is_fullscreen() else "Во весь экран"),Vector2(68,630),14,SILVER)

func overlay(c)->void:
	if modal in STORE_NAMES:
		shop_view(c)
		return
	var s:Dictionary=c.state
	var r:Dictionary=s.rites
	var mouse:Vector2=c.get_local_mouse_position()
	c.draw_rect(c.screen_rect(),Color("#020910e9"))
	soft(c,Vector2(480,240),1070,690,Color("#16494f66"))
	if modal=="pick":
		label(c,"Дары Подпечья",Vector2(480,69),42,MILK,true,true)
		label(c,"Выбери один дар до конца забега",Vector2(480,103),18,SILVER,true)
		for i in r.offer.size():
			var id:=int(r.offer[i])
			var lv:=1+int(r.levels[id])
			var col:=Color(TINT[id])
			var bounds:=card(i)
			var active:bool=bounds.has_point(mouse) or (focus==i and not Rect2(84,132,792,321).has_point(mouse))
			panel(c,bounds,col,active)
			var mid:=bounds.get_center().x
			icon(c,id,Vector2(mid,223),146)
			label(c,str(i+1),bounds.position+Vector2(18,30),20,col,true,true)
			label(c,NAMES[id],Vector2(mid,323),23,MILK,true,true,234)
			label(c,"I" if lv==1 else "I    →    II",Vector2(mid,349),16,col,true)
			var rows:=describe(id,lv).split("\n")
			for j in rows.size(): label(c,rows[j],Vector2(mid,377+j*23),16,SILVER,true,false,234)
			if active:
				line(c,Vector2(mid-70,453),140,col)
				diamond(c,Vector2(mid,453),7,col)
		panel(c,HEAL,MINT,s.hp<s.max_hp and HEAL.has_point(mouse))
		label(c,"Q   ·   Лечение +%d вместо дара"%mini(16,ceili(s.max_hp-s.hp)) if s.hp<s.max_hp else "Здоровье полное",Vector2(480,506),16,MINT if s.hp<s.max_hp else SILVER,true)
	else:
		draw_inventory(c)
	panel(c,CLOSE,SILVER,CLOSE.has_point(mouse))
	label(c,"Esc   ·   Отложить" if modal=="pick" else "I   ·   Вернуться",Vector2(480,570),16,MILK,true)
	if modal=="pick": label(c,"C   ·   Вернуться к выбору до выхода из комнаты",Vector2(480,610),14,SILVER,true)

const HOME:=Rect2(67,551,402,46)
const STORE_NAMES:={"shop":"Лавка у кузнеца","relic":"Дар из кладовой","chest":"Сундук перевозчика","home":"Дом у пристани"}
const STORE_CLOSE:=Rect2(365,536,230,41)
var confirm:=-1
var receipt:=""

func stock(c)->Array:
	var s:Dictionary=c.state
	var m:Dictionary=s.market
	var r:Dictionary=s.rites
	var items:=[]
	if modal=="home":
		for i in 3:
			var price:=int(m.home_prices[i])
			var title_text:String=["Непромокаемая сума","Торговый двор","Выучка перевозчика"][i]
			var detail:String=["После гибели сохранишь %d%% вместо %d%%."%[mini(90,m.keep+10),m.keep],
				"Дары в лавках дешевле на 2 осколка за уровень.",
				"+2 к здоровью и +1%% к базовому урону. Ранг %d."%s.rank][i]
			items.append([title_text,detail if price>0 else "Улучшено до предела.",str(price)+" оск." if price>0 else "Макс.",price>0 and s.bank>=price,[3,7,2][i]])
	elif modal=="chest":
		items.append(["Открыть сундук","Внутри отвар и от 4 до 8 осколков.","1 ключ",s.keys>0,7])
	elif modal=="shop" or modal=="relic":
		var ids:Array=[0] if modal=="relic" else [1,-1,-2,2]
		for i in ids.size():
			var index:=int(ids[i])
			var id:=int(m.stock[index]) if index>=0 else -1
			var sold:bool=m.sold[i] if modal=="shop" else m.found
			var price:=int(m.prices[i]) if i<3 and modal=="shop" else 0
			var valid:bool=not sold and price<=s.loot
			var cost:="Дар" if modal=="relic" else ("%d оск."%price if i!=3 else "−12 макс. HP")
			var title_text:="Отвар" if index==-1 else "Медный ключ"
			var detail:="Восстанови до 20 HP. Урон +20% на 4 с." if index==-1 else "Открой сундук или запертую кладовую."
			if index<0:
				valid=valid and int(s.active if index==-1 else s.keys)<255
			elif id<12:
				var rank:=int(r.levels[id])
				title_text=NAMES[id]+("   II" if rank==1 else "   I")
				detail=describe(id,mini(2,rank+1)).replace("\n"," ")
				if rank>=2 and not sold:
					valid=false
					cost="Макс."
				if i==3: valid=valid and s.max_hp>12
			else:
				valid=false
				title_text="Пусто"
				detail=""
			items.append([title_text,detail,"Забрано" if sold else cost,valid,id])
	return items

func store_row(i:int)->Rect2:
	return Rect2(137,135+i*88,686,78)

func trade(c,i:int)->void:
	var items:=stock(c)
	if i==4:
		set_modal(c,"")
		return
	if i<0 or i>=items.size() or not items[i][3]:
		confirm=-1
		return
	if confirm!=i:
		confirm=i
		receipt=""
		return
	var initial:Dictionary=c.state
	c.core.command(("invest:" if modal=="home" else "trade:")+str(i))
	c.refresh()
	confirm=-1
	if c.state==initial: return
	if modal=="chest" or modal=="relic":
		last_award="Отвар и %d осколков"%int(c.state.market.chest_yield) if modal=="chest" else items[i][0]
		award_until=c.clock+2.6
		set_modal(c,"")
		c.add_fx("pickup",c.v(c.state.player),Vector2(105,65),0.50)
		return
	receipt="Куплено   ·   "+str(items[i][0])

func shop_view(c)->void:
	var s:Dictionary=c.state
	var m:Dictionary=s.market
	c.draw_rect(c.screen_rect(),Color("#040e14eb"))
	var items:=stock(c)
	var mouse:Vector2=c.get_local_mouse_position()
	label(c,STORE_NAMES[modal],Vector2(480,53),40,MILK,true,true)
	var money:="Кошелёк  %d     ·     Ключи  %d     ·     Здоровье  %d / %d"%[s.loot,s.keys,s.hp,s.max_hp]
	if modal=="home": money="В запасе  %d    ·    Сохраняется после смерти  %d%%    ·    Ранг  %d"%[s.bank,m.keep,s.rank]
	label(c,money,Vector2(480,96),18,GOLD,true)
	for i in items.size():
		var rect:=store_row(i)
		var entry:Array=items[i]
		var col:=GOLD if entry[3] else Color("#799093")
		if modal=="shop" and i==3 and entry[3]: col=Color("#ef9379")
		if confirm==i: col=MINT
		panel(c,rect,col,rect.has_point(mouse) or confirm==i)
		var id:=int(entry[4])
		var pos:=rect.position
		label(c,str(i+1),pos+Vector2(19,46),16,col,true)
		if id>=0 and id<12: icon(c,id,pos+Vector2(69,39),63)
		else: c.icon("key" if i==2 else "brew",pos+Vector2(69,39),35)
		label(c,entry[0],pos+Vector2(115,32),21,MILK if entry[3] else SILVER,false,true,400)
		label(c,entry[1],pos+Vector2(115,57),15,SILVER,false,false,425)
		label(c,"Подтвердить" if i==confirm else entry[2],pos+Vector2(610,45),16,col,true)
	var note:="Нажми дважды на строку или её номер для покупки"
	if modal=="home": note="Улучшения дома остаются с тобой после смерти."
	if modal=="chest": note="Этот же ключ может понадобиться для кладовой."
	if modal=="relic": note="Дар останется с тобой до конца забега."
	if confirm>=0: note="Повтори выбор    ·    "+str(items[confirm][0])+"    /    "+str(items[confirm][2])
	elif receipt!="": note=receipt
	label(c,note,Vector2(480,509 if items.size()==4 else 443),16,MINT,true)
	panel(c,STORE_CLOSE,SILVER,STORE_CLOSE.has_point(mouse))
	label(c,"Esc   ·   Назад",Vector2(480,563),17,MILK,true)

func stall(c)->void:
	var s:Dictionary=c.state
	if s.stall==null or s.stall.used: return
	var t:Dictionary=s.stall
	var p:Vector2=c.v(t.p)
	var col:=GOLD if t.kind!="relic" else MINT
	soft(c,p,134,85,Color(col,0.28))
	if t.kind=="relic":
		var id:=int(s.market.stock[0])
		if id<12: icon(c,id,p+Vector2(0,-20+sin(c.clock*3)*3),50)
	else:
		c.prop("chest",p+Vector2(0,-11),Vector2(64,54),col.lightened(0.27))
		if t.kind=="shop": c.icon("merchant",p+Vector2(0,-41),32)
	var title_text:String={"shop":"Лавка","chest":"Сундук · 1 ключ","relic":"Дар"}[t.kind]
	if t.near: title_text="L   ·   "+title_text
	var w:float=c.font.get_string_size(title_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+20
	panel(c,Rect2(p.x-w*0.5,p.y+16,w,25),col,t.near)
	label(c,title_text,p+Vector2(0,34),14,col,true)

const HALLS:=[preload("res://assets/watch_hall.webp"),preload("res://assets/salt_hall.webp"),preload("res://assets/kiln_hall.webp")]
const STONE:=preload("res://assets/ritual_floors.webp")
const BEAMS:=preload("res://assets/ritual_beams.webp")
const CUTS:=[Vector2(4,169),Vector2(202,132),Vector2(364,148),Vector2(541,131),Vector2(697,143),Vector2(879,133)]

func ground(c)->void:
	var s:Dictionary=c.state
	var f:=int(s.floor)-1
	var room:=int(s.room)
	var dest:=Rect2(18,30,924,556)
	var tint:Color=[Color("#f9faff"),Color("#bdceda"),Color("#ead2bd")][f]
	if room%2 and f!=1: dest=Rect2(942,30,-924,556)
	if int(c.room_data().kind)==3:
		for i in 3: beam(c,Vector2(171+i*309,-10),310,104,0.0,true)
	if room%3!=1 or int(c.room_data().kind)==3:
		c.draw_texture_rect(HALLS[f],Rect2(26,39,908,542),false)
		for x in [251,711]:
			soft(c,Vector2(x,107),161,174,Color("#ff89213b") if f!=1 else Color("#4bc0ba34"))
	else:
		c.draw_texture_rect_region(STONE,dest,Rect2(2,f*512+3,1020,506),tint)
		for i in 3:
			beam(c,Vector2(171+i*309,67),310,72,0.0,true)
			beam(c,Vector2(171+i*309,573),310,36,0.0)
		for x in [27,933]:
			beam(c,Vector2(x,330),481,31,PI*0.5)
	var base:=Color(0.01,0.026,0.054,0.65)
	var pale:=Color(0.01,0.036,0.06,0.0)
	fade(c,Rect2(18,40,924,100),base,pale,true)
	fade(c,Rect2(18,479,924,107),pale,base,true)
	fade(c,Rect2(18,30,95,556),base,pale)
	fade(c,Rect2(847,30,95,556),pale,base)
	var glow_color:Color=[Color("#ff9a50"),Color("#46ece5"),Color("#ff5524")][f]
	var cold:Color=[Color("#5caecb"),Color("#77c5d2"),Color("#ec983f")][f]
	var w:=0.20+0.026*sin(c.clock*3.1)
	soft(c,Vector2(172 if room%2 else 788,165),360,343,Color(glow_color,w))
	soft(c,Vector2(775 if room%2 else 185,480),373,305,Color(cold,0.12))
	soft(c,Vector2(115,476),191,137,Color(glow_color,w if f!=1 else 0.1))
	soft(c,c.v(s.player),173,118,Color("#ffb45437"))
	for item in s.pickups:
		if int(item.kind) in [1,4]: soft(c,c.v(item.p),82,73,Color(GOLD,0.29))

func beam(c,center:Vector2,w:float,h:float,angle:float,rear:=false)->void:
	var f:=int(c.state.floor)
	var slot:=(f-1)*2+(0 if rear else 1)
	var uv:Vector2=CUTS[slot]
	preload("res://room_view.gd").pose(c,center,angle)
	var rect:=Rect2(-w*0.5,-h*0.5,w,h)
	c.draw_rect(rect,Color("#0c1416"))
	c.draw_texture_rect_region(BEAMS,rect,Rect2(3,uv.x,1530,uv.y),Color("#c1cace") if rear else Color("#abb8c0"))
	c.draw_line(Vector2(-w*0.5,h*0.5),Vector2(w*0.5,h*0.5),Color("#000611bc"),2.0)
	preload("res://room_view.gd").pose(c,Vector2.ZERO)

func tell(c)->void:
	var s:Dictionary=c.state
	var r:Dictionary=s.rites
	var hero:Vector2=c.v(s.player)
	if r.seal!=null:
		var p:Vector2=c.v(r.seal)
		var k:=clampf(1.-float(r.timer)/1.15,0.,1.)
		c.draw_circle(p,66.,Color(0.94,0.08,0.17,0.16+k*0.26))
		c.draw_arc(p,66,0,TAU,55,Color("#fe6d72"),2.,true)
		c.draw_arc(p,66*k,0,TAU,55,Color("#ffd5be"),2.,true)
		for j in 8:
			var dir:=Vector2.from_angle(PI*j/4.0)
			c.draw_line(p+dir*56.,p+dir*69.,Color("#ffceb5"),2.,true)
	if r.guard: c.draw_arc(hero,27,0.2,PI-0.2,20,Color("#b7ffe3"),2.,true)
	if r.charge==100 and not s.enemies.is_empty() and not c.paused and not s.book_open:
		if Input.is_physical_key_pressed(KEY_SHIFT):
			c.draw_arc(hero,float(r.radius),0,TAU,64,Color(GOLD,0.8),1.6,true)
	for shot in s.shots:
		var col:=Color("#fa6b36") if shot.hostile else MINT
		soft(c,c.v(shot.p),42,42,Color(col,0.67))
	for entry in waves:
		var wave:Dictionary=entry.wave
		var start:Vector2=c.v(wave.origin)
		var end:Vector2=c.v(wave.end)
		var t:=clampf((c.clock-entry.at)/0.42,0.,1.)
		var color:=GOLD if wave.kind=="lamp" else Color("#ff733d")
		if wave.kind=="seal": color=Color("#ff4f99")
		if wave.kind=="fork":
			var pts:=PackedVector2Array([start])
			for j in range(1,9):
				pts.append(start.lerp(end,j/9.)+start.direction_to(end).orthogonal()*sin(j*7.5)*12.)
			pts.append(end)
			c.draw_polyline(pts,Color(0.15,0.63,1.,0.4*(1-t)),9.,true)
			c.draw_polyline(pts,Color(0.77,0.99,1.,1.-t),2.3,true)
		elif wave.kind=="trail":
			c.draw_line(start,end,Color(color,0.22*(1.-t)),72.*(1-t),true)
			c.draw_line(start,end,Color(GOLD,0.86*(1.-t)),4.,true)
		else:
			var rad:float=float(wave.radius)
			soft(c,start,2.4*rad,2.4*rad,Color(color,(1.-t)*0.51))
			c.draw_arc(start,rad*(1.-pow(1.-t,4.)),0.,TAU,64,Color(color,1.-t),3.7,true)
			for i in 24:
				var vec:=Vector2.from_angle(i*TAU/24.)
				var dist:=rad*minf(1.,t*2.)*(0.62+0.35*absf(sin(i*3.38)))
				c.draw_line(start+vec*dist,start+vec*(dist+13.*(1.-t)),Color(MILK,1.-t),1.5,true)

func dust(c)->void:
	var s:Dictionary=c.state
	var f:=int(s.floor)
	var k:float=c.clock
	for j in 51:
		var at:=Vector2(38.+fposmod(j*175.3+sin(k*0.7+j)*16.,887.),109.+fposmod(j*49.7-k*(10+(j%8)),448.))
		if f==1:
			at.y=114.+fposmod(j*71.+k*197.,441.)
			c.draw_line(at,at+Vector2(-2,8),Color("#b9dcf11f"),0.85,true)
		else:
			var col:=MINT if f==2 else Color("#ff873f")
			c.draw_circle(at,0.84+0.32*(j%3),Color(col,0.26+sin(k*1.6+j)*0.19))
	if s.hp<0.25*s.max_hp:
		var danger:=Color(0.77,0.06,0.03,0.22+sin(k*4.)*0.06)
		fade(c,Rect2(0,0,76,595),danger,Color(danger,0.0))
		fade(c,Rect2(884,0,76,595),Color(danger,0.0),danger)

func scarf(c,center:Vector2,side:float,angle:float)->void:
	var at:=center+Vector2(-2*side,-11).rotated(angle)
	var wind:float=1.0 if c.hero_moving else 0.3
	var tip:=Vector2(-side*(22+wind*13),9.0-wind*14)
	var pts:=PackedVector2Array()
	var lower:=PackedVector2Array()
	for i in 11:
		var t:=i/10.0
		var point:=at+tip*t+Vector2(0,sin(t*6.8-c.clock*(5.+wind*4.))*t*4.)
		pts.append(point)
		lower.insert(0,point+Vector2(0,7-4*t))
	pts.append_array(lower)
	c.draw_colored_polygon(pts,Color("#ae2228"))
	c.draw_polyline(pts.slice(0,11),Color("#fe6d42"),1.2,true)

func flame(c,p:Vector2)->void:
	var glow_size:=50.+3.*sin(c.clock*7.)+2.*sin(c.clock*19.)
	soft(c,p,glow_size,glow_size,Color("#ff7919a0"))
	soft(c,p,18,22,Color("#ffb126cd"))
	c.draw_circle(p,1.9,Color("#fff9bd"))
	for i in 4:
		var t:=fposmod(c.clock*0.8+i*0.25,1.)
		var h:=p+Vector2(3.2*sin(c.clock*3.+i*8.)+4.*t,-22.*t)
		c.draw_circle(h,0.9,Color(GOLD,1.-t))

func dash_meter(c,p:Vector2)->void:
	var t:=clampf(1.-float(c.state.dash)/1.5,0.,1.)
	if t>=1. and c.state.enemies.is_empty(): return
	var base:=p+Vector2(0,1.0)
	var tone:=MINT if t>=1.0 else Color("#f1cf92")
	c.draw_arc(base,21,0.64,PI-0.64,22,Color("#080e1ad2"),4.0,true)
	if t>0: c.draw_arc(base,21,0.64,0.64+(PI-1.28)*t,22,tone,1.9,true)
	if t>=1.0: diamond(c,base+Vector2(0,21),3.7,Color("#e2fff9"))

func draw_inventory(c)->void:
	var s:Dictionary=c.state
	var r:Dictionary=s.rites
	var w:Dictionary=s.weapon
	label(c,"Инвентарь",Vector2(480,13),34,MILK,true,true)
	label(c,"Этаж %d    ·    Побеждено  %d    ·    Лучшая серия  %d    ·    Осколки  %d    ·    Ключи  %d"%[s.floor,r.kills,r.best,s.loot,s.keys],Vector2(480,41),16,SILVER,true)
	panel(c,Rect2(37,60,322,118),GOLD)
	c.Art.weapon_sprite(c,int(w.kind),Vector2(82,121),74.)
	label(c,str(w.name),Vector2(128,88),19,MILK,false,true,219)
	label(c,"Урон  %.1f    ·    Тир  %d"%[s.current_damage,w.tier],Vector2(128,113),15,GOLD)
	label(c,"Интервал  %.2f с"%w.cooldown,Vector2(128,136),15,SILVER)
	var detail:="Дальность  %d"%w.range
	if w.magazine>0: detail+="   ·   %d/%d"%[s.ammo,w.magazine]
	label(c,detail,Vector2(128,159),14,SILVER)
	panel(c,Rect2(371,60,281,118),GOLD)
	label(c,"Фонарь   ·   %d%%"%r.charge,Vector2(390,88),19,MILK,false,true)
	label(c,"Урон %d    ·    Радиус %d"%[r.power,r.radius],Vector2(390,113),15,GOLD)
	label(c,"ПКМ / X    Погасить снаряды",Vector2(390,136),14,SILVER)
	label(c,"+%d за попадание   ·   Shift  радиус"%(9+3*int(r.levels[7])),Vector2(390,159),14,SILVER,false,false,246)
	panel(c,Rect2(664,60,259,118),MINT)
	c.icon("brew",Vector2(693,94),34)
	c.icon("amulet",Vector2(693,142),34)
	label(c,"Отвары  ×%d"%s.active,Vector2(722,91),16,MILK)
	label(c,"Q   Лечение и усиление",Vector2(722,110),14,MINT)
	label(c,"Обереги  ×%d"%s.passive,Vector2(722,139),16,MILK)
	label(c,"+4,5% урона за каждый",Vector2(722,158),14,MINT)
	var n:=0
	var owned:=[]
	for i in 12:
		if int(r.levels[i])>0: owned.append(i)
	label(c,"Дары забега    ·    %d / 12"%owned.size(),Vector2(480,210),19,GOLD,true,true)
	line(c,Vector2(40,203),299)
	line(c,Vector2(621,203),299)
	for i in owned:
		var col:=Color(TINT[i])
		var rect:=Rect2(38+(n%3)*299,224+floori(n/3.)*78,287,74)
		panel(c,rect,col)
		icon(c,i,rect.position+Vector2(34,37),55)
		label(c,NAMES[i]+("  II" if int(r.levels[i])==2 else "  I"),rect.position+Vector2(69,19),16,MILK,false,true,210)
		var rows:=describe(i,int(r.levels[i])).split("\n")
		for j in rows.size(): label(c,rows[j],rect.position+Vector2(69,36+16*j),14,SILVER,false,false,210)
		n+=1
	if n==0:
		icon(c,6,Vector2(480,333),148)
		label(c,"Первый дар можно найти в кладовой или купить у кузнеца.",Vector2(480,449),18,SILVER,true)
		label(c,"После победы над стражем выбери один из трёх даров.",Vector2(480,477),16,GOLD,true)
	label(c,"После гибели в дом вернётся %d%% осколков."%s.market.keep,Vector2(480,610),15,SILVER,true)
