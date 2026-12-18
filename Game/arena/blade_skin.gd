extends RefCounted

const Armoury = preload("res://arena/armoury.gd")
var blade: MeshInstance3D
var steel: Material
var glow := ShaderMaterial.new()
var aura := ShaderMaterial.new()
var wisps := Node3D.new()

func setup(sword: Node3D):
	blade = sword.get_node("Blade")
	steel = blade.material_override
	glow.shader = preload("res://arena/blade.gdshader")
	aura.shader = preload("res://arena/blade_aura.gdshader")
	sword.add_child(wisps)
	# Two intersecting planes keep the effect on the blade through wrist rolls.
	var plane := QuadMesh.new()
	plane.size = Vector2(.65,1.82)
	for i in 2:
		var mesh := MeshInstance3D.new()
		mesh.mesh = plane
		mesh.material_override = aura
		mesh.rotation.y = i * PI * .5
		mesh.position.y = 1.04
		wisps.add_child(mesh)
	wisps.hide()

func apply(inventory):
	var id: int = inventory.equipped
	wisps.visible = id != Armoury.STEEL
	# Emberfall and Sunward use one ribbon aligned to the projected blade.
	wisps.get_child(1).visible = id != Armoury.EMBER and id != Armoury.SUN
	blade.material_override = glow if wisps.visible else steel
	for material in [glow,aura]:
		material.set_shader_parameter("tint",Armoury.COLORS[id])
		material.set_shader_parameter("style",id)
		material.set_shader_parameter("rank",float(inventory.levels[id]))

func fade(amount: float):
	for material in [glow,aura]:
		material.set_shader_parameter("fade",amount)
