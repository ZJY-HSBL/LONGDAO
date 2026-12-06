extends Control
signal town_selected(id: String)
var world
var selected: String = ""
const INK = Color("#182a29")
const GOLD = Color("#cbb688")
const PAPER = Color("#e4dcc5")

func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(480,400)

func point(id: String) -> Vector2:
	var xy: Vector2 = world.TOWNS[id]["xy"]
	return Vector2(24,28)+xy*(size-Vector2(48,56))

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	if world == null:
		return
	var font := ThemeDB.fallback_font
	# Decorative relief lines and river strokes; not cartographic data.
	for i in range(12):
		var line := PackedVector2Array()
		for j in range(37):
			var x: float = float(j)*size.x/36.0
			var y: float = size.y*(0.10+i*0.073)+sin(j*0.22+i*0.6)*18.0+sin(j*0.52+i)*6.0
			line.append(Vector2(x,y))
		draw_polyline(line,Color(0.55,0.65,0.52,0.11),1.0,true)
	var river := PackedVector2Array()
	for i in range(40):
		var x: float = i*size.x/39.0
		river.append(Vector2(x,size.y*(0.60+0.052*sin(i*0.35))))
	draw_polyline(river,Color("#426866"),7.0,true)
	draw_polyline(river,Color("#6d908a"),1.0,true)
	for edge in world.ROADS:
		draw_dashed_line(point(edge[0]),point(edge[1]),Color("#827a60"),1.4,5.0,true)
	for id in world.TOWNS:
		var p := point(id)
		var region: String = world.TOWNS[id]["region"]
		var color: Color = Color("#bda575") if region == "宋" else Color("#a16352") if region == "金" else Color("#929b90")
		if id == selected:
			draw_circle(p,15,Color(0.8,0.7,0.4,0.19))
			draw_arc(p,15,0,TAU,32,GOLD,1.8,true)
		draw_circle(p,7,color)
		draw_circle(p,3,INK)
		draw_string(font,p+Vector2(11,-6),world.TOWNS[id]["name"],HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)
	for party in world.raiders:
		var p := point(party["at"])+Vector2(-11,13)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-6),p+Vector2(6,5),p+Vector2(-6,5)]),Color("#b96850"))
	var player := point(world.location)
	draw_arc(player,20,0,TAU,40,Color("#dcd0a4"),2.5,true)
	draw_string(font,Vector2(16,size.y-16),"○ 部曲位置  △ 流寇  ··· 道路（示意）",HORIZONTAL_ALIGNMENT_LEFT,-1,13,GOLD)

func _gui_input(event):
	if world == null or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var best: String = ""
	var distance: float = 30.0
	for id in world.TOWNS:
		var d: float = event.position.distance_to(point(id))
		if d < distance:
			best = id
			distance = d
	if best != "":
		town_selected.emit(best)
		accept_event()
