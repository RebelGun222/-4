extends RefCounted

const Water: Texture2D = preload("res://assets/flooded_water.webp")
const Salt: Texture2D = preload("res://assets/salt_floor.webp")
const Ash: Texture2D = preload("res://assets/underfloor.webp")
const W := 960.0
const H := 704.0

static func draw(canvas: CanvasItem, margin: float, top: float, floor_number: int, modal: bool) -> void:
	if margin<1.0: return
	var rock := floor_number>=2
	var base := Color("#182022") if floor_number==2 else Color("#201b1c") if rock else Color("#0e2028")
	for side in [0,1]:
		var left: bool = side==0
		var edge := 0.0 if left else W
		var area := Rect2(edge-margin if left else edge,top,margin,H)
		var art := Salt if floor_number==2 else Ash if rock else Water
		var size := art.get_size()
		var source := Rect2(0.0 if left else size.x*0.71,0.0,size.x*0.29,size.y)
		canvas.draw_rect(area,base)
		canvas.draw_texture_rect_region(art,area,source,Color(0.46,0.54,0.55,0.74) if rock else Color(0.50,0.63,0.65,0.84))

		# Darken toward the perimeter without stripes or detail competing with combat.
		var low := Color(base,0.68 if left else 0.22)
		var high := Color(base,0.22 if left else 0.68)
		canvas.draw_polygon(PackedVector2Array([area.position,Vector2(area.end.x,top),
			area.end,Vector2(area.position.x,area.end.y)]),PackedColorArray([low,high,high,low]))
		if modal: canvas.draw_rect(area,Color(0.02,0.045,0.053,0.52))
