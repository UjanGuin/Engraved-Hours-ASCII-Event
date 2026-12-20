extends RefCounted

const GLYPHS := "@#HNxao+;:=/|*"
const SETTLE := .56
var origin: Vector3
var king: bool
var age := 0.
var lifetime: float
var starts := PackedVector3Array()
var ends := PackedVector3Array()
var timing := PackedFloat32Array()
var colors := PackedColorArray()
var debris: MultiMeshInstance3D

func _init(foe, screen_up: Vector3):
	origin = foe.body.position
	king = foe.role == "king"
	var scale: float = foe.body.scale.x
	var weight := clampf(inverse_lerp(.79, 1.12, scale), 0., 1.)
	lifetime = 2.1 if king else SETTLE + lerpf(1., 1.8, weight)
	var count := 860 if king else roundi(340. * scale)
	var rng := RandomNumberGenerator.new()
	var tint := Color("#ff8348") if king else Color(foe.TINT[foe.kind])
	for i in count:
		# Sample boots, torso, shoulders and head in the fallen fighter's pose.
		var h := rng.randf_range(.06, 2.36)
		var width := .24 if h > 1.84 else (.48 if h > 1.26 else .35)
		var x := rng.randf_range(-width, width)
		if h < .78: x = signf(x) * (.09 + absf(x)*.55)
		var start: Vector3 = foe.body.basis * Vector3(x, h, rng.randf_range(-.21, .21))
		starts.append(start)
		var angle := rng.randf() * TAU
		var radial := Vector3(cos(angle), 0., sin(angle))
		if king:
			ends.append(radial * rng.randf_range(.7, 4.) + Vector3.UP * rng.randf_range(3., 7.))
			timing.append(rng.randf_range(.56, 1.))
		else:
			var radius := pow(rng.randf(), .68)
			var height := (1. - radius) * rng.randf()
			var point := (radial * radius * .57 + Vector3.UP * (.025 + .42 * height)) * scale
			ends.append(point)
			# Follow the projected slope from the crest to the near edge.
			timing.append(smoothstep(-.21, .40, point.dot(screen_up) / scale))
		colors.append(tint.lerp(Color("#ffebbf"), rng.randf()*.78))

func scatter(parent: Node3D, corrupted: bool):
	# The ink pass turns these flecks into glyphs after scene depth testing.
	debris = MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.instance_count = starts.size()
	var quad := QuadMesh.new()
	quad.size = Vector2(.054,.073)
	batch.mesh = quad
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://arena/debris.gdshader")
	ink.set_shader_parameter("duration",lifetime - SETTLE)
	for i in starts.size():
		var a := starts[i]
		var b := ends[i]
		if corrupted: b.y = .017
		var flight := .24 + .32 * clampf(a.y / 2.65,0.,1.)
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,b))
		var offset := a - b
		batch.set_instance_custom_data(i,Color(offset.x,offset.y,offset.z,flight))
		var tint := colors[i].darkened(.64)
		if corrupted: tint = Color("#632025") if i % 6 == 0 else Color("#363237")
		batch.set_instance_color(i,Color(tint,timing[i]))
	debris.multimesh = batch
	debris.material_override = ink
	debris.custom_aabb = AABB(Vector3(-2,-1,-2), Vector3(4,5,4))
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	debris.position = origin
	parent.add_child(debris)

func dispose():
	if debris: debris.queue_free()

func draw(canvas: Control, game, font: Font):
	if not king: return
	# Combat uses an orthographic camera. Project the axes once per cloud.
	var base: Vector2 = game.screen_pos(origin)
	var right: Vector2 = game.screen_pos(origin + Vector3.RIGHT) - base
	var up: Vector2 = game.screen_pos(origin + Vector3.UP) - base
	var back: Vector2 = game.screen_pos(origin + Vector3.BACK) - base
	var pixels := clampi(roundi(right.length() * .078), 8, 18)
	var center := Vector2(-.28, .32) * pixels
	var feet: Vector2 = game.screen_pos(game.hero.position)
	var body_height := up.length() * 2.3
	var behind: bool = (origin - game.hero.position).dot(game.PITCH) < 0.
	var progress := age / lifetime
	for i in starts.size():
		var flight := progress / timing[i]
		if flight >= 1.: continue
		var position := starts[i] + ends[i] * flight
		position += Vector3(sin(i + flight*6.), 0., cos(i + flight*6.)) * flight * .48
		var opacity := 1. - smoothstep(.48, 1., flight)
		if opacity <= 0.: continue
		var at := base + right * position.x + up * position.y + back * position.z
		if behind:
			var nearest := Vector2(feet.x, clampf(at.y, feet.y - body_height, feet.y))
			opacity *= smoothstep(.08, .23, at.distance_to(nearest) / body_height)
		canvas.draw_char(font, at + center, GLYPHS[i % GLYPHS.length()], pixels, Color(colors[i], opacity * .86))
