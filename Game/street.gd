extends Node3D

const INK = Color("#171f26")
const SLATE = Color("#414853")
const STONE = Color("#626264")
const TRIM = Color("#939087")
const BRASS = Color("#bd9456")
const GLOW = Color("#ffbd64")
const GLASS = Color("#a86e37")
const DARK = Color("#24292c")
const WOOD = Color("#5a473a")
var shapes:= {}
var sword_blade: ArrayMesh
func mesh_for(kind: String) -> PrimitiveMesh:
	if shapes.has(kind): return shapes[kind]
	var m: PrimitiveMesh
	if kind == "box":
		m = BoxMesh.new()
	elif kind == "ball":
		var sphere:= SphereMesh.new()
		sphere.radial_segments = 12
		sphere.rings = 6
		m = sphere
	else:
		var cyl:= CylinderMesh.new()
		cyl.radial_segments = 16 if kind != "square" else 4
		cyl.rings = 1
		cyl.top_radius = 0.0 if kind == "cone" else (0.32 if kind == "flare" else 0.5)
		cyl.bottom_radius = 0.5
		cyl.height = 1.0
		m = cyl
	shapes[kind] = m
	return m

func part(parent: Node3D, kind: String, p: Vector3, s: Vector3, c: Color, rot:= Vector3.ZERO) -> MeshInstance3D:
	var view:= MeshInstance3D.new()
	view.mesh = mesh_for(kind)
	var mat:= StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.88
	view.material_override = mat
	view.position = p
	view.rotation = rot
	view.scale = s
	parent.add_child(view)
	return view

func blade_mesh() -> ArrayMesh:
	if sword_blade: return sword_blade

	var base:= [Vector3( - 0.134, 0.2, 0), Vector3(0, 0.2, - 0.053), Vector3(0.134, 0.2, 0), Vector3(0, 0.2, 0.053)]
	var tip:= Vector3(0, 1.83, 0)
	var surface:= SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a: Vector3 = base[i]
		var b: Vector3 = base[(i + 1) % 4]
		var c:= Vector3(a.x * 0.66, 1.45, a.z * 0.63)
		var d:= Vector3(b.x * 0.66, 1.45, b.z * 0.63)
		for triangle in [[a, b, d], [a, d, c], [c, d, tip]]:
			var normal: Vector3 = (triangle[2] - triangle[0]).cross(triangle[1] - triangle[0]).normalized()
			for vertex in triangle:
				surface.set_normal(normal)
				surface.add_vertex(vertex)
	sword_blade = surface.commit()
	return sword_blade

func equip_sword(arm: Node3D):
	var hilt:= Node3D.new()
	hilt.name = "Sword"
	arm.add_child(hilt)
	hilt.position = Vector3(0, - 0.5, - 0.03)
	hilt.quaternion = Quaternion(Vector3.UP, Vector3(0.69, 0.58, - 0.54).normalized())
	part(hilt, "cylinder", Vector3.ZERO, Vector3(0.12, 0.38, 0.12), WOOD)
	part(hilt, "ball", Vector3(0, - 0.22, 0), Vector3(0.17, 0.19, 0.17), BRASS)
	for side in [-1, 1]:
		part(hilt, "box", Vector3(side * 0.16, 0.17, 0), Vector3(0.35, 0.09, 0.11), BRASS, Vector3(0, 0, side * 0.18))
	var blade:= MeshInstance3D.new()
	blade.mesh = blade_mesh()
	var steel:= StandardMaterial3D.new()
	steel.albedo_color = Color("#e0e9f1")
	steel.roughness = 0.46
	blade.material_override = steel
	hilt.add_child(blade)

func pistol_model(parent: Node3D) -> Node3D:
	var model:= Node3D.new()
	parent.add_child(model)
	part(model, "box", Vector3(0, - 0.025, 0.04), Vector3(0.12, 0.27, 0.13), WOOD, Vector3( - 0.22, 0, 0))
	part(model, "box", Vector3(0, 0.13, - 0.13), Vector3(0.15, 0.13, 0.48), Color("#abb8bc"))
	part(model, "box", Vector3(0, 0.14, - 0.376), Vector3(0.082, 0.067, 0.014), INK)
	part(model, "box", Vector3(0, 0.015, - 0.15), Vector3(0.045, 0.12, 0.045), BRASS)
	part(model, "box", Vector3(0, - 0.045, - 0.075), Vector3(0.045, 0.036, 0.18), BRASS)
	return model

