extends SceneTree
const Arena=preload("res://battle_scene.gd")
var arena
func _initialize():
	call_deferred("boot")
func boot():
	arena=Arena.new()
	arena.automated="--test" in OS.get_cmdline_user_args()
	arena.failed.connect(func(reason): push_error(reason); quit(1))
	arena.finished.connect(func(_outcome): quit(0))
	arena.abandoned.connect(func(): quit(0))
	root.add_child(arena)
	await arena.initialized
	if not arena.automated:
		return
	if not arena.rider.toggle_mount():
		quit(1)
		return
	for e in arena.battle.enemies+arena.battle.allies:
		e["state"].hp=0.0
	arena.battle.enemies[0]["state"].hp=30.0
	arena.battle.enemies[0]["position"]=Vector3(0,0,-2.1)
	arena.battle.enemies[0]["delay"]=5.0
	for i in range(60):
		await physics_frame
		arena.frame(0.0,0.0,false,i==0,false)
	if arena.battle.result!="victory" or arena.battle.player_hits!=1:
		push_error("mounted scene victory failed")
		quit(1)
		return
	print("SKIRMISH_SCENE_OK")
	if "--capture" in OS.get_cmdline_user_args():
		for e in arena.battle.enemies+arena.battle.allies:
			e["state"].hp=100.0
		arena.battle.result="fighting"
		arena.frame(0.0,0.0,false,false,false)
		await process_frame
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img==null or img.is_empty() or img.save_png("res://out/skirmish_preview.png")!=OK:
			quit(1)
			return
		print("SKIRMISH_CAPTURE_OK")
	quit(0)
