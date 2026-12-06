extends Node3D
signal finished(outcome: String)
signal abandoned
signal initialized
signal failed(reason: String)
const Rider=preload("res://rider.gd")
const Equip=preload("res://equipment.gd")
const Battle=preload("res://skirmish.gd")
const Visual=preload("res://visuals.gd")
var actor_anim: Array=[]
var actor_clips: Array=[]
var last_positions: Array=[]
var player_attack_clip: bool=false
var stage: Node3D
var overlay: CanvasLayer
var ready_for_play: bool=false
var terminal: bool=false
var end_before: bool=false
var rider
var battle=Battle.new(3,3)
var models: Array=[]
var swords: Array=[]
var player_sword: BoneAttachment3D
var player_shield: BoneAttachment3D
var label: Label
var automated: bool=false
var attack_before: bool=false
var mount_before: bool=false

func _ready():
	call_deferred("boot")

func block(at: Vector3, size: Vector3, color: Color, surface: String=""):
	
	var body:=StaticBody3D.new()
	stage.add_child(body)
	body.position=at
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	collider.shape=shape
	body.add_child(collider)
	var mesh:=MeshInstance3D.new()
	var geom:=BoxMesh.new()
	geom.size=size
	mesh.mesh=geom
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.9
	mesh.material_override=Visual.material(surface,2.0) if surface!="" else mat
	body.add_child(mesh)

func boot():
	stage=Node3D.new()
	add_child(stage)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#657f96")
	sky_mat.sky_horizon_color=Color("#ced1c0")
	sky_mat.ground_bottom_color=Color("#394638")
	sky_mat.ground_horizon_color=Color("#b2bbac")
	sky.sky_material=sky_mat
	env.environment.sky=sky
	env.environment.fog_enabled=true
	env.environment.fog_light_color=Color("#bdc6b7")
	env.environment.fog_density=0.011
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d5dfd3")
	env.environment.ambient_light_energy=0.55
	stage.add_child(env)
	var sun:=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-45,-35,0)
	sun.light_energy=1.15
	sun.light_color=Color("#ffe6bd")
	sun.shadow_enabled=true
	block(Vector3(0,-0.25,0),Vector3(40,0.5,40),Color("#667455"),"park_dirt")
	var outside:=MeshInstance3D.new()
	var outside_mesh:=PlaneMesh.new()
	outside_mesh.size=Vector2(140,140)
	outside.mesh=outside_mesh
	outside.position.y=-0.04
	outside.material_override=Visual.material("withered_grass",2.7)
	stage.add_child(outside)
	for side in [-1,1]:
		block(Vector3(side*19.5,0.65,0),Vector3(0.5,1.3,40),Color("#827461"),"rock_wall_02")
		block(Vector3(0,0.65,side*19.5),Vector3(39,1.3,0.5),Color("#827461"),"rock_wall_02")
	var human:=Equip.load_model("res://assets/KnightCharacter.glb")
	var horse:=Equip.load_model("res://assets/Horse.glb")
	if human==null or horse==null:
		failed.emit("Asset initialization failed")
		return
	human=Visual.fit(human,1.78)
	horse=Visual.fit(horse,1.85)
	stage.add_child(human)
	stage.add_child(horse)
	Visual.tint(human,Color("#605b43"))
	populate_landscape()
	player_sword=Equip.attach(human,"res://assets/Sword.glb",true,1.03)
	player_shield=Equip.attach(human,"res://assets/Shield_Round.glb",false,0.62)
	if player_sword==null or player_shield==null:
		push_error("player equipment failed")
		failed.emit("Asset initialization failed")
		return
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.current=true
	rider=Rider.new()
	stage.add_child(rider)
	rider.automated=true
	var shape:=CapsuleShape3D.new()
	shape.radius=0.36
	shape.height=1.7
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	collider.position.y=0.85
	rider.add_child(collider)
	for e in battle.enemies+battle.allies:
		var model:=Equip.load_model("res://assets/KnightCharacter.glb")
		if model==null:
			failed.emit("Asset initialization failed")
			return
		model=Visual.fit(model,1.78)
		stage.add_child(model)
		var allied: bool=str(e["id"]).begins_with("ally")
		Visual.tint(model,Color("#546b55") if allied else Color("#804a3d"))
		model.position=e["position"]
		actor_anim.append(rider.animation_player(model))
		actor_clips.append("")
		last_positions.append(model.position)
		if str(e["id"]).begins_with("ally"):
			var marker:=Label3D.new()
			marker.text="友军"
			marker.modulate=Color("#a4e4b5")
			marker.position.y=1.95
			marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			model.add_child(marker)
		var sword:=Equip.attach(model,"res://assets/Sword.glb",true,1.03)
		if sword==null:
			failed.emit("Asset initialization failed")
			return
		models.append(model)
		swords.append(sword)
	await get_tree().physics_frame
	rider.init_assets(human,horse,cam)
	overlay=CanvasLayer.new()
	add_child(overlay)
	label=Label.new()
	label.position=Vector2(20,20)
	label.add_theme_font_size_override("font_size",20)
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
	overlay.add_child(label)
	ready_for_play=true
	refresh_visuals()
	print("PREVIEW_ART_READY")
	initialized.emit()

