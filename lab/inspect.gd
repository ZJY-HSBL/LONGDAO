extends SceneTree

var failed: bool = false
var records: Array = []

func _initialize():
	call_deferred("_run")

func scan(node: Node, data: Dictionary, players: Array):
	if node is Skeleton3D:
		data["skeletons"] += 1
		data["bones"] += node.get_bone_count()
	if node is MeshInstance3D:
		data["meshes"] += 1
		if node.skin != null:
			data["skinned_meshes"] += 1
	if node is AnimationPlayer:
		players.append(node)
		for clip in node.get_animation_list():
			if clip != "RESET":
				data["clips"].append(str(clip))
	for child in node.get_children():
		scan(child,data,players)

func imported(path: String, place: Vector3, stage: Node3D) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(ProjectSettings.globalize_path(path),state)
	if err != OK:
		push_error("GLTF import failed: " + path)
		failed = true
		return null
	var model := doc.generate_scene(state)
	if not model is Node3D:
		failed = true
		push_error("No Node3D: " + path)
		return null
	stage.add_child(model)
	model.position = place
	var data := {"asset":path,"skeletons":0,"bones":0,"meshes":0,"skinned_meshes":0,"clips":[]}
	var players: Array = []
	scan(model,data,players)
	if data["skeletons"] < 1 or data["skinned_meshes"] < 1 or data["clips"].is_empty():
		failed = true
		push_error("Missing imported skin/animation: " + path)
	for player in players:
		var chosen: StringName = &""
		for clip in player.get_animation_list():
			if clip == "RESET":
				continue
			if chosen == &"":
				chosen = clip
			if "idle" in str(clip).to_lower():
				chosen = clip
				break
		if chosen != &"":
			player.play(chosen)
			player.advance(0.1)
	data["active_players"] = players.size()
	records.append(data)
	return model

func _run():
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#20262b")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#b8c6d5")
	world.environment.ambient_light_energy = 0.7
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-42,-38,0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(18,18)
	floor_mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#51594f")
	material.roughness = 0.9
	floor_mesh.material_override = material
	stage.add_child(floor_mesh)
	imported("res://assets/CesiumMan.glb",Vector3(-1.5,0,0),stage)
	imported("res://assets/Horse.glb",Vector3(1.5,0,0),stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(5,3.5,7)
	camera.look_at(Vector3(0,0.9,0))
	camera.current = true
	var file := FileAccess.open("res://out/godot_report.json",FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify(records,"  "))
	file.close()
	if failed:
		quit(1)
		return
	print("GODOT_ASSET_IMPORT_OK")
	if "--capture" in OS.get_cmdline_user_args():
		for frame in range(12):
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img == null or img.is_empty() or img.save_png("res://out/preview.png") != OK:
			push_error("Screenshot capture failed")
			quit(1)
			return
		print("ASSET_PREVIEW_CAPTURE_OK")
	quit(0)
