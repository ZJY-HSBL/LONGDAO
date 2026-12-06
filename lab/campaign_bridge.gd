extends RefCounted
# Experimental adapter for the existing native campaign class. No production save changes.
const Battle=preload("res://skirmish.gd")
var world
var active = null
var initial_snapshot: Dictionary={}
var sequence: int=0
var encounter_id: String=""

func _init(campaign):
	world=campaign

func begin():
	if active!=null or world.encounter<0 or world.encounter>=world.raiders.size():
		return null
	var party: Dictionary=world.raiders[world.encounter]
	if party["at"]!=world.location:
		return null
	initial_snapshot=world.snapshot()
	sequence+=1
	encounter_id="%d:%s:%d:%d" % [world.day,world.location,party["id"],sequence]
	active=Battle.new(int(party["strength"]),world.troops-1)
	return active

func context() -> Dictionary:
	if active==null:
		return {}
	return {"encounter_id":encounter_id,"location":world.location,"friendly":active.allies.size()+1,"enemy":active.enemies.size()}

func settle(id: String) -> bool:
	if active==null or id!=encounter_id or active.result not in ["victory","defeat"]:
		return false
	if world.snapshot()!=initial_snapshot:
		return false
	var party: Dictionary=world.raiders[world.encounter]
	var strength: int=party["strength"]
	var survivors: int=active.friendly_living()+(1 if active.player.hp>0 else 0)
	# Existing campaign requires at least one player party member; defeated player survives retreat.
	world.troops=clampi(survivors,1,world.troops)
	if active.result=="victory":
		world.gold=mini(100000,world.gold+strength*9)
		world.renown+=strength
		world.morale=mini(100,world.morale+8)
		world.note("即时战斗胜利：部曲余%d人。"%world.troops)
	else:
		world.gold=maxi(0,world.gold-20)
		world.morale=maxi(0,world.morale-15)
		world.note("即时战斗败退：部曲余%d人。"%world.troops)
	party["at"]=world.neighbors(world.location)[0]
	world.encounter=-1
	active=null
	initial_snapshot={}
	return true

func retreat(id: String) -> bool:
	if active==null or id!=encounter_id or active.result!="fighting":
		return false
	if world.snapshot()!=initial_snapshot:
		return false
	var survivors: int=active.friendly_living()+(1 if active.player.hp>0 else 0)
	world.troops=clampi(survivors,1,world.troops)
	if not world.resolve_encounter(false):
		return false
	active=null
	initial_snapshot={}
	return true

func cancel_unstarted(id: String) -> bool:
	if active==null or id!=encounter_id or active.clock>0.0:
		return false
	active=null
	initial_snapshot={}
	return true
