extends Node3D
## Our own low-poly characters, built from simple shapes and animated in code.
## They face +Z.

const SKIN := Color(0.93, 0.66, 0.46)
const LEATHER := Color(0.3, 0.18, 0.11)
const BOOT := Color(0.42, 0.23, 0.13)
const STEEL := Color(0.55, 0.57, 0.62)
const CREAM := Color(0.85, 0.72, 0.53)
const GOLD := Color(0.95, 0.68, 0.18)
const DARK := Color(0.11, 0.08, 0.11)
const LOOKS := {
	"hero": {"body": Color(0.16, 0.33, 0.75), "legs": Color(0.1, 0.13, 0.26),
		"boot": BOOT, "glove": SKIN, "width": 0.3},
	"sami": {"body": Color(0.29, 0.43, 0.17), "legs": Color(0.25, 0.17, 0.12),
		"boot": LEATHER, "glove": LEATHER, "width": 0.37},
	"trader": {"body": Color(0.34, 0.11, 0.42), "legs": DARK,
		"boot": DARK, "glove": DARK, "width": 0.28},
	"layla": {"body": CREAM, "legs": Color(0.95, 0.45, 0.04),
		"boot": LEATHER, "glove": LEATHER, "width": 0.26},
}

var _torso := Node3D.new()
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _running := false
var _time := 0.0


func setup(look: String) -> void:
	var style: Dictionary = LOOKS[look]
	var body: Color = style["body"]
	var width: float = style["width"]
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(self, Vector3(side * 0.16, 0.55, 0))
		_capsule(leg, 0.14, 0.55, style["legs"], Vector3(0, -0.25, 0))
		_box(leg, Vector3(0.26, 0.2, 0.36), style["boot"], Vector3(0, -0.45, 0.05))
		_box(leg, Vector3(0.28, 0.07, 0.3), LEATHER, Vector3(0, -0.34, 0.02))
		_legs.append(leg)

	add_child(_torso)
	_capsule(_torso, width, 0.72, body, Vector3(0, 0.83, 0))
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_torso, Vector3(side * (width + 0.08), 1.07, 0))
		arm.rotation.z = side * 0.2
		_capsule(arm, 0.12, 0.38, body, Vector3(0, -0.14, 0))
		_capsule(arm, 0.085, 0.3, SKIN, Vector3(0, -0.35, 0))
		_ball(arm, 0.13, style["glove"], Vector3(0, -0.5, 0))
		_arms.append(arm)

	# Tilted back so the face is visible from the high camera.
	var head := _pivot(_torso, Vector3(0, 1.15, 0))
	head.rotation.x = -0.2
	_ball(head, 0.36, SKIN, Vector3(0, 0.3, 0))

	match look:
		"hero":
			_hero(head, body)
		"sami":
			_sami(head, body)
		"trader":
			_trader(head, body)
		"layla":
			_layla(head)


func _eyes(head: Node3D, color: Color, brows: Color, glow: bool = false) -> void:
	for side: float in [-1.0, 1.0]:
		_box(head, Vector3(0.08, 0.06 if glow else 0.11, 0.04), color,
				Vector3(side * 0.13, 0.31, 0.35), glow).rotation.z = side * (0.3 if glow else 0.0)
		_box(head, Vector3(0.16, 0.045, 0.05), brows,
				Vector3(side * 0.13, 0.42, 0.34)).rotation.z = side * 0.25


func _belt(width: float, buckle: Color) -> void:
	_cylinder(_torso, width + 0.015, width + 0.015, 0.1, LEATHER, Vector3(0, 0.64, 0))
	_box(_torso, Vector3(0.17, 0.13, 0.05), buckle, Vector3(0, 0.64, width + 0.02))


func _hero(head: Node3D, jacket: Color) -> void:
	var hair := Color(0.2, 0.1, 0.06)
	_eyes(head, DARK, hair)
	_ball(head, 0.4, jacket, Vector3(0, 0.37, -0.14))
	for i in 4:
		_box(head, Vector3(0.17, 0.14, 0.12), hair,
				Vector3(-0.21 + i * 0.14, 0.55, 0.26)).rotation.z = 0.45
	_box(head, Vector3(0.12, 0.07, 0.03), CREAM, Vector3(0.22, 0.2, 0.31)).rotation.z = 0.6
	_box(_torso, Vector3(0.2, 0.46, 0.05), CREAM, Vector3(0, 0.92, 0.29))
	_box(_torso, Vector3(0.09, 0.66, 0.04), LEATHER, Vector3(0, 0.9, 0.32)).rotation.z = -0.65
	_belt(0.3, STEEL)
	_box(_torso, Vector3(0.52, 0.55, 0.28), BOOT, Vector3(-0.08, 0.9, -0.39))
	for i in 2:
		_cylinder(_torso, 0.08, 0.08, 0.45, STEEL,
				Vector3(-0.38 + i * 0.16, 1.28, -0.38)).rotation.z = 0.35 - i * 0.2
	# The mysterious scar on the wrist.
	var teal := Color(0.2, 1.0, 0.9)
	for turn: float in [-0.7, 0.7]:
		_box(_arms[1], Vector3(0.05, 0.2, 0.03), teal, Vector3(0, -0.34, 0.09), true).rotation.z = turn


