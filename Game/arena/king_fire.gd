extends Node3D

const RADIUS := 1.45
const WARNING := .60
const BURN := 1.65
const DAMAGE := .40

var game
var until_burst := INF
var burning := 0.0
var hit := false
var heat := ShaderMaterial.new()

func setup(host):
	game = host
	heat.shader = preload("res://arena/king_fire.gdshader")
	var patch := MeshInstance3D.new()
	var ground := PlaneMesh.new()
	ground.size = Vector2.ONE * (2.24 * RADIUS)
	patch.mesh = ground
	patch.position.y = .027
	patch.material_override = heat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	var flames := MeshInstance3D.new()
	flames.mesh = flame_mesh()
	flames.material_override = heat
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.extra_cull_margin = 1.0
	add_child(flames)
	stop()

func flame_mesh() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = 712
	# Crossed, cut-out sheets fill the circle with layered pixel flames.
	# Each sheet has its own animation phase and an extra row for embers.
	for i in 13:
		var distance := sqrt(float(i) / 13.0)
		var base := Vector3.FORWARD.rotated(Vector3.UP, i * 2.39996) * distance * RADIUS * random.randf_range(.65,.83)
		var height := 2.1 - .83 * distance
		for layer in 2:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, layer * PI / 2.0 + .47 + random.randf_range(-.45,.45))
			var seed := random.randf_range(1.0, 30.0)
			for uv: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				mesh.set_uv(uv)
				mesh.set_uv2(Vector2(seed, distance))
				var root := base + axis * (uv.x - .5) * .84
				mesh.add_vertex(root + Vector3.UP * uv.y * height)
	return mesh.commit()

func stop():
	until_burst = INF
	burning = 0.0
	hit = false
	hide()

func start():
	stop()
	until_burst = game.run_rng.randf_range(5.0, 9.0)

func tick(dt: float):
	until_burst -= dt
	if not visible and until_burst <= WARNING:
		# Lock the mark to the ground once. A moving player can escape.
		position = game.hero.position
		reset_physics_interpolation()
		show()
		game.audio.play("ready", .58)
	if until_burst <= 0.0:
		burning = BURN
		hit = false
		until_burst += game.run_rng.randf_range(5.0, 9.0)
		game.audio.play("fire")
	if not visible: return
	heat.set_shader_parameter("clock", game.timer)
	if burning <= 0.0:
		heat.set_shader_parameter("intensity", 0.0)
		heat.set_shader_parameter("charge", 1.0 - until_burst / WARNING)
		return
	var intensity := smoothstep(0.0, .12, BURN - burning + dt) * smoothstep(0.0, .35, burning)
	heat.set_shader_parameter("intensity", maxf(.01, intensity))
	burning = maxf(0.0, burning - dt)
	if burning <= 0.0: hide()
	if not hit and not game.hidden_now and position.distance_squared_to(game.hero.position) <= RADIUS * RADIUS:
		hit = true
		game.receive_damage(game.maximum * DAMAGE, true, position)
