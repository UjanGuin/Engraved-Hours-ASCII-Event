extends RefCounted

# Local +Z faces the courtyard. PalaceStory shares these foundation dimensions.
const HALF := 48.0
const FRONT := 3.6
const REAR := 96.0
const HALL := 3.6
const ENTRY := 3.65
const WALL_X := HALF + 18.
const WALL_REAR := REAR + 16.
const WALL_LENGTH := 352.
const STONE := Color("#53566c")
const SHADE := Color("#222236")
const TRIM := Color("#998d81")
const BRONZE := Color("#956636")
const GOLD := Color("#e6b368")
const RED := Color("#91283e")
const LIGHT := Color("#ffb04d")
const ROOF := Color("#273d66")
const RIDGE := Color("#46577b")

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

func window(x: float, y: float, z: float):
	block(x,y,z,1.6,3.2,.24,SHADE)
	block(x,y+1.55,z,1.12,1.12,.26,SHADE,PI*.25)
	block(x,y,z+.15,.86,2.69,.14,LIGHT)
	block(x,y+1.32,z+.15,.6,.6,.15,LIGHT,PI*.25)
	block(x,y,z+.25,.13,2.85,.1,BRONZE)
	block(x,y+.52,z+.25,1,.13,.1,BRONZE)
	block(x,y-1.56,z+.2,2,.26,.65,TRIM)

func pennant(x: float, y: float, z: float, size: float):
	block(x,y+size*.57,z,.1,size*1.22,.1,BRONZE)
	for i in 6:
		var t := float(i)/5.
		var height := size*(.46 - .23*t)
		block(x+size*(.085+.165*i),y+size*(.91-.14*t+.045*sin(6.*t)),z+.12*sin(t*5.),size*.17,height,.17,RED if i != 1 else GOLD)

func spire(x: float, y: float, z: float, width: float, height: float):
	var base := Vector3(x,y,z)
	piece("cylinder",base, Vector3(width,.37,width),TRIM)
	piece("cylinder",base+Vector3.UP*.29,Vector3(width*1.05,.25,width*1.05),BRONZE)
	piece("cone",base+Vector3.UP*(.4+height*.5),Vector3(width,height,width),ROOF)
	for i in 4:
		var t := (i+1)*.16
		var diameter := width*(1.03-t)
		piece("cylinder",base+Vector3.UP*(.38+t*height),Vector3(diameter,.16,diameter),RIDGE)
	piece("ball",base+Vector3.UP*(height+.41),Vector3.ONE*.44,GOLD)
	pennant(x,y+height+.42,z,clampf(width*.35,1.8,3.4))

func tower(x: float, z: float, bottom: float, top: float, width: float, peak: float):
	var height := top-bottom
	var center := Vector3(x,bottom+height*.5,z)
	piece("cylinder",center,Vector3(width,height,width),STONE)
	for y in [bottom+.4, top-4.6, top-.7]:
		piece("cylinder", Vector3(x,y,z),Vector3(width*1.08,.48,width*1.08), TRIM)
	for i in 12:
		var a := TAU*i/12.
		var r := width*.49
		var at := Vector3(x+r*sin(a),top-2.65,z+r*cos(a))
		if i%2 == 0:
			piece("cylinder",at,Vector3(width*.115,2.7,width*.115),SHADE)
			piece("cylinder",at+Vector3(sin(a)*.13,0,cos(a)*.13),Vector3(width*.07,2.1,width*.07),LIGHT)
		else:
			piece("cylinder",at,Vector3(width*.09,3.46,width*.09),TRIM)
	spire(x,top,z,width*1.22,peak)

func pitched_roof(x: float, y: float, z: float, width: float, depth: float, height: float):
	# Receding courses of slate with stone gable ends.
	var rows := ceili(height/.55)
	for i in rows:
		var t := float(i)/rows
		var span := width*(1.-t)
		var level := y+height*(i+.5)/rows
		block(x,level,z,span,height/rows,depth,STONE)
		for side in [-1.,1.]:
			var tile_width := width / rows + .14
			block(x+side*span*.5,level,z,tile_width,height/rows+.09,depth+.76,ROOF if i%3 != 0 else RIDGE)
			block(x+side*span*.5,level,z+depth*.5+.42,tile_width,.56,.16,TRIM)
	block(x,y+height,z,.69,.36,depth+.9,BRONZE)
	for side in [-1.,1.]:
		block(x+side*width*.48,y-.21,z,.76,.42,depth+.84,SHADE)

func battlements(x: float, y: float, z: float, width: float):
	block(x,y,z,width,.68,1.,TRIM)
	var count := roundi(width/2.)
	for i in count:
		var at := x-width*.5+width*(i+.5)/count
		block(at,y+.86,z,1.03,1.21,.86,STONE)
		block(at,y+1.48,z,1.14,.16,.98,TRIM)
		block(at,y-.67,z,.62,.8,.69,TRIM)

