extends Control
const World = preload("res://core/campaign.gd")
const Atlas = preload("res://ui/atlas.gd")
var world = World.new()
var selected: String = "yingtian"
var atlas: Control
var summary: Label
var town: Label
var journal: Label
var status: Label
var actions: Dictionary = {}
const GOLD = Color("#d6c396")
const PAPER = Color("#e6dfcc")

func label(parent: Node, message: String, size_px: int = 16, color: Color = PAPER) -> Label:
	var node := Label.new()
	node.text = message
	node.add_theme_font_size_override("font_size",size_px)
	node.add_theme_color_override("font_color",color)
	parent.add_child(node)
	return node

func button(parent: Node, id: String, title: String, callback: Callable):
	var node := Button.new()
	node.text = title
	node.custom_minimum_size.y = 40
	node.pressed.connect(callback)
	parent.add_child(node)
	actions[id] = node

func panel(parent: Node, width: int) -> VBoxContainer:
	var outer := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#192522")
	style.border_color = Color("#665e48")
	style.set_border_width_all(1)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	outer.add_theme_stylebox_override("panel",style)
	outer.custom_minimum_size.x = width
	parent.add_child(outer)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation",10)
	outer.add_child(inner)
	return inner

func _ready():
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,22)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation",14)
	margin.add_child(root)
	var title := HBoxContainer.new()
	root.add_child(title)
	label(title,"龍纛   LONGDAO",32,GOLD)
	label(title,"建炎元年  ·  1127  /  战役系统预览",16)
	summary = label(root,"",18,GOLD)
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation",14)
	root.add_child(main)
	var left := panel(main,220)
	label(left,"城镇与行军",22,GOLD)
	var picker := OptionButton.new()
	left.add_child(picker)
	var ids: Array = world.TOWNS.keys()
	for id in ids:
		picker.add_item(world.TOWNS[id]["name"])
	picker.item_selected.connect(func(i): select_town(ids[i]))
	town = label(left,"",16)
	town.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(left,"travel","前往选定城镇",func(): run_action(world.travel(selected),"无法行军"))
	button(left,"buy","购粮  ×10",func(): run_action(world.buy_food(),"钱粮不足或遭遇敌军"))
	button(left,"sell","出售军粮  ×10",func(): run_action(world.sell_food(),"无法出售"))
	button(left,"recruit","招募乡勇  · 20钱",func(): run_action(world.recruit(),"无法招募"))
	button(left,"work","城镇委托  · +12钱",func(): run_action(world.work(),"须先处理遭遇"))
	button(left,"rest","客栈休整  · 8钱",func(): run_action(world.rest(),"无法休整"))
	atlas = Atlas.new()
	atlas.world = world
	atlas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atlas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(atlas)
	atlas.town_selected.connect(select_town)
	var right := panel(main,245)
	label(right,"军情与纪事",22,GOLD)
	button(right,"fight","交战  · 自动结算",func(): run_action(world.resolve_encounter(true),"当前无敌军"))
	button(right,"flee","避战脱身",func(): run_action(world.resolve_encounter(false),"当前无敌军"))
	journal = label(right,"",14)
	journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var footer := HBoxContainer.new()
	root.add_child(footer)
	button(footer,"save","保存战役",func(): run_action(world.save_game(),"保存失败"))
	button(footer,"load","读取战役",func(): 
		var ok: bool = world.load_game()
		if ok:
			selected = world.location
		run_action(ok,"没有有效存档")
	)
	status = label(footer,"",14)
	label(root,"开发构建 0.4.0  |  城镇归属、地形、数值为测试示意；战斗目前仅自动结算。",12,Color("#a6aa98"))
	refresh()
	print("LONGDAO_NATIVE_READY")

func select_town(id: String):
	selected = id
	refresh()

func run_action(ok: bool, failure: String):
	status.text = "已执行" if ok else failure
	refresh()

func refresh():
	var t: Dictionary = world.TOWNS[selected]
	summary.text = "第 %d 日     驻地 %s     钱 %d     粮 %d     部曲 %d     士气 %d     声望 %d" % [world.day+1,world.TOWNS[world.location]["name"],world.gold,world.food,world.troops,world.morale,world.renown]
	town.text = "%s  ·  %s\n购粮 %d钱 / 十份\n路线 %d 段" % [t["name"],t["region"],t["price"]*2,world.route_to(selected).size()]
	var blocked: bool = world.encounter >= 0
	for id in ["travel","buy","sell","recruit","work","rest"]:
		actions[id].disabled = blocked or (id == "travel" and selected == world.location)
	actions["fight"].disabled = not blocked
	actions["flee"].disabled = not blocked
	journal.text = ("遭遇敌军 · %d人\n\n" % world.raiders[world.encounter]["strength"] if blocked else "") + "\n\n".join(world.journal.slice(0,7))
	atlas.selected = selected
	atlas.queue_redraw()
