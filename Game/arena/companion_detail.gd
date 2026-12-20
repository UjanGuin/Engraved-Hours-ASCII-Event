extends RefCounted

const DURATION := 1.32
var trail: MultiMeshInstance3D
var motes: MultiMeshInstance3D
var remaining := 0.

func setup(actor):
	# A little reflected light keeps dark hair and cloth readable at the
	# edge of the arena without changing Lini's face in the close-up.
	for view in actor.body.find_children("*","MeshInstance3D",true,false):
		var mat = view.material_override
		if mat is StandardMaterial3D and mat.albedo_color.get_luminance() < .55:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = .42
	trail = particles(actor,72)
	motes = particles(actor,32)

func particles(actor: Node3D, count: int) -> MultiMeshInstance3D:
	var view := MultiMeshInstance3D.new()
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	data.mesh = bead
	data.instance_count = count
	data.visible_instance_count = 0
	view.multimesh = data
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	view.material_override = ink
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.top_level = true
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	actor.add_child(view)
	view.global_transform = Transform3D.IDENTITY
	return view

func begin():
	remaining = DURATION

func hide_traces():
	remaining = 0.
	if is_instance_valid(trail): trail.multimesh.visible_instance_count = 0
	if is_instance_valid(motes): motes.multimesh.visible_instance_count = 0

func update(hero: Node3D, steps: Array[Dictionary], dt: float):
	var data := trail.multimesh
	var count := 0
	for step in steps:
		if count+3 > data.instance_count: break
		var fade := smoothstep(0.,1.38,step.life)
		for j in 3:
			var at: Vector3 = step.at + step.direction*(j-1)*.072
			at.y = .016
			var size := (.064+.019*j)*fade
			data.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3(size,.027,size)),at))
			data.set_instance_color(count,Color("#241f22").lerp(Color("#b29485"),fade))
			count += 1
	data.visible_instance_count = count
	if remaining <= 0.: return
	remaining = maxf(0.,remaining-dt)
	var body: Node3D = hero.get_node("Body")
	var arm: Node3D = body.get_node("OffArm")
	data = motes.multimesh
	count = 0
	# Stagger the pinpoints along the posed sleeve, over the shoulder
	# and into the collar. Both colour and area fade at the neckline.
	for i in data.instance_count:
		var u := (DURATION-remaining-.46*i/(data.instance_count-1))/.86
		if u <= 0. or u >= 1.: continue
		var lane := sin(i*2.4)
		var offset := Vector3(-.157+lane*.079,0.,.194+.062*lane)
		offset.z *= .48+.52*smoothstep(0.,.18,u)
		var at := arm.to_global(offset + Vector3.DOWN*.59*maxf(0.,1.-u/.65))
		if u > .65:
			var v := (u-.65)/.35
			at = at.lerp(body.to_global(Vector3(-.10,arm.position.y+.18,.255)),v)
			at.y += .065*sin(v*PI)
		var fade := smoothstep(0.,.17,u)*(1.-smoothstep(.67,1.,u))
		var radius := (.082+.026*sin(i*7.+u*11.))*fade
		var shade := Color("#ffe4a2").lerp(Color("#b3a08c"),smoothstep(.47,.96,u))
		data.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3.ONE*radius),at))
		data.set_instance_color(count,shade)
		count += 1
	data.visible_instance_count = count
