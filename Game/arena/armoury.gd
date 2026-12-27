extends RefCounted

enum { STEEL, RIME, DUSK, JADE, EMBER, SUN }
const NAMES := ["First Steel", "Frostveil", "Duskwing", "Jade Oath", "Emberfall", "Sunward"]
const KEYS := ["steel", "frost", "dusk", "jade", "ember", "sun"]
const COLORS := [Color("#c4d0de"), Color("#66d7ff"), Color("#bd93ff"), Color("#52e1b0"), Color("#ff7748"), Color("#ffd063")]
const PRICES := [
	[0, 300, 380], [1000, 300, 380], [1250, 300, 380],
	[1500, 300, 380], [1850, 300, 380], [2300, 300, 380]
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
const SHIELD_NAMES := ["HushGlass","Reserve Shield","Mirror Glass","Black Glass","Splitglass","Dynamic Shield"]
const SHIELD_COLORS := [Color("#cca5ff"),Color("#7be3bd"),Color("#ffc678"),Color("#acb5d6"),Color("#ffafc3"),Color("#8cddff")]
const SHIELD_PRICES := [1400,1900,2600,3200,3600,4200]
const SHIELD_POWERS := [[5.,7.,9.],[0.,1.,2.],[25.,40.,55.],[1.25,1.75,2.25],[90.,120.,150.],[.15,.30,.45]]
const SHIELD_TEXT := ["Silence a blocked Healer for %s seconds.","Return an unused shield when it expires. Extra duration: %s seconds.","Reflect %s%% of blocked damage.","Final block hides you from nearby soldiers for %s seconds.","Two panes in Level II share four hits. Coverage: %s degrees.","First strikes from selected soldiers are blocked. Stagger: %s seconds."]
var shield_levels := [0,0,0,0,0,0]
var shield_equipped := -1
var shield_targets := [3,7]

const Outfits = preload("res://arena/outfits.gd")
var outfit_levels := [1,0,0,0,0,0]
var outfit_equipped := 0
const Catalog = preload("res://arena/reward_catalog.gd")
var claimed_coins := PackedStringArray()

static func clean_code(value: String) -> String:
	return value.strip_edges().to_upper().replace("-", "").replace(" ", "")

func redeem(value: String, save: Callable) -> Dictionary:
	var digest := clean_code(value).sha256_text()
	if not Catalog.ENTRIES.has(digest):
		return {"ok":false, "message":"Code not recognized. Check the letters and numbers."}
	var reward: Array = Catalog.ENTRIES[digest]
	var category: String = reward[0]
	var index: int = reward[1]
	var amount: int = reward[2]
	var failed := {"ok":false, "message":"Couldn’t save. Try again."}
	if category == "Coins":
		if claimed_coins.has(digest):
			return {"ok":false, "message":"You’ve already claimed these coins."}
		balance += amount
		claimed_coins.append(digest)
		if save.call():
			return {"ok":true, "message":"Added %d coins to your wallet." % amount}
		balance -= amount
		claimed_coins.remove_at(claimed_coins.size()-1)
		return failed

	var inventory := {"Outfits":outfit_levels, "Swords":levels, "Shields":shield_levels}
	var labels := {"Outfits":Outfits.NAMES, "Swords":NAMES, "Shields":SHIELD_NAMES}
	var changed := []
	var title := "All " + category.to_lower()
	for key in inventory:
		if category != "Gear" and category != key: continue
		var ranks: Array = inventory[key]
		for i in ranks.size():
			if index >= 0 and i != index: continue
			if index >= 0: title = labels[key][i]
			if ranks[i] >= amount: continue
			changed.append([key, i, ranks[i]])
			ranks[i] = amount
	if changed.is_empty():
		return {"ok":false, "message":"Already owned at this level or higher."}
	if save.call():
		return {"ok":true, "message":"%s purchased successfully · Level %d" % [title, amount]}
	for entry in changed:
		inventory[entry[0]][entry[1]] = entry[2]
	return failed

func outfit_price(index: int) -> int:
	var rank: int = outfit_levels[index]
	return 0 if rank == MAX_LEVEL else Outfits.PRICES[index][rank]

func outfit_transact(index: int, purchase: bool, save: Callable) -> bool:
	if index < 0 or index >= outfit_levels.size(): return false
	var rank: int = outfit_levels[index]
	var previous := outfit_equipped
	var cost := outfit_price(index) if purchase else 0
	if purchase:
		if cost <= 0 or cost > balance: return false
		balance -= cost
		outfit_levels[index] += 1
	elif rank > 0:
		outfit_equipped = index
	else: return false
	if save.call(): return true
	balance += cost
	outfit_levels[index] = rank
	outfit_equipped = previous
	return false

func shield_power() -> float:
	if shield_equipped < 0: return 0.
	return SHIELD_POWERS[shield_equipped][shield_levels[shield_equipped]-1]

func shield_price(index: int) -> int:
	return [SHIELD_PRICES[index],300,380,0][shield_levels[index]]

func shield_transact(index: int, purchase: bool, save: Callable) -> bool:
	var old_balance := balance
	var old_levels := shield_levels.duplicate()
	var old_equipped := shield_equipped
	if purchase:
		var cost := shield_price(index)
		if cost <= 0 or balance < cost: return false
		balance -= cost
		shield_levels[index] += 1
	elif index == -1 or shield_levels[index] > 0:
		shield_equipped = index
	else: return false
	if save.call(): return true
	balance = old_balance
	shield_levels = old_levels
	shield_equipped = old_equipped
	return false

func read_config(cfg: ConfigFile):
	var saved_claims = cfg.get_value("armoury","claimed_coins",PackedStringArray())
	claimed_coins = saved_claims if saved_claims is PackedStringArray else PackedStringArray()
	for i in outfit_levels.size():
		outfit_levels[i] = clampi(int(cfg.get_value("armoury","outfit_"+str(i),0)),1 if i == 0 else 0,MAX_LEVEL)
	outfit_equipped = int(cfg.get_value("armoury","outfit_equipped",0))
	if outfit_equipped < 0 or outfit_equipped >= outfit_levels.size() or outfit_levels[outfit_equipped] == 0:
		outfit_equipped = 0
	balance = maxi(0, int(cfg.get_value("armoury","coins",WELCOME_COINS)))
	for i in KEYS.size():
		var minimum := 1 if i == STEEL else 0
		levels[i] = clampi(int(cfg.get_value("armoury",KEYS[i],minimum)),minimum,MAX_LEVEL)
	equipped = KEYS.find(cfg.get_value("armoury","equipped","steel"))
	if equipped < 0 or levels[equipped] == 0: equipped = STEEL

	shield_equipped = clampi(int(cfg.get_value("armoury","shield_equipped",-1)),-1,5)
	for i in 6:
		shield_levels[i] = clampi(int(cfg.get_value("armoury","shield_"+str(i),0)),0,3)
	if shield_equipped >= 0 and shield_levels[shield_equipped] == 0: shield_equipped = -1
	var targets = cfg.get_value("armoury","shield_targets",[3,7])
	if targets is Array and targets.size() == 2:
		shield_targets = [clampi(int(targets[0]),0,8),clampi(int(targets[1]),-1,8)]
		if shield_targets[0] == shield_targets[1]: shield_targets[1] = -1

func write_config(cfg: ConfigFile):
	cfg.set_value("armoury","claimed_coins",claimed_coins)
	cfg.set_value("armoury","outfit_equipped",outfit_equipped)
	for i in outfit_levels.size():
		cfg.set_value("armoury","outfit_"+str(i),outfit_levels[i])
	cfg.set_value("armoury","shield_equipped",shield_equipped)
	cfg.set_value("armoury","shield_targets",shield_targets)
	for i in 6:
		cfg.set_value("armoury","shield_"+str(i),shield_levels[i])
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
