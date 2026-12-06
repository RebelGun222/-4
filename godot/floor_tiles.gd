extends RefCounted
## Universal opaque square tiles. Every opposite edge is pixel-identical within a floor.
## Logical grid is unchanged; compositing first avoids fractional-coordinate sampling seams.
const MATERIALS = preload("res://assets/floor_materials.webp")
const SIZE := 128
const VARIANTS := 10
var tiles: Array[Texture2D] = []
var tile_images: Array[Image] = []
var room_cache: Dictionary = {}
var shade_cache: Dictionary = {}

func build() -> void:
	if not tiles.is_empty(): return
	var source: Image = MATERIALS.get_image()
	source.convert(Image.FORMAT_RGB8)
	for f in range(3):
		for variant in range(VARIANTS):
			var cell := source.get_region(Rect2i(variant*SIZE,f*SIZE,SIZE,SIZE))
			tile_images.append(cell)
			tiles.append(ImageTexture.create_from_image(cell))

static func room_seed(sid: String, floor_index: int, room: int) -> int:
	return int(("%s:%d:%d" % [sid,floor_index,room]).sha256_buffer().decode_u32(0))

static func tile_index(seed: int, x: int, y: int) -> int:
	return int(("%d:%d:%d" % [seed,x,y]).sha256_buffer().decode_u32(0))%VARIANTS

func compose(floor_index: int, seed: int) -> Image:
	var image := Image.create(SIZE*12,SIZE*6,false,Image.FORMAT_RGB8)
	for y in range(6):
		for x in range(12):
			var tile: Image = tile_images[floor_index*VARIANTS+tile_index(seed,x,y)]
			image.blit_rect(tile,Rect2i(0,0,SIZE,SIZE),Vector2i(x*SIZE,y*SIZE))
	return image

func room_shade(f: int, seed: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed & 0x7fffffff
	noise.frequency = 0.048
	noise.fractal_octaves = 3
	var image := Image.create(192,96,false,Image.FORMAT_RGBA8)
	for y in range(96):
		for x in range(192):
			var n := noise.get_noise_2d(float(x),float(y))
			var amount := absf(n)*0.34
			var dark := Color("#171a16") if f==0 else (Color("#271b18") if f==1 else Color("#191525"))
			var light := Color("#77794b") if f==0 else (Color("#8d6958") if f==1 else Color("#77738e"))
			var shade := light if n>0.0 else dark
			shade.a=amount
			image.set_pixel(x,y,shade)
	return ImageTexture.create_from_image(image)

func paint(canvas: CanvasItem, floor_index: int, sid: String, room: int) -> void:
	var f := clampi(floor_index,0,2)
	var seed := room_seed(sid,f,room)
	var key := "%d:%d" % [f,seed]
	if not room_cache.has(key):
		if room_cache.size()>=4:
			var oldest: String = str(room_cache.keys()[0])
			room_cache.erase(oldest)
			shade_cache.erase(oldest)
		room_cache[key]=ImageTexture.create_from_image(compose(f,seed))
		shade_cache[key]=room_shade(f,seed)
	var rect := Rect2(38,108,884,450)
	canvas.draw_texture_rect(room_cache[key],rect,false)
	canvas.draw_texture_rect(shade_cache[key],rect,false)
	# Sparse natural fissures and roots are laid over multiple cells, never along grid lines.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(9):
		var p := Vector2(rng.randf_range(70.0,790.0),rng.randf_range(135.0,495.0))
		var points := PackedVector2Array([p])
		for j in range(5):
			p += Vector2(rng.randf_range(12.0,35.0),rng.randf_range(-18.0,18.0))
			p = p.clamp(Vector2(40,110),Vector2(920,556))
			points.append(p)
		var ink := Color(0.13,0.12,0.15,0.25) if f!=0 else Color(0.15,0.15,0.08,0.32)
		canvas.draw_polyline(points,ink,2.0 if f==0 else 1.2,true)
