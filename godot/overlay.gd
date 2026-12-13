extends RefCounted

const Art=preload("res://art.gd")
const Sluice=preload("res://sluice_charge.gd")
const Portraits=preload("res://assets/portraits.webp")
const Gold:=Color("#f4c884")
const Paper:=Color("#fff2da")
const Teal:=Color("#93e7da")
const Black:=Color("#060c12")
const Brass:=Color("#ab7740")

func text(c,line:String,p:Vector2,size:int,tint:Color,center:=false,ornate:=false,limit:=960.)->void:
	var font:Font=c.rites.HEAD if ornate else c.font
	var w:=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	while w>limit and size>11:
		size-=1
		w=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if center: p.x-=w*0.5
	c.draw_string_outline(font,p.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(Black,tint.a*0.91))
	c.draw_string(font,p.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func portrait(c,p:Vector2,r:float,id:int)->void:
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var tile:=Vector2(id%2,floori(id/2.0))*0.5
	for i in 64:
		var v:=Vector2.from_angle(i*TAU/64.)
		pts.append(p+v*r)
		uv.append(tile+Vector2.ONE*0.25+v*0.244)
	c.draw_circle(p,r+5,Black,true,-1,true)
	c.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,Portraits)
	for j in 2:
		c.draw_arc(p,r+2.6,j*PI,(j+1)*PI,48,Brass if j==0 else Gold,2.1,true)
	c.draw_arc(p,r-0.3,0,TAU,64,Color("#ffe89e8a"),1.,true)
	for i in 4:
		var a:=p+Vector2.from_angle(i*PI*0.5)*(r+3)
		c.rites.diamond(c,a,4.7,Black)
		c.rites.diamond(c,a,3.2,Gold)

func meter(c,p:Vector2,w:float,h:float,portion:float,base:Color,shine:Color)->void:
	var r:=Rect2(p,Vector2(w,h))
	var tip:=p+Vector2(w,h*0.5)
	var rim:=PackedVector2Array([p,p+Vector2(w,0),tip+Vector2(h*0.55,0),r.end,p+Vector2(0,h),p])
	c.draw_colored_polygon(rim,Color("#27151a"))
	c.draw_polyline(rim,Black,5.5,true)
	c.draw_polyline(rim,Brass,1.8,true)
	var ww:=clampf(portion,0.,1.)*(w-3.)
	if ww>0.01:
		var fill:=Rect2(p+Vector2(1.5,1.5),Vector2(ww,h-3))
		c.rites.fade(c,fill,shine,base,true)
		c.draw_line(fill.position,fill.position+Vector2(ww,0),Color("#fff0d791"),1,true)
		c.draw_line(fill.end,fill.end-Vector2(0,h-3),shine,1,true)
	c.rites.diamond(c,tip+Vector2(h*0.52,0),4.3,Gold)

# Hide nonessential controls while any live actor or projectile is underneath.
# Mouse hit testing uses exactly the same predicate as the visible minimap.
func busy(c,bounds:Rect2)->bool:
	var cam:Transform2D=c.world_camera()
	var hit:=bounds.grow(10.)
	if hit.intersects(cam*Rect2(c.v(c.state.player)-Vector2(26,61),Vector2(52,76))): return true
	for e in c.state.enemies:
		var size:=Vector2(98,115) if int(e.kind)>=2 else Vector2(44,71)
		if hit.intersects(cam*Rect2(c.v(e.p)-size*Vector2(0.5,0.87),size)): return true
	for shot in c.state.shots:
		if shot.hostile and hit.has_point(cam*c.v(shot.p)): return true
	return false

func health(c,screen:Rect2)->void:
	var o:=screen.position
	var s:Dictionary=c.state
	var r:Dictionary=s.rites
	var hp:=float(s.hp)/maxf(1.,s.max_hp)
	var light:=float(r.charge)*0.01
	var quiet:=busy(c,Rect2(o,Vector2(289,80)))
	if quiet:
		meter(c,o+Vector2(16,12),128,10,hp,Color("#88202a"),Color("#ff6851"))
		meter(c,o+Vector2(16,26),90,7,light,Color("#a85517"),Color("#ffda78"))
		text(c,c.health_text(s),o+Vector2(157,27),15,Paper)
		return
	c.rites.soft(c,o+Vector2(93,39),481,159,Color("#000611d3"))
	meter(c,o+Vector2(71,23),185,20,hp,Color("#891324"),Color("#ff594b"))
	meter(c,o+Vector2(71,51),141,11,light,Color("#9a490c"),Color("#ffdc62"))
	text(c,c.health_text(s),o+Vector2(168,38),14,Paper,true)
	text(c,"ПКМ" if light>=1. else "%d%%"%r.charge,o+Vector2(229,62),13,Gold)
	portrait(c,o+Vector2(49,44),30.5,0)
	if r.guard: c.draw_arc(o+Vector2(49,44),37.5,0.,TAU,70,Teal,2.2,true)
	if r.night: text(c,"ЗАТМЕНИЕ",o+Vector2(92,84),12,Color("#ff958e"))

