extends MeshInstance3D

var cloth:=ShaderMaterial.new()
var drift:=Vector2.ZERO
var velocity:=Vector2.ZERO

func _ready():
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		for j in 6:
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var u:=(i+float(corner.x))/32.
				var v:=(j+float(corner.y))/6.
				var angle:=lerpf(-2.68,2.68,u)
				var fold:=1.+.095*cos(u*64.)*v
				surface.set_uv(Vector2(u,v))
				surface.add_vertex(Vector3(sin(angle)*lerpf(.37,.61,v)*fold,1.62-v*(1.19+.09*cos(angle)),cos(angle)*lerpf(.27,.48,v)*fold))
	surface.generate_normals()
	mesh=surface.commit()
	cloth.shader=preload("res://arena/coat.gdshader")
	material_override=cloth

func update_motion(local_speed:Vector3,time:float,dt:float):
	var target:=Vector2(-local_speed.x,-local_speed.z).limit_length(18.)*.047
	velocity+=((target-drift)*95.-velocity*13.)*minf(dt,.032)
	drift+=velocity*minf(dt,.032)
	cloth.set_shader_parameter("clock",time)
	cloth.set_shader_parameter("drag",drift)
