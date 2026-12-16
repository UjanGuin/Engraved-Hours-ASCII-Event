extends Control
const Street = preload("res://street.gd")
const Interface = preload("res://interface.gd")
const Sound = preload("res://sound.gd")
const CAMERA_OFFSET = Vector3(7.8, 9.0, 15.5)
var surface:= SubViewport.new()
var street:= Street.new()
var ui:= Interface.new()
var audio:= Sound.new()
var camera:= Camera3D.new()
var plate:= TextureRect.new()
var engraving:= ShaderMaterial.new()
var hero: Node3D
var zoom:= 12.3
var camera_at:= Vector3.ZERO
var clock:= 0.0
var stride:= 0.0
var step_timer:= 0.0
var mode:= "title"

var render_size:=Vector2i.ZERO

func setup_window():
	Engine.physics_ticks_per_second=120
	if DisplayServer.get_name()=="headless": return
	var screen:=get_window().current_screen
	render_size=DisplayServer.screen_get_size(screen)
	var refresh := roundi(DisplayServer.screen_get_refresh_rate(screen))
	var limit := refresh if refresh >= 10 else 60
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--eh-fps="):
			limit=clampi(arg.trim_prefix("--eh-fps=").to_int(),15,1000)
		elif arg.begins_with("--eh-size="):
			var dims:=arg.trim_prefix("--eh-size=").split("x")
			if dims.size()==2 and dims[0].to_int()>0 and dims[1].to_int()>0:
				render_size=Vector2i(dims[0].to_int(),dims[1].to_int()).min(render_size)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	# At native refresh the swap interval already paces frames. An independent
	# software sleep can miss a refresh when the timers drift out of phase.
	var synced := DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED
	Engine.max_fps = frame_limit(refresh,limit,synced)
	get_window().borderless=false
	get_window().mode=Window.MODE_MAXIMIZED

func frame_limit(refresh: int, requested: int, synced: bool) -> int:
	return 0 if synced and refresh >= 10 and requested >= refresh else requested

func setup_scene():
	surface.own_world_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	surface.positional_shadow_atlas_size = 0
	add_child(surface)
	surface.add_child(street)
	var env:= Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#17212c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c0cddd")
	env.ambient_light_energy = 0.8
	var world_env:= WorldEnvironment.new()
	world_env.environment = env
	street.add_child(world_env)
	var moon:= DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-54, -28, -20)
	moon.light_color = Color("#ffe1af")
	moon.light_energy = 1.1
	street.add_child(moon)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 120.0
	street.add_child(camera)
	camera.current = true
	setup_cast()
	plate.texture = surface.get_texture()
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	engraving.shader = preload("res://arena/ink.gdshader")
	engraving.set_shader_parameter("atlas", preload("res://art/type.png"))
	plate.material = engraving
	resized.connect(resize_world)
	get_viewport().size_changed.connect(resize_world)
	resize_world()

func resize_world():
	var visible:= get_viewport_rect().size
	if visible.y < 1: return

	surface.size = render_size if render_size!=Vector2i.ZERO else Vector2i(visible)
	engraving.set_shader_parameter("canvas_size", visible)

func move_input() -> Vector3:
	var x:= float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var y:= float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var forward:= Vector3(CAMERA_OFFSET.x, 0, CAMERA_OFFSET.z).normalized()
	return (Vector3(forward.z, 0, - forward.x) * x + forward * y).normalized()

func face(actor: Node3D, dir: Vector3, dt: float):
	if dir.length_squared() > 0.001: actor.rotation.y = lerp_angle(actor.rotation.y, atan2( - dir.x, - dir.z), minf(1.0, dt * 17.0))

func pose(actor: Node3D, walk: float, swing: float, lean: float, tilt: float, side := 0.):
	var body: Node3D = actor.get_node("Body")
	# Drop the hips as the feet spread, then rise over the planted foot.
	body.position.y = -.045 * walk * walk - .02 * side * side
	body.rotation.z = tilt
	body.rotation.x = lean
	body.get_node("LegL").rotation = Vector3(walk * .52, 0., minf(side * .32, .07))
	body.get_node("LegR").rotation = Vector3(-walk * .52, 0., maxf(-side * .32, -.07))
	body.get_node("SwordArm").rotation = Vector3( - walk * 0.18 + swing * 0.68, swing * 0.91, - 0.13 - swing * 0.18)
	body.get_node("OffArm").rotation.x = walk * 0.28

func setup_cast():
	pass