func map_and_wallet(c,screen:Rect2)->void:
	var s:Dictionary=c.state
	var bounds:Rect2=c.minimap_panel()
	var right:=Vector2(screen.end.x,screen.position.y)
	if busy(c,bounds): return
	var hot:=bounds.has_point(c.get_local_mouse_position())
	c.rites.soft(c,bounds.get_center(),316,230,Color("#020812fa"))
	if hot: c.rites.line(c,bounds.position+Vector2(4,23),bounds.size.x-8,Gold)
	text(c,"Этаж %d"%s.floor,bounds.position+Vector2(8,17),16,Paper,false,true)
	text(c,"Tab",bounds.position+Vector2(103,17),14,Gold if hot else Color("#dcceb2"))
	c.draw_minimap()
	if not busy(c,Rect2(right+Vector2(-169,108),Vector2(157,30))):
		c.icon("shard",right+Vector2(-139,122),23)
		text(c,str(int(s.loot)),right+Vector2(-120,128),16,Paper)
		c.icon("key",right+Vector2(-68,122),23)
		text(c,str(int(s.keys)),right+Vector2(-51,128),16,Paper)

func inventory_rect(screen:Rect2)->Rect2:
	return Rect2(screen.end-Vector2(184,62),Vector2(174,49))

func can_open_inventory(c,point:Vector2)->bool:
	var rect:=inventory_rect(c.screen_rect())
	return rect.has_point(point) and c.state.pickup_target==null and c.forge_dialogue_card().is_empty() and not busy(c,rect)

func equipment(c,screen:Rect2)->void:
	var s:Dictionary=c.state
	var kit:Dictionary=c.combat_hud_items(s)
	var left:=Vector2(screen.position.x,screen.end.y)
	var p:=left+Vector2(44,-40)
	if not busy(c,Rect2(left+Vector2(0,-83),Vector2(232,83))):
		c.rites.soft(c,p+Vector2(36,0),390,140,Color("#00030be6"))
		c.draw_circle(p,25,Color("#081118d4"))
		c.draw_arc(p,25,0.,TAU,64,Brass,1.6,true)
		Art.weapon_sprite(c,int(s.weapon.kind),p,43.)
		text(c,str(s.weapon.name),p+Vector2(37,-3),16,Paper,false,true,164)
		var detail:String=kit.bolts if kit.bolts!="" else "Урон  %.1f"%s.current_damage
		text(c,detail,p+Vector2(37,18),14,Gold)
		if kit.brew!="": text(c,kit.brew,left+Vector2(25,-83),15,Teal)
		if kit.boost!="": text(c,kit.boost,left+Vector2(25,-104),14,Teal)
	var n:=0
	for level in s.rites.levels: n+=int(level)
	if not busy(c,inventory_rect(screen)):
		var pending:bool=not s.rites.offer.is_empty()
		var value:="C    Выбрать дар" if pending else "I    Инвентарь" if n==0 else "I    Дары  ·  %d"%n
		var point:=screen.end-Vector2(96,32)
		c.rites.soft(c,point,277,81,Color("#030b11e8"))
		var hot:=inventory_rect(screen).has_point(c.get_local_mouse_position())
		c.icon("book",point+Vector2(-67,-5),26)
		text(c,value,point+Vector2(12,0),15,Gold if pending or hot else Paper,true)
	if c.debug_hitboxes:
		text(c,"SID %s   ·   T%d   ·   %.2f с   ·   %d дальн."%[s.seed_text,s.weapon.tier,s.weapon.cooldown,s.weapon.range],Vector2(480,-17),14,Paper,true)

func boss_panel(screen:Rect2)->Rect2:
	return Rect2(screen.get_center().x-190,screen.end.y-84,380,74)

func boss(c,screen:Rect2)->bool:
	for e in c.state.enemies:
		var name_in_hud:String=c.boss_name(e,int(c.state.floor))
		if name_in_hud.is_empty(): continue
		var area:=boss_panel(screen)
		var p:=area.position
		var health_ratio:=float(e.hp)/float(e.max)
		if busy(c,area):
			meter(c,Vector2(screen.get_center().x-109,screen.end.y-13),218,8,health_ratio,Color("#8c273f"),Color("#ff7652"))
			return true
		c.rites.soft(c,area.get_center(),620,158,Color("#010710ee"))
		meter(c,p+Vector2(48,43),310,14,health_ratio,Color("#83162c"),Color("#ff7041"))
		portrait(c,p+Vector2(35,38),26,int(c.state.floor))
		text(c,name_in_hud,p+Vector2(74,33),19,Paper,false,true)
		text(c,"%d%%"%ceili(health_ratio*100.),p+Vector2(339,32),15,Gold,true)
		return true
	return false

