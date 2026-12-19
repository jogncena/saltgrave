class_name Ocean
extends Node3D
## Stilisierter Ozean (weich schattiert, Farben folgen dem Tag-/Nachtzyklus).
## Die Wellenformel existiert ZWEIMAL identisch: hier in GDScript (für Auftrieb/Physik)
## und im Shader (für die Optik). Der Shader-Code wird aus WAVES generiert,
## damit beide nie auseinanderlaufen.

## [Richtung, Amplitude (m), Wellenlänge (m)]
const WAVES := [
	[Vector2(1.0, 0.35), 0.42, 31.0],
	[Vector2(-0.45, 1.0), 0.28, 18.0],
	[Vector2(0.7, -0.8), 0.15, 10.0],
	[Vector2(-0.9, -0.25), 0.08, 6.0],
]
const GRAVITY := 9.81
const SPEED_FACTOR := 0.7

static var time: float = 0.0
static var sea_level: float = 0.0
static var wave_scale: float = 1.0 ## später: Stürme (>1) / Flaute (<1)

var _material: ShaderMaterial
var _near: MeshInstance3D
var _far: MeshInstance3D

const NEAR_SIZE := 320.0
const NEAR_SUBDIV := 128
const FADE_START := 110.0
const FADE_END := 150.0


static func height_at(x: float, z: float) -> float:
	var h := 0.0
	for w in WAVES:
		var d: Vector2 = (w[0] as Vector2).normalized()
		var amp: float = w[1]
		var k: float = TAU / float(w[2])
		var omega: float = sqrt(GRAVITY * k) * SPEED_FACTOR
		h += amp * sin(k * (d.x * x + d.y * z) - omega * time)
	return sea_level + h * wave_scale


func _ready() -> void:
	time = 0.0
	_material = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = _build_shader()
	_material.shader = sh
	_material.set_shader_parameter("deep_color", Palette.color("sea_deep"))
	_material.set_shader_parameter("mid_color", Palette.color("sea"))
	_material.set_shader_parameter("crest_color", Palette.color("sea_light"))
	_material.set_shader_parameter("foam_color", Palette.color("foam"))
	_material.set_shader_parameter("fade_start", FADE_START)
	_material.set_shader_parameter("fade_end", FADE_END)

	var plane := PlaneMesh.new()
	plane.size = Vector2(NEAR_SIZE, NEAR_SIZE)
	plane.subdivide_width = NEAR_SUBDIV
	plane.subdivide_depth = NEAR_SUBDIV
	_near = MeshInstance3D.new()
	_near.mesh = plane
	_near.material_override = _material
	_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_near.extra_cull_margin = 4.0
	add_child(_near)

	_far = MeshInstance3D.new()
	_far.mesh = _build_far_ring(NEAR_SIZE * 0.5 - 8.0, 6000.0)
	_far.material_override = _material
	_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_far)


func set_colors(deep: Color, mid: Color, crest: Color) -> void:
	_material.set_shader_parameter("deep_color", deep)
	_material.set_shader_parameter("mid_color", mid)
	_material.set_shader_parameter("crest_color", crest)


func _process(delta: float) -> void:
	time += delta
	_material.set_shader_parameter("wave_time", time)
	_material.set_shader_parameter("wave_scale", wave_scale)
	# Ozean folgt der Kamera, auf Gitterzellen gerastert (sonst "schwimmen" die Wellen)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var cell := NEAR_SIZE / NEAR_SUBDIV
		var p := cam.global_position
		var snapped_pos := Vector3(snappedf(p.x, cell), sea_level, snappedf(p.z, cell))
		_near.global_position = snapped_pos
		_far.global_position = snapped_pos


## Großer flacher Ring bis zum Horizont, Loch in der Mitte für das Detail-Gitter.
func _build_far_ring(inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color.WHITE
	var y := -0.02
	var o := outer
	var i := inner
	# vier Streifen um das Loch herum
	Mesher.quad(st, Vector3(-o, y, -o), Vector3(o, y, -o), Vector3(o, y, -i), Vector3(-o, y, -i), Vector3.UP, c)
	Mesher.quad(st, Vector3(-o, y, i), Vector3(o, y, i), Vector3(o, y, o), Vector3(-o, y, o), Vector3.UP, c)
	Mesher.quad(st, Vector3(-o, y, -i), Vector3(-i, y, -i), Vector3(-i, y, i), Vector3(-o, y, i), Vector3.UP, c)
	Mesher.quad(st, Vector3(i, y, -i), Vector3(o, y, -i), Vector3(o, y, i), Vector3(i, y, i), Vector3.UP, c)
	return st.commit()


func _build_shader() -> String:
	var h_lines := ""
	var dx_lines := ""
	var dz_lines := ""
	for w in WAVES:
		var d: Vector2 = (w[0] as Vector2).normalized()
		var amp: float = w[1]
		var k: float = TAU / float(w[2])
		var omega: float = sqrt(GRAVITY * k) * SPEED_FACTOR
		var phase := "%f * (%f * p.x + %f * p.y) - %f * wave_time" % [k, d.x, d.y, omega]
		h_lines += "\th += %f * sin(%s);\n" % [amp, phase]
		dx_lines += "\tg.x += %f * cos(%s);\n" % [amp * k * d.x, phase]
		dz_lines += "\tg.y += %f * cos(%s);\n" % [amp * k * d.y, phase]

	return """shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform float wave_time = 0.0;
uniform float wave_scale = 1.0;
uniform float fade_start = 110.0;
uniform float fade_end = 150.0;
uniform vec3 deep_color : source_color;
uniform vec3 mid_color : source_color;
uniform vec3 crest_color : source_color;
uniform vec3 foam_color : source_color;

varying vec3 v_normal_world;
varying float v_height;

float wave_h(vec2 p) {
	float h = 0.0;
%s	return h;
}

vec2 wave_grad(vec2 p) {
	vec2 g = vec2(0.0);
%s%s	return g;
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float fade = 1.0 - smoothstep(fade_start, fade_end, distance(world.xz, cam.xz));
	float s = wave_scale * fade;
	float h = wave_h(world.xz) * s;
	vec2 g = wave_grad(world.xz) * s;
	VERTEX.y += h;
	v_height = h;
	v_normal_world = normalize(vec3(-g.x, 1.0, -g.y));
}

void fragment() {
	vec3 n = normalize((VIEW_MATRIX * vec4(v_normal_world, 0.0)).xyz);
	if (!FRONT_FACING) {
		n = -n;
	}
	NORMAL = n;
	float t = clamp(v_height * 0.9 + 0.3, 0.0, 1.0);
	vec3 col = mix(deep_color, mid_color, smoothstep(0.0, 0.6, t));
	col = mix(col, crest_color, smoothstep(0.6, 0.95, t));
	float foam = smoothstep(0.62, 0.78, v_height);
	col = mix(col, foam_color, foam * 0.75);
	ALBEDO = col * 0.78;
	ROUGHNESS = 0.5;
	SPECULAR = 0.15;
}
""" % [h_lines, dx_lines, dz_lines]
