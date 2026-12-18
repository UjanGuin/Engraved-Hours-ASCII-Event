extends RefCounted

enum { STEEL, RIME, DUSK, JADE, EMBER, SUN }
const NAMES := ["First Steel", "Frostveil", "Duskwing", "Jade Oath", "Emberfall", "Sunward"]
const KEYS := ["steel", "frost", "dusk", "jade", "ember", "sun"]
const COLORS := [Color("#c4d0de"), Color("#66d7ff"), Color("#bd93ff"), Color("#52e1b0"), Color("#ff7748"), Color("#ffd063")]
const PRICES := [
	[0, 500, 700], [500, 600, 900], [750, 850, 1200],
	[1000, 1150, 1600], [1350, 1500, 2100], [1800, 2000, 2700]
]
const UNIT := preload("res://arena/fighter.gd").UNIT
const POWERS := [
	[2, 4, 6], [20, 30, 40], [1., 1.5, 2.],
	[5 * UNIT, 8 * UNIT, 12 * UNIT], [8 * UNIT, 12 * UNIT, 16 * UNIT], [50, 70, 90]
]
const DESCRIPTIONS := [
	"Each clash takes %s seconds off your camouflage cooldown.",
	"Slow enemy movement by %s%% for 2 seconds on hit.",
	"With this sword drawn, your dash recharges %s seconds faster.",
	"Restore %s power with each sword kill.",
	"Every third hit deals %s bonus damage.",
	"Each hit sends %s%% damage to other enemies within 3.5 m of the target."
]
const MAX_LEVEL := 3
const WELCOME_COINS := 50
var balance := WELCOME_COINS
var equipped := STEEL
var levels := [1, 0, 0, 0, 0, 0]
var progress := 0

func read_config(cfg: ConfigFile):
	balance = maxi(0, int(cfg.get_value("armoury","coins",WELCOME_COINS)))
	for i in KEYS.size():
		var minimum := 1 if i == STEEL else 0
		levels[i] = clampi(int(cfg.get_value("armoury",KEYS[i],minimum)),minimum,MAX_LEVEL)
	equipped = KEYS.find(cfg.get_value("armoury","equipped","steel"))
	if equipped < 0 or levels[equipped] == 0: equipped = STEEL

func write_config(cfg: ConfigFile):
	cfg.set_value("armoury","coins",balance)
	cfg.set_value("armoury","equipped",KEYS[equipped])
	for i in KEYS.size():
		cfg.set_value("armoury",KEYS[i],levels[i])

func price(index: int) -> int:
	if levels[index] == MAX_LEVEL: return 0
	return PRICES[index][levels[index]]

func power_value() -> float:
	return POWERS[equipped][levels[equipped]-1]

func description(index: int, level: int) -> String:
	return DESCRIPTIONS[index] % str(POWERS[index][level-1])

func transact(index: int, buy: bool, save: Callable) -> bool:
	if index < 0 or index >= levels.size(): return false
	var old_balance := balance
	var old_level: int = levels[index]
	var previous := equipped
	if buy:
		var cost := price(index)
		if cost <= 0 or cost > balance: return false
		balance -= cost
		levels[index] += 1
	elif old_level > 0:
		equipped = index
	else:
		return false
	if save.call(): return true
	balance = old_balance
	levels[index] = old_level
	equipped = previous
	return false

func strike(game, enemy, damage: float, push: Vector3) -> bool:
	var bonus := power_value()
	if equipped == EMBER and progress == 2: damage += bonus
	if not game.hit_foe(enemy,damage,push): return false
	match equipped:
		RIME:
			enemy.chilled = 2.
		JADE:
			if enemy.power <= 0.: game.power = minf(game.maximum,game.power+bonus)
		EMBER:
			progress = (progress+1)%3
		SUN:
			# A precision kill must not pass its execution damage to the group.
			var pulse := snappedf(minf(damage,game.sword_damage()) * bonus / 100., UNIT)
			var center: Vector3 = enemy.body.position
			# hit_foe can remove a defeated soldier from the live list.
			for other in game.foes.duplicate():
				if other == enemy: continue
				var offset: Vector3 = other.body.position - center
				if offset.length_squared() > 3.5 * 3.5: continue
				if game.hit_foe(other,pulse,offset.normalized() * .12):
					game.effects.sunburst(center,other.body.position)
	return true
