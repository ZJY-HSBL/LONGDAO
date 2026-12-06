extends RefCounted
const Combat = preload("res://combat.gd")
var player = Combat.new()
var enemies: Array = []
var result: String = "fighting"
var clock: float = 0.0
var last_event: String = ""
var player_hits: int = 0
var enemy_hits: int = 0

func _init(count: int = 3):
	for i in range(clampi(count,1,8)):
		enemies.append({"id":"enemy_%d"%i,"position":Vector3((i-(count-1)*0.5)*2.3,0,-6.0-i*0.5),"heading":PI,"state":Combat.new(),"delay":0.25+i*0.33})

func living() -> int:
	var n := 0
	for e in enemies:
		if e["state"].hp > 0.0:
			n += 1
	return n

func step(delta: float, pos: Vector3, heading: float, mounted: bool, speed: float, attack: bool, guard: bool):
	if result != "fighting":
		return
	delta = clampf(delta,0.0,0.1)
	clock += delta
	player.set_guard(guard)
	if attack:
		player.start_attack(pos,heading,mounted,speed)
	var events: Array = player.tick(delta,enemies,pos)
	for event in events:
		player_hits += 1
		last_event = "Hit %s: %d" % [event["id"],event["damage"]]
	for e in enemies:
		var state = e["state"]
		if state.hp <= 0.0:
			continue
		var rel: Vector3 = pos-e["position"]
		rel.y = 0.0
		var distance := rel.length()
		e["delay"] = maxf(0.0,float(e["delay"])-delta)
		if state.phase() == "ready":
			if distance > 0.01:
				e["heading"] = atan2(-rel.x,-rel.z)
			if distance > 1.48:
				var movement := minf(distance-1.48,2.0*delta)
				e["position"] += rel.normalized()*movement
			elif e["delay"] <= 0.0:
				if state.start_attack(e["position"],e["heading"]):
					e["delay"] = 1.30
		var reply: Array = state.tick(delta,[{"id":"player","position":pos,"heading":heading,"state":player}],e["position"])
		for event in reply:
			enemy_hits += 1
			last_event = "Blocked %d" % event["damage"] if event["blocked"] else "Received %d" % event["damage"]
		if player.hp <= 0.0:
			break
	# Soft separation for enemy formation; player has a physical collider against terrain only.
	for i in range(enemies.size()):
		var a: Dictionary = enemies[i]
		if a["state"].hp <= 0.0:
			continue
		for j in range(i+1,enemies.size()):
			var b: Dictionary = enemies[j]
			if b["state"].hp <= 0.0:
				continue
			var diff: Vector3 = b["position"]-a["position"]
			var d := diff.length()
			if d < 0.7:
				var dir := diff.normalized() if d > 0.001 else Vector3.RIGHT
				a["position"] -= dir*(0.7-d)*0.5
				b["position"] += dir*(0.7-d)*0.5
	if player.hp <= 0.0:
		result = "defeat"
	elif living() == 0:
		result = "victory"
