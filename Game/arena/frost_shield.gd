extends Node3D

const PANEL_WIDTH := 1.08
const PANEL_HEIGHT := 1.88
const SHARED_WIDTH := 1.90
const PARTNER_REACH := 2.6
const FRONT_OFFSET := .86
const FRONT_DOT := .62
const ARC_RATIO := .075
const SEGMENTS := 24
var profile := PackedVector2Array()
var arc_depth := 0.
var glass_ink := ShaderMaterial.new()
var rail_ink := ShaderMaterial.new()
var uprights: Array[MeshInstance3D] = []

func setup():
	glass_ink.shader = preload("res://arena/frost_glass.gdshader")
	rail_ink.shader = glass_ink.shader
	rail_ink.set_shader_parameter("rail",true)
	var glass := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	plane.subdivide_width = SEGMENTS-1
	glass.mesh = plane
	glass.material_override = glass_ink
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.sorting_offset = .1
	add_child(glass)

	# A slender rim keeps the panel legible when the camera sees it edge-on.
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim.albedo_color = Color("#afe3f9e0")
	for side in [-1.0, 1.0]:
		add_rim(Vector3(side * PANEL_WIDTH * .5, 0, 0), Vector3(.043, PANEL_HEIGHT, .055), rim)
		add_rim(Vector3(0, side * PANEL_HEIGHT * .5, 0), Vector3(PANEL_WIDTH + .04, .043, .055), rail_ink)
	hide()

func add_rim(at: Vector3, size: Vector3, material: Material):
	var bar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	if at.x == 0.: box.subdivide_width = SEGMENTS-1
	bar.mesh = box
	bar.position = at
	bar.material_override = material
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bar)
	if at.x != 0.: uprights.append(bar)

func update_guard(hero_position: Vector3, direction: Vector3, active: bool,
		partner := Vector3.INF, lesson_width := 0.):
	var starting := active and not visible
	visible = active
	if not active or direction.is_zero_approx(): return
	var width := PANEL_WIDTH
	var centre := hero_position
	if partner.is_finite():
		# Widen only along the plane, leaving the height and rim unchanged.
		var side := direction.cross(Vector3.UP)
		var lateral := clampf((partner-hero_position).dot(side),-PARTNER_REACH,PARTNER_REACH)
		centre += side * lateral * .5
		width = maxf(SHARED_WIDTH,PANEL_WIDTH + absf(lateral))
	if lesson_width > 0.: width = lesson_width
	var distance := 0. if lesson_width > 0. else FRONT_OFFSET
	position = centre + direction * distance + Vector3.UP * 1.07
	rotation.y = atan2(direction.x, direction.z)
	if profile.is_empty() or not is_equal_approx(width,PANEL_WIDTH * scale.x):
		scale.x = width/PANEL_WIDTH
		arc_depth = width * ARC_RATIO if partner.is_finite() or lesson_width > 0. else 0.
		profile.resize(SEGMENTS+1 if arc_depth > 0. else 2)
		for i in profile.size():
			var x := width*(float(i)/(profile.size()-1)-.5)
			profile[i] = Vector2(x,surface_depth(x))
		for ink in [glass_ink,rail_ink]:
			ink.set_shader_parameter("half_width",width*.5)
			ink.set_shader_parameter("arc_depth",arc_depth)
		for bar in uprights:
			bar.scale.x = 1./scale.x
			bar.position.z = -arc_depth
	if partner.is_finite():
		# Keep a shoulder's clearance even when Lini is slightly ahead.
		var offset := partner-position
		var gap := surface_depth(offset.dot(basis.x.normalized()))-offset.dot(direction)
		position += direction*maxf(0.,.52-gap)
	if starting: reset_physics_interpolation()

func tint(color: Color, style := -1):
	glass_ink.set_shader_parameter("tint",color)
	rail_ink.set_shader_parameter("tint",color)
	glass_ink.set_shader_parameter("style",style)

