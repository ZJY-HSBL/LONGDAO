extends RefCounted
static var materials: Dictionary = {}

static func texture(path: String) -> ImageTexture:
	var file := "res://assets/"+path+".jpg"
	if not FileAccess.file_exists(file):
		file += ".bin"
	var img:=Image.new()
	var bytes:=FileAccess.get_file_as_bytes(file)
	if bytes.is_empty() or img.load_jpg_from_buffer(bytes)!=OK:
		push_error("Missing PBR texture "+file)
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func material(asset: String, meters: float) -> StandardMaterial3D:
	if materials.has(asset):
		return materials[asset]
	var m:=StandardMaterial3D.new()
	m.albedo_texture=texture(asset+"_diff")
	m.normal_texture=texture(asset+"_nor_gl")
	m.roughness_texture=texture(asset+"_rough")
	m.normal_enabled=m.normal_texture!=null
	m.normal_scale=0.65
	m.roughness=0.95
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE/meters
	materials[asset]=m
	return m

static func bounds(node: Node3D, accumulated: Transform3D=Transform3D.IDENTITY) -> AABB:
	var t:=accumulated*node.transform
	var found:=false
	var result:=AABB()
	if node is MeshInstance3D and node.mesh!=null:
		result=t*node.get_aabb()
		found=true
	for child in node.get_children():
		if child is Node3D:
			var a:=bounds(child,t)
			if a.size.length_squared()>0.0000001:
				result=result.merge(a) if found else a
				found=true
	return result

static func fit(model: Node3D, height: float, longest: bool=false, centered: bool=false) -> Node3D:
	var a:=bounds(model)
	var size: float=maxf(a.size.x,maxf(a.size.y,a.size.z)) if longest else a.size.y
	if size<0.00001:
		push_error("Cannot normalize model with empty bounds")
		return model
	var ratio:=height/size
	var pivot:=a.get_center()
	if not centered:
		pivot.y=a.position.y
	var wrapper:=Node3D.new()
	wrapper.add_child(model)
	model.transform=Transform3D(Basis.from_scale(Vector3.ONE*ratio),-pivot*ratio)*model.transform
	return wrapper

static func tint(node: Node, color: Color):
	if node is MeshInstance3D and node.mesh!=null:
		for i in range(node.mesh.get_surface_count()):
			var src: Material=node.get_active_material(i)
			if src is StandardMaterial3D:
				var mat:=src.duplicate() as StandardMaterial3D
				mat.albedo_color=mat.albedo_color.lerp(color,0.38)
				node.set_surface_override_material(i,mat)
	for child in node.get_children():
		tint(child,color)
