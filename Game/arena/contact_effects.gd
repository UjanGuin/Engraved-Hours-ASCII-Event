extends Node3D

const Fragments = preload("res://arena/fragments.gd")
var clouds: Array[Fragments] = []

func disintegrate(foe, screen_up: Vector3):
	var cloud := Fragments.new(foe, screen_up)
	clouds.append(cloud)
	if not cloud.king: cloud.scatter(self,foe.corrupted)

var drops:Array[Dictionary]=[]
var tracks: Dictionary = {}
var sparks: Array[Dictionary] = []
var rays: Array[Dictionary] = []
var red:=StandardMaterial3D.new()
var fleck:=SphereMesh.new()
const GLINT_LIFETIME := .027

func _ready():
	red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color=Color("#df3433")
	fleck.radial_segments=6
	fleck.rings=2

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

func streak(blade: Node3D, a: Vector3, b: Vector3, step: float, age := 0.0):
	var speed := a.distance_to(b) / maxf(step, .00001)
	if speed < 3.0: return
	var id := blade.get_instance_id()
	if not tracks.has(id): tracks[id] = []
	var points: Array = tracks[id]
	if points.is_empty():
		points.append({"at": a, "age": age + step, "speed": speed})
	points.append({"at": b, "age": age, "speed": speed})

func clash(at: Vector3):
	sparks.append({"at": at, "life": .18})

func sunburst(source: Vector3, target: Vector3):
	var height := Vector3.UP * 1.2
	rays.append({"start":source + height, "end":target + height, "life":.2})
	clash(target + height)

func tick(dt:float):
	for i in range(clouds.size()-1,-1,-1):
		var cloud := clouds[i]
		cloud.age += dt
		if cloud.age >= cloud.lifetime:
			cloud.dispose()
			clouds.remove_at(i)
		elif cloud.debris:
			cloud.debris.material_override.set_shader_parameter("age",cloud.age)
	for i in range(rays.size()-1,-1,-1):
		rays[i].life -= dt
		if rays[i].life <= 0.: rays.remove_at(i)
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
	for id in tracks.keys():
		var points: Array = tracks[id]
		for point in points: point.age += dt
		while not points.is_empty() and points.front().age >= GLINT_LIFETIME:
			points.pop_front()
		if points.is_empty(): tracks.erase(id)

func shift(offset:Vector3):
	for cloud in clouds:
		cloud.origin -= offset
		if cloud.debris: cloud.debris.position -= offset
	for ray in rays:
		ray.start -= offset
		ray.end -= offset
	for d in drops: d.node.position-=offset
	for spark in sparks: spark.at -= offset
	for points in tracks.values():
		for point in points: point.at -= offset

func clear():
	for cloud in clouds: cloud.dispose()
	clouds.clear()
	rays.clear()
	for d in drops: d.node.queue_free()
	drops.clear()
	sparks.clear()
	tracks.clear()
