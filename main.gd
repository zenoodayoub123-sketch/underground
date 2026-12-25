extends Node3D
## Builds the district from a text map, then spawns the player, camera and HUD.

const Player := preload("res://player.gd")
const Joystick := preload("res://joystick.gd")

const Scrap := preload("res://scrap.gd")

const Shop := preload("res://shop.gd")

const Quest := preload("res://quest.gd")

const Decor := preload("res://decor.gd")
const Drone := preload("res://drone.gd")
const Workshop := preload("res://workshop.gd")
const Menu := preload("res://menu.gd")

const SaveData := preload("res://save_data.gd")
const Story := preload("res://story.gd")
const Minimap := preload("res://minimap.gd")

const TILE := 2.0
## Tiles per batch side. Small batches keep each one under the renderer's light limit.
const CHUNK := 4
const CAMERA_OFFSET := Vector3(0.0, 10.0, 7.0)
## '#' wall, '.' floor, 'L' floor with lamp, 'P' player start, 'S' scrap, 'T' trader, 'M' guide, 'B' strange battery, 'H' hiding spot, 'W' workbench, 'Y' Layla, 'G' generator, 'D' gate, '1'-'4' drone patrol ends, '5'-'9' recordings, 'o' barrel, 'c' crate, 'N' trapped Noah, 'n' Noah at the workshop, 'a','b','d','e','f' spy path, 'g'-'i' intruders, 'K','U','O' recruits
const MAP: Array[String] = [
	"#######################################################",
	"#...........................L.........................#",
	"#.....................................S.............8.#",
	"#.S.........................U.........................#",
	"#...#########...####...####...###########...#######...#",
	"#...#.N....6#...####.5.####.S.###########.........c...#",
	"#...#...H...#...####...####...###########.......B.....#",
	"#...#.S.L...#...####...####...###########......L......#",
	"#...#3.....4#...####...####...###########..H..........#",
	"#...#.H.....#...####...####...###########.....S.......#",
	"#...####D####...####...####...###########.............#",
	"#.L...........L.............L.............L.........L.#",
	"#.K...................S...............................#",
	"#.....................................................#",
	"#...#####.......###########...####...####...#######...#",
	"#...#####.......###########...####...####...#######...#",
	"#...#####.......###########...####...####...#######...#",
	"#...#####.....H.###########...####.S.####...#######...#",
	"#.................S...........####...####...#######...#",
	"#......G.L....................####...####...#######...#",
	"#.S.............###########...####...####...#######.S.#",
	"#.........S.....###########...####...####...#######...#",
	"#.g.o..........h###########...####...####...#######...#",
	"#.L...........L.....H.......L...H.........L...........#",
	"#................1.....................2........SO....#",
	"#.........................H...........H...............#",
	"#...o.......c.S.###########...###########...#######...#",
	"#...............###########...o.........c...#######...#",
	"#........W......###########.................#######...#",
	"#...............###########........L........#######...#",
	"#.......L.....M.###########.S...............c.........#",
	"#......Y........###########.e....f.T.............7....#",
	"#.........n.....###########...........................#",
	"#...............###########...............S.#######...#",
	"#.............P.###########.................#######...#",
	"#.........S.....###########.................#######...#",
	"#....9......o.a.###########...c.........o...#######...#",
	"#.L...........L.............L.............L.........L.#",
	"#.............bi....S.......d....S....................#",
	"#.....................................................#",
	"#######################################################",
]
## Tile lines that run along the middle of each street.
const STREET_COLUMNS := [2, 14, 28, 42, 52]
const STREET_ROWS := [2, 12, 24, 38]
const BUILDING_SHADER := """
shader_type spatial;
uniform vec3 player_pos;
varying vec3 world;
varying vec3 side;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = NORMAL;
}

void fragment() {
	// Cut away whatever stands between the camera and the player.
	if (world.y > 1.0 && world.z > player_pos.z + 0.8 && world.z < player_pos.z + 9.0
			&& abs(world.x - player_pos.x) < 4.0) {
		discard;
	}
	float tone = hash(floor((world.xz - side.xz * 0.1) / 8.0));
	vec3 base = mix(vec3(0.32, 0.17, 0.11), vec3(0.24, 0.23, 0.24), tone);
	vec3 glow = vec3(0.0);
	if (abs(side.y) < 0.5) {
		float along = abs(side.x) > 0.5 ? world.z : world.x;
		vec2 cell = vec2(along, world.y) / vec2(1.0, 1.2);
		vec2 f = fract(cell);
		if (f.x > 0.25 && f.x < 0.75 && f.y > 0.35 && f.y < 0.8 && world.y > 1.0) {
			float lit = step(0.72, hash(floor(cell) + side.xz * 7.0));
			base = vec3(0.05, 0.06, 0.08);
			glow = vec3(1.0, 0.62, 0.25) * lit * 0.9;
		}
	} else {
		base *= 0.6;
	}
	ALBEDO = base;
	EMISSION = glow + base * 0.12;
	ROUGHNESS = 0.95;
}
"""

