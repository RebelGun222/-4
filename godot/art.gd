extends RefCounted
## Original generated artwork, normalized into padded WebP atlases.
## All drawing uses the same world coordinates as the Rust simulation.

const SHEETS = {
	"hero": preload("res://assets/hero.webp"),
	"scarecrow": preload("res://assets/scarecrow.webp"),
	"skeleton": preload("res://assets/skeleton.webp"),
	"spirit": preload("res://assets/spirit.webp"),
	"wolf": preload("res://assets/wolf.webp"),
	"lieutenant": preload("res://assets/lieutenant.webp"),
	"temnogob": preload("res://assets/temnogob.webp"),
	"environment": preload("res://assets/environment.webp"),
	"effects": preload("res://assets/effects.webp"),
	"ui": preload("res://assets/ui.webp"),
}
const CELLS = {
	"hero": Vector2i(112,84), "scarecrow": Vector2i(96,76),
	"skeleton": Vector2i(96,76), "spirit": Vector2i(96,76),
	"wolf": Vector2i(96,76), "lieutenant": Vector2i(132,98),
	"temnogob": Vector2i(150,104), "effects": Vector2i(112,64),
	"environment": Vector2i(128,128), "ui": Vector2i(96,96),
}
# [row, frame count]. Blank padded cells are never played.
const ANIMS = {
	"hero": {"idle":[0,8],"walk":[1,8],"axe":[2,8],"staff":[3,8],"bow":[4,8],"dash":[5,8],"hurt":[6,4],"death":[7,8]},
	"scarecrow": {"idle":[0,6],"walk":[1,8],"attack":[2,8],"hurt":[3,4],"death":[4,7]},
	"skeleton": {"idle":[0,6],"walk":[1,8],"attack":[2,8],"hurt":[3,4],"death":[4,8]},
	"spirit": {"idle":[0,6],"walk":[1,8],"attack":[2,8],"hurt":[3,4],"death":[4,5]},
	"wolf": {"idle":[0,6],"walk":[1,8],"attack":[2,8],"hurt":[3,4],"death":[4,6]},
	"lieutenant": {"idle":[0,6],"walk":[1,8],"attack":[2,8],"cast":[3,8],"hurt":[4,4],"death":[5,10]},
	"temnogob": {"idle":[0,8],"walk":[1,8],"summon":[2,10],"cast":[3,10],"slam":[4,10],"hurt":[5,4],"death":[6,11]},
	"effects": {"wisp":[0,8],"rune":[1,8],"slash":[2,8],"staff":[3,8],"ice":[4,8],"void":[5,8],"bolt":[6,8],"impact":[7,8],"enemy_fire":[8,8],"explosion":[9,8],"heal":[10,8],"dash":[11,8],"trap":[12,8],"pickup":[13,8]},
}
const STATIC = {
	"environment": ["floor0","floor1","floor2","floor3","floor4","floor5","floor6","floor7","floor8","wall","pillar","arch","door","locked","stairs","trap_closed","trap_open","crate","crate_broken","debris","candle","candles","skull","pot","mushrooms","foliage","rune_totem","chest","left","right","up","down","portal","red_portal"],
	"ui": ["potion","mana","brew","amulet","relic","shard","mushroom","book","key","lock_key","axe","staff","bow","dash","merchant","chest","trap","boss","panel","banner"],
}
const EXPECTED = {
	"hero":Vector2i(896,672),"scarecrow":Vector2i(768,380),
	"skeleton":Vector2i(768,380),"spirit":Vector2i(768,380),
	"wolf":Vector2i(768,380),"lieutenant":Vector2i(1320,588),
	"temnogob":Vector2i(1650,728),"environment":Vector2i(1024,640),
	"effects":Vector2i(896,896),"ui":Vector2i(768,288),
}

static func validate() -> bool:
	for name in SHEETS:
		var texture: Texture2D = SHEETS[name]
		var expected: Vector2i = EXPECTED[name]
		var cell: Vector2i = CELLS[name]
		if texture == null or texture.get_width() != expected.x or texture.get_height() != expected.y:
			push_error("Invalid atlas dimensions: " + name)
			return false
		if ANIMS.has(name):
			for clip in ANIMS[name]:
				var entry: Array = ANIMS[name][clip]
				if int(entry[1]) <= 0 or int(entry[1]) * cell.x > expected.x or (int(entry[0]) + 1) * cell.y > expected.y:
					push_error("Invalid animation: " + name + "/" + clip)
					return false
		elif STATIC.has(name):
			if STATIC[name].size() > int(expected.x / cell.x) * int(expected.y / cell.y):
				return false
	return true

static func count(sheet: String, clip: String) -> int:
	return int(ANIMS[sheet][clip][1])

static func loop_frame(sheet: String, clip: String, time: float, fps: float) -> int:
	return posmod(int(floor(maxf(time,0.0) * fps)), count(sheet,clip))

static func progress_frame(sheet: String, clip: String, progress: float) -> int:
	return clampi(int(floor(clampf(progress,0.0,1.0)*count(sheet,clip))),0,count(sheet,clip)-1)

static func region(canvas: CanvasItem, sheet: String, index: Vector2i, p: Vector2, size: Vector2, flip: bool = false, tint: Color = Color.WHITE, angle: float = 0.0) -> void:
	var cell: Vector2i = CELLS[sheet]
	var texture: Texture2D = SHEETS[sheet]
	var source := Rect2(Vector2(index*cell),Vector2(cell))
	canvas.draw_set_transform(p,angle,Vector2(-1,1) if flip else Vector2.ONE)
	canvas.draw_texture_rect_region(texture,Rect2(-size*0.5,size),source,tint)
	canvas.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

static func still(canvas: CanvasItem, sheet: String, name: String, p: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	var index: int = STATIC[sheet].find(name)
	if index < 0:
		return
	region(canvas,sheet,Vector2i(index%8,int(index/8)),p,size,false,tint)

static func anim(canvas: CanvasItem, sheet: String, clip: String, frame: int, p: Vector2, size: Vector2, flip: bool = false, tint: Color = Color.WHITE, angle: float = 0.0) -> void:
	var entry: Array = ANIMS[sheet][clip]
	region(canvas,sheet,Vector2i(clampi(frame,0,int(entry[1])-1),int(entry[0])),p,size,flip,tint,angle)
