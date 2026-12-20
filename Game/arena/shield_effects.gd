extends RefCounted

var impacts: Array[Dictionary] = []

func reset():
	impacts.clear()

func shift(offset: Vector3):
	for effect in impacts: effect.at -= offset

func tick(dt: float):
	for i in range(impacts.size()-1,-1,-1):
		impacts[i].age += dt
		if impacts[i].age >= .68: impacts.remove_at(i)

func impact(g, source, shattered: bool, ward := false):
	var centre: Vector3 = g.story.lini.position if ward else g.hero.position
	var ray: Vector3 = centre.direction_to(source) if source != null else g.facing
	var radius := 3. if g.home.active and not ward else .82
	var at := centre + ray * radius
	if g.hard_mode and not ward and not g.home.intangible():
		var tangent: Vector3 = g.facing.cross(Vector3.UP)
		at = centre + g.facing*.86 + tangent*ray.dot(tangent)*radius*.66
	impacts.append({"at":at + Vector3.UP*1.23,"age":0.,"broken":shattered})

func draw(hud,g):
	for impact_data in impacts:
		var at: Vector2 = g.screen_pos(impact_data.at)
		var t: float = impact_data.age / .68
		var tint := Color(.58,.88,1.,.88*(1.-t))
		for k in 3:
			var r := t*92.-k*12.
			if r > 0.: hud.draw_arc(at,r,0.,TAU,42,tint,1.4,true)
		if impact_data.broken:
			for i in 52:
				var delta := Vector2.from_angle(i*2.4)*(32.+((i*17)%76))
				hud.draw_char(hud.mono,at+delta*t+Vector2.DOWN*t*t*75.,"+*/:x"[i%5],15,tint)
	if g.shield <= 0 or (g.hard_mode and not g.home.intangible()): return
	var loss: int = (4 if g.home.active else 3)-g.shield
	for i in loss:
		var angle := 2.4*i+.4
		var normal: Vector3 = g.story.forward.rotated(Vector3.UP,angle)
		var edge: Vector3 = g.hero.position + normal * (2.96 if g.home.active else .8)
		var points := PackedVector2Array()
		for j in 7:
			points.append(g.screen_pos(edge + Vector3.UP*(.06+.15*j) + g.story.right*.07*sin(j*4.)))
		hud.draw_polyline(points,Color("#9cdcebab"),1.25,true)
