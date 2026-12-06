extends RefCounted
# Illustrative campaign geography, not a verified historical border dataset.
const TOWNS = {
	"yingtian": {"name":"应天府","region":"宋","xy":Vector2(0.66,0.42),"price":5},
	"linan": {"name":"杭州","region":"宋","xy":Vector2(0.83,0.75),"price":4},
	"jiankang": {"name":"江宁府","region":"宋","xy":Vector2(0.77,0.58),"price":4},
	"xiangyang": {"name":"襄阳","region":"宋","xy":Vector2(0.40,0.58),"price":3},
	"chengdu": {"name":"成都府","region":"宋","xy":Vector2(0.15,0.70),"price":3},
	"bian": {"name":"开封","region":"战区","xy":Vector2(0.56,0.32),"price":7},
	"taiyuan": {"name":"太原","region":"金","xy":Vector2(0.48,0.14),"price":6},
	"jingzhao": {"name":"京兆府","region":"战区","xy":Vector2(0.30,0.36),"price":6}
}
const ROADS = [["yingtian","bian"],["yingtian","jiankang"],["yingtian","xiangyang"],["jiankang","linan"],["jiankang","xiangyang"],["xiangyang","chengdu"],["xiangyang","jingzhao"],["jingzhao","bian"],["jingzhao","chengdu"],["bian","taiyuan"],["jingzhao","taiyuan"]]
const SAVE = "user://campaign_1127.json"
var day: int = 0
var location: String = "yingtian"
var gold: int = 100
var food: int = 36
var troops: int = 6
var morale: int = 75
var renown: int = 0
var seed_value: int = 1127
var raiders: Array = []
var encounter: int = -1
var journal: Array[String] = []
var rng := RandomNumberGenerator.new()

func _init():
	reset()

func reset():
	day = 0
	location = "yingtian"
	gold = 100
	food = 36
	troops = 6
	morale = 75
	renown = 0
	seed_value = 1127
	encounter = -1
	raiders = [{"id":0,"at":"bian","strength":5},{"id":1,"at":"jingzhao","strength":8},{"id":2,"at":"taiyuan","strength":10}]
	journal.clear()
	note("建炎元年 · 自应天府启程。")

func note(message: String):
	journal.push_front(message)
	if journal.size() > 12:
		journal.resize(12)

func neighbors(id: String) -> Array[String]:
	var result: Array[String] = []
	for edge in ROADS:
		if edge[0] == id:
			result.append(edge[1])
		elif edge[1] == id:
			result.append(edge[0])
	return result

func route_to(target: String) -> Array[String]:
	var empty: Array[String] = []
	if not TOWNS.has(target) or target == location:
		return empty
	var queue: Array[String] = [location]
	var previous: Dictionary = {}
	previous[location] = ""
	while not queue.is_empty():
		var here: String = queue.pop_front()
		if here == target:
			var path: Array[String] = []
			while here != location:
				path.push_front(here)
				here = previous[here]
			return path
		for next in neighbors(here):
			if not previous.has(next):
				previous[next] = here
				queue.append(next)
	return empty

func consume_day():
	day += 1
	food = maxi(0, food - maxi(1, ceili(troops / 4.0)))
	if food == 0:
		morale = maxi(0, morale - 6)
		if day % 3 == 0 and troops > 1:
			troops -= 1
			note("断粮，一名部曲离队。")
	rng.seed = seed_value
	for party in raiders:
		var adjacent: Array[String] = neighbors(party["at"])
		if not adjacent.is_empty() and rng.randi_range(0,2) == 0:
			party["at"] = adjacent[rng.randi_range(0,adjacent.size()-1)]
	seed_value = rng.randi()
	check_encounter()

func check_encounter():
	encounter = -1
	for i in range(raiders.size()):
		if raiders[i]["at"] == location:
			encounter = i
			note("遭遇流寇，人数 %d。" % raiders[i]["strength"])
			break

func travel(target: String) -> bool:
	if encounter >= 0:
		return false
	var route: Array[String] = route_to(target)
	if route.is_empty():
		return false
	for next in route:
		location = next
		consume_day()
		note("抵达%s。" % TOWNS[location]["name"])
		if encounter >= 0:
			break
	return true

