extends RefCounted

var impacts: Array[Dictionary] = []
const BLOCK_LIFE := .44
var blocks: Array[Dictionary] = []

func reset():
	impacts.clear()
	blocks.clear()

func shift(offset: Vector3):
	for effect in impacts: effect.at -= offset
	for block in blocks: block.at -= offset

func tick(dt: float):
	for i in range(impacts.size()-1,-1,-1):
		impacts[i].age += dt
		if impacts[i].age >= .68: impacts.remove_at(i)
	for i in range(blocks.size()-1,-1,-1):
		blocks[i].age += dt
		if blocks[i].age >= BLOCK_LIFE: blocks.remove_at(i)

func automatic_block(at: Vector3, direction: Vector3):
	blocks.append({"at":at,"direction":direction,"age":0.})

# Project each blade contact after the ASCII pass. A flat world-space pane
# can disappear inside the torso or turn edge-on for a side attack.
func draw_block(hud, g, block: Dictionary):
	var age: float = block.age
	var fade := 1. - smoothstep(.21, BLOCK_LIFE, age)
	var center: Vector2 = g.screen_pos(block.at)
	var side: float = block.direction.dot(g.camera.global_basis.x)
	var pixels := clampf(hud.size.y / g.camera.size, 82., 250.)
	var width := pixels * (.25 - .115 * absf(side))
	var height := pixels * .34
	var advance := smoothstep(0.,.065,age)
	var columns := maxi(4,roundi(width / 5.5))
	var rows := maxi(4,roundi(height / 8.5))
	var flash := 1. - smoothstep(.02,.18,age)
	var glass := PackedVector2Array()
	for sign_x in [-1.,1.]:
		for row in range(-rows,rows+1):
			var y: float = sign_x * row / rows
			var x: float = sign_x * (1. - .24 * pow(absf(y),4.))
			glass.append(center + Vector2(x*width - side*y*y*pixels*.085, y*height + x*side*width*.32))
	hud.draw_colored_polygon(glass,Color(.035,.18,.25,.48*fade*advance))
	# Bend the glass toward the blade. Reveal the rim from the point of impact.
	for row in range(-rows,rows+1):
		var y := float(row) / rows
		var reach := 1. - .24 * pow(absf(y),4.)
		var bend := -side * y*y * pixels * .085
		for column in range(-columns,columns+1):
			var x := float(column) / columns
			var edge := maxf(absf(x)/reach,absf(y))
			if absf(x) > reach + .04: continue
			var opacity := fade * (1. - smoothstep(.48 + .55*advance, .8 + .55*advance, edge))
			opacity *= 1. - smoothstep(.17,.44,age+.08*edge)
			if opacity <= .01: continue
			var at := center + Vector2(x*width + bend, y*height + x*side*width*.32)
			var ice := Color(.42,.77,.91)
			var glyph := ".:;+/:"[posmod(column*13 + row*7 + column*row,6)]
			if edge >= 1. - .65/columns:
				glyph = "-" if absf(y) == 1. else "|"
				ice = Color(.72,.93,1.)
			elif absf(x + y*.45 - .12) < .08 or x*x+y*y < .055:
				glyph = "+" if x*x+y*y < .055 else "/"
				ice = Color(.76,.95,1.)
				opacity *= .64 + flash*.36
			else:
				opacity *= .6
			ice.a = opacity
			hud.draw_char(hud.mono,at+Vector2(-3.,3.),glyph,11,ice)

func impact(g, source, shattered: bool, ward := false):
	if not shattered: return
	var centre: Vector3 = g.story.lini.position if ward else g.hero.position
	var ray: Vector3 = centre.direction_to(source) if source != null else g.facing
	var at := centre + ray * .82 + Vector3.UP*1.23
	if g.frost_shield.visible and not ward:
		at = g.frost_shield.impact_point(source if source != null else centre)
	impacts.append({"at":at,"age":0.})

func draw(hud,g):
	for block in blocks: draw_block(hud,g,block)
	for impact_data in impacts:
		var at: Vector2 = g.screen_pos(impact_data.at)
		var t: float = impact_data.age / .68
		var tint := Color(.58,.88,1.,.88*(1.-t))
		for i in 52:
			var delta := Vector2.from_angle(i*2.4)*(32.+((i*17)%76))
			hud.draw_char(hud.mono,at+delta*t+Vector2.DOWN*t*t*75.,"+*/:x"[i%5],15,tint)
	if not g.guard_ring.visible: return
	var loss: int = 3-g.shield
	for i in loss:
		var angle := 2.4*i+.4
		var normal: Vector3 = g.story.forward.rotated(Vector3.UP,angle)
		var edge: Vector3 = g.hero.position + normal*.8
		var points := PackedVector2Array()
		for j in 7:
			points.append(g.screen_pos(edge + Vector3.UP*(.06+.15*j) + g.story.right*.07*sin(j*4.)))
		hud.draw_polyline(points,Color("#9cdcebab"),1.25,true)