func wing(side: float):
	var width := HALF-ENTRY
	var x := side*(HALF+ENTRY)*.5
	block(x,8.5,(FRONT-REAR)*.5,width,17,FRONT+REAR,STONE)
	for y in [.6,5.9,11.4,16.4]:
		block(x,y,FRONT,width,.44,.81,TRIM)
		block(x,y+.26,FRONT,width,.1,.84,BRONZE)
	for bay in 10:
		var column := side*(ENTRY+.75+bay*4.5)
		block(column,8.5,FRONT,1.25,17,.93,SHADE)
		piece("cylinder",Vector3(column,8.5,FRONT+.24),Vector3(1.04,17,1.04),TRIM)
		for y in [.5,1.2,5.65,11.14,16.6]:
			block(column,y,FRONT+.2,1.48,.3,1.37,BRONZE)
		for level in 3:
			var y := 3.1 + level*5.45
			if (bay+level)%4 != 2:
				window(column+side*2.25,y,FRONT+.05)
			else:
				block(column+side*2.25,y,FRONT,1.42,3.15,.25,SHADE)
				block(column+side*2.25,y,FRONT+.13,.27,3.22,.19,TRIM)
	battlements(x,17.,FRONT,width)
	# Each wing recedes in terraces toward the central sanctuary.
	var gallery := side*26.
	block(gallery,19.5,-45.,20.,5.,79.,STONE)
	for i in 5:
		window(gallery+(i-2)*3.7,19.52,-5.43)
	pitched_roof(gallery,22.,-45.,20.,79.,7.8)
	for z in [-21.,-59.]:
		block(gallery,21.,z,26.,8.,8.,STONE)
		pitched_roof(gallery,25.,z,26.,8.,8.7)
		for i in 7:
			window(gallery+(i-3)*3.56,22.,z+4.05)
	tower(side*32.,-38.,24.,32.,6.4,7.8)
	tower(side*11.,-1.5,16.,27.,6.,7.8)
	tower(side*42.6,-2.,15.,23.,8.,8.)
	# Lanterns and hanging banners frame the main arch.
	var jamb := side*(ENTRY+.75)
	block(jamb,4.85,4.55,1.05,6.1,.15,RED)
	block(jamb,3.5,4.66,.58,.58,.1,GOLD,PI*.25)
	block(jamb,2.05,4.9,.11,1.48,.13,BRONZE)
	piece("ball",Vector3(jamb,2.28,5.02),Vector3(.62,.87,.62),LIGHT)
	for y in [1.84,2.72]:
		piece("cylinder",Vector3(jamb,y,5.02),Vector3(.76,.13,.76),GOLD)
	for i in 5:
		block(side*(ENTRY+.12),.58+i*1.24,FRONT+.13,.49,1.16,.62,TRIM)
		for j in 3:
			var stone := STONE.lightened(.055) if (i+j)%2 == 0 else STONE
			block(side*(ENTRY-.09),.58+i*1.24,FRONT-1.18-j*2.15,.14,1.19,2.1,stone)
	for z in [1.55, -1.65]:
		var mount := side*(ENTRY-.32)
		block(mount,2.52,z,.36,1.73,.65,SHADE)
		piece("ball",Vector3(mount-side*.18,2.56,z),Vector3(.41,.73,.41),LIGHT)
		for y in [2.19, 2.93]:
			piece("cylinder",Vector3(mount-side*.18,y,z),Vector3(.49,.11,.49),GOLD)
	for y in [.6,5.9,11.4,17.0]:
		block(side*HALF,y,-REAR*.5,.86,.48,REAR,TRIM)
	for bay in 16:
		var z := -.5-bay*6.
		block(side*HALF,8.5,z,.94,17.,1.24,SHADE)
		piece("cylinder",Vector3(side*(HALF+.24),8.5,z),Vector3(1.04,17,1.04),TRIM)
		for y in [3.1,8.55,14.05]:
			block(side*HALF,y,z-3.,.32,3.44,1.96,SHADE)
			block(side*(HALF+.16),y,z-3.,.14,2.81,1.14,LIGHT)
			block(side*(HALF+.28),y,z-3.,.16,2.92,.14,BRONZE)
		for i in 3:
			block(side*HALF,17.7,z-i*2.,.84,1.42,1.15,TRIM)
	for z in [-28.,-56.,-86.]:
		tower(side*43.,z,16.,24.,8.,8.2)