var _player: Player
var _camera: Camera3D
var _building_material := ShaderMaterial.new()
var _data: SaveData
var _save_wait := 0.0
var _trader_position := Vector3.ZERO
var _scrap_positions: Array[Vector3] = []
## Position of every marked map letter, used by story.json.
var _spots := {}
var _hide_positions: Array[Vector3] = []
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	_build_environment()
	_build_map()
	var decor := Decor.new()
	add_child(decor)
	decor.build(MAP)
	_build_camera_and_hud()


func _process(delta: float) -> void:
	_flicker_lamps()
	_save_wait += delta
	if _save_wait >= 3.0:
		_save_wait = 0.0
		_data.position = _player.position
		_data.save()
	_building_material.set_shader_parameter("player_pos", _player.position)
	var target := _player.position + CAMERA_OFFSET
	_camera.position = _camera.position.lerp(target, 1.0 - exp(-8.0 * delta))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.36, 0.38)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.11, 0.07)
	env.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	# Cold, dim light leaking from above; gives walls and characters shadows.
	var sky := DirectionalLight3D.new()
	sky.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	sky.light_color = Color(0.5, 0.65, 1.0)
	sky.light_energy = 0.45
	sky.shadow_enabled = true
	sky.directional_shadow_max_distance = 30.0
	add_child(sky)


func _flicker_lamps() -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i in _lamps.size():
		var wave := sin(time * 7.0 + i * 2.1) * sin(time * 13.0 + i)
		_lamps[i].light_energy = 2.4 + wave * 0.25


func _build_map() -> void:
	var floor_mesh := _box_mesh(Vector3(TILE, 0.2, TILE), Color(0.75, 0.72, 0.7))
	_paint(floor_mesh.material, "res://tex_floor.jpg", 0.25, Vector3.ZERO)
	var road_mesh := _box_mesh(Vector3(TILE, 0.2, TILE), Color(0.17, 0.16, 0.17))
	var dash_mesh := _box_mesh(Vector3(0.18, 0.02, 1.0), Color(0.9, 0.7, 0.2))
	var cross_mesh := _box_mesh(Vector3(1.0, 0.02, 0.18), Color(0.9, 0.7, 0.2))
	# A one-unit box, stretched to the height of each building.
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(TILE, 1.0, TILE)
	var shader := Shader.new()
	shader.code = BUILDING_SHADER
	_building_material.shader = shader
	wall_mesh.material = _building_material
	var floors := {}
	var walls := {}
	var roads := {}
	var dashes := {}
	var crosses := {}
	var wall_body := StaticBody3D.new()
	add_child(wall_body)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(TILE, 2.0, TILE)

	for z in MAP.size():
		for x in MAP[z].length():
			var cell: String = MAP[z][x]
			var pos := Vector3(x * TILE, 0.0, z * TILE)
			var chunk := Vector2i(x / CHUNK, z / CHUNK)
			# Pavement beside buildings, asphalt in the open.
			var paved := _touches_building(x, z)
			_queue(floors if paved else roads, chunk, pos + Vector3.DOWN * 0.1)
			if cell != "#":
				if x in STREET_COLUMNS and not z in STREET_ROWS:
					_queue(dashes, chunk, pos + Vector3.UP * 0.02)
				elif z in STREET_ROWS and not x in STREET_COLUMNS:
					_queue(crosses, chunk, pos + Vector3.UP * 0.02)
			if cell != "#" and cell != ".":
				_spots[cell] = pos
			match cell:
				"H":
					_hide_positions.append(pos)
				"S":
					_scrap_positions.append(pos)
				"T":
					_trader_position = pos
				"#":
					var height := _building_height(x, z)
					var block := Basis.from_scale(Vector3(1.0, height, 1.0))
					_queue(walls, chunk, Transform3D(block, pos + Vector3.UP * height * 0.5))
					_add_collision(wall_body, wall_shape, pos + Vector3.UP)
				"L":
					_add_lamp(pos + Vector3.UP * 2.2)
				"P":
					_player = Player.new()
					_player.position = pos
					add_child(_player)
	_add_batches(floor_mesh, floors)
	_add_batches(wall_mesh, walls)
	_add_batches(road_mesh, roads)
	_add_batches(dash_mesh, dashes)
	_add_batches(cross_mesh, crosses)


func _paint(material: StandardMaterial3D, path: String, scale_by: float,
		offset: Vector3) -> void:
	material.albedo_texture = load(path)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale_by
	material.uv1_offset = offset


func _box_mesh(size: Vector3, color: Color) -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