func surface_depth(x: float) -> float:
	return arc_surface(x,PANEL_WIDTH * scale.x * .5,arc_depth)

static func arc_surface(x: float, half: float, depth: float) -> float:
	if depth <= 0.: return 0.
	var radius := (half*half + depth*depth) / (2.*depth)
	return sqrt(radius*radius - minf(x*x,half*half)) - radius

# Sweep a body against the same strips as the rendered glass. Plane.d is
# the fraction of the movement before contact, normal points back to the body.
const CLEAR := Plane(Vector3.UP,1.)

func overlaps_body(at: Vector3, radius: float) -> bool:
	if not visible or profile.is_empty(): return false
	var offset := at-position
	var p := Vector2(offset.dot(basis.x.normalized()),offset.dot(basis.z.normalized()))
	if absf(p.x) > profile[-1].x+radius+.03 or absf(p.y) > arc_depth+radius+.03: return false
	for i in profile.size()-1:
		var closest := Geometry2D.get_closest_point_to_segment(p,profile[i],profile[i+1])
		if p.distance_to(closest) < radius+.03: return true
	return false

# On activation or a turn, draw the pane closer rather than shoving a
# nearby attacker backwards. Leave the carrier enough space to stand.
func fit_against(carrier: Vector3, at: Vector3, radius: float):
	var forward := basis.z.normalized()
	var along := (at-carrier).dot(forward)
	if along < .48 or not overlaps_body(at,radius): return
	var x := (at-position).dot(basis.x.normalized())
	var room := along-surface_depth(x)-radius-.035
	var current := (position-carrier).dot(forward)
	position -= forward*maxf(0.,current-maxf(.48,room))

func sweep(at: Vector3, motion: Vector3, radius: float) -> Plane:
	if not visible or profile.is_empty(): return CLEAR
	var offset := at-position
	var side := basis.x.normalized()
	var forward := basis.z.normalized()
	var p := Vector2(offset.dot(side),offset.dot(forward))
	var v := Vector2(motion.dot(side),motion.dot(forward))
	radius += .03 # rim
	var extent := profile[-1].x + radius
	if minf(p.y,p.y+v.y) > radius or maxf(p.y,p.y+v.y) < -arc_depth-radius: return CLEAR
	if minf(p.x,p.x+v.x) > extent or maxf(p.x,p.x+v.x) < -extent: return CLEAR
	var first := 1.
	var normal := Vector2.ZERO
	var speed_sq := v.length_squared()
	for i in profile.size():
		var delta := p-profile[i]
		# Round the joins and exposed ends so a dash cannot cut a corner.
		var closing := -delta.dot(v)
		if closing > 0.:
			var gap := delta.length_squared()-radius*radius
			var disc := closing*closing-speed_sq*gap
			if disc > 0.:
				var time := maxf(0.,gap/(closing+sqrt(disc)))
				if time < first:
					first = time
					normal = (delta+v*time).normalized()
		if i == profile.size()-1: break
		var edge := profile[i+1]-profile[i]
		var n := edge.orthogonal().normalized()
		if delta.dot(n) < 0.: n = -n
		var approach := -v.dot(n)
		if approach <= .000001: continue
		var time := maxf(0.,(delta.dot(n)-radius)/approach)
		if time >= first: continue
		var along := (delta+v*time).dot(edge)
		if along >= 0. and along <= edge.length_squared():
			first = time
			normal = n
	if first == 1.: return CLEAR
	return Plane(side*normal.x+forward*normal.y,first)

func impact_point(source: Vector3) -> Vector3:
	var side := basis.x.normalized()
	var limit := (PANEL_WIDTH * scale.x - .18) * .5
	var x := clampf((source-position).dot(side),-limit,limit)
	return position + side*x + basis.z*surface_depth(x) + Vector3.UP*.16

static func blocks(hero_position: Vector3, direction: Vector3, source_position: Vector3) -> bool:
	var toward := source_position - hero_position
	toward.y = 0.0
	return toward.normalized().dot(direction) >= FRONT_DOT
