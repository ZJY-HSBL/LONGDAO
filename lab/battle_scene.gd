extends Node3D
signal finished(outcome: String)
signal abandoned
signal initialized
signal failed(reason: String)
const Rider=preload("res://rider.gd")
const Equip=preload("res://equipment.gd")
const Battle=preload("res://skirmish.gd")
const Visual=preload("res://visuals.gd")
const Terrain=preload("res://terrain.gd")
var health_bar: ProgressBar
var stamina_bar: ProgressBar
var battle_title: Label
var order_label: Label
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
	sky_mat.sky_top_color=Color("#52677a")
	sky_mat.sky_horizon_color=Color("#b6b9aa")
	sky_mat.ground_bottom_color=Color("#394638")
	sky_mat.ground_horizon_color=Color("#b2bbac")
	sky.sky_material=sky_mat
	env.environment.sky=sky
	env.environment.fog_enabled=true
	env.environment.fog_light_color=Color("#9da99e")
	env.environment.fog_density=0.007
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d5dfd3")
	env.environment.ambient_light_energy=0.36
	stage.add_child(env)
	var sun:=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-32,-55,0)
	sun.light_energy=0.82
	sun.light_color=Color("#ffe6bd")
	sun.shadow_enabled=true
	stage.add_child(Terrain.landscape())
	Terrain.collision_box(stage,Vector3(0,-0.25,0),Vector3(70,0.5,70))
	for side in [-1,1]:
		Terrain.collision_box(stage,Vector3(side*34.5,2,0),Vector3(0.5,4,70))
		Terrain.collision_box(stage,Vector3(0,2,side*34.5),Vector3(70,4,0.5))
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
	build_hud()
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
	health_bar.value=battle.player.hp
	stamina_bar.value=battle.player.stamina
	battle_title.text="敌军 %d   /   部曲 %d" % [battle.living(),battle.friendly_living()]
	var commands: Dictionary={"follow":"跟随","hold":"坚守","charge":"冲锋"}
	order_label.text="军令  ·  "+str(commands.get(battle.order,"跟随"))+"     "+("骑乘" if rider.mounted else "步战")
	label.text="W/S 行进   A/D 转向   E 骑乘   F 攻击   Q 格挡\n1 跟随   2 坚守   3 冲锋   Esc 撤退"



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
	for i in range(76):
		var x:=rng.randf_range(-97,97)
		var z:=rng.randf_range(-97,97)
		if maxf(absf(x),absf(z))<39 or absf(x-2.4*sin(z*0.065))<5:
			continue
		var tree:=template.duplicate() as Node3D
		stage.add_child(tree)
		tree.position=Vector3(x,Terrain.battlefield_height(x,z),z)
		tree.rotation.y=rng.randf_range(0,TAU)
		tree.scale=Vector3.ONE*rng.randf_range(0.65,1.5)
	template.free()

func hud_panel(at: Vector2) -> VBoxContainer:
	var panel:=PanelContainer.new()
	overlay.add_child(panel)
	panel.position=at
	var box:=StyleBoxFlat.new()
	box.bg_color=Color(0.055,0.075,0.065,0.86)
	box.border_color=Color("#a08b61")
	box.set_border_width_all(1)
	box.content_margin_left=16
	box.content_margin_right=16
	box.content_margin_top=11
	box.content_margin_bottom=11
	panel.add_theme_stylebox_override("panel",box)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var v:=VBoxContainer.new()
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	return v

func hud_label(parent: Node, value: String, px: int, color: Color) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",px)
	parent.add_child(l)
	return l

func meter(parent: Node,color: Color) -> ProgressBar:
	var bar:=ProgressBar.new()
	bar.custom_minimum_size=Vector2(220,8)
	bar.show_percentage=false
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("#282c28")
	var fill:=StyleBoxFlat.new()
	fill.bg_color=color
	bar.add_theme_stylebox_override("background",bg)
	bar.add_theme_stylebox_override("fill",fill)
	parent.add_child(bar)
	return bar

func build_hud():
	var v:=hud_panel(Vector2(22,22))
	hud_label(v,"龍纛  /  建炎元年",16,Color("#d7c298"))
	battle_title=hud_label(v,"",23,Color("#f1e7cc"))
	order_label=hud_label(v,"",15,Color("#c5b99d"))
	var info:=hud_panel(Vector2(22, maxf(20.0,get_viewport().get_visible_rect().size.y-160.0)))
	hud_label(info,"气血",13,Color("#d1c3a9"))
	health_bar=meter(info,Color("#a24939"))
	hud_label(info,"气力",13,Color("#d1c3a9"))
	stamina_bar=meter(info,Color("#b19a62"))
	label=hud_label(info,"",13,Color("#e4dac5"))
