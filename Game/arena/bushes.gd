extends MultiMeshInstance3D

const RADIUS := 2
const WIDTH := RADIUS * 2 + 1
const PER_CELL := 3
const PIXEL := .092
const CAPACITY := WIDTH * WIDTH * PER_CELL
var slots: Array[Vector2i] = []
var previous_origin := Vector2i.ZERO
var wind := ShaderMaterial.new()
var clumps := PackedVector3Array()

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = make_bush()
	multimesh.instance_count = CAPACITY
	slots.resize(WIDTH * WIDTH)
	clumps.resize(CAPACITY)
	multimesh.visible_instance_count = 0
	wind.shader = preload("res://arena/leaves.gdshader")
	material_override = wind

func make_bush() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 3917
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Root each blade separately in a loose cluster. Short, sparse shoots
	# soften the perimeter without adding a rectangular patch of ground.
	for blade in 22:
		var angle := blade * 2.39996 + random.randf_range(-.24,.24)
		var radial := Vector3.FORWARD.rotated(Vector3.UP, angle)
		var spread := sqrt(float(blade) / 22.0)
		var base := radial * spread * random.randf_range(.48,.85)
		var across := radial.rotated(Vector3.UP, random.randf_range(-.93,.93))
		var length := random.randi_range(9, 13) - roundi(7.0 * pow(spread, 3.0))
		var tone := random.randf_range(.69, 1.0)
		var phase := random.randf_range(-1.4,1.4)
		var width := random.randf_range(.77,1.05) * PIXEL
		for row in length:
			var offset := int(row >= 3) + int(row >= 7) - int(row >= 10)
			var columns := 1 if row == 0 or row >= length - 2 or length < 6 else 2
			var origin := base + (across * offset + Vector3.UP * row) * PIXEL
			var shade := tone * (1.15 if row == length - 1 else 1.0)
			for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var pixel := origin + across * (corner.x - .5) * width * columns + Vector3.UP * corner.y * PIXEL
				mesh.set_uv(Vector2(shade, pixel.y))
				mesh.set_uv2(Vector2(phase, float(row) / length))
				mesh.add_vertex(pixel)
	return mesh.commit()

func populate(game, streaming := false):
	var random := RandomNumberGenerator.new()
	var keep: bool = streaming and previous_origin == game.map_origin
	previous_origin = game.map_origin
	var origin: Vector3 = game.story.origin()
	# A cell keeps the same instance slots until it leaves the field. A normal
	# crossing replaces just one row or column, leaving visible grass untouched.
	for x in range(-RADIUS, RADIUS + 1):
		for y in range(-RADIUS, RADIUS + 1):
			var cell: Vector2i = game.active_cell + Vector2i(x, y)
			var slot := posmod(cell.x,WIDTH) + WIDTH*posmod(cell.y,WIDTH)
			if keep and slots[slot] == cell: continue
			slots[slot] = cell
			random.seed = hash(cell)
			for i in PER_CELL:
				var index := slot * PER_CELL + i
				var offset := Vector3(random.randf_range(-5.6,5.6), 0, random.randf_range(-5.6,5.6))
				var scale_factor := random.randf_range(.64,1.35)
				var phase := random.randf()
				var point: Vector3 = Vector3(cell.x,0,cell.y) * game.GRID + offset
				var at: Vector2 = game.story.route(point)
				var excluded := point.length_squared() < 7.0 or offset.distance_to(Vector3(-4.9,0,4.1)) < 1.5
				if game.story_run:
					var courtyard: Vector2 = game.story.MANSION - Vector2(0., 3.)
					excluded = excluded or absf(at.x) < 1.7 or absf(at.y - game.story.wall_depth(at.x)) < 2.0 or at.distance_to(courtyard) < 18.0 or game.story.mansion_blocked(at, 2.0)
				if excluded:
					clumps[index] = Vector3.ZERO
					multimesh.set_instance_transform(index,Transform3D(Basis.IDENTITY,Vector3.DOWN*4.))
					continue
				var basis_3d := Basis(Vector3.UP, phase * TAU).scaled(Vector3.ONE * scale_factor)
				var local_point: Vector3 = point - origin
				clumps[index] = Vector3(local_point.x, scale_factor, local_point.z)
				multimesh.set_instance_transform(index, Transform3D(basis_3d, local_point))
				multimesh.set_instance_custom_data(index, Color(phase, scale_factor * .5, 0.0))
	multimesh.visible_instance_count = CAPACITY
	brush_at(game.hero.position, game.timer)

# Horizontal components push the cloth away from the densest contact.
# Height carries the amount of lift even when grass surrounds both legs.
func brush_at(feet: Vector3, clock: float) -> Vector3:
	var center := Vector2(feet.x, feet.z)
	wind.set_shader_parameter("feet", center)
	wind.set_shader_parameter("clock", clock)
	var pressure := Vector2.ZERO
	var lift := 0.0
	for clump in clumps:
		if clump.y == 0.: continue
		var away := center - Vector2(clump.x, clump.z)
		var reach := .57 + .65 * clump.y
		if away.length_squared() >= reach * reach: continue
		var amount := (1.0 - smoothstep(.08, reach, away.length())) * minf(1.0, clump.y)
		pressure += away.normalized() * amount
		lift = maxf(lift, amount)
	pressure = pressure.limit_length(1.0)
	return Vector3(pressure.x, lift, pressure.y)
