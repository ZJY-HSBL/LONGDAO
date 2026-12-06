import pathlib, shutil, re
root=pathlib.Path(__file__).resolve().parent.parent
dest=root/"preview-build"
if dest.exists():
    shutil.rmtree(dest)
dest.mkdir()
for name in ["battle_scene.gd","rider.gd","equipment.gd","combat.gd","skirmish.gd","campaign_bridge.gd","visuals.gd","terrain.gd","world_atlas.gd"]:
    shutil.copyfile(root/"lab"/name,dest/name)
shutil.copyfile(root/"native/core/campaign.gd",dest/"campaign_base.gd")
shutil.copyfile(root/"native/ui/atlas.gd",dest/"atlas.gd")
shutil.copyfile(root/"native/export_presets.cfg",dest/"export_presets.cfg")
assets=dest/"assets"
assets.mkdir()
for name in ["Horse","Sword","Shield_Round","KnightCharacter","CommonTree_1"]:
    shutil.copyfile(root/"lab/assets"/(name+".glb"),assets/(name+".bin"))
for material in ("park_dirt","rock_wall_02","brown_planks_07","withered_grass"):
    for channel in ("diff","nor_gl","rough"):
        p=root/"lab/assets"/f"{material}_{channel}.jpg"
        assert p.is_file() and p.stat().st_size>0, str(p)
        shutil.copyfile(p,assets/(p.name+".bin"))
shutil.copyfile(root/"assets/logo.svg",assets/"logo.svg")
# Raw GLB payloads are explicitly included in the export; use FileAccess so PCK-backed
# assets are read without relying on the editor's GLB import remapping.
p=dest/"equipment.gd"
s=p.read_text()
assert 'doc.append_from_file(ProjectSettings.globalize_path(path),state)' in s
p.write_text(s.replace('doc.append_from_file(ProjectSettings.globalize_path(path),state)','doc.append_from_buffer(FileAccess.get_file_as_bytes(path.replace(".glb",".bin")),"",state)'))
p=dest/"export_presets.cfg"
s=p.read_text().replace('include_filter=""','include_filter="assets/*.bin"')
p.write_text(s)
s=(root/"lab/campaign_loop.gd").read_text()
assert s.startswith("extends SceneTree\n")
s=s.replace("extends SceneTree","extends Node",1).replace("func _initialize():","func _ready():",1)
s=s.replace("root.add_child(","add_child(").replace("await process_frame","await get_tree().process_frame").replace("await physics_frame","await get_tree().physics_frame").replace("root.get_texture()","get_viewport().get_texture()")
s=re.sub(r"(?<![\w.])quit\(", "get_tree().quit(",s)
s=s.replace('const SAVE="user://longdao_lab_campaign.json"','var SAVE: String="user://longdao_preview_campaign.json"')
s=s.replace('testing="--test" in OS.get_cmdline_user_args()','testing="--test" in OS.get_cmdline_user_args()\n\tif testing:\n\t\tSAVE="user://longdao_preview_ci_test.json"')
s=s.replace('refresh()\n\tif testing:', 'refresh()\n\tprint("LONGDAO_PREVIEW_READY")\n\tif testing:',1)
s=s.replace('res://out/campaign_return.png','"+OS.get_environment("LONGDAO_CAPTURE_DIR")+"/campaign_return.png') if False else s
s=s.replace('img.save_png("res://out/campaign_return.png")','img.save_png(OS.get_environment("LONGDAO_CAPTURE_DIR").path_join("campaign_return.png"))')
s=s.replace('var id: String=bridge.encounter_id\n\tif not arena.rider.toggle_mount():','var id: String=bridge.encounter_id\n\tif "--capture" in OS.get_cmdline_user_args():\n\t\tawait get_tree().process_frame\n\t\tawait RenderingServer.frame_post_draw\n\t\tvar shot:=get_viewport().get_texture().get_image()\n\t\tif shot==null or shot.is_empty() or shot.save_png(OS.get_environment("LONGDAO_CAPTURE_DIR").path_join("battle.png"))!=OK:\n\t\t\tget_tree().quit(1)\n\t\t\treturn\n\tif not arena.rider.toggle_mount():')
s=s.replace('CAMPAIGN LAB','CAMPAIGN PREVIEW').replace('战役与三维战场联动实验（非正式游戏美术）','战役与三维战场技术预览 · 测试美术')
(dest/"main.gd").write_text(s)
(dest/"main.tscn").write_text('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://main.gd" id="1"]\n\n[node name="Longdao" type="Node"]\nscript=ExtResource("1")\n')
(dest/"project.godot").write_text('''config_version=5
[application]
config/name="LONGDAO - 1127 Preview"
config/version="0.7.0"
config/icon="res://assets/logo.svg"
run/main_scene="res://main.tscn"
config/features=PackedStringArray("4.4", "GL Compatibility")
[display]
window/size/viewport_width=1280
window/size/viewport_height=800
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
''')
print("PREVIEW_STAGE_OK")
