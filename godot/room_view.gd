extends RefCounted

# All gameplay coordinates, including collisions, stay in the native room.
# Only the presentation and the inverse pointer mapping know about the crop.
const BOUNDS := Rect2(31,40,898,536)
const VISIBLE_HEIGHT := 505.0

static func camera(screen:Rect2, feet:Vector2) -> Transform2D:
	var zoom := maxf(screen.size.x/BOUNDS.size.x,screen.size.y/VISIBLE_HEIGHT)
	var extent := screen.size/zoom
	var t := Vector2(smoothstep(105.0,855.0,feet.x),smoothstep(153.0,495.0,feet.y))
	# Keep standard widescreen nearly still while following on non-native aspects.
	var corner := BOUNDS.position+(BOUNDS.size-extent)*t
	return Transform2D(0.0,Vector2.ONE*zoom,0.0,screen.position-corner*zoom)

# Godot's draw_set_transform replaces the whole draw matrix. Preserve the
# camera across local twists of the sprites, door leaves and floor details.
static func pose(c:CanvasItem, at:Vector2, angle:=0.0, size:=Vector2.ONE) -> void:
	var basis:Transform2D=c.get_meta(&"room_view",Transform2D.IDENTITY)
	c.draw_set_transform_matrix(basis*Transform2D(angle,size,0.0,at))