func buy_food() -> bool:
	var cost: int = int(TOWNS[location]["price"]) * 2
	if encounter >= 0 or gold < cost or food > 980:
		return false
	gold -= cost
	food += 10
	note("购入十份军粮，花费%d钱。" % cost)
	return true

func sell_food() -> bool:
	var value: int = int(TOWNS[location]["price"])
	if encounter >= 0 or food < 10 or gold > 99990:
		return false
	food -= 10
	gold += value
	note("出售十份军粮，所得%d钱。" % value)
	return true

func recruit() -> bool:
	if encounter >= 0 or gold < 20 or troops >= 40:
		return false
	gold -= 20
	troops += 1
	note("一名乡勇加入部曲。")
	return true

func work() -> bool:
	if encounter >= 0:
		return false
	gold = mini(100000, gold+12)
	renown += 1
	consume_day()
	note("完成城镇委托，所得十二钱。")
	return true

func rest() -> bool:
	if encounter >= 0 or gold < 8:
		return false
	gold -= 8
	morale = mini(100,morale+15)
	consume_day()
	note("在客栈休整一日。")
	return true

func resolve_encounter(fight: bool) -> bool:
	if encounter < 0 or encounter >= raiders.size():
		return false
	var party: Dictionary = raiders[encounter]
	var strength: int = party["strength"]
	if fight:
		var power: float = troops * (0.65 + morale / 100.0)
		if power >= strength * 1.05:
			troops = maxi(1,troops-maxi(1,ceili(strength*0.22)))
			gold = mini(100000,gold+strength*9)
			renown += strength
			morale = mini(100,morale+8)
			note("胜利：缴获%d钱，部曲余%d人。" % [strength*9,troops])
		else:
			troops = maxi(1,troops-ceili(troops*0.40))
			gold = maxi(0,gold-20)
			morale = maxi(0,morale-15)
			note("败退，损失部曲与钱财。")
	else:
		gold = maxi(0,gold-12)
		morale = maxi(0,morale-8)
		note("避战脱身，损失部分钱财与士气。")
	party["at"] = neighbors(location)[0]
	encounter = -1
	return true

func snapshot() -> Dictionary:
	return {"schema":1,"day":day,"location":location,"gold":gold,"food":food,"troops":troops,"morale":morale,"renown":renown,"seed":seed_value,"raiders":raiders.duplicate(true),"encounter":encounter,"journal":journal.duplicate()}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("schema") != 1 or not TOWNS.has(data.get("location","")):
		return false
	var limits = {"day":100000,"gold":100000,"food":1000,"troops":40,"morale":100,"renown":100000000,"seed":4294967295}
	for field in limits:
		var val = data.get(field)
		if not (val is int or val is float) or not is_finite(float(val)) or val != floor(val) or val < 0 or val > limits[field]:
			return false
	if data["troops"] < 1:
		return false
	var parties = data.get("raiders")
	var entries = data.get("journal")
	var pending = data.get("encounter")
	if not parties is Array or parties.size() != 3 or not entries is Array or entries.size() > 12:
		return false
	if not (pending is int or pending is float) or pending != floor(pending) or pending < -1 or pending >= parties.size():
		return false
	for i in range(parties.size()):
		var p = parties[i]
		if not p is Dictionary or p.get("id") != i or not TOWNS.has(p.get("at","")) or p.get("strength") != [5,8,10][i]:
			return false
	if pending >= 0 and parties[int(pending)]["at"] != data["location"]:
		return false
	for entry in entries:
		if not entry is String or entry.length() > 200:
			return false
	day = int(data["day"])
	location = data["location"]
	gold = int(data["gold"])
	food = int(data["food"])
	troops = int(data["troops"])
	morale = int(data["morale"])
	renown = int(data["renown"])
	seed_value = int(data["seed"])
	raiders = []
	for p in parties:
		raiders.append({"id":int(p["id"]),"at":str(p["at"]),"strength":int(p["strength"])})
	encounter = int(pending)
	journal.assign(entries)
	return true

func save_game() -> bool:
	var file := FileAccess.open(SAVE,FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(snapshot()))
	file.close()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE):
		return false
	var file := FileAccess.open(SAVE,FileAccess.READ)
	if file == null or file.get_length() > 65536:
		return false
	return restore(JSON.parse_string(file.get_as_text()))
