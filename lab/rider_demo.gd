extends SceneTree
const Rider = preload("res://rider.gd")
var stage: Node3D
var rider: CharacterBody3D
var status: Label
var failures: int = 0
var automated: bool = false

func _initialize():
	call_deferred("boot")

func require(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("RIDER_CHECK: "+message)

func load_asset(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path),state) != OK:
		return null
	return doc.generate_scene(state) as Node3D

func block(at: Vector3, size: Vector3, color: Color):
	var body := StaticBody3D.new()
	stage.add_child(body)
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var geom := BoxMesh.new()
	geom.size = size
	mesh.mesh = geom
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mesh.material_override = mat
	body.add_child(mesh)

func boot():
	automated = "--test" in OS.get_cmdline_user_args()
	stage = Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#9aaca9")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#dbe0d2")
	world.environment.ambient_light_energy = 0.75
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-40,-35,0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	block(Vector3(0,-0.25,0),Vector3(30,0.5,30),Color("#69745a"))
	block(Vector3(0,0.8,-8),Vector3(6,1.6,0.8),Color("#827564"))
	var human := load_asset("res://assets/CesiumMan.glb")
	var horse := load_asset("res://assets/Horse.glb")
	if human == null or horse == null:
		push_error("Missing verified test assets")
		quit(1)
		return
	stage.add_child(human)
	stage.add_child(horse)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	rider = Rider.new()
	stage.add_child(rider)
	rider.automated = automated
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.85
	rider.add_child(collider)
	await physics_frame
	rider.init_assets(human,horse,cam)
	var overlay := CanvasLayer.new()
	root.add_child(overlay)
	status = Label.new()
	status.position = Vector2(20,20)
	status.add_theme_font_size_override("font_size",20)
	status.add_theme_color_override("font_shadow_color",Color.BLACK)
	status.add_theme_constant_override("shadow_offset_x",2)
	status.add_theme_constant_override("shadow_offset_y",2)
	overlay.add_child(status)
	if automated:
		await run_checks()
	else:
		while true:
			status.text = "LONGDAO / RIDER LAB (TEST ASSETS)\nW/S move · A/D turn · Shift faster · E mount/dismount\n" + ("Mounted" if rider.mounted else "On foot")
			await process_frame

func drive(frames: int, forward: float, turn: float, fast: bool):
	for i in range(frames):
		await physics_frame
		rider.tick(1.0/60.0,forward,turn,fast)

func run_checks():
	await drive(10,0,0,false)
	require(rider.is_on_floor(),"floor collision")
	require(rider.toggle_mount() and rider.mounted,"mount within reach")
	await drive(45,1,0,true)
	require(rider.global_position.z < -0.8,"mounted locomotion")
	require(rider.horse.global_position.distance_to(rider.global_position)<0.01,"horse follows rider")
	require(rider.active_horse != "","horse locomotion animation selected")
	await drive(160,1,0,true)
	require(rider.global_position.z > -7.6,"wall collision")
	require(rider.toggle_mount() and not rider.mounted,"dismount")
	await drive(240,-1,0,false)
	require(rider.active_human != "","human locomotion animation selected")
	require(rider.global_position.distance_to(rider.horse_position) > 3.0,"walk beyond mount radius")
	require(not rider.toggle_mount(),"out of range mount rejected")
	require(rider.global_position.y > -0.1,"player remains above ground")
	status.text = "LONGDAO / RIDER LAB\nTEST ASSETS ONLY · WALK / MOUNT / COLLISION"
	var file := FileAccess.open("res://out/rider_report.json",FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify({"failed":failures,"human_clips":rider.human_anim.get_animation_list(),"horse_clips":rider.horse_anim.get_animation_list(),"human_clip":rider.active_human,"horse_clip":rider.active_horse,"position":[rider.position.x,rider.position.y,rider.position.z]},"  "))
	file.close()
	if failures > 0:
		quit(1)
		return
	print("RIDER_TESTS_OK")
	if "--capture" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img == null or img.is_empty() or img.save_png("res://out/rider_preview.png") != OK:
			quit(1)
			return
		print("RIDER_CAPTURE_OK")
	quit(0)
