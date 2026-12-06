extends RefCounted
const Visual=preload("res://visuals.gd")

# The combat simulation remains planar; hills surround its playable area.
static func battlefield_height(x: float,z: float) -> float:
	var r:=maxf(absf(x),absf(z))
	var blend:=smoothstep(35.0,66.0,r)
	var ridge:=8.0+5.0*sin(x*0.065+z*0.032)+4.0*cos(z*0.084-x*0.026)+2.2*sin(x*0.18+z*0.15)
	return blend*maxf(0.5,ridge)

static func surface(half: float, cells: int, height_fn: Callable, tint_fn: Callable) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float=2.0*half/cells
	for iz in range(cells):
		for ix in range(cells):
			var x: float=-half+ix*step
			var z: float=-half+iz*step
			for q in [Vector2(x,z),Vector2(x+step,z),Vector2(x,z+step),Vector2(x+step,z),Vector2(x+step,z+step),Vector2(x,z+step)]:
				var h: float=height_fn.call(q.x,q.y)
				var n:=Vector3(float(height_fn.call(q.x-step,q.y))-float(height_fn.call(q.x+step,q.y)),2.0*step,float(height_fn.call(q.x,q.y-step))-float(height_fn.call(q.x,q.y+step))).normalized()
				st.set_normal(n)
				st.set_uv(q)
				st.set_color(tint_fn.call(q.x,q.y,h))
				st.add_vertex(Vector3(q.x,h,q.y))
	st.index()
	st.generate_tangents()
	return st.commit()

static func battle_tint(_x: float,_z: float,_h: float) -> Color:
	return Color.WHITE

static func landscape() -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=surface(108.0,100,battlefield_height,battle_tint)
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_rough : filter_linear_mipmap, repeat_enable;
void fragment() {
    float road = abs(UV.x - 2.4*sin(UV.y*0.065));
    float patch = sin(UV.x*0.23+sin(UV.y*0.17))*sin(UV.y*0.19);
    float mask = smoothstep(2.0, 5.0, road + patch*1.4);
    vec2 tile = UV / 3.1;
    vec3 d = texture(dirt,tile).rgb * vec3(0.74,0.69,0.59);
    vec3 g = texture(grass,tile*0.81).rgb * vec3(0.55,0.61,0.43);
    float broad = 0.84 + 0.16*sin(UV.x*0.085)*cos(UV.y*0.067);
    ALBEDO = mix(d,g,mask)*broad;
    NORMAL_MAP = mix(texture(dirt_normal,tile).rgb,texture(grass_normal,tile*0.81).rgb,mask);
    NORMAL_MAP_DEPTH = 0.65;
    ROUGHNESS = mix(texture(dirt_rough,tile).r,texture(grass_rough,tile*0.81).r,mask);
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	for entry in [["dirt","park_dirt_diff"],["grass","withered_grass_diff"],["dirt_normal","park_dirt_nor_gl"],["grass_normal","withered_grass_nor_gl"],["dirt_rough","park_dirt_rough"],["grass_rough","withered_grass_rough"]]:
		mat.set_shader_parameter(entry[0],Visual.texture(entry[1]))
	mesh.material_override=mat
	return mesh

static func collision_box(parent: Node3D, at: Vector3, size: Vector3):
	var body:=StaticBody3D.new()
	parent.add_child(body)
	body.position=at
	var shape:=BoxShape3D.new()
	shape.size=size
	var col:=CollisionShape3D.new()
	col.shape=shape
	body.add_child(col)