func _sami(head: Node3D, jacket: Color) -> void:
	var grey := Color(0.62, 0.6, 0.6)
	_eyes(head, DARK, grey)
	_ball(head, 0.13, SKIN, Vector3(0, 0.23, 0.36))
	_ball(head, 0.27, grey, Vector3(0, 0.02, 0.2))
	for side: float in [-1.0, 1.0]:
		_box(head, Vector3(0.24, 0.1, 0.1), grey,
				Vector3(side * 0.11, 0.15, 0.39)).rotation.z = -side * 0.35
		_ball(head, 0.17, grey, Vector3(side * 0.32, 0.24, 0))
		_cylinder(head, 0.14, 0.14, 0.11, STEEL,
				Vector3(side * 0.16, 0.62, 0.24)).rotation.x = 1.1
		_cylinder(head, 0.09, 0.09, 0.12, DARK,
				Vector3(side * 0.16, 0.625, 0.25)).rotation.x = 1.1
		_box(_torso, Vector3(0.2, 0.17, 0.08), jacket.lightened(0.15), Vector3(side * 0.22, 0.77, 0.32))
	_cylinder(head, 0.3, 0.34, 0.1, LEATHER, Vector3(0, 0.55, -0.03))
	_box(_torso, Vector3(0.2, 0.46, 0.05), CREAM, Vector3(0, 0.9, 0.36))
	_belt(0.37, STEEL)


func _trader(head: Node3D, coat: Color) -> void:
	var hat := Color(0.17, 0.1, 0.19)
	_eyes(head, Color(1.0, 0.85, 0.1), DARK, true)
	_ball(head, 0.24, DARK, Vector3(0, 0.07, 0.17))
	for side: float in [-1.0, 1.0]:
		_box(head, Vector3(0.07, 0.42, 0.09), DARK, Vector3(side * 0.31, 0.25, 0.2))
		_box(_torso, Vector3(0.2, 0.32, 0.08), coat.lightened(0.1),
				Vector3(side * 0.27, 1.18, 0.17)).rotation.z = -side * 0.4
	_cylinder(head, 0.52, 0.55, 0.07, hat, Vector3(0, 0.6, 0))
	_cylinder(head, 0.24, 0.33, 0.48, hat, Vector3(0, 0.87, 0))
	_cylinder(head, 0.32, 0.34, 0.11, GOLD, Vector3(0, 0.69, 0))
	_cylinder(_torso, 0.29, 0.52, 0.8, coat, Vector3(0, 0.55, 0))
	_box(_torso, Vector3(0.18, 0.95, 0.05), DARK, Vector3(0, 0.66, 0.38)).rotation.x = -0.25
	_belt(0.38, GOLD)


func _layla(head: Node3D) -> void:
	var hair := Color(0.13, 0.07, 0.09)
	var orange := Color(0.95, 0.45, 0.04)
	_eyes(head, DARK, hair)
	_ball(head, 0.38, hair, Vector3(0, 0.4, -0.11))
	_ball(head, 0.2, hair, Vector3(0, 0.86, -0.08))
	_cylinder(head, 0.14, 0.14, 0.08, orange, Vector3(0, 0.71, -0.08))
	for side: float in [-1.0, 1.0]:
		_box(head, Vector3(0.3, 0.13, 0.12), hair,
				Vector3(side * 0.14, 0.56, 0.25)).rotation.z = -side * 0.4
		_box(head, Vector3(0.08, 0.38, 0.09), hair, Vector3(side * 0.33, 0.22, 0.17))
		_box(_torso, Vector3(0.08, 0.34, 0.05), orange, Vector3(side * 0.14, 1.03, 0.25))
		_box(_legs[0 if side < 0 else 1], Vector3(0.12, 0.17, 0.2), orange.lightened(0.15),
				Vector3(side * 0.13, -0.2, 0))
	_box(_torso, Vector3(0.4, 0.34, 0.08), orange, Vector3(0, 0.79, 0.25))
	_box(_torso, Vector3(0.09, 0.66, 0.04), LEATHER, Vector3(0, 0.93, 0.31)).rotation.z = -0.65
	_belt(0.27, STEEL)
	var wrench := _pivot(_torso, Vector3(0.3, 1.05, -0.3))
	wrench.rotation.z = -0.65
	_box(wrench, Vector3(0.12, 0.85, 0.08), STEEL, Vector3.ZERO)
	_box(wrench, Vector3(0.3, 0.13, 0.09), STEEL, Vector3(0, 0.46, 0))
	for side: float in [-1.0, 1.0]:
		_box(wrench, Vector3(0.1, 0.17, 0.09), STEEL, Vector3(side * 0.1, 0.58, 0))


func play(animation: String) -> void:
	_running = animation == "run"


func _process(delta: float) -> void:
	_time += delta
	var swing := sin(_time * 12.0) * 0.8 if _running else 0.0
	for i in _legs.size():
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = swing * side
		_arms[i].rotation.x = -swing * side
	# Breathing when still, bouncing when running.
	_torso.position.y = absf(swing) * 0.07 if _running else sin(_time * 2.5) * 0.02


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


func _ball(parent: Node3D, radius: float, color: Color, pos: Vector3,
		glow: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	return _add(parent, mesh, color, pos, glow)


func _capsule(parent: Node3D, radius: float, height: float, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	return _add(parent, mesh, color, pos)


func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3, glow: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, color, pos, glow)


func _cylinder(parent: Node3D, top: float, bottom: float, height: float, color: Color,
		pos: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	return _add(parent, mesh, color, pos)


func _add(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3,
		glow: bool = false) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	# A little self light so colours stay clear in the dark tunnels.
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0 if glow else 0.18
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance
