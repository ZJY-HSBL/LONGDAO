extends SubViewportContainer
signal town_selected(id: String)
const Terrain=preload("res://terrain.gd")
var world
var selected: String=""
var view: SubViewport
var scene: Node3D
var camera: Camera3D
var markers: Dictionary={}
var threats: Node3D
var route_layer: Node3D
var focus_marker: MeshInstance3D
var angle: float=0.0
var zoom: float=74.0
var focus:=Vector3.ZERO

func height_at(x: float,z: float) -> float:
	var west:=exp(-pow((x+28.0)/20.0,2.0))
	var ridge:=0.6+0.4*sin(z*0.28+x*0.11)
	var northern:=exp(-pow((z+29.0)/16.0,2.0))
	return 0.45+west*(2.8+6.0*ridge)+northern*(1.5+1.8*sin(x*0.24+z*0.07))+0.65*sin(x*0.17)*cos(z*0.20)

func land_color(x: float,z: float,h: float) -> Color:
	var low:=Color("#617354").lerp(Color("#8e9164"),0.5+0.5*sin(x*0.18+z*0.13))
	return low.lerp(Color("#827565"),smoothstep(2.0,8.0,h))

func point(id: String) -> Vector3:
	var p: Vector2=world.TOWNS[id]["xy"]
	var x: float=(p.x-0.5)*76.0
	var z: float=(p.y-0.5)*76.0
	return Vector3(x,height_at(x,z),z)

func solid(color: Color, unlit: bool=false) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=1.0
	if unlit:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _ready():
	stretch=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	custom_minimum_size=Vector2(420,400)
	view=SubViewport.new()
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	scene=Node3D.new()
	view.add_child(scene)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#28372e")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#bfc5ab")
	env.environment.ambient_light_energy=0.65
	scene.add_child(env)
	var sun:=DirectionalLight3D.new()
	scene.add_child(sun)
	sun.rotation_degrees=Vector3(-55,-35,0)
	sun.light_energy=0.85
	sun.shadow_enabled=true
	var land:=MeshInstance3D.new()
	land.mesh=Terrain.surface(49.0,100,height_at,land_color)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1.0
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	land.material_override=mat
	scene.add_child(land)
	# Schematic river strokes, not reconstructed historic river courses.
	for river in [0,1]:
		var pts: Array[Vector3]=[]
		for i in range(51):
			var x: float=-48.0+i*1.92
			var z: float=(-15.0 if river==0 else 16.0)+4.0*sin(x*0.09+river)+1.8*cos(x*0.23)
			pts.append(Vector3(x,0,z))
		ribbon(scene,pts,1.25 if river==0 else 1.65,Color("#435f64"),0.09)
	for road in world.ROADS:
		ribbon(scene,[point(road[0]),point(road[1])],0.26,Color("#b1a181"),0.14)
	route_layer=Node3D.new()
	scene.add_child(route_layer)
	for id in world.TOWNS:
		var town:=Node3D.new()
		scene.add_child(town)
		town.position=point(id)
		var region: String=world.TOWNS[id]["region"]
		var color:=Color("#b4a16b") if region=="宋" else Color("#965747") if region=="金" else Color("#9c9c83")
		# Miniature settlement symbols, not full architectural assets.
		for part in [Vector3(1.8,0.9,1.4),Vector3(0.65,1.55,0.65)]:
			var node:=MeshInstance3D.new()
			var box:=BoxMesh.new()
			box.size=part
			node.mesh=box
			node.position.y=part.y*0.5
			node.material_override=solid(color)
			town.add_child(node)
		var label:=Label3D.new()
		label.text=world.TOWNS[id]["name"]
		label.position.y=2.0
		label.font_size=36
		label.pixel_size=0.045
		label.outline_size=8
		label.modulate=Color("#fff3d7")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test=true
		town.add_child(label)
		markers[id]=town
	threats=Node3D.new()
	scene.add_child(threats)
	focus_marker=MeshInstance3D.new()
	var ring:=TorusMesh.new()
	ring.inner_radius=1.12
	ring.outer_radius=1.47
	focus_marker.mesh=ring
	focus_marker.material_override=solid(Color("#f7d28c"),true)
	scene.add_child(focus_marker)
	camera=Camera3D.new()
	scene.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.current=true
	update_camera()
	refresh_map()
	print("WORLD_ATLAS_READY")

func ribbon(parent: Node3D, pts: Array, width: float,color: Color, offset: float):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(pts.size()-1):
		var a: Vector3=pts[i]
		var b: Vector3=pts[i+1]
		var side:=Vector3(b.z-a.z,0,a.x-b.x).normalized()*width
		var segments:=maxi(1,ceili(a.distance_to(b)/1.0))
		for j in range(segments):
			var p:=a.lerp(b,float(j)/segments)
			var q:=a.lerp(b,float(j+1)/segments)
			for v in [p-side,p+side,q-side,p+side,q+side,q-side]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(v.x,height_at(v.x,v.z)+offset,v.z))
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	var m:=solid(color)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=m
	parent.add_child(node)

func update_camera():
	camera.size=zoom
	camera.position=focus+Vector3(0,76,55).rotated(Vector3.UP,angle)
	camera.look_at(focus)

func refresh_map():
	if camera==null or world==null:
		return
	focus_marker.position=point(world.location)+Vector3(0,0.22,0)
	for child in threats.get_children():
		threats.remove_child(child)
		child.queue_free()
	for party in world.raiders:
		var pin:=Label3D.new()
		pin.text="▲ %d"%party["strength"]
		pin.font_size=27
		pin.pixel_size=0.040
		pin.outline_size=7
		pin.modulate=Color("#e9a185")
		pin.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		pin.no_depth_test=true
		threats.add_child(pin)
		pin.position=point(party["at"])+Vector3(-1.5,1.2,1.5)
	for child in route_layer.get_children():
		route_layer.remove_child(child)
		child.queue_free()
	if world.TOWNS.has(selected):
		var points: Array[Vector3]=[point(world.location)]
		for id in world.route_to(selected):
			points.append(point(id))
		if points.size()>1:
			ribbon(route_layer,points,0.45,Color("#eed297"),0.22)

func choose(id: String):
	if not markers.has(id):
		return
	selected=id
	refresh_map()
	town_selected.emit(id)

func _gui_input(event):
	if camera==null:
		return
	if event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_RIGHT)!=0:
		angle-=event.relative.x*0.007
		update_camera()
		accept_event()
	elif event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_MIDDLE)!=0:
		focus+=Vector3(-event.relative.x,0,-event.relative.y).rotated(Vector3.UP,angle)*zoom/maxf(size.y,1)
		focus.x=clampf(focus.x,-35,35)
		focus.z=clampf(focus.z,-35,35)
		update_camera()
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP or event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			zoom=clampf(zoom+(6.0 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -6.0),30.0,100.0)
			update_camera()
			accept_event()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			var best: String=""
			var distance: float=38.0
			for id in markers:
				var screen:=camera.unproject_position(point(id)+Vector3(0,1.4,0))
				var d:=screen.distance_to(event.position)
				if d<distance:
					best=id
					distance=d
			if best!="":
				choose(best)
				accept_event()
