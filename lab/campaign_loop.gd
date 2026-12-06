extends SceneTree
const World=preload("res://campaign_base.gd")
const Bridge=preload("res://campaign_bridge.gd")
const Arena=preload("res://battle_scene.gd")
const Atlas=preload("res://world_atlas.gd")
var atlas
const SAVE="user://longdao_lab_campaign.json"
var world=World.new()
var bridge=Bridge.new(world)
var arena
var shell: Control
var stats: Label
var diary: Label
var notice: Label
var town_picker: OptionButton
var towns: Array=[]
var controls: Dictionary={}
var testing: bool=false
var transition: bool=false

func _initialize():
	call_deferred("boot")

func add_label(parent: Node, value: String, font_size: int=16) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	parent.add_child(l)
	return l

func add_button(parent: Node, id: String, value: String, action: Callable):
	var b:=Button.new()
	b.text=value
	b.custom_minimum_size.y=42
	b.pressed.connect(action)
	parent.add_child(b)
	controls[id]=b

func boot():
	testing="--test" in OS.get_cmdline_user_args()
	shell=Control.new()
	shell.theme=campaign_theme()
	root.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background:=ColorRect.new()
	background.color=Color("#111b17")
	shell.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin:=MarginContainer.new()
	shell.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","left","right","bottom"]:
		margin.add_theme_constant_override("margin_"+side,24)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	margin.add_child(column)
	var heading:=add_label(column,"龍纛   /   LONGDAO",32)
	heading.add_theme_color_override("font_color",Color("#d9c092"))
	add_label(column,"建炎元年  /  1127    ·    山河未定",15)
	stats=add_label(column,"",18)
	var body:=HBoxContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",20)
	column.add_child(body)
	var actions:=VBoxContainer.new()
	actions.custom_minimum_size.x=205
	body.add_child(actions)
	add_label(actions,"行营 · 城镇",20)
	town_picker=OptionButton.new()
	actions.add_child(town_picker)
	towns=world.TOWNS.keys()
	for id in towns:
		town_picker.add_item(world.TOWNS[id]["name"])
	add_button(actions,"travel","行军",func(): action(world.travel(towns[town_picker.selected])))
	add_button(actions,"recruit","招募乡勇",func(): action(world.recruit()))
	add_button(actions,"buy","购买军粮",func(): action(world.buy_food()))
	add_button(actions,"sell","出售军粮",func(): action(world.sell_food()))
	add_button(actions,"rest","客栈休整",func(): action(world.rest()))
	add_button(actions,"work","城镇委托",func(): action(world.work()))
	add_button(actions,"fight","亲临战阵",enter_battle)
	add_button(actions,"avoid","避战",func(): action(world.resolve_encounter(false)))
	add_button(actions,"save","保存战役",save_world)
	add_button(actions,"load","读取战役",load_world)
	atlas=Atlas.new()
	atlas.world=world
	atlas.selected=world.location
	atlas.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	atlas.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(atlas)
	atlas.town_selected.connect(func(id): town_picker.select(towns.find(id)); atlas.selected=id; atlas.refresh_map())
	town_picker.item_selected.connect(func(i): atlas.selected=towns[i]; atlas.refresh_map())
	diary=add_label(body,"",15)
	diary.custom_minimum_size.x=185
	diary.size_flags_horizontal=Control.SIZE_FILL
	diary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_label(column,"地图：左键城镇 · 右键旋转 · 中键平移 · 滚轮缩放    |    金环：驻地    赤标：敌军",14)
	notice=add_label(column,"",16)
	refresh()
	if testing:
		await integration_test()

func campaign_theme() -> Theme:
	var t:=Theme.new()
	t.default_font_size=16
	t.set_color("font_color","Label",Color("#e1d6bf"))
	for type in ["Button","OptionButton"]:
		for state in ["normal","hover","pressed","disabled"]:
			var box:=StyleBoxFlat.new()
			box.bg_color=Color("#23322a") if state=="normal" else Color("#3d4b37") if state=="hover" else Color("#66583b") if state=="pressed" else Color("#202721")
			box.border_color=Color("#806e4e") if state!="disabled" else Color("#46483d")
			box.set_border_width_all(1)
			box.content_margin_left=12
			box.content_margin_right=12
			box.content_margin_top=7
			box.content_margin_bottom=7
			t.set_stylebox(state,type,box)
		t.set_color("font_color",type,Color("#e5d6b5"))
		t.set_color("font_disabled_color",type,Color("#818579"))
	return t

func action(ok: bool):
	notice.text="已执行" if ok else "当前无法执行"
	refresh()

