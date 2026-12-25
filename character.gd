extends Node3D
## A 3D character. The models are static meshes; the walk is done in a shader,
## using leg and arm weights stored in each model's second UV channel.

const LOOKS: Array[String] = ["hero", "sami", "trader", "layla", "noah"]
## For each look: world height, hip height, shoulder height (both as a fraction
## of the body) and how far the limbs swing.
const BODY := {
	"hero": [2.2, 0.30, 0.57, 1.0],
	"sami": [2.25, 0.28, 0.58, 1.0],
	"layla": [2.25, 0.33, 0.55, 1.0],
	"trader": [2.6, 0.22, 0.62, 0.45],
	"noah": [1.75, 0.29, 0.60, 1.0],
}
const SHADER := """
shader_type spatial;
uniform sampler2D albedo : source_color, filter_linear;
uniform vec3 tint : source_color = vec3(1.0);
uniform float hip;
uniform float shoulder;
uniform float swing;
uniform float phase;
uniform float walk;

vec3 turn(vec3 p, float pivot, float a) {
	float y = p.y - pivot;
	return vec3(p.x, pivot + y * cos(a) + p.z * sin(a), p.z * cos(a) - y * sin(a));
}

void vertex() {
	float side = VERTEX.x > 0.0 ? 1.0 : -1.0;
	float stride = sin(phase) * swing * walk * side;
	VERTEX = turn(VERTEX, hip, stride * 0.48 * UV2.x);
	VERTEX = turn(VERTEX, shoulder, -stride * 0.45 * UV2.y);
	float upper = smoothstep(hip, shoulder, VERTEX.y);
	VERTEX.y += abs(cos(phase)) * 0.018 * walk + sin(TIME * 2.5) * 0.005 * upper * (1.0 - walk);
}

void fragment() {
	vec3 c = texture(albedo, UV).rgb * tint;
	ALBEDO = c * 0.85;
	EMISSION = c * 0.48;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"""

var height := 0.0
var _model: Node3D
var _material := ShaderMaterial.new()
var _running := false
var _phase := 0.0
var _walk := 0.0
var _yaw := 0.0


func setup(look: String, tint := Color.WHITE) -> void:
	var body: Array = BODY[look]
	height = body[0]

	_model = load("res://model_%s.glb" % look).instantiate()
	# The models are one unit tall with their feet on the origin.
	_model.scale = Vector3.ONE * height
	add_child(_model)

	var shader := Shader.new()
	shader.code = SHADER
	_material.shader = shader
	_material.set_shader_parameter("tint", tint)
	_material.set_shader_parameter("hip", body[1])
	_material.set_shader_parameter("shoulder", body[2])
	_material.set_shader_parameter("swing", body[3])
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var original := mesh.get_active_material(0) as BaseMaterial3D
		_material.set_shader_parameter("albedo", original.albedo_texture)
		mesh.material_override = _material
	_add_shadow()


func play(animation: String) -> void:
	_running = animation == "run"


## Turns the body towards the walking direction on screen.
func face(direction: Vector2) -> void:
	_yaw = atan2(direction.x, direction.y)


func _process(delta: float) -> void:
	_walk = move_toward(_walk, 1.0 if _running else 0.0, delta * 8.0)
	_phase = fmod(_phase + delta * 10.0, TAU) if _walk > 0.0 else 0.0
	_model.rotation.y = lerp_angle(_model.rotation.y, _yaw, minf(delta * 12.0, 1.0))
	_material.set_shader_parameter("phase", _phase)
	_material.set_shader_parameter("walk", _walk)


func _add_shadow() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0, 0, 0, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.42
	mesh.bottom_radius = 0.42
	mesh.height = 0.02
	mesh.material = material
	var shadow := MeshInstance3D.new()
	shadow.mesh = mesh
	shadow.position.y = 0.02
	add_child(shadow)
