extends SceneTree
const Combat = preload("res://combat.gd")
var failures: int = 0
func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("COMBAT_CHECK: "+message)

func advance(attacker, targets: Array, frames: int) -> Array:
	var result: Array = []
	for i in range(frames):
		result.append_array(attacker.tick(1.0/60.0,targets))
	return result

func _initialize():
	var a = Combat.new()
	var b = Combat.new()
	var c = Combat.new()
	var d = Combat.new()
	var targets: Array = [{"id":"front","position":Vector3(0,0,-1.5),"state":b,"heading":PI},{"id":"rear","position":Vector3(0,0,1),"state":c,"heading":0.0},{"id":"far","position":Vector3(0,0,-4),"state":d,"heading":PI}]
	check(a.start_attack(Vector3.ZERO,0.0),"attack starts")
	check(not a.start_attack(Vector3.ZERO,0.0),"no repeated attack during cooldown")
	check(advance(a,targets,12).is_empty() and b.hp == 100.0,"windup does not hit")
	var events := advance(a,targets,60)
	check(events.size() == 1 and b.hp == 70.0,"one hit per target per swing")
	check(c.hp == 100.0 and d.hp == 100.0,"rear and out of reach protected")
	check(a.phase() == "ready","recovery finishes")
	b.set_guard(true)
	check(a.start_attack(Vector3.ZERO,0.0),"next attack allowed")
	events = advance(a,targets,60)
	check(events.size() == 1 and events[0]["blocked"] and is_equal_approx(b.hp,64.0),"frontal guard mitigates damage")
	var defender = Combat.new()
	defender.set_guard(true)
	check(defender.take_hit(30,Vector3(0,0,1),0.0)==30.0,"rear bypasses guard")
	a.stamina = 10.0
	check(not a.start_attack(Vector3.ZERO,0.0),"low stamina prevents attack")
	a.stamina = 100.0
	a.set_guard(true)
	check(not a.start_attack(Vector3.ZERO,0.0),"guard and attack mutually exclusive")
	a.set_guard(false)
	var mounted_target = Combat.new()
	check(a.start_attack(Vector3.ZERO,0.0,true,6.0),"mounted attack")
	events = advance(a,[{"id":"mounted","position":Vector3(0,0,-2.2),"state":mounted_target,"heading":PI}],60)
	check(events.size()==1 and mounted_target.hp==58.0,"mounted range and speed bonus")
	if failures == 0:
		print("COMBAT_TESTS_OK")
	quit(1 if failures else 0)
