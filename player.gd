extends CharacterBody3D
## Third-person character driven by the touch joystick or the arrow keys.

const Joystick := preload("res://joystick.gd")

const TURN_RATE := 12.0

var joystick: Joystick
var speed := 5.0
var _model := Node3D.new()


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.4
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.7
	add_child(collision)

	add_child(_model)
	var glow := OmniLight3D.new()
	glow.position.y = 1.8
	glow.light_color = Color(0.7, 0.85, 1.0)
	glow.light_energy = 0.7
	glow.omni_range = 4.0
	add_child(glow)
	var body := CapsuleMesh.new()
	body.radius = 0.4
	body.height = 1.4
	_add_part(body, Color(0.2, 0.55, 0.6), Vector3(0, 0.7, 0))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.45, 0.15, 0.2)
	_add_part(visor, Color(1.0, 0.75, 0.2), Vector3(0, 1.05, 0.34))


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick and joystick.value != Vector2.ZERO:
		input = joystick.value

	velocity = Vector3(input.x, 0.0, input.y) * speed
	move_and_slide()

	if input.length() > 0.1:
		var target := atan2(input.x, input.y)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, TURN_RATE * delta)


func _add_part(mesh: PrimitiveMesh, color: Color, pos: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	_model.add_child(instance)
