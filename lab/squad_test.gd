extends SceneTree
const Battle=preload("res://skirmish.gd")
const World=preload("res://campaign_base.gd")
const Bridge=preload("res://campaign_bridge.gd")
var failures: int=0
func check(ok: bool,msg: String):
	if not ok:
		failures+=1
		push_error(msg)
	else:
		print("SQUAD_CHECK: "+msg)
func _initialize():
	var b=Battle.new(1,2)
	b.enemies[0]["position"]=Vector3(0,0,-15)
	var start: Vector3=b.allies[0]["position"]
	for i in range(60):
		b.step(1.0/60,Vector3(4,0,0),0,false,0,false,false)
	check(b.allies[0]["position"].x>start.x+1,"follow moves with player")
	check(b.command("hold",Vector3(4,0,0),0),"hold accepted")
	for i in range(60):
		b.step(1.0/60,Vector3(10,0,0),0,false,0,false,false)
	check(b.allies[0]["position"].x<5.0,"hold stays at order anchor")
	check(b.command("charge",Vector3.ZERO,0),"charge accepted")
	var z: float=b.allies[0]["position"].z
	for i in range(60):
		b.step(1.0/60,Vector3(10,0,0),0,false,0,false,false)
	check(b.allies[0]["position"].z<z-0.5,"charge advances toward enemy")
	check(not b.command("unknown",Vector3.ZERO,0),"invalid command rejected")
	var f=Battle.new(1,1)
	f.allies[0]["position"]=Vector3(0,0,-1.45)
	f.enemies[0]["position"]=Vector3.ZERO
	f.enemies[0]["state"].hp=30.0
	f.enemies[0]["delay"]=5.0
	f.allies[0]["delay"]=0.0
	f.command("charge",Vector3(10,0,10),0)
	for i in range(60):
		f.step(1.0/60,Vector3(10,0,10),0,false,0,false,false)
	check(f.result=="victory" and f.ally_hits==1,"ally can win battle")
	var w=World.new()
	var link=Bridge.new(w)
	check(link.begin()==null,"no encounter cannot start")
	w.location="bian"
	w.check_encounter()
	var arena=link.begin()
	var id: String=link.encounter_id
	check(arena!=null and arena.enemies.size()==5 and arena.allies.size()==5,"campaign forces imported")
	check(not link.settle(id),"unfinished battle rejected")
	check(link.begin()==null,"duplicate encounter rejected")
	for e in arena.enemies:
		e["state"].hp=0
	arena.allies[0]["state"].hp=0
	arena.step(1.0/60,Vector3.ZERO,0,false,0,false,false)
	check(not link.settle("wrong"),"wrong encounter rejected")
	check(link.settle(id) and w.troops==5 and w.gold==145 and w.encounter==-1,"victory casualties and loot committed")
	check(not link.settle(id) and w.gold==145,"duplicate settlement rejected")
	check(World.new().restore(JSON.parse_string(JSON.stringify(w.snapshot()))),"campaign snapshot remains valid")
	w.reset()
	w.location="bian"
	w.check_encounter()
	arena=link.begin()
	arena.player.hp=0
	arena.allies[0]["state"].hp=0
	arena.step(1.0/60,Vector3.ZERO,0,false,0,false,false)
	check(link.settle(link.encounter_id) and w.gold==80 and w.troops==4,"defeat settlement")
	if failures==0:
		print("SQUAD_TESTS_OK")
	quit(1 if failures else 0)
