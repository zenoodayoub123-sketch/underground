extends Node3D
## A character drawn from its artwork, standing upright in the 3D world.
## The camera never rotates, so a flat card facing +Z always faces it.

const LOOKS: Array[String] = ["hero", "sami", "trader", "layla"]
## World size of one image pixel. All looks share it, so heights stay in proportion.
const PIXEL := 0.0022
## The camera looks down steeply, which squashes upright cards. This undoes it.
const STRETCH := 1.6

var height := 0.0
var _card := Sprite3D.new()
var _front: Texture2D
var _back: Texture2D
var _running := false
var _time := 0.0


func setup(look: String) -> void:
	_front = load("res://sprite_%s.png" % look)
	# A back view is used when walking away, once there is a picture for it.
	var back := "res://sprite_%s_back.png" % look
	_back = load(back) if ResourceLoader.exists(back) else _front
	height = _front.get_height() * PIXEL * STRETCH

	_card.texture = _front
	_card.pixel_size = PIXEL
	_card.shaded = false
	_card.modulate = Color(0.95, 0.92, 0.9)
	_card.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Put the feet on the node's origin.
	_card.offset = Vector2(0, _front.get_height() * 0.5)
	_card.scale.y = STRETCH
	add_child(_card)
	_add_shadow()


func play(animation: String) -> void:
	_running = animation == "run"


## Chooses front or back from the walking direction on screen.
func face(direction: Vector2) -> void:
	_card.texture = _back if direction.y < -0.5 else _front


func _process(delta: float) -> void:
	_time += delta
	var step := sin(_time * 11.0)
	# Hops and rocks while running, breathes while still.
	_card.position.y = absf(step) * 0.14 if _running else 0.0
	_card.rotation.z = step * 0.07 if _running else 0.0
	_card.scale.y = STRETCH * (1.0 if _running else 1.0 + sin(_time * 2.5) * 0.012)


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