func _physics_process(_delta: float):
	if not ready_for_play or automated or terminal:
		return
	if battle.result!="fighting":
		terminal=true
		finished.emit(battle.result)
		return
	var f:=float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	var t:=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var attack:=Input.is_physical_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mount:=Input.is_physical_key_pressed(KEY_E)
	var leave:=Input.is_physical_key_pressed(KEY_ESCAPE)
	if leave and not end_before:
		terminal=true
		abandoned.emit()
		return
	end_before=leave
	if mount and not mount_before and battle.player.phase()=="ready":
		rider.toggle_mount()
	mount_before=mount
	for pair in [[KEY_1,"follow"],[KEY_2,"hold"],[KEY_3,"charge"]]:
		if Input.is_physical_key_pressed(pair[0]):
			battle.command(pair[1],rider.global_position,rider.heading)
	frame(f,t,Input.is_physical_key_pressed(KEY_SHIFT),attack and not attack_before,Input.is_physical_key_pressed(KEY_Q))
	attack_before=attack

func frame(f: float,t: float,fast: bool,attack: bool,guard: bool):
	if battle.result=="fighting":
		rider.tick(1.0/60.0,f*(0.55 if guard else 1.0),t,fast)
		battle.step(1.0/60.0,rider.global_position,rider.heading,rider.mounted,rider.speed,attack,guard)
	refresh_visuals()

func refresh_visuals():
	var units: Array=battle.enemies+battle.allies
	for i in range(models.size()):
		var e: Dictionary=units[i]
		var model: Node3D=models[i]
		model.global_position=e["position"]
		model.rotation.y=e["heading"]
		model.visible=e["state"].hp>0.0
		var anim: AnimationPlayer=actor_anim[i]
		var moving: bool=model.position.distance_to(last_positions[i])>0.005
		last_positions[i]=model.position
		var attacking: bool=e["state"].elapsed>=0.0
		var clip: String=attack_clip(anim) if attacking else rider.choose_clip(anim,moving,false)
		actor_clips[i]=play_action(anim,clip,actor_clips[i],attacking)
	var attacking: bool=battle.player.elapsed>=0.0
	if attacking and not rider.mounted:
		var clip: String=attack_clip(rider.human_anim)
		rider.active_human=play_action(rider.human_anim,clip,rider.active_human,true)
		rider.attack_animation_lock=true
	else:
		rider.attack_animation_lock=false
	label.text="龍纛 · 1127  /  战阵\nW/S 行进 · A/D 转向 · E 骑乘 · F/左键 攻击 · Q 格挡 · 1/2/3 指挥\n气血 %d  |  气力 %d  |  敌军 %d  |  %s  |  %s\n%s  |  友军 %d  |  %s" % [battle.player.hp,battle.player.stamina,battle.living(),"mounted" if rider.mounted else "foot",battle.result,battle.last_event,battle.friendly_living(),battle.order]


func attack_clip(anim: AnimationPlayer) -> String:
	if anim==null:
		return ""
	for clip in anim.get_animation_list():
		if "run_swordattack" in clip.to_lower():
			return clip
	for clip in anim.get_animation_list():
		if "attack" in clip.to_lower():
			return clip
	return ""

func play_action(anim: AnimationPlayer, clip: String, previous: String, attacking: bool) -> String:
	if anim==null or clip=="":
		return previous
	if clip!=previous:
		var motion:=anim.get_animation(clip)
		if motion!=null:
			motion.loop_mode=Animation.LOOP_NONE if attacking else Animation.LOOP_LINEAR
			anim.play(clip,0.10, motion.length/0.85 if attacking else 1.0)
	return clip

func populate_landscape():
	var rng:=RandomNumberGenerator.new()
	rng.seed=1127
	var template:=Equip.load_model("res://assets/CommonTree_1.glb")
	if template==null:
		push_error("Missing tree model")
		return
	template=Visual.fit(template,6.0)
	for i in range(28):
		var angle:=float(i)*TAU/28.0
		var radius:=rng.randf_range(27,52)
		var tree:=template.duplicate() as Node3D
		stage.add_child(tree)
		tree.position=Vector3(cos(angle)*radius,-0.04,sin(angle)*radius)
		tree.rotation.y=rng.randf_range(0,TAU)
		tree.scale=Vector3.ONE*rng.randf_range(0.72,1.35)
	template.free()
	for x in [-16.0,16.0]:
		for z in [-16.0,16.0]:
			block(Vector3(x,1.5,z),Vector3(0.35,3.0,0.35),Color("#685039"),"brown_planks_07")
			var flag:=MeshInstance3D.new()
			var plane:=PlaneMesh.new()
			plane.size=Vector2(1.0,1.45)
			flag.mesh=plane
			flag.rotation_degrees=Vector3(90,0,0)
			flag.position=Vector3(x+0.55,2.15,z)
			var cloth:=StandardMaterial3D.new()
			cloth.albedo_color=Color("#723b32")
			cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
			cloth.roughness=1.0
			flag.material_override=cloth
			stage.add_child(flag)