func directions(c,screen:Rect2)->void:
	var cam:Transform2D=c.world_camera()
	var safe:=screen.grow(-14.)
	if c.state.enemies.is_empty():
		for i in 4:
			var gate:Dictionary=c.room_gate(i)
			if gate.is_empty(): continue
			var at:Vector2=cam*c.GATE_LIPS[i]
			if screen.has_point(at): continue
			var center:=at.clamp(safe.position,safe.end)
			if gate.status in ["locked","key_ready"]:
				c.icon("key",center,22)
			else:
				var d:=center.direction_to(at)
				var n:=d.orthogonal()*8.
				c.draw_polyline(PackedVector2Array([center+n-d*6,center,center-n-d*6]),Gold,2.7,true)
	for e in c.state.enemies:
		var at:Vector2=cam*(c.v(e.p)-Vector2(0,20))
		if screen.has_point(at): continue
		var tip:=at.clamp(safe.position,safe.end)
		var d:=tip.direction_to(at)
		var n:=d.orthogonal()
		var pts:=PackedVector2Array([tip,tip-d*11+n*6,tip-d*11-n*6])
		c.draw_colored_polygon(pts,Color("#ff8b67"))
		c.draw_circle(tip-d*14,2.,Paper)

func prompt(c,screen:Rect2,is_boss:bool)->void:
	var s:Dictionary=c.state
	var note:String=c.hud_note()
	var pos:=Vector2(screen.get_center().x,screen.end.y-34)
	var welcome:bool=s.hearth_shelter!=null
	if welcome:
		note="WASD   ход      ЛКМ / J   удар      Пробел   рывок      ПКМ / X   вспышка"
	elif is_boss:
		pos.y-=65
		note=""
		for e in s.enemies:
			if Sluice.recovery_open(e.get("charge")): note="Контрудар  +25%"
			elif e.get("ring")!=null or s.arena_strike!=null: note=c.hud_note()
			elif int(e.kind)==3 and float(e.hp)<=float(e.max)*0.45: note="Двойные трещины"
	elif c.clock<c.rites.award_until and c.rites.last_award!="":
		note=c.rites.last_award
	elif s.stall!=null and s.stall.near and not s.stall.used:
		note="L   ·   "+str(c.rites.STORE_NAMES[s.stall.kind])
	elif note.begins_with("Дарья:") or note.begins_with("Кузнец:") or note.begins_with("ЛКМ · удар"):
		return
	if note=="": return
	var w:=minf(screen.size.x-495,c.font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24)
	if busy(c,Rect2(pos-Vector2(w/2.,23),Vector2(w,36))):
		if not s.enemies.is_empty() and not is_boss: return
		pos.y=screen.position.y+106
		if busy(c,Rect2(pos-Vector2(w/2.,23),Vector2(w,36))): return
	c.rites.soft(c,pos+Vector2(0,-4),w*1.6,87,Color("#020811ef"))
	text(c,note,pos,15 if welcome else 16,Paper,true,false,w-18)

func paint(c)->void:
	var screen:Rect2=c.screen_rect()
	var s:Dictionary=c.state
	health(c,screen)
	map_and_wallet(c,screen)
	directions(c,screen)
	var is_boss:=boss(c,screen)
	if s.pickup_target!=null and not c.ember_receipt_active():
		var mix:Dictionary=c.pickup_combat_footer()
		var y:float=screen.end.y-58
		if (c.world_camera()*c.v(s.player)).y>y-120: y=screen.position.y+159
		var at:=Vector2(screen.get_center().x,y)
		var item:Dictionary=s.pickups[int(s.pickup_target)]
		c.rites.soft(c,at,830,159,Color("#00050dff"))
		if mix.is_empty():
			var w:Dictionary=item.weapon
			text(c,"E    %s    ·    Т%d"%[w.name,w.tier],at+Vector2(0,-10),20,Gold,true,true)
			var line:="Вместо %s   ·   %.2f → %.2f с"%[s.weapon.name,s.weapon.cooldown,w.cooldown]
			if s.pickup_damage!=null: line+="   ·   Урон %.1f → %.1f"%[s.current_damage,s.pickup_damage]
			text(c,line,at+Vector2(0,13),15,Paper,true)
			text(c,c.weapon_detail(item),at+Vector2(0,33),14,Teal,true)
		else:
			text(c,mix.note,at+Vector2(0,-12),16,Paper,true)
			text(c,mix.weapon,at+Vector2(0,10),17,Gold,true)
			text(c,mix.comparison,at+Vector2(0,30),15,Teal,true)
		return
	var talk:Dictionary=c.forge_dialogue_card()
	if not talk.is_empty():
		c.draw_forge_dialogue(talk)
		return
	equipment(c,screen)
	prompt(c,screen,is_boss)
	if int(s.rites.streak)>1 and s.rites.chain_left>0.0 and not s.enemies.is_empty() and not busy(c,Rect2(439,screen.position.y,82,57)):
		text(c,"×%d"%int(s.rites.streak),Vector2(480,screen.position.y+43),25,Gold,true,true)
