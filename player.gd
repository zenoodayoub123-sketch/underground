extends CharacterBody3D
## Third-person character driven by the touch joystick or the arrow keys.

const Joystick := preload("res://joystick.gd")

const Character := preload("res://character.gd")
const Sfx := preload("res://sfx.gd")

const TURN_RATE := 12.0
const STEP_SECONDS := 0.34

var joystick: Joystick
var speed := 5.0
var _model := Character.new()
var _step := 0.0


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
	_model.setup("medium", "adventurer")


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick and joystick.value != Vector2.ZERO:
		input = joystick.value

	velocity = Vector3(input.x, 0.0, input.y) * speed
	move_and_slide()

	if input.length() > 0.1:
		var target := atan2(input.x, input.y)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, TURN_RATE * delta)

		_step -= delta
		if _step <= 0.0:
			_step = STEP_SECONDS
			Sfx.play(self, "step", -10.0)
	_model.play("run" if get_real_velocity().length() > 0.5 else "idle")


func stop() -> void:
	velocity = Vector3.ZERO
	_model.play("idle")