func person(cloth: Color, hat: bool, armed: bool) -> Node3D:
	var actor:= Node3D.new()
	add_child(actor)
	var body:= Node3D.new()
	body.name = "Body"
	actor.add_child(body)
	for side in [-1, 1]:
		var leg:= Node3D.new()
		leg.name = "LegL" if side < 0 else "LegR"
		body.add_child(leg)
		leg.position = Vector3(side * 0.17, 0.83, 0)
		part(leg, "cylinder", Vector3(0, - 0.3, 0), Vector3(0.24, 0.63, 0.24), DARK)
		part(leg, "box", Vector3(0, - 0.68, - 0.06), Vector3(0.25, 0.23, 0.42), INK)
	part(body, "flare", Vector3(0, 1.0, 0), Vector3(0.88, 0.93, 0.54), cloth)
	part(body, "flare", Vector3(0, 1.51, 0), Vector3(0.68, 0.57, 0.5), cloth)
	part(body, "cylinder", Vector3(0, 1.26, 0), Vector3(0.72, 0.11, 0.54), WOOD)
	part(body, "box", Vector3(0, 1.26, - 0.27), Vector3(0.17, 0.13, 0.05), BRASS)
	part(body, "flare", Vector3(0, 1.73, 0), Vector3(0.88, 0.34, 0.6), cloth.lightened(0.16))
	part(body, "ball", Vector3(0, 1.99, 0), Vector3(0.46, 0.55, 0.44), Color("#b4a18b"))
	part(body, "box", Vector3(0, 1.88, - 0.18), Vector3(0.4, 0.18, 0.16), DARK)
	if hat:
		var brim := Node3D.new()
		brim.name = "Hat"
		body.add_child(brim)
		part(brim, "cylinder", Vector3(0, 2.18, 0), Vector3(1.2, 0.062, 0.98), cloth.lightened(0.32), Vector3(0, 0, - 0.07))
		part(brim, "flare", Vector3(0, 2.31, 0), Vector3(0.67, 0.31, 0.6), cloth)
		part(brim, "cylinder", Vector3(0, 2.22, 0), Vector3(0.65, 0.065, 0.6), BRASS)
	else:
		part(body, "ball", Vector3(0, 2.2, 0.045), Vector3(0.54, 0.39, 0.5), cloth.lightened(0.15))
	for side in [-1, 1]:
		var arm:= Node3D.new()
		arm.name = "SwordArm" if side > 0 else "OffArm"
		body.add_child(arm)
		arm.position = Vector3(side * 0.39, 1.69, - 0.015)
		part(arm, "flare", Vector3(0, - 0.235, 0), Vector3(0.27, 0.5, 0.26), cloth)
		part(arm, "ball", Vector3(0, - 0.5, - 0.03), Vector3(0.21, 0.23, 0.21), Color("#b3a08c"))
		if armed and side > 0:
			equip_sword(arm)
	return actor

func girl_person(cloth: Color) -> Node3D:
	var actor := Node3D.new()
	add_child(actor)
	var body := Node3D.new()
	body.name = "Body"
	actor.add_child(body)
	# Long tunic, trousers and scarf keep her silhouette modest and easy to read.
	for side in [-1, 1]:
		var leg := Node3D.new()
		leg.name = "LegL" if side < 0 else "LegR"
		body.add_child(leg)
		leg.position = Vector3(side * .17, .78, 0)
		part(leg, "cylinder", Vector3(0, -.29, 0), Vector3(.22, .6, .22), Color("#36393e"))
		part(leg, "box", Vector3(0, -.62, -.06), Vector3(.25, .19, .38), Color("#282d33"))
	part(body, "flare", Vector3(0, 1.02, 0), Vector3(.96, 1.0, .64), cloth)
	part(body, "flare", Vector3(0, 1.55, 0), Vector3(.66, .58, .5), cloth.lightened(.12))
	part(body, "box", Vector3(0, 1.28, -.34), Vector3(.67, .1, .08), Color("#d2b17d"))
	part(body, "box", Vector3(-.13, 1.52, -.32), Vector3(.15, .69, .08), Color("#c4aeb0"), Vector3(0, 0, -.3))
	# Hair falls behind the shoulders, with front locks framing the face.
	part(body, "ball", Vector3(0, 1.99, .11), Vector3(.62, .72, .51), Color("#30262a"))
	part(body, "ball", Vector3(0, 2.13, -.04), Vector3(.53, .56, .47), Color("#b69682"))
	part(body, "ball", Vector3(0, 2.37, -.01), Vector3(.58, .34, .51), Color("#30262a"))
	for side in [-1, 1]:
		part(body, "box", Vector3(side * .255, 1.94, -.12), Vector3(.16, .67, .31), Color("#30262a"), Vector3(0, 0, side * -.08))
		part(body, "box", Vector3(side * .115, 2.33, -.235), Vector3(.21, .14, .08), Color("#30262a"), Vector3(0, 0, side * -.22))
		part(body, "ball", Vector3(side * .14, 2.12, -.265), Vector3(.075, .09, .035), Color("#f3e6d5"))
		part(body, "ball", Vector3(side * .14, 2.12, -.291), Vector3(.04, .055, .02), Color("#405869"))
	part(body, "box", Vector3(0, 2.02, -.275), Vector3(.055, .1, .045), Color("#9a7869"))
	part(body, "box", Vector3(0, 1.94, -.289), Vector3(.1, .035, .025), Color("#874d55"))
	part(body, "ball", Vector3(-.3, 2.0, -.14), Vector3(.08, .12, .08), Color("#d1ad71"))
	part(body, "ball", Vector3(.3, 2.0, -.14), Vector3(.08, .12, .08), Color("#d1ad71"))
	for side in [-1, 1]:
		var arm := Node3D.new()
		arm.name = "OffArm" if side < 0 else "SwordArm"
		body.add_child(arm)
		arm.position = Vector3(side * .37, 1.59, 0)
		part(arm, "flare", Vector3(0, -.23, 0), Vector3(.24, .51, .24), cloth)
		part(arm, "ball", Vector3(0, -.49, -.02), Vector3(.19, .21, .19), Color("#b69682"))
	return actor
