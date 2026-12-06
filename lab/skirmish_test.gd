extends SceneTree
const Battle = preload("res://skirmish.gd")
const Combat = preload("res://combat.gd")
var failures: int = 0
func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("SKIRMISH_CHECK: "+message)

func _initialize():
	var b = Battle.new(1)
	var initial: Vector3 = b.enemies[0]["position"]
	for i in range(120):
		b.step(1.0/60.0,Vector3.ZERO,0.0,false,0.0,false,false)
	check(b.enemies[0]["position"].distance_to(Vector3.ZERO)<initial.length(),"enemy pursues")
	for i in range(600):
		b.step(1.0/60.0,Vector3.ZERO,0.0,false,0.0,false,false)
	check(b.enemy_hits>=4 and b.result=="defeat","enemy attacks and defeats inactive player")
	var v = Battle.new(1)
	v.enemies[0]["position"]=Vector3(0,0,-1.45)
	v.enemies[0]["state"].hp=30.0
	v.enemies[0]["delay"]=5.0
	for i in range(60):
		v.step(1.0/60.0,Vector3.ZERO,0.0,false,0.0,i==0,false)
	check(v.result=="victory" and v.player_hits==1,"player victory and hit count")
	var clock: float=v.clock
	v.step(0.1,Vector3.ZERO,0.0,false,0.0,true,false)
	check(v.clock==clock,"terminal result freezes simulation")
	var a=Combat.new()
	var target=Combat.new()
	a.start_attack(Vector3.ZERO,0.0,true,6.0)
	var events: Array=[]
	for i in range(60):
		events.append_array(a.tick(1.0/60.0,[{"id":"moving","position":Vector3(0,0,-5.0),"heading":PI,"state":target}],Vector3(0,0,-3.0)))
	check(events.size()==1 and target.hp==58.0,"moving mounted origin follows player")
	a.start_attack(Vector3.ZERO,0.0)
	a.hp=0.0
	check(a.tick(0.1,[]).is_empty() and a.phase()=="ready","dead attacker cancels")
	if failures==0:
		print("SKIRMISH_TESTS_OK")
	quit(1 if failures else 0)