func _walkable(pos: Vector3) -> bool:
	if pos == Vector3.INF:
		return false
	var x := roundi(pos.x / TILE)
	var z := roundi(pos.z / TILE)
	return z >= 0 and z < MAP.size() and x >= 0 and x < MAP[z].length() and MAP[z][x] != "#"


func _touches_building(x: int, z: int) -> bool:
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var row: String = MAP[clampi(z + dz, 0, MAP.size() - 1)]
			if row[clampi(x + dx, 0, row.length() - 1)] == "#":
				return true
	return false


## Outer edge and the walls of the collapsed yard stay low.
func _building_height(x: int, z: int) -> float:
	if x < 1 or z < 1 or x >= MAP[z].length() - 1 or z >= MAP.size() - 1:
		return 4.0
	if x >= 4 and x <= 12 and z >= 4 and z <= 10:
		return 2.0
	return 2.5 + float((x / 5 * 7 + z / 4 * 3) % 4)


## Takes a position, or a full transform for stretched meshes.
func _queue(batches: Dictionary, chunk: Vector2i, pos: Variant) -> void:
	if not batches.has(chunk):
		batches[chunk] = []
	batches[chunk].append(pos)


## One draw call per chunk instead of one per tile.
func _add_batches(mesh: Mesh, batches: Dictionary) -> void:
	for positions: Array in batches.values():
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = positions.size()
		for i in positions.size():
			var item: Variant = positions[i]
			multimesh.set_instance_transform(i,
					item if item is Transform3D else Transform3D(Basis.IDENTITY, item))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		add_child(instance)


func _add_collision(body: StaticBody3D, shape: Shape3D, pos: Vector3) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = pos
	body.add_child(collision)


func _add_lamp(pos: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = Color(1.0, 0.7, 0.35)
	lamp.light_energy = 2.0
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 1.3
	add_child(lamp)
	_lamps.append(lamp)

	var bulb_material := StandardMaterial3D.new()
	bulb_material.albedo_color = Color(1.0, 0.75, 0.4)
	bulb_material.emission_enabled = true
	bulb_material.emission = Color(1.0, 0.65, 0.3)
	bulb_material.emission_energy_multiplier = 3.0
	var bulb := SphereMesh.new()
	bulb.radius = 0.18
	bulb.height = 0.36
	bulb.material = bulb_material
	var instance := MeshInstance3D.new()
	instance.mesh = bulb
	instance.position = pos
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _build_camera_and_hud() -> void:
	var data := SaveData.new()
	data.load_game()
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.position = _player.position + CAMERA_OFFSET
	add_child(_camera)
	_camera.look_at(_player.position)

	var layer := CanvasLayer.new()
	add_child(layer)
	var joystick := Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(joystick)
	_player.joystick = joystick

	var title := Label.new()
	title.text = "THE UNDERGROUND v0.33"
	title.position = Vector2(24, 16)
	title.add_theme_font_size_override("font_size", 28)
	layer.add_child(title)
	var scrap := Scrap.new()
	add_child(scrap)
	scrap.setup(_player, layer, _scrap_positions, data.inventory)
	var shop := Shop.new()
	shop.position = _trader_position
	add_child(shop)
	shop.setup(_player, scrap, layer, data)
	var drone := Drone.new()
	add_child(drone)
	drone.setup(_player, scrap, layer, data, _hide_positions, [_spots["1"], _spots["2"]])
	# The deep tunnels behind the gate have their own patrol.
	var deep := Drone.new()
	add_child(deep)
	deep.setup(_player, scrap, layer, data, _hide_positions, [_spots["3"], _spots["4"]], false)
	deep.active = true
	var quest := Quest.new()
	add_child(quest)
	quest.setup(_player, scrap, shop, layer, data, _spots, drone)
	var workshop := Workshop.new()
	add_child(workshop)
	workshop.deep = deep
	workshop.setup(_player, scrap, drone, layer, data, _spots["W"])
	var minimap := Minimap.new()
	minimap.setup(MAP, TILE, _player, quest)
	layer.add_child(minimap)
	_data = data
	# After the drones, which remember the start as the place to send you back.
	if _walkable(data.position):
		_player.position = data.position
		_camera.position = data.position + CAMERA_OFFSET
	add_child(Menu.new())
	# Above the menu, so portrait always shows the notice.
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_add_rotate_notice(top)


## iOS Safari cannot lock orientation, so cover the game while in portrait.
func _add_rotate_notice(layer: CanvasLayer) -> void:
	var notice := ColorRect.new()
	notice.color = Color(0.03, 0.03, 0.05)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.set_anchors_preset(Control.PRESET_FULL_RECT)
	var text := Label.new()
	text.text = Story.text("rotate")
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 80)
	notice.add_child(text)
	layer.add_child(notice)

	var update := func() -> void:
		var view := get_viewport().get_visible_rect().size
		notice.visible = view.y > view.x
	get_viewport().size_changed.connect(update)
	update.call()
