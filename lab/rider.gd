extends CharacterBody3D
# Inspection controller, not production animation or combat code.
var mounted: bool = false
var heading: float = 0.0
var speed: float = 0.0
var human: Node3D
var horse: Node3D
var human_anim: AnimationPlayer
var horse_anim: AnimationPlayer
var active_human: String = ""
var attack_animation_lock: bool=false
var active_horse: String = ""
var camera: Camera3D
var pitch: float = 0.40
var automated: bool = false
var horse_position := Vector3(2.5,0,0)

func animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := animation_player(child)
		if found != null:
			return found
	return null

func init_assets(h: Node3D, m: Node3D, cam: Camera3D):
	human = h
	horse = m
	camera = cam
	human_anim = animation_player(human)
	horse_anim = animation_player(horse)
	horse.position = horse_position
	update_visuals()

func toggle_mount() -> bool:
	if mounted:
		horse_position = global_position + Vector3(1.3,0,0).rotated(Vector3.UP,heading)
		mounted = false
		speed = 0.0
		update_visuals()
		return true
	if global_position.distance_to(horse_position) > 3.0:
		return false
	mounted = true
	speed = 0.0
	update_visuals()
	return true

func choose_clip(player: AnimationPlayer, moving: bool, fast: bool) -> String:
	if player == null:
		return ""
	var choices: PackedStringArray = player.get_animation_list()
	var keywords: Array = ["run","gallop","trot","walk"] if fast else (["walk","trot","run"] if moving else ["idle","stand"])
	for word in keywords:
		for clip in choices:
			if word in clip.to_lower():
				return clip
	if moving:
		for clip in choices:
			if clip != "RESET":
				return clip
	return ""

func set_clip(player: AnimationPlayer, desired: String, previous: String) -> String:
	if player == null or desired == previous:
		return previous
	if desired == "":
		player.stop()
	else:
		var anim := player.get_animation(desired)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
		player.play(desired,0.15)
	return desired

func update_visuals():
	if human == null:
		return
	human.global_position = global_position + Vector3(0,1.25 if mounted else 0,0)
	human.rotation.y = heading
	if mounted:
		horse.global_position = global_position
		horse.rotation.y = heading
	else:
		horse.global_position = horse_position
	var moving: bool = absf(speed) > 0.12
	if not attack_animation_lock:
		active_human = set_clip(human_anim,choose_clip(human_anim,moving and not mounted,false),active_human)
	active_horse = set_clip(horse_anim,choose_clip(horse_anim,moving and mounted,absf(speed)>5.0 and mounted),active_horse)
	var target := global_position + Vector3(0,2.0 if mounted else 1.35,0)
	var offset := Vector3(0, sin(pitch)*6.5,cos(pitch)*6.5).rotated(Vector3.UP,heading)
	# Raycast against static terrain/obstacle layer, avoiding the player collider.
	var query := PhysicsRayQueryParameters3D.create(target,target+offset,1,[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	camera.global_position = hit["position"] - offset.normalized()*0.2 if not hit.is_empty() else target+offset
	camera.look_at(target)

func tick(delta: float, forward: float, turn: float, sprint: bool):
	heading -= turn * delta * (1.3 if mounted else 2.0)
	var max_speed: float = (8.0 if sprint else 5.0) if mounted else (4.2 if sprint else 2.5)
	var target_speed: float = forward*max_speed if forward>=0 else forward*max_speed*0.4
	speed = move_toward(speed,target_speed,delta*(4.0 if mounted else 12.0))
	var dir := Vector3(0,0,-1).rotated(Vector3.UP,heading)
	velocity.x = dir.x*speed
	velocity.z = dir.z*speed
	velocity.y = -0.5 if is_on_floor() else velocity.y-9.8*delta
	move_and_slide()
	update_visuals()

func _physics_process(delta: float):
	if automated:
		return
	var f := float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	var t := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	tick(delta,f,t,Input.is_physical_key_pressed(KEY_SHIFT))

func _unhandled_input(event: InputEvent):
	if automated:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		toggle_mount()
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		heading -= event.relative.x*0.004
		pitch = clampf(pitch+event.relative.y*0.003,0.15,0.7)
