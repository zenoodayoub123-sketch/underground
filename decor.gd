extends Node3D
## Warm industrial dressing for the start area: pipes, barrels and crates.

const TILE := 2.0
const FIRST_ROW := 6
## [column, row, offset x, offset z]
const BARRELS := [[8, 7, 0.4, -0.55], [1, 10, -0.5, 0.45], [13, 10, 0.5, 0.45], [1, 8, -0.55, 0.0]]
const CRATES := [[6, 7, -0.4, -0.5], [6, 10, 0.0, 0.5], [13, 8, 0.5, 0.0]]

var _rust := _material(Color(0.55, 0.27, 0.12), 0.6, 0.6)
var _copper := _material(Color(0.72, 0.45, 0.22), 0.8, 0.4)
var _wood := _material(Color(0.45, 0.3, 0.16), 0.0, 0.9)
var _band := _material(Color(0.16, 0.13, 0.11), 0.7, 0.5)


func build(map: Array[String]) -> void:
	# Pipes go on wall faces that look toward the camera.
	for z in range(FIRST_ROW, map.size() - 1):
		for x in map[z].length():
			if map[z][x] != "#" or map[z + 1][x] == "#":
				continue
			var face := Vector3(x * TILE, 0.0, z * TILE + 1.12)
			var pipe := _cylinder(0.11, TILE, _copper, face + Vector3.UP * 1.55)
			pipe.rotation_degrees.z = 90.0
			if x % 2 == 0:
				_cylinder(0.08, 1.55, _rust, face + Vector3(0.5, 0.78, 0.0))
				_cylinder(0.14, 0.12, _band, face + Vector3(0.5, 1.55, 0.0))

	for spot in BARRELS:
		_barrel(_place(spot))
	for spot in CRATES:
		_crate(_place(spot))


func _place(spot: Array) -> Vector3:
	return Vector3(spot[0] * TILE + spot[2], 0.0, spot[1] * TILE + spot[3])


func _barrel(pos: Vector3) -> void:
	_cylinder(0.38, 1.0, _rust, pos + Vector3.UP * 0.5)
	_cylinder(0.4, 0.08, _band, pos + Vector3.UP * 0.25)
	_cylinder(0.4, 0.08, _band, pos + Vector3.UP * 0.75)
	_block(pos, Vector3(0.7, 1.0, 0.7))


func _crate(pos: Vector3) -> void:
	_box(Vector3(0.75, 0.75, 0.75), _wood, pos + Vector3.UP * 0.375)
	_box(Vector3(0.79, 0.1, 0.79), _band, pos + Vector3.UP * 0.375)
	_block(pos, Vector3(0.75, 0.75, 0.75))


func _block(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3.UP * size.y * 0.5
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _cylinder(radius: float, height: float, material: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return _instance(mesh, material, pos)


func _box(size: Vector3, material: Material, pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _instance(mesh, material, pos)


func _instance(mesh: PrimitiveMesh, material: Material, pos: Vector3) -> MeshInstance3D:
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)
	return instance


func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
