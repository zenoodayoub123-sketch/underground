extends RefCounted
## Loads the scenery models. Each one is 1 unit along its longest side,
## centred, with its base on the origin.


static func make(kind: String, size: float) -> Node3D:
	var model: Node3D = load("res://prop_%s.glb" % kind).instantiate()
	model.scale = Vector3.ONE * size
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_light_up(mesh.get_active_material(0))
	return model


## The mesh alone, for objects that need a MeshInstance3D of their own.
static func mesh_of(kind: String) -> Mesh:
	var model := make(kind, 1.0)
	var mesh: Mesh = (model.find_children("*", "MeshInstance3D", true, false)[0]
			as MeshInstance3D).mesh
	model.free()
	return mesh


## A solid box so the player cannot walk through a model.
static func blocker(size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y * 0.5
	body.add_child(collision)
	return body


## A little glow keeps the painted colours readable in the dark.
static func _light_up(material: BaseMaterial3D) -> void:
	material.emission_enabled = true
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color.WHITE
	material.emission_texture = material.albedo_texture
	material.emission_energy_multiplier = 0.3
