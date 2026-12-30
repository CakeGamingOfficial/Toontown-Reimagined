extends Node3D

## The finished blueprint, torn into the eight pieces it was found in. The drawing is on the
## front. On the back, every piece has a bit of the signature, which lights up one at a time.

const ACROSS := 4
const DOWN := 2
const SIZE := Vector2(10.2, 6.8)
const _ART := "res://assets/ending/"
const _FRONT := "shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform float power = 1.0;
void fragment() {
	vec3 c = texture(art, UV).rgb;
	float ink = smoothstep(0.35, 0.8, c.r);
	ALBEDO = mix(c * mix(0.62, 1.0, power), c * mix(0.5, 1.0, power) + vec3(0.10, 0.22, 0.12) * power, ink);
}"
const _BACK := "shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic;
uniform float lit = 0.0;
void fragment() {
	vec3 paper = texture(art, UV).rgb;
	float line = texture(ink, UV).a;
	float halo = textureLod(ink, UV, 5.0).a;
	vec3 faint = mix(paper, vec3(0.05, 0.08, 0.22), line * 0.07);
	vec3 gold = mix(paper * 0.42 + vec3(1.0, 0.62, 0.12) * halo * 0.75, vec3(1.0, 0.86, 0.36), line);
	ALBEDO = mix(faint, gold, lit);
}"

var _pieces: Array[MeshInstance3D] = []
var _fronts: Array[ShaderMaterial] = []
var _backs: Array[ShaderMaterial] = []
static var _front_code: Shader
static var _back_code: Shader


func _init() -> void:
	if _front_code == null:
		_front_code = Shader.new()
		_front_code.code = _FRONT
		_back_code = Shader.new()
		_back_code.code = _BACK
	for index: int in ACROSS * DOWN:
		var front := ShaderMaterial.new()
		front.shader = _front_code
		front.set_shader_parameter("art", load(_ART + "blueprint_front.png"))
		var back := ShaderMaterial.new()
		back.shader = _back_code
		back.set_shader_parameter("art", load(_ART + "blueprint_back.png"))
		back.set_shader_parameter("ink", load(_ART + "signature.png"))
		var piece := MeshInstance3D.new()
		var home := _middle(index)
		piece.mesh = _mesh(_outline(index), home, front, back)
		piece.position = Vector3(home.x, home.y, 0.0)
		piece.set_meta("home", piece.position)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		_pieces.append(piece)
		_fronts.append(front)
		_backs.append(back)


func pieces() -> Array[MeshInstance3D]:
	return _pieces


## How brightly the drawing glows, from 0 to 1.
func set_power(amount: float) -> void:
	for front: ShaderMaterial in _fronts:
		front.set_shader_parameter("power", amount)


## The signature on one piece, in the order it is read from the back.
func light(index: int, amount: float) -> void:
	_backs[index].set_shader_parameter("lit", amount)


func light_all(amount: float) -> void:
	for index: int in _backs.size():
		light(index, amount)


## Which piece is in a column and a row of the back, once the board has been flipped over.
static func from_back(column: int, row: int) -> int:
	return (DOWN - 1 - row) * ACROSS + column


static func _middle(index: int) -> Vector2:
	var cell := Vector2(SIZE.x / ACROSS, SIZE.y / DOWN)
	return Vector2((index % ACROSS + 0.5) * cell.x - SIZE.x * 0.5, SIZE.y * 0.5 - (floori(float(index) / ACROSS) + 0.5) * cell.y)


## One torn edge between two corners. Both pieces that share it get the same one.
static func _tear(from: Vector2, to: Vector2, straight: bool) -> PackedVector2Array:
	var line := PackedVector2Array([from])
	if not straight:
		var luck := RandomNumberGenerator.new()
		luck.seed = roundi(from.x * 131.0 + from.y * 717.0 + to.x * 37.0 + to.y * 11.0) + 5000
		var off := (to - from).orthogonal().normalized()
		var bend := luck.randf_range(-0.3, 0.3)
		for step: int in range(1, 14):
			var along := step / 14.0
			line.append(from.lerp(to, along) + off * (sin(along * PI) * bend + luck.randf_range(-0.07, 0.07)))
	return line


static func _outline(index: int) -> PackedVector2Array:
	var cell := Vector2(SIZE.x / ACROSS, SIZE.y / DOWN)
	var column := index % ACROSS
	var row := floori(float(index) / ACROSS)
	var left := column * cell.x - SIZE.x * 0.5
	var top := SIZE.y * 0.5 - row * cell.y
	var a := Vector2(left, top)
	var b := Vector2(left + cell.x, top)
	var c := Vector2(left + cell.x, top - cell.y)
	var d := Vector2(left, top - cell.y)
	var shape := _tear(a, b, row == 0)
	shape.append_array(_tear(b, c, column == ACROSS - 1))
	var under := _tear(d, c, row == DOWN - 1)
	under.append(c)
	under.reverse()
	shape.append_array(under.slice(0, under.size() - 1))
	var beside := _tear(a, d, column == 0)
	beside.append(d)
	beside.reverse()
	shape.append_array(beside.slice(0, beside.size() - 1))
	return shape


static func _mesh(shape: PackedVector2Array, middle: Vector2, front: Material, back: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var order := Geometry2D.triangulate_polygon(shape)
	for side: int in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: int in range(0, order.size(), 3):
			var a := shape[order[corner]]
			var b := shape[order[corner + 1]]
			var c := shape[order[corner + 2]]
			# Clockwise is the front of a triangle.
			var clockwise := (b - a).cross(c - a) < 0.0
			var ordered := PackedVector2Array([a, b, c]) if clockwise == (side == 0) else PackedVector2Array([a, c, b])
			for spot: Vector2 in ordered:
				# The board turns over like a page on a clipboard, so the back is upside down.
				var high := spot.y / SIZE.y
				tool.set_uv(Vector2(0.5 + spot.x / SIZE.x, 0.5 - high if side == 0 else 0.5 + high))
				tool.set_normal(Vector3.BACK if side == 0 else Vector3.FORWARD)
				tool.add_vertex(Vector3(spot.x - middle.x, spot.y - middle.y, 0.02 if side == 0 else -0.02))
		tool.set_material(front if side == 0 else back)
		tool.commit(mesh)
	return mesh