func keep():
	block(0,22.,-41.,24.,10.,72.,STONE)
	for y in [17.3,22.,26.9]:
		block(0,y,-41.,24.5,.5,72.5,TRIM)
	for x in range(-9,10,3):
		for y in [19.5,24.5]: window(x,y,-4.9)
	pitched_roof(0.,27.,-41.,24.,72.,11.)
	window(0.,31.,-4.92)
	for side in [-1.,1.]:
		tower(side*10.,-17.,25.,35.,4.3,7.)
		tower(side*10.,-49.,25.,37.,5.,8.)
	# The tallest lantern tower rises above the long ridge.
	block(0,36.,-36.,13.,16.,13.,STONE)
	for y in [36.,43.5]:
		block(0,y,-36.,14.,.67,14.,TRIM)
		block(0,y+.4,-36.,14.18,.15,14.18,BRONZE)
	for x in [-4.,0.,4.]:
		window(x,40.,-29.4)
	for side in [-1.,1.]:
		tower(side*6.35,-29.65,34.,44.,2.1,4.5)
	spire(0.,44.,-36.,14.,13.)

func sea_wall(street: Node3D, parent: Node3D, length: float):
	# Batch each run in its own local frame so the courses turn at the corners.
	block(0,2.2,0,length,9.6,3.4,STONE)
	block(0,.2,0,length,3.8,4.3,SHADE)
	for y in [1.25, 2.65, 4.05, 5.15, 6.8]:
		block(0,y,0,length,.18,3.75,TRIM)
	for side in [-1.,1.]:
		battlements(0,7.,side * 1.48,length)
	var bays := roundi(length / 8.)
	for i in bays:
		var x := length * ((i + .5) / bays - .5)
		block(x,2.35,0,1.4,8.7,4.8,STONE)
		block(x,6.6,0,1.7,.46,5.,TRIM)
		if i % 2 == 0:
			for side in [-1.,1.]:
				block(x,4.6,side * 2.42,.62,1.87,.2,SHADE)
				block(x,4.6,side * 2.55,.32,1.4,.14,LIGHT)
	flush(street,parent)

func build_waterfront(street: Node3D, parent: Node3D, slate: ShaderMaterial, sea: ShaderMaterial):
	var island := MeshInstance3D.new()
	var paving := PlaneMesh.new()
	paving.size = Vector2(2. * WALL_X, WALL_LENGTH)
	island.mesh = paving
	island.position.z = WALL_LENGTH * .5 - WALL_REAR
	island.material_override = slate
	parent.add_child(island)
	var ocean := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(3600.,3600.)
	ocean.mesh = surface
	ocean.position.y = -1.2
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.shader = preload("res://arena/sea.gdshader")
	sea.set_shader_parameter("shore",Vector2(WALL_X,WALL_REAR))
	ocean.material_override = sea
	parent.add_child(ocean)
	var rear := Node3D.new()
	rear.position.z = -WALL_REAR
	parent.add_child(rear)
	sea_wall(street,rear,2. * WALL_X)
	for side in [-1.,1.]:
		var flank := Node3D.new()
		flank.position = Vector3(side * WALL_X,0,island.position.z)
		flank.rotation.y = side * PI * .5
		parent.add_child(flank)
		sea_wall(street,flank,WALL_LENGTH)
	for side in [-1.,1.]:
		for bay in 8:
			tower(side * WALL_X,-WALL_REAR + bay * 44.,-2.,11.,7.4,5.6)
		tower(side * 22.,-WALL_REAR,-2.,10.,6.5,4.9)
	flush(street,parent)

func build(street: Node3D, mansion: Node3D):
	for side in [-1.,1.]: wing(side)
	block(0,8.5,-(REAR+HALL)*.5,ENTRY*2,17,REAR-HALL,SHADE)
	for side in [-1.,1.]:
		block(side*1.36,3.,-HALL+.04,2.64,6.,.11,Color("#482831"))
		for y in [.46,4.92]:
			block(side*1.36,y,-HALL+.11,2.65,.12,.07,BRONZE)
		block(side*.29,2.08,-HALL+.14,.21,.21,.12,GOLD,PI*.25)
	# The courtyard stones sit below footsteps, fire and attack warnings.
	var courtyard := MeshInstance3D.new()
	var paving := PlaneMesh.new()
	paving.size = Vector2(32., 25.)
	courtyard.mesh = paving
	courtyard.position = Vector3(0,.006,9.)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://arena/courtyard.gdshader")
	courtyard.material_override = stone
	courtyard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mansion.add_child(courtyard)
	for side in [-1.,1.]:
		# Keep the stepped stonework within the solid base of each wing.
		for i in 5:
			var height := .09 + i * .14
			var depth := .82 - i * .15
			block(side*8.1, height*.5, FRONT+depth*.5, 8.8, height, depth, TRIM if i%2==0 else STONE)
	# A vaulted opening, central keep and high gilded crown.
	block(0,13,(FRONT-REAR)*.5,ENTRY*2,8,FRONT+REAR,STONE)
	for i in 15:
		var angle := PI * (i+.5)/15.0
		block(cos(angle)*3.89,6.5+sin(angle)*3.89,FRONT,.84,1.18,1.1,TRIM if i%2 else GOLD,angle-PI*.5)
	for x in [-2.3,0,2.3]: window(x,14,FRONT+.05)
	keep()
	flush(street,mansion)
