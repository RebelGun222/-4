extends RefCounted
## Original generated artwork, normalized into padded WebP atlases.
## All drawing uses the same world coordinates as the Rust simulation.

const SHEETS = {
	"gatekeeper": preload("res://assets/floor_guards.webp"),
	"chained_bell": preload("res://assets/floor_guards.webp"),
	"wicker": preload("res://assets/drowned_foes.webp"),
	"salt_widow": preload("res://assets/drowned_foes.webp"),
	"salt_breaker": preload("res://assets/salt_foes.webp"),
	"salt_weigher": preload("res://assets/salt_foes.webp"),
	"kiln_hound": preload("res://assets/undercroft_foes.webp"),
	"ash_mourner": preload("res://assets/undercroft_foes.webp"),
	"wall_caps": preload("res://assets/wall_caps.webp"),
	"ferryman": preload("res://assets/ferryman.webp"),
	"furnace": preload("res://assets/furnace.webp"),
	"doors": preload("res://assets/doors.webp"),
	"weapons_clean": preload("res://assets/weapons_clean.webp"),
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
	"gatekeeper": Vector2i(256,256),
	"chained_bell": Vector2i(256,256),
	"wicker": Vector2i(256,256),
	"salt_widow": Vector2i(256,256),
	"salt_breaker": Vector2i(256,256),
	"salt_weigher": Vector2i(256,256),
	"kiln_hound": Vector2i(256,256),
	"ash_mourner": Vector2i(256,256),
	"wall_caps": Vector2i(258,80),
	"ferryman": Vector2i(256,256),
	"furnace": Vector2i(256,256),
	"doors": Vector2i(320,320),
	"weapons_clean": Vector2i(256,256),
	"hero": Vector2i(180,136),
	"scarecrow": Vector2i(112,88),
	"skeleton": Vector2i(112,88),
	"spirit": Vector2i(112,88),
	"wolf": Vector2i(112,88),
	"lieutenant": Vector2i(144,108),
	"temnogob": Vector2i(160,112),
	"environment": Vector2i(288,288),
	"effects": Vector2i(180,112),
	"ui": Vector2i(192,192),
}
# [row, frame count]. Blank padded cells are never played.
const ANIMS = {
	"gatekeeper": {"idle":[0,1],"walk":[0,2,1],"hurt":[0,1,3],"attack":[1,3],"death":[1,1,3]},
	"chained_bell": {"idle":[2,1],"walk":[2,2,1],"hurt":[2,1,3],"attack":[3,3],"death":[3,1,3]},
	"wicker": {"idle":[0,1],"walk":[0,3,1],"attack":[1,2],"hurt":[1,1,2],"death":[1,1,3]},
	"salt_widow": {"idle":[2,1],"walk":[2,3,1],"attack":[3,2],"hurt":[3,1,2],"death":[3,1,3]},
	"salt_breaker": {"idle":[0,1],"walk":[0,3,1],"attack":[1,2],"hurt":[1,1,2],"death":[1,1,3]},
	"salt_weigher": {"idle":[2,1],"walk":[2,3,1],"attack":[3,2],"hurt":[3,1,2],"death":[3,1,3]},
	"kiln_hound": {"idle":[0,1],"walk":[0,3,1],"attack":[1,2],"hurt":[1,1,2],"death":[1,1,3]},
	"ash_mourner": {"idle":[2,1],"walk":[2,3,1],"attack":[3,2],"hurt":[3,1,2],"death":[3,1,3]},
	"furnace": {"idle":[0,4],"walk":[1,4],"slam":[2,4],"cast":[3,2,0],"hurt":[3,1,1],"death":[3,2,2]},
	"ferryman": {"idle":[0,4],"walk":[1,4],"strike":[2,4],"hurt":[3,1],"death":[3,4]},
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
	"gatekeeper": Vector2i(1024,1024),
	"chained_bell": Vector2i(1024,1024),
	"wicker": Vector2i(1024,1024),
	"salt_widow": Vector2i(1024,1024),
	"salt_breaker": Vector2i(1024,1024),
	"salt_weigher": Vector2i(1024,1024),
	"kiln_hound": Vector2i(1024,1024),
	"ash_mourner": Vector2i(1024,1024),
	"wall_caps": Vector2i(1032,80),
	"ferryman": Vector2i(1024,1024),
	"furnace": Vector2i(1024,1024),
	"doors": Vector2i(1280,1280),
	"weapons_clean": Vector2i(768,256),
	"hero": Vector2i(1440,1088),
	"scarecrow": Vector2i(896,440),
	"skeleton": Vector2i(896,440),
	"spirit": Vector2i(896,440),
	"wolf": Vector2i(896,440),
	"lieutenant": Vector2i(1440,648),
	"temnogob": Vector2i(1760,784),
	"environment": Vector2i(2304,1440),
	"effects": Vector2i(1440,1568),
	"ui": Vector2i(1536,576),
}
# Source alpha bounds exclude the extra padding introduced by high-resolution packing.
const PROP_BOUNDS = {
	"floor0": Rect2(74,74,142,142),
	"floor1": Rect2(72,72,141,142),
	"floor2": Rect2(71,72,142,143),
	"floor3": Rect2(72,72,142,143),
	"floor4": Rect2(72,72,141,143),
	"floor5": Rect2(72,72,142,142),
	"floor6": Rect2(72,72,143,142),
	"floor7": Rect2(72,72,142,142),
	"floor8": Rect2(72,72,141,142),
	"wall": Rect2(3,85,269,112),
	"pillar": Rect2(91,50,98,190),
	"arch": Rect2(17,43,244,195),
	"door": Rect2(29,45,224,190),
	"locked": Rect2(32,46,221,189),
	"stairs": Rect2(34,57,212,182),
	"trap_closed": Rect2(77,97,132,94),
	"trap_open": Rect2(78,90,129,106),
	"crate": Rect2(82,81,119,131),
	"crate_broken": Rect2(70,79,146,133),
	"debris": Rect2(74,106,130,82),
	"candle": Rect2(106,92,65,105),
	"candles": Rect2(88,92,100,104),
	"skull": Rect2(100,103,84,79),
	"pot": Rect2(102,98,79,89),
	"mushrooms": Rect2(92,106,94,82),
	"foliage": Rect2(87,105,106,82),
	"rune_totem": Rect2(65,53,156,187),
	"chest": Rect2(46,54,198,192),
	"left": Rect2(75,83,127,124),
	"right": Rect2(73,83,125,124),
	"up": Rect2(74,84,128,123),
	"down": Rect2(76,84,129,123),
	"portal": Rect2(53,62,181,162),
	"red_portal": Rect2(62,62,157,162),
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
				var start := int(entry[2]) if entry.size()>=3 else 0
				if int(entry[1]) <= 0 or start < 0 or (start+int(entry[1])) * cell.x > expected.x or (int(entry[0]) + 1) * cell.y > expected.y:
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
	preload("res://room_view.gd").pose(canvas,p,angle,Vector2(-1,1) if flip else Vector2.ONE)
	canvas.draw_texture_rect_region(texture,Rect2(-size*0.5,size),source,tint)
	preload("res://room_view.gd").pose(canvas,Vector2.ZERO,0.0,Vector2.ONE)

static func still(canvas: CanvasItem, sheet: String, name: String, p: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	var index: int = STATIC[sheet].find(name)
	if index < 0:
		return
	var cell_index := Vector2i(index%8,int(index/8))
	if sheet=="environment" and PROP_BOUNDS.has(name):
		var cell: Vector2i = CELLS[sheet]
		var local: Rect2 = PROP_BOUNDS[name]
		var source := Rect2(Vector2(cell_index*cell)+local.position,local.size)
		var dest_size: Vector2 = size
		if not name.begins_with("floor"):
			var scale_factor: float = minf(size.x/local.size.x,size.y/local.size.y)
			dest_size = local.size*scale_factor
		canvas.draw_texture_rect_region(SHEETS[sheet],Rect2(p-dest_size*0.5,dest_size),source,tint)
		return
	region(canvas,sheet,cell_index,p,size,false,tint)

static func anim(canvas: CanvasItem, sheet: String, clip: String, frame: int, p: Vector2, size: Vector2, flip: bool = false, tint: Color = Color.WHITE, angle: float = 0.0) -> void:
	var entry: Array = ANIMS[sheet][clip]
	var start := int(entry[2]) if entry.size()>=3 else 0
	region(canvas,sheet,Vector2i(start+clampi(frame,0,int(entry[1])-1),int(entry[0])),p,size,flip,tint,angle)

# Columns in wall_caps are masonry, open, barred and padlocked.
static func wall_column(open: bool, locked: bool, exists: bool) -> int:
	if not exists: return 0
	if locked: return 3
	return 1 if open else 2

static func wall_cap(canvas: CanvasItem, column: int, p: Vector2, length: float, thickness: float, angle: float, tint: Color) -> void:
	region(canvas,"wall_caps",Vector2i(column,0),p,Vector2(length,thickness),false,tint,angle)

# Tight source rectangles keep the front-facing northern facade continuous.
static func north_wall(canvas: CanvasItem, column: int, p: Vector2, size: Vector2, tint: Color) -> void:
	var source := Rect2(979,67,280,245) if column==0 else Rect2((column-1)*320+23,17,273,298)
	canvas.draw_texture_rect_region(SHEETS.doors,Rect2(p-size*0.5,size),source,tint)

static func weapon_sprite(canvas: CanvasItem, kind: int, p: Vector2, size: float, angle: float = 0.0, tint: Color = Color.WHITE) -> void:
	region(canvas,"weapons_clean",Vector2i(clampi(kind,0,2),0),p,Vector2(size,size),false,tint,angle)

static func prop_size(name: String, limit: Vector2) -> Vector2:
	if not PROP_BOUNDS.has(name): return limit
	var bounds: Rect2 = PROP_BOUNDS[name]
	return bounds.size * minf(limit.x/bounds.size.x,limit.y/bounds.size.y)
