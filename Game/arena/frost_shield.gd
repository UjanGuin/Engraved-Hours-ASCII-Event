extends Node3D

const PANEL_WIDTH := 1.08
const PANEL_HEIGHT := 1.88
const FRONT_OFFSET := .86
const FRONT_DOT := .62

func setup():
	var material := ShaderMaterial.new()
	material.shader = preload("res://arena/frost_glass.gdshader")
	var glass := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	glass.mesh = plane
	glass.material_override = material
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.sorting_offset = .1
	add_child(glass)

	# A slender rim keeps the panel legible when the camera sees it edge-on.
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim.albedo_color = Color("#afe3f9e0")
	for side in [-1.0, 1.0]:
		add_rim(Vector3(side * PANEL_WIDTH * .5, 0, 0), Vector3(.043, PANEL_HEIGHT, .055), rim)
		add_rim(Vector3(0, side * PANEL_HEIGHT * .5, 0), Vector3(PANEL_WIDTH + .04, .043, .055), rim)
	hide()

func add_rim(at: Vector3, size: Vector3, material: StandardMaterial3D):
	var bar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	bar.mesh = box
	bar.position = at
	bar.material_override = material
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bar)

func update_guard(hero_position: Vector3, direction: Vector3, active: bool):
	visible = active
	if not active or direction.is_zero_approx(): return
	position = hero_position + direction * FRONT_OFFSET + Vector3.UP * 1.07
	rotation.y = atan2(direction.x, direction.z)

static func blocks(hero_position: Vector3, direction: Vector3, source_position: Vector3) -> bool:
	var toward := source_position - hero_position
	toward.y = 0.0
	return toward.normalized().dot(direction) >= FRONT_DOT
