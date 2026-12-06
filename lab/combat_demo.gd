extends SceneTree
const Combat = preload("res://combat.gd")
const Equip = preload("res://equipment.gd")
var stage: Node3D
var player: Node3D
var enemy: Node3D
var sword: BoneAttachment3D
var shield: BoneAttachment3D
var a = Combat.new()
var b = Combat.new()
var status: Label
var camera: Camera3D
var heading: float = 0.0
var automated: bool = false
var capture: bool = false

func _initialize():
	call_deferred("boot")

func boot():
	automated = "--test" in OS.get_cmdline_user_args()
	capture = "--capture" in OS.get_cmdline_user_args()
	stage = Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#889b9b")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#dce1d4")
	world.environment.ambient_light_energy = 0.8
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-40,-35,0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(22,22)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#69745a")
	ground.material_override = mat
	stage.add_child(ground)
	player = Equip.load_model("res://assets/CesiumMan.glb")
	enemy = Equip.load_model("res://assets/CesiumMan.glb")
	if player == null or enemy == null:
		quit(1)
		return
	stage.add_child(player)
	stage.add_child(enemy)
	enemy.position = Vector3(0,0,-1.5)
	enemy.rotation.y = PI
	sword = Equip.attach(player,"res://assets/Sword.glb",true)
	shield = Equip.attach(player,"res://assets/Shield_Round.glb",false)
	if sword == null or shield == null:
		var sk := Equip.skeleton(player)
		if sk != null:
			for i in range(sk.get_bone_count()):
				print("BONE: "+sk.get_bone_name(i))
		push_error("Equipment hand socket unresolved")
		quit(1)
		return
	print("EQUIPMENT_SOCKET_OK: "+str(sword.bone_idx)+", "+str(shield.bone_idx))
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(3.4,2.5,4.3)
	camera.look_at(Vector3(0,0.9,-0.7))
	camera.current = true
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
		a.start_attack(player.position,heading)
		for i in range(60):
			await physics_frame
			update(1.0/60.0)
		if b.hp != 70.0:
			push_error("Scene hit did not resolve")
			quit(1)
			return
		print("COMBAT_SCENE_OK")
		if capture:
			await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if img == null or img.is_empty() or img.save_png("res://out/combat_preview.png") != OK:
				quit(1)
				return
			print("COMBAT_CAPTURE_OK")
		quit(0)
	else:
		var previous: bool = false
		while true:
			await physics_frame
			var attack := Input.is_physical_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			a.set_guard(Input.is_physical_key_pressed(KEY_Q))
			b.set_guard(Input.is_physical_key_pressed(KEY_G))
			if attack and not previous:
				a.start_attack(player.position,heading)
			previous = attack
			if Input.is_physical_key_pressed(KEY_R):
				a = Combat.new()
				b = Combat.new()
			update(1.0/60.0)

func update(dt: float):
	a.tick(dt,[{"id":"target","position":enemy.position,"heading":PI,"state":b}])
	b.tick(dt,[])
	enemy.visible = b.hp > 0.0
	# Visual debug motion only: weapon pivot is not a full body attack animation.
	var item := sword.get_child(0) as Node3D
	item.rotation.z = a.angle_at(a.elapsed) if a.phase() == "active" else 0.0
	status.text = "LONGDAO / COMBAT LAB — TEST ASSETS\nF or LMB attack | Q guard | G target guard | R reset\n%s | stamina %d | target HP %d" % [a.phase(),a.stamina,b.hp]
