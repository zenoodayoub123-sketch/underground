extends Node3D
## Our own low-poly characters, built from simple shapes and animated in code.
## They face +Z.

const SKIN := Color(0.87, 0.62, 0.45)
const LOOKS := {
	"hero": {"body": Color(0.1, 0.5, 0.95), "legs": Color(0.13, 0.15, 0.25)},
	"sami": {"body": Color(0.2, 0.65, 0.3), "legs": Color(0.3, 0.24, 0.18)},
	"trader": {"body": Color(0.55, 0.22, 0.8), "legs": Color(0.12, 0.08, 0.16)},
	"layla": {"body": Color(1.0, 0.5, 0.08), "legs": Color(0.8, 0.38, 0.05)},
}

var _torso := Node3D.new()
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _running := false
var _time := 0.0


func setup(look: String) -> void:
	var colors: Dictionary = LOOKS[look]
	var body: Color = colors["body"]
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(self, Vector3(side * 0.16, 0.55, 0))
		_capsule(leg, 0.13, 0.55, colors["legs"], Vector3(0, -0.27, 0))
		_box(leg, Vector3(0.24, 0.14, 0.34), Color(0.15, 0.1, 0.08), Vector3(0, -0.48, 0.05))
		_legs.append(leg)

	add_child(_torso)
	_capsule(_torso, 0.3, 0.7, body, Vector3(0, 0.82, 0))
	_box(_torso, Vector3(0.62, 0.09, 0.5), Color(0.2, 0.13, 0.08), Vector3(0, 0.62, 0))
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_torso, Vector3(side * 0.37, 1.05, 0))
		arm.rotation.z = side * 0.18
		_capsule(arm, 0.1, 0.5, body, Vector3(0, -0.2, 0))
		_ball(arm, 0.11, SKIN, Vector3(0, -0.48, 0))
		_arms.append(arm)

	# A big head keeps faces readable on a phone.
	_ball(_torso, 0.36, SKIN, Vector3(0, 1.45, 0))
	var eye := Color(0.08, 0.05, 0.05)
	if look == "trader":
		eye = Color(1.0, 0.85, 0.2)
	for side: float in [-1.0, 1.0]:
		_ball(_torso, 0.055, eye, Vector3(side * 0.13, 1.48, 0.33), look == "trader")

	match look:
		"hero":
			_ball(_torso, 0.4, body, Vector3(0, 1.53, -0.09))
			_ball(_torso, 0.2, Color(0.2, 0.1, 0.05), Vector3(0, 1.75, 0.15))
			_box(_torso, Vector3(0.46, 0.52, 0.26), Color(0.55, 0.35, 0.18), Vector3(0, 0.9, -0.36))
			_box(_torso, Vector3(0.1, 0.34, 0.1), Color(0.75, 0.78, 0.8), Vector3(0.14, 1.25, -0.4))
			# The mysterious scar on the wrist.
			_box(_arms[1], Vector3(0.23, 0.07, 0.23), Color(0.2, 1.0, 0.9), Vector3(0, -0.35, 0), true)
		"sami":
			var grey := Color(0.75, 0.75, 0.75)
			_ball(_torso, 0.25, grey, Vector3(0, 1.27, 0.17))
			_box(_torso, Vector3(0.66, 0.1, 0.66), Color(0.2, 0.18, 0.16), Vector3(0, 1.66, 0))
			for side: float in [-1.0, 1.0]:
				_ball(_torso, 0.11, Color(0.3, 0.8, 1.0), Vector3(side * 0.14, 1.68, 0.32), true)
		"trader":
			_cylinder(_torso, 0.28, 0.46, 0.72, body, Vector3(0, 0.62, 0))
			_cylinder(_torso, 0.55, 0.55, 0.07, Color(0.2, 0.1, 0.3), Vector3(0, 1.7, 0))
			_cylinder(_torso, 0.26, 0.31, 0.38, Color(0.2, 0.1, 0.3), Vector3(0, 1.9, 0))
			_box(_torso, Vector3(0.58, 0.07, 0.58), Color(1.0, 0.8, 0.2), Vector3(0, 1.77, 0))
		"layla":
			var hair := Color(0.13, 0.06, 0.04)
			_ball(_torso, 0.4, hair, Vector3(0, 1.56, -0.09))
			_ball(_torso, 0.19, hair, Vector3(0, 1.7, -0.44))
			_ball(_torso, 0.17, hair, Vector3(0, 1.45, -0.55))
			var wrench := _pivot(_torso, Vector3(0, 0.95, -0.34))
			wrench.rotation.z = 0.7
			var steel := Color(0.8, 0.82, 0.86)
			_box(wrench, Vector3(0.09, 0.75, 0.07), steel, Vector3.ZERO)
			_box(wrench, Vector3(0.26, 0.16, 0.07), steel, Vector3(0, 0.42, 0))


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
		glow: bool = false) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	_add(parent, mesh, color, pos, glow)


func _capsule(parent: Node3D, radius: float, height: float, color: Color, pos: Vector3) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	_add(parent, mesh, color, pos)


func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3, glow: bool = false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(parent, mesh, color, pos, glow)


func _cylinder(parent: Node3D, top: float, bottom: float, height: float, color: Color,
		pos: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	_add(parent, mesh, color, pos)


func _add(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3,
		glow: bool = false) -> void:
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
