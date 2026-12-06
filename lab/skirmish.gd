extends RefCounted
const Combat = preload("res://combat.gd")
var player = Combat.new()
var enemies: Array = []
var allies: Array = []
var result: String = "fighting"
var clock: float = 0.0
var last_event: String = ""
var player_hits: int = 0
var enemy_hits: int = 0
var ally_hits: int = 0
var order: String = "follow"
var hold_anchor := Vector3.ZERO
var hold_heading: float = 0.0

func unit(id: String, pos: Vector3, heading: float, delay: float) -> Dictionary:
	return {"id":id,"position":pos,"heading":heading,"state":Combat.new(),"delay":delay}

func _init(count: int = 3, friendly_count: int = 0):
	count = clampi(count,1,10)
	for i in range(count):
		enemies.append(unit("enemy_%d"%i,Vector3((i-(count-1)*0.5)*2.3,0,-6.0-i*0.5),PI,0.25+i*0.33))
	for i in range(clampi(friendly_count,0,39)):
		allies.append(unit("ally_%d"%i,Vector3((i%5-2)*1.2,0,2.0+floori(i/5.0)*1.3),0.0,0.15+i*0.07))

func count_alive(units: Array) -> int:
	var n := 0
	for e in units:
		if e["state"].hp > 0.0:
			n += 1
	return n

func living() -> int:
	return count_alive(enemies)

func friendly_living() -> int:
	return count_alive(allies)

func command(value: String, pos: Vector3, heading: float) -> bool:
	if result != "fighting" or value not in ["follow","hold","charge"]:
		return false
	if value == "hold" and order != "hold":
		hold_anchor = pos
		hold_heading = heading
	order = value
	return true

func nearest(from: Vector3, units: Array) -> Dictionary:
	var best: Dictionary = {}
	var distance: float = INF
	for t in units:
		if t["state"].hp <= 0.0:
			continue
		var d := from.distance_squared_to(t["position"])
		if d < distance:
			best = t
			distance = d
	return best

func move_to(a: Dictionary, target: Vector3, speed: float, stop: float, delta: float):
	var rel: Vector3 = target-a["position"]
	rel.y=0
	var d := rel.length()
	if d > 0.001:
		a["heading"] = atan2(-rel.x,-rel.z)
	if d > stop+0.0001:
		a["position"] += rel.normalized()*minf(d-stop,speed*delta)

func fight(a: Dictionary, targets: Array, delta: float, friendly: bool, formation: Vector3):
	var state = a["state"]
	if state.hp <= 0.0:
		return
	a["delay"] = maxf(0.0,float(a["delay"])-delta)
	var t := nearest(a["position"],targets)
	if state.phase() == "ready":
		var engage: bool = not t.is_empty() and (not friendly or order=="charge" or a["position"].distance_to(t["position"])<=1.65)
		if engage:
			var rel: Vector3 = t["position"]-a["position"]
			rel.y=0
			var distance := rel.length()
			if distance > 0.001:
				a["heading"] = atan2(-rel.x,-rel.z)
			# Distinct stop/attack thresholds avoid a floating-point dead zone.
			if distance > 1.65:
				move_to(a,t["position"],2.3 if friendly else 2.0,1.30,delta)
			elif a["delay"] <= 0.0 and state.start_attack(a["position"],a["heading"]):
				a["delay"]=1.30
		elif friendly:
			move_to(a,formation,3.2,0.25,delta)
	var events: Array = state.tick(delta,targets,a["position"])
	for event in events:
		if friendly:
			ally_hits+=1
		else:
			enemy_hits+=1
		last_event="%s hit %s: %d" % [a["id"],event["id"],event["damage"]]

func step(delta: float, pos: Vector3, heading: float, mounted: bool, speed: float, attack: bool, guard: bool):
	if result != "fighting":
		return
	delta=clampf(delta,0.0,0.1)
	clock+=delta
	player.set_guard(guard)
	if attack:
		player.start_attack(pos,heading,mounted,speed)
	for event in player.tick(delta,enemies,pos):
		player_hits+=1
		last_event="Hit %s: %d" % [event["id"],event["damage"]]
	var defenders: Array = [{"id":"player","position":pos,"heading":heading,"state":player}]
	defenders.append_array(allies)
	for i in range(allies.size()):
		var anchor := hold_anchor if order=="hold" else pos
		var angle := hold_heading if order=="hold" else heading
		var offset := Vector3((i%5-2)*1.2,0,2.0+floori(i/5.0)*1.3).rotated(Vector3.UP,angle)
		fight(allies[i],enemies,delta,true,anchor+offset)
	for e in enemies:
		fight(e,defenders,delta,false,Vector3.ZERO)
	var units: Array = allies+enemies
	for i in range(units.size()):
		var a: Dictionary=units[i]
		if a["state"].hp<=0.0:
			continue
		for j in range(i+1,units.size()):
			var b: Dictionary=units[j]
			if b["state"].hp<=0.0:
				continue
			var diff: Vector3=b["position"]-a["position"]
			var d:=diff.length()
			if d<0.7:
				var dir:=diff.normalized() if d>0.001 else Vector3.RIGHT
				a["position"]-=dir*(0.7-d)*0.5
				b["position"]+=dir*(0.7-d)*0.5
		a["position"].x=clampf(a["position"].x,-18.9,18.9)
		a["position"].z=clampf(a["position"].z,-18.9,18.9)
	if player.hp<=0.0:
		result="defeat"
	elif living()==0:
		result="victory"