func refresh():
	if atlas!=null:
		atlas.refresh_map()
	stats.text="第%d日 · %s | 钱 %d | 粮 %d | 部曲 %d | 士气 %d | 声望 %d" % [world.day+1,world.TOWNS[world.location]["name"],world.gold,world.food,world.troops,world.morale,world.renown]
	var encounter: bool=world.encounter>=0
	for id in ["travel","recruit","buy","sell","rest","work"]:
		controls[id].disabled=encounter
	controls["fight"].disabled=not encounter
	controls["avoid"].disabled=not encounter
	diary.text=("遭遇敌军：%d 人\n\n" % world.raiders[world.encounter]["strength"] if encounter else "")+"\n\n".join(world.journal)

func enter_battle():
	if transition or arena!=null:
		return
	var state=bridge.begin()
	if state==null:
		notice.text="当前无有效遭遇"
		return
	transition=true
	arena=Arena.new()
	arena.battle=state
	arena.automated=testing
	arena.initialized.connect(func(): transition=false)
	arena.failed.connect(func(reason): call_deferred("abort_start",reason))
	arena.finished.connect(func(_outcome): call_deferred("return_from_battle",false))
	arena.abandoned.connect(func(): call_deferred("return_from_battle",true))
	shell.hide()
	root.add_child(arena)

func abort_start(reason: String):
	bridge.cancel_unstarted(bridge.encounter_id)
	if is_instance_valid(arena):
		arena.queue_free()
	arena=null
	transition=false
	shell.show()
	notice.text=reason
	refresh()
	if testing:
		quit(1)

func return_from_battle(retreat: bool):
	if arena==null or transition:
		return
	transition=true
	var ok: bool=bridge.retreat(bridge.encounter_id) if retreat else bridge.settle(bridge.encounter_id)
	if not ok:
		transition=false
		push_error("Encounter settlement rejected")
		if testing:
			quit(1)
		return
	arena.queue_free()
	arena=null
	shell.show()
	transition=false
	notice.text="已结算并返回战役地图"
	refresh()

func save_world():
	if arena!=null or transition:
		return
	var f:=FileAccess.open(SAVE,FileAccess.WRITE)
	if f==null:
		action(false)
		return
	f.store_string(JSON.stringify(world.snapshot()))
	f.close()
	action(true)

func load_world():
	if arena!=null or transition or not FileAccess.file_exists(SAVE):
		action(false)
		return
	var f:=FileAccess.open(SAVE,FileAccess.READ)
	if f==null or f.get_length()>65536:
		action(false)
		return
	action(world.restore(JSON.parse_string(f.get_as_text())))

func integration_test():
	# Deterministic fixture creates an encounter; scene then executes its real mounted hit.
	atlas.choose("jiankang")
	if towns[town_picker.selected]!="jiankang" or atlas.markers.size()!=world.TOWNS.size():
		push_error("3D atlas selection failed")
		quit(1)
		return
	print("ATLAS_SELECTION_OK")
	world.location="bian"
	world.check_encounter()
	refresh()
	controls["fight"].pressed.emit()
	for i in range(180):
		if arena!=null and arena.ready_for_play:
			break
		await process_frame
	if arena==null or not arena.ready_for_play or shell.visible or arena.battle.enemies.size()!=5 or arena.battle.allies.size()!=5:
		push_error("Campaign battle transition failed")
		quit(1)
		return
	var id: String=bridge.encounter_id
	if not arena.rider.toggle_mount():
		quit(1)
		return
	for e in arena.battle.enemies:
		e["state"].hp=0
	arena.battle.enemies[0]["state"].hp=30
	arena.battle.enemies[0]["position"]=Vector3(0,0,-2.1)
	arena.battle.enemies[0]["delay"]=5.0
	arena.battle.allies[0]["state"].hp=0
	for i in range(60):
		await physics_frame
		arena.frame(0,0,false,i==0,false)
	if arena.battle.result!="victory" or arena.battle.player_hits!=1:
		push_error("Battle victory not reached")
		quit(1)
		return
	arena.finished.emit("victory")
	await process_frame
	await process_frame
	if arena!=null or not shell.visible or world.troops!=5 or world.gold!=145 or world.encounter!=-1 or bridge.settle(id):
		push_error("Campaign return or single settlement failed")
		quit(1)
		return
	save_world()
	world.gold=0
	load_world()
	if world.gold!=145 or world.troops!=5:
		push_error("Campaign save roundtrip failed")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("CAMPAIGN_LOOP_OK")
	if "--capture" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img==null or img.is_empty() or img.save_png("res://out/campaign_return.png")!=OK:
			quit(1)
			return
		print("CAMPAIGN_CAPTURE_OK")
	quit(0)
