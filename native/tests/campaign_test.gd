extends SceneTree
const World = preload("res://core/campaign.gd")
var failures: int = 0
func check(value: bool, message: String):
	if not value:
		failures += 1
		push_error(message)
func _initialize():
	var w = World.new()
	check(w.day == 0 and w.location == "yingtian","1127 initial state")
	for id in w.TOWNS:
		if id != w.location:
			check(not w.route_to(id).is_empty(),"connected town "+id)
	check(w.buy_food() and w.food == 46 and w.gold == 90,"buy food")
	check(w.recruit() and w.troops == 7 and w.gold == 70,"recruit")
	check(w.sell_food() and w.food == 36 and w.gold == 75,"sell food")
	check(w.travel("jiankang") and w.location == "jiankang" and w.day == 1,"travel")
	var copy = World.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(w.snapshot()))),"save restore")
	check(JSON.stringify(copy.snapshot(), "", true) == JSON.stringify(w.snapshot(), "", true),"save roundtrip")
	check(copy.raiders[0]["strength"] is int and copy.raiders[0]["id"] is int,"normalize JSON numeric fields")
	var bad: Dictionary = w.snapshot()
	bad["troops"] = -2
	check(not copy.restore(bad),"reject invalid save")
	w.reset()
	w.location = "bian"
	w.check_encounter()
	check(w.encounter == 0 and not w.buy_food(),"encounter blocks market")
	check(w.resolve_encounter(true) and w.encounter == -1 and w.gold > 100 and w.troops < 6,"victory settlement")
	w.reset()
	w.troops = 1
	w.location = "taiyuan"
	w.check_encounter()
	check(w.resolve_encounter(true) and w.gold == 80 and w.troops == 1,"defeat settlement")
	w.reset()
	w.location = "bian"
	w.check_encounter()
	check(w.resolve_encounter(false) and w.gold == 88,"retreat settlement")
	if failures == 0:
		print("LONGDAO_CAMPAIGN_TESTS_OK")
	quit(1 if failures else 0)
