extends MeshInstance3D

var cloth:=ShaderMaterial.new()
var waist := Vector3.ZERO
var waist_speed := Vector3.ZERO
var hem := Vector3.ZERO
var hem_speed := Vector3.ZERO
var last_yaw := 0.0
var twist := 0.0
var initialized := false

func _ready():
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		for j in 12:
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var u:=(i+float(corner.x))/48.
				var v:=(j+float(corner.y))/12.
				var angle:=lerpf(-2.68,2.68,u)
				var fold:=1.+.095*cos(u*64.)*v
				surface.set_uv(Vector2(u,v))
				surface.add_vertex(Vector3(sin(angle)*lerpf(.37,.59,v)*fold,1.62-v*(1.31+.09*cos(angle)),cos(angle)*lerpf(.27,.48,v)*fold))
	surface.generate_normals()
	mesh=surface.commit()
	cloth.shader=preload("res://arena/coat.gdshader")
	material_override=cloth

func reset_motion():
	waist = Vector3.ZERO
	waist_speed = Vector3.ZERO
	hem = Vector3.ZERO
	hem_speed = Vector3.ZERO
	twist = 0.0
	initialized = false

func update_motion(speed: Vector3, time: float, dt: float, brush := Vector3.ZERO):
	# Keep inertia in world space when the player changes direction.
	var yaw := global_rotation.y
	if initialized:
		twist = clampf(twist - angle_difference(last_yaw, yaw) * .48, -.52, .52)
	last_yaw = yaw
	initialized = true
	twist *= exp(-7.0 * dt)
	var gust := .42 + .29 * sin(time * 1.37) + .13 * sin(time * 2.83)
	var air := Vector3(.18, 0, .08) * gust - speed.limit_length(14.0) * .056
	var contact := brush * Vector3(.17, .18, .17)
	# A tight upper panel pulls a looser hem. Substeps keep both springs
	# stable at lower frame rates and let the hem settle after a dash.
	var left := minf(dt, .1)
	while left > .000001:
		var step := minf(left, 1.0 / 120.0)
		waist_speed += ((air * .29 - waist) * 225.0 - waist_speed * 24.0) * step
		waist += waist_speed * step
		var target := waist + air * .71 + contact
		hem_speed += ((target - hem) * 101.0 - hem_speed * 14.5) * step
		hem += hem_speed * step
		left -= step
	var to_local := global_basis.orthonormalized().inverse()
	cloth.set_shader_parameter("clock", time)
	cloth.set_shader_parameter("waist", to_local * waist)
	cloth.set_shader_parameter("hem_offset", to_local * hem)
	cloth.set_shader_parameter("twist", twist)
