extends RefCounted

# Milk, fruit and tiny fragments mixed into each serving.
const FLECKS := {
	"dates":"7e4824", "nuts":"607e27", "pine":"d18a2f",
	"gold":"b74b36", "cocoa":"502116", "emerald":"527228", "island":"d36619"
}
static var shader: Shader
static var grain: ImageTexture

static func surface(key: String, tint: Color, strength := 1.) -> ShaderMaterial:
	if not shader:
		shader = Shader.new()
		shader.code = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform vec4 fleck : source_color;
uniform float strength = 1.0;
varying vec3 point;
varying float lid;
void vertex() {
	point = VERTEX;
	lid = max(NORMAL.y, 0.0);
}
void fragment() {
	vec2 p = mix(vec2(UV.x * 0.32, point.y),point.xz,lid);
	float r = length(point.xz);
	float angle = lid * r * 19.0;
	p = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p;
	float cloud = texture(grain,p*0.19).r;
	vec2 q = p + vec2(cloud, -cloud) * 0.005;
	float fold = texture(grain,q*0.56).r;
	vec3 bits = texture(grain,q*2.35).rgb;
	float cream = smoothstep(0.55,0.93,fold*0.64+cloud*0.36);
	vec3 base = tint.rgb * (0.82+0.27*cloud+0.12*bits.g);
	base = mix(base,vec3(1.,0.93,0.79),0.21*cream);
	base = mix(base,fleck.rgb,0.73*smoothstep(0.74,0.96,bits.r));
	base = mix(base,vec3(1.,0.9,0.7),0.32*smoothstep(0.79,0.98,bits.b));
	ALBEDO = mix(vec3(1.,0.91,0.71),base * (OUTPUT_IS_SRGB ? 0.63 : 0.73),strength);
	ROUGHNESS = 0.31+bits.g*0.15;
	SPECULAR = 0.22;
}
"""
		var rng := RandomNumberGenerator.new()
		rng.seed = 621
		var bytes := PackedByteArray()
		bytes.resize(128*128*3)
		for i in bytes.size(): bytes[i] = rng.randi() % 256
		var tile := Image.create_from_data(128,128,false,Image.FORMAT_RGB8,bytes)
		tile.generate_mipmaps()
		grain = ImageTexture.create_from_image(tile)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("fleck",Color(FLECKS[key]))
	mat.set_shader_parameter("strength",strength)
	return mat

static func froth(liquid: MeshInstance3D, tint: Color) -> void:
	var radius: float = liquid.mesh.top_radius
	var height: float = liquid.mesh.height*.5
	var rng := RandomNumberGenerator.new()
	rng.seed = tint.to_rgba32()
	var foam := MultiMesh.new()
	foam.transform_format = MultiMesh.TRANSFORM_3D
	foam.use_colors = true
	var bubble := SphereMesh.new()
	bubble.radial_segments = 8
	bubble.rings = 3
	bubble.radius = 1.
	bubble.height = 2.
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .38
	bubble.material = mat
	foam.mesh = bubble
	foam.instance_count = 165 if radius > .05 else 80
	for i in foam.instance_count:
		var angle := rng.randf()*TAU
		var radial := rng.randf_range(.83,.96) if i%4 else sqrt(rng.randf())*.87
		var size := rng.randf_range(.0004,.0016)
		var pos := Vector3(cos(angle)*radial*radius,height-.0001,sin(angle)*radial*radius)
		var basis := Basis.from_scale(Vector3(size,size*.55,size))
		foam.set_instance_transform(i,Transform3D(basis,pos))
		foam.set_instance_color(i,tint.lerp(Color("fff3db"),rng.randf_range(.24,.76)).darkened(.29))
	var head := MultiMeshInstance3D.new()
	head.name = "MilkFoam"
	head.multimesh = foam
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liquid.add_child(head)
