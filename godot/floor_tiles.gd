extends RefCounted
## Matching periodic edge field + per-variant interior detail. No atlas filtering bleed.
const SIZE := 128
const VARIANTS := 10
const PALETTES := [Color("#545746"),Color("#51434a"),Color("#45414f")]
var tiles: Array[Texture2D] = []

func build() -> void:
	if not tiles.is_empty(): return
	var noise := FastNoiseLite.new()
	noise.frequency = 0.065
	noise.fractal_octaves = 3
	for floor_index in range(3):
		noise.seed = 19231+floor_index*831
		for variant in range(VARIANTS):
			var image := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
			for y in range(SIZE):
				for x in range(SIZE):
					var u := float(x)/float(SIZE-1)
					var v := float(y)/float(SIZE-1)
					# Same edge profile for every tile in a floor; opposite edges match.
					var a := cos(u*TAU)
					var b := cos(v*TAU)
					var c := sin(u*TAU)
					var d := sin(v*TAU)
					var common := noise.get_noise_2d(a*43.0+d*19.0,b*43.0+c*19.0)
					var fine := noise.get_noise_2d(a*110.0+d*75.0,b*110.0+c*75.0)
					var edge := smoothstep(0.0,0.12,minf(minf(u,1.0-u),minf(v,1.0-v)))
					var detail := noise.get_noise_2d(float(x)+variant*173.0,float(y)+variant*97.0)
					var grain := noise.get_noise_2d(float(x)*3.1+variant*151.0,float(y)*3.1)
					var value := common*0.13+fine*0.055+edge*(detail*0.15+grain*0.04)
					var base: Color = PALETTES[floor_index]
					# Earth/moss, weathered stone, ash: different interior colour accents.
					var accent := Color("#6a6846") if floor_index==0 else (Color("#71605b") if floor_index==1 else Color("#625a6c"))
					base = base.lerp(accent,clampf(detail*edge*0.65,0.0,0.55))
					image.set_pixel(x,y,Color(clampf(base.r+value,0.0,1.0),clampf(base.g+value,0.0,1.0),clampf(base.b+value,0.0,1.0)))
			tiles.append(ImageTexture.create_from_image(image))

static func room_seed(sid: String, floor_index: int, room: int) -> int:
	# String hash includes the whole hexadecimal seed, not a rounded JSON number.
	return int(("%s:%d:%d" % [sid,floor_index,room]).hash())

static func tile_index(seed: int, x: int, y: int) -> int:
	return posmod(int(("%d:%d:%d" % [seed,x,y]).hash()),VARIANTS)

func paint(canvas: CanvasItem, floor_index: int, sid: String, room: int) -> void:
	var f := clampi(floor_index,0,2)
	var seed := room_seed(sid,f,room)
	var size := Vector2(884.0/12.0,450.0/6.0)
	for y in range(6):
		for x in range(12):
			var p := Vector2(38.0,108.0)+Vector2(x,y)*size
			canvas.draw_texture_rect(tiles[f*VARIANTS+tile_index(seed,x,y)],Rect2(p,size),false)
	# Sparse room-scale veins, roots and erosion, not repeated on cell boundaries.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(17):
		var p := Vector2(rng.randf_range(70.0,810.0),rng.randf_range(135.0,500.0))
		var points := PackedVector2Array([p])
		for j in range(4):
			p += Vector2(rng.randf_range(14.0,32.0),rng.randf_range(-10.0,10.0))
			p = p.clamp(Vector2(40,110),Vector2(920,556))
			points.append(p)
		var ink := Color(0.15,0.13,0.16,0.20) if f!=0 else Color(0.17,0.18,0.12,0.26)
		canvas.draw_polyline(points,ink,2.0 if f==0 else 1.0,true)
