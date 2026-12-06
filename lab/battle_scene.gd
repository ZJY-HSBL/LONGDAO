extends Node3D
signal finished(outcome: String)
signal abandoned
signal initialized
signal failed(reason: String)
const Rider=preload("res://rider.gd")
const Equip=preload("res://equipment.gd")
const Battle=preload("res://skirmish.gd")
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

func block(at: Vector3, size: Vector3, color: Color):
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
	mesh.material_override=mat
	body.add_child(mesh)

func boot():
	stage=Node3D.new()
	add_child(stage)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#98aba5")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d5dfd3")
	env.environment.ambient_light_energy=0.8
	stage.add_child(env)
	var sun:=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-45,-35,0)
	sun.light_energy=1.5
	sun.shadow_enabled=true
	block(Vector3(0,-0.25,0),Vector3(40,0.5,40),Color("#667455"))
	for side in [-1,1]:
		block(Vector3(side*19.5,0.65,0),Vector3(0.5,1.3,40),Color("#827461"))
		block(Vector3(0,0.65,side*19.5),Vector3(39,1.3,0.5),Color("#827461"))
	var human:=Equip.load_model("res://assets/CesiumMan.glb")
	var horse:=Equip.load_model("res://assets/Horse.glb")
	if human==null or horse==null:
		failed.emit("Asset initialization failed")
		return
	stage.add_child(human)
	stage.add_child(horse)
	player_sword=Equip.attach(human,"res://assets/Sword.glb",true)
	player_shield=Equip.attach(human,"res://assets/Shield_Round.glb",false)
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
		var model:=Equip.load_model("res://assets/CesiumMan.glb")
		if model==null:
			failed.emit("Asset initialization failed")
			return
		stage.add_child(model)
		model.position=e["position"]
		if str(e["id"]).begins_with("ally"):
			var marker:=Label3D.new()
			marker.text="ALLY"
			marker.modulate=Color("#a4e4b5")
			marker.position.y=2.1
			marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			model.add_child(marker)
		var sword:=Equip.attach(model,"res://assets/Sword.glb",true)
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
	var units: Array=battle.enemies+battle.allies
	for i in range(models.size()):
		var e: Dictionary=units[i]
		var model: Node3D=models[i]
		model.global_position=e["position"]
		model.rotation.y=e["heading"]
		model.visible=e["state"].hp>0.0
		var weapon:=swords[i].get_child(0) as Node3D
		weapon.rotation.z=e["state"].angle_at(e["state"].elapsed) if e["state"].phase()=="active" else 0.0
	var item:=player_sword.get_child(0) as Node3D
	item.rotation.z=battle.player.angle_at(battle.player.elapsed) if battle.player.phase()=="active" else 0.0
	label.text="LONGDAO / SKIRMISH LAB — TEST ASSETS\nW/S move · A/D turn · E mount · F/LMB attack · Q guard | 1 Follow / 2 Hold / 3 Charge\nHP %d | Stamina %d | Enemies %d | %s | %s\n%s | Allies %d | %s" % [battle.player.hp,battle.player.stamina,battle.living(),"mounted" if rider.mounted else "foot",battle.result,battle.last_event,battle.friendly_living(),battle.order]

