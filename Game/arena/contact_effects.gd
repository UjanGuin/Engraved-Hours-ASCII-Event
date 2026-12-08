extends Node3D

var drops:Array[Dictionary]=[]
var lines:Array[Dictionary]=[]
var sparks: Array[Dictionary] = []
var trail:=MeshInstance3D.new()
var ribbon:=ImmediateMesh.new()
var glint:=StandardMaterial3D.new()
var red:=StandardMaterial3D.new()
var fleck:=SphereMesh.new()
var camera: Camera3D
const GLINT_LIFETIME := .03
const GLINT_HEAD_HALF_WIDTH := .0055
const GLINT_TAIL_HALF_WIDTH := .0012

func _ready():
	glint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glint.cull_mode=BaseMaterial3D.CULL_DISABLED
	glint.albedo_color=Color("#9da8a9")
	red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color=Color("#df3433")
	fleck.radial_segments=6
	fleck.rings=2
	trail.mesh=ribbon
	add_child(trail)

func mark(at:Vector3,away:Vector3):
	for i in 4:
		var node:=MeshInstance3D.new()
		node.mesh=fleck
		node.material_override=red
		node.position=at
		node.scale=Vector3.ONE*(.13 if i==0 else .073)
		add_child(node)
		var side:=Vector3(-away.z,0,away.x)*(i-1.5)*.33
		drops.append({"node":node,"speed":away*(.36+i*.14)+side+Vector3.UP*(.6+.3*i),"life":.43})

func streak(a:Vector3,b:Vector3):
	if a.distance_squared_to(b)>.00001: lines.append({"a":a,"b":b,"life":GLINT_LIFETIME})

func clash(at: Vector3):
	sparks.append({"at": at, "life": .18})

func tick(dt:float):
	for i in range(sparks.size() - 1, -1, -1):
		sparks[i].life -= dt
		if sparks[i].life <= 0.0: sparks.remove_at(i)
	for i in range(drops.size()-1,-1,-1):
		var d:=drops[i]
		d.life-=dt
		d.speed.y-=7.*dt
		d.node.position+=d.speed*dt
		if d.life<=0.:
			d.node.queue_free()
			drops.remove_at(i)
	ribbon.clear_surfaces()
	for i in range(lines.size()-1,-1,-1):
		lines[i].life-=dt
		if lines[i].life<=0.: lines.remove_at(i)
	if lines.is_empty(): return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES,glint)
	for line in lines:
		var fade := clampf(float(line.life) / GLINT_LIFETIME, 0.0, 1.0)
		var movement: Vector3 = line.b - line.a
		var side := Vector3.RIGHT
		if is_instance_valid(camera):
			var view_right := camera.global_basis.x
			var view_up := camera.global_basis.y
			side = view_right * movement.dot(view_up) - view_up * movement.dot(view_right)
			if side.length_squared() < 0.000001: side = view_right
		side = side.normalized()
		var head := side * GLINT_HEAD_HALF_WIDTH * fade
		var tail := side * GLINT_TAIL_HALF_WIDTH * fade
		for point in [line.a-tail,line.a+tail,line.b+head,line.a-tail,line.b+head,line.b-head]:
			ribbon.surface_add_vertex(point)
	ribbon.surface_end()

func shift(offset:Vector3):
	for d in drops: d.node.position-=offset
	for spark in sparks: spark.at -= offset
	for line in lines:
		line.a-=offset
		line.b-=offset

func clear():
	for d in drops: d.node.queue_free()
	drops.clear()
	sparks.clear()
	lines.clear()
	ribbon.clear_surfaces()
