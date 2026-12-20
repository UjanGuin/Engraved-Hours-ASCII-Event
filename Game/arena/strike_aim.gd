extends RefCounted

const Fighter = preload("res://arena/fighter.gd")
const THROAT := Vector3(0.,1.835,0.)
const DEAD_CENTER := .022
const CONTACT := .065
var target: Fighter
var point := Vector3.INF
var local := Vector3.ZERO
var precision := false
var limb := false

# Use the animated soldier's projected height. Projecting every click onto
# the player's waist plane would send low shots in the wrong direction.
func pick(game, cursor: Vector2, reach: float):
	if not cursor.is_finite(): return
	var best := INF
	for f in game.foes:
		if f.emerging > 0.: continue
		if f.cloak > .6 or game.hero.position.distance_squared_to(f.body.position) > reach*reach: continue
		var body: Node3D = f.body.get_node("Body")
		var a: Vector2 = game.screen_pos(body.global_position)
		var up: Vector2 = game.screen_pos(body.to_global(Vector3.UP))-a
		var right: Vector3 = game.camera.global_basis.x * f.body.scale.x
		var side: Vector2 = game.screen_pos(body.global_position+right)-a
		var det := side.cross(up)
		if absf(det) < .001: continue
		var height := side.cross(cursor-a)/det
		var x := (cursor-a).cross(up)/det
		if height < .04 or height > 2.32 or absf(x) > width(height): continue
		var p := body.to_global(Vector3.UP * height) + right*x
		var depth: float = (p-game.camera.global_position).dot(-game.camera.global_basis.z)
		if depth >= best: continue
		best = depth
		target = f
		point = p
		local = body.to_local(p)
		limb = absf(x) > .335 and height >= 1.12 and height < 1.82
		precision = local.distance_squared_to(THROAT) <= DEAD_CENTER*DEAD_CENTER

static func width(y: float) -> float:
	if y >= 1.82: return .265
	if y >= 1.12: return .525
	if y >= .76: return .425
	return .31

func direction(origin: Vector3) -> Vector3:
	return Vector3(point.x-origin.x,0.,point.z-origin.z).normalized()

func damage(f: Fighter, spot: Vector3, base: float, player_max: float) -> float:
	var body: Node3D = f.body.get_node("Body")
	var hit := body.to_local(spot)
	if f == target and precision and f.role != "king" and f.maximum <= player_max and hit.distance_to(THROAT) <= CONTACT:
		return f.power
	var factor := 1.
	if hit.y < .76: factor = .50
	elif hit.y < 1.25: factor = .70
	elif hit.y < 1.79: factor = .85
	if f == target and limb and hit.distance_to(local) < .15: factor = .60
	return maxf(Fighter.UNIT, snappedf(base * factor, Fighter.UNIT))
