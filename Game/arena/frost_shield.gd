extends Node3D

const PANEL_WIDTH := 1.08
const PANEL_HEIGHT := 1.88
const SHARED_WIDTH := 1.90
const PARTNER_REACH := 2.6
const FRONT_OFFSET := .86
const FRONT_DOT := .62
const ARC_RATIO := .075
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
	plane.subdivide_width = 23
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
	if at.x == 0.: box.subdivide_width = 23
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
	if not is_equal_approx(width,PANEL_WIDTH * scale.x):
		scale.x = width/PANEL_WIDTH
		arc_depth = width * ARC_RATIO if partner.is_finite() or lesson_width > 0. else 0.
		for ink in [glass_ink,rail_ink]:
			ink.set_shader_parameter("half_width",width*.5)
			ink.set_shader_parameter("arc_depth",arc_depth)
		for bar in uprights:
			bar.scale.x = 1./scale.x
			bar.position.z = -arc_depth
	if starting: reset_physics_interpolation()

func tint(color: Color, style := -1):
	glass_ink.set_shader_parameter("tint",color)
	rail_ink.set_shader_parameter("tint",color)
	glass_ink.set_shader_parameter("style",style)

func surface_depth(x: float) -> float:
	if arc_depth <= 0.: return 0.
	var half := PANEL_WIDTH * scale.x * .5
	var radius := (half*half + arc_depth*arc_depth) / (2.*arc_depth)
	return sqrt(radius*radius - minf(x*x,half*half)) - radius

func impact_point(source: Vector3) -> Vector3:
	var side := basis.x.normalized()
	var limit := (PANEL_WIDTH * scale.x - .18) * .5
	var x := clampf((source-position).dot(side),-limit,limit)
	return position + side*x + basis.z*surface_depth(x) + Vector3.UP*.16

static func blocks(hero_position: Vector3, direction: Vector3, source_position: Vector3) -> bool:
	var toward := source_position - hero_position
	toward.y = 0.0
	return toward.normalized().dot(direction) >= FRONT_DOT
