extends RefCounted

# Local +Z faces the courtyard. PalaceStory shares these foundation dimensions.
const HALF := 48.0
const FRONT := 3.6
const REAR := 28.0
const HALL := 3.6
const ENTRY := 3.65
const STONE := Color("#424957")
const SHADE := Color("#222735")
const TRIM := Color("#858480")
const BRONZE := Color("#957147")
const GOLD := Color("#d6ad62")
const RED := Color("#632630")
const LIGHT := Color("#ffb54e")

var batches := {}

func piece(kind: String, at: Vector3, size: Vector3, color: Color, tilt := 0.0):
	var key := kind + ("_lit" if color == LIGHT else "")
	if not batches.has(key): batches[key] = []
	var axes := Basis(Vector3.BACK, tilt) * Basis.from_scale(size)
	batches[key].append([Transform3D(axes, at), color])

func block(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, tilt := 0.0):
	piece("box", Vector3(x,y,z), Vector3(w,h,d), color, tilt)

# Batch repeated masonry, lamps and windows by shape to keep draw calls low.
func flush(street: Node3D, parent: Node3D):
	for key: String in batches:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = street.mesh_for(key.trim_suffix("_lit"))
		batch.instance_count = batches[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, batches[key][i][0])
			batch.set_instance_color(i, batches[key][i][1])
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .92
		if key.ends_with("_lit"):
			mat.emission_enabled = true
			mat.emission = Color("#db7632")
			mat.emission_energy_multiplier = .8
		var view := MultiMeshInstance3D.new()
		view.multimesh = batch
		view.material_override = mat
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(view)
	batches.clear()

func dome(x: float, y: float, z: float, span: float):
	var base := Vector3(x,y,z)
	piece("cylinder", base, Vector3(span,.45,span), GOLD)
	piece("ball", base + Vector3.UP * span * .12, Vector3(span,span * .84,span), STONE)
	piece("cone", base + Vector3.UP * span * .54, Vector3(span * .53,span * .48,span * .53), BRONZE)
	piece("ball", base + Vector3.UP * span * .74, Vector3.ONE * span * .12, GOLD)
	piece("cone", base + Vector3.UP * span * .90, Vector3(.45,span * .33,.45), GOLD)

func window(x: float, y: float, z: float):
	block(x,y,z,1.6,3.2,.24,SHADE)
	block(x,y+1.55,z,1.12,1.12,.26,SHADE,PI*.25)
	block(x,y,z+.15,.86,2.69,.14,LIGHT)
	block(x,y+1.32,z+.15,.6,.6,.15,LIGHT,PI*.25)
	block(x,y,z+.25,.13,2.85,.1,BRONZE)
	block(x,y+.52,z+.25,1,.13,.1,BRONZE)
	block(x,y-1.56,z+.2,2,.26,.65,TRIM)

func wing(side: float):
	var width := HALF - ENTRY
	var x := side * (HALF + ENTRY) * .5
	block(x,8.5,(FRONT-REAR)*.5,width,17,FRONT+REAR,STONE)
	for y in [.6,5.9,11.4,17.0]:
		block(x,y,FRONT,width,.48,.85,TRIM)
		block(x,y+.28,FRONT,width,.10,.92,BRONZE)
	for bay in 10:
		var column := side * (ENTRY + .75 + bay * 4.5)
		block(column,8.5,FRONT,1.25,17,.93,SHADE)
		piece("cylinder",Vector3(column,8.5,FRONT+.24),Vector3(1.04,17,1.04),TRIM)
		for y in [.5,1.2,5.65,11.14,16.6]:
			block(column,y,FRONT+.2,1.48,.3,1.37,BRONZE)
		for y in [3.1,8.55,14.05]:
			window(column+side*2.25,y,FRONT+.05)
		block(column,17.8,FRONT-.2,1.75,1.38,1.23,STONE)
		block(column,18.5,FRONT-.2,1.85,.16,1.38,GOLD)
	# Stepped towers above the long galleries.
	for t in 3:
		var axis := side * (11.1 + 16.0*t)
		var height := 28.0 - (t % 2)*5.0
		block(axis,(17+height)*.5,-2.5,8.9,height-17,10,STONE)
		for level in range(18,int(height)+1,5):
			block(axis,level,-2.5,9.7,.54,10.85,TRIM)
			block(axis,level+.32,-2.5,9.8,.14,11,GOLD)
			if level < height:
				for dx in [-2.6,0,2.6]: window(axis+dx,level+2.4,2.55)
		dome(axis,height+.3,-2.5,8.7)
	# Suspended lanterns frame the opening at the normal combat zoom.
	var jamb := side * (ENTRY + .75)
	block(jamb,4.85,4.55,1.05,6.1,.15,RED)
	block(jamb,3.5,4.66,.58,.58,.1,GOLD,PI*.25)
	block(jamb,2.05,4.9,.11,1.48,.13,BRONZE)
	piece("ball",Vector3(jamb,2.28,5.02),Vector3(.62,.87,.62),LIGHT)
	for y in [1.84,2.72]:
		piece("cylinder",Vector3(jamb,y,5.02),Vector3(.76,.13,.76),GOLD)

func build(street: Node3D, mansion: Node3D, roof: Node3D):
	for side in [-1.,1.]: wing(side)
	block(0,8.5,-(REAR+HALL)*.5,ENTRY*2,17,REAR-HALL,SHADE)
	# Keep floor inlays under the attack warning, feet and fire.
	block(0,.004,4,ENTRY*2,.008,15,RED.darkened(.48))
	for side in [-1.,1.]:
		for x in [2.8,3.21]:
			block(x*side,.012,4,.08,.007,15,BRONZE)
		for i in 11:
			block(3.01*side,.015,-2.7+i*1.34,.25,.008,.25,GOLD)
		for i in 5:
			block(side*8.1,.047+i*.07,7.4-i*.61,8.8,.09+i*.14,.61,TRIM if i%2==0 else STONE)
	flush(street,mansion)
	# A vaulted opening, central keep and high gilded crown.
	block(0,13,(FRONT-REAR)*.5,ENTRY*2,8,FRONT+REAR,STONE)
	for i in 15:
		var angle := PI * (i+.5)/15.0
		block(cos(angle)*3.89,6.5+sin(angle)*3.89,FRONT,.84,1.18,1.1,BRONZE if i%2 else GOLD,angle-PI*.5)
	for x in [-2.3,0,2.3]: window(x,14,FRONT+.05)
	block(0,24,-14,23,14,17,STONE)
	for y in [17.0,23.8,31.0]:
		block(0,y,-14,24,.66,18,TRIM)
		block(0,y+.43,-14,24.2,.2,18.2,GOLD)
	for x in range(-9,10,3):
		for y in [20.3,27.3]: window(x,y,-5.42)
	dome(0,31.6,-14,16.4)
	flush(street,roof)
