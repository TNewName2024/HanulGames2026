class_name Classroom
extends Node3D
## The classroom from the photos, built from meshes. Static parts are merged per material.

const COL_X: Array[float] = [-3.1, -1.55, 0.0, 1.55, 3.1]
const ROW_Z: Array[float] = [-2.3, -1.05, 0.2, 1.45, 2.7, 3.95]
const PLAYER_COL := 2
const PLAYER_ROW := 5
const FRONT := -5.6
const BACK := 6.6
const HALF := 4.7
const HEIGHT := 3.15

var font: Font
var heads: Array[Node3D] = []
var desk_count := 0

var _mats: Dictionary = {}
var _batches: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _stare := 0.0
var _stare_goal := 0.0
var _turn: Array[float] = []
var _time := 0.0

func _ready() -> void:
	_rng.seed = 7
	_build_room()
	_build_front()
	_build_left_windows()
	_build_right_wall()
	_build_ceiling()
	var head_meshes: Array[ArrayMesh] = [_head_mesh(0), _head_mesh(1), _head_mesh(2)]
	for c in COL_X.size():
		for r in ROW_Z.size():
			var p := Vector3(COL_X[c], 0.0, ROW_Z[r])
			_desk(p)
			_chair(p + Vector3(0, 0, 0.48))
			desk_count += 1
			if c == PLAYER_COL and r == PLAYER_ROW:
				continue
			_student(p + Vector3(0, 0, 0.45), head_meshes)
	_commit()

## Everyone turns round to look at the player, or back to the front.
func stare(on: bool) -> void:
	_stare_goal = 1.0 if on else 0.0

func _process(delta: float) -> void:
	_time += delta
	_stare = move_toward(_stare, _stare_goal, delta * 3.2)
	for i in heads.size():
		var k := clampf(_stare * 1.6 - _turn[i] * 0.6, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		var h := heads[i]
		var to_me := Vector3(COL_X[PLAYER_COL], 0, ROW_Z[PLAYER_ROW] + 1.4) - h.position
		var yaw := atan2(-to_me.x, -to_me.z)
		var idle := sin(_time * 0.7 + i * 2.1) * 0.12
		h.rotation.y = lerp_angle(idle, yaw, k)

# ---------------------------------------------------------------- helpers

func mat(color: Color, rough := 0.75, metal := 0.0, unshaded := false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color.to_html(), rough, metal, unshaded]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]

func _add(mesh: Mesh, xform: Transform3D, material: Material, shadow := true) -> void:
	var key := [material, shadow]
	if not _batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = st
	var tool: SurfaceTool = _batches[key]
	tool.append_from(mesh, 0, xform)

func _commit() -> void:
	for key: Array in _batches:
		var tool: SurfaceTool = _batches[key]
		var mi := MeshInstance3D.new()
		mi.mesh = tool.commit()
		mi.material_override = key[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_batches.clear()

func box(pos: Vector3, size: Vector3, color: Color, shadow := false, rot := Vector3.ZERO, unshaded := false) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(m, Transform3D(Basis.from_euler(rot), pos), mat(color, 0.75, 0.0, unshaded), shadow)

func _cyl(pos: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO, shadow := true) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 8
	m.rings = 1
	_add(m, Transform3D(Basis.from_euler(rot), pos), mat(color, 0.45, 0.2), shadow)

func _capsule(pos: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO, flat := 1.0) -> void:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 4
	var b := Basis.from_euler(rot) * Basis.from_scale(Vector3(1, 1, flat))
	_add(m, Transform3D(b, pos), mat(color, 0.85), true)

func text3d(text: String, pos: Vector3, height: float, color: Color, yaw := 0.0, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 64
	l.pixel_size = height / 64.0
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = yaw
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	if width > 0.0 and font:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 64).x * l.pixel_size
		if w > width:
			l.pixel_size *= width / w
	add_child(l)
	return l

# ---------------------------------------------------------------- room

func _floor_texture() -> ImageTexture:
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	img.fill(Color("aeb0ad"))
	for i in 5200:
		var v := _rng.randf()
		var c := Color("8f928f") if v < 0.45 else (Color("d9dad6") if v < 0.9 else Color("77736c"))
		var x := _rng.randi_range(0, 254)
		var y := _rng.randi_range(0, 254)
		img.set_pixel(x, y, c)
		if v < 0.2:
			img.set_pixel(x + 1, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _build_room() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(HALF * 2.0, BACK - FRONT)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = _floor_texture()
	fm.uv1_scale = Vector3(5, 6.5, 1)
	fm.roughness = 0.35
	var mi := MeshInstance3D.new()
	mi.mesh = floor_mesh
	mi.material_override = fm
	mi.position = Vector3(0, 0, (FRONT + BACK) * 0.5)
	add_child(mi)

	var wall := Color("cdd3d1")
	var mint := Color("93c4aa")
	var depth := BACK - FRONT
	var mid := (FRONT + BACK) * 0.5
	box(Vector3(0, HEIGHT * 0.5, FRONT - 0.1), Vector3(HALF * 2 + 0.4, HEIGHT, 0.2), wall)
	box(Vector3(0, HEIGHT * 0.5, BACK + 0.1), Vector3(HALF * 2 + 0.4, HEIGHT, 0.2), wall)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (HALF + 0.1), HEIGHT * 0.5, mid), Vector3(0.2, HEIGHT, depth), wall)
		box(Vector3(s * (HALF - 0.01), 0.48, mid), Vector3(0.02, 0.96, depth), mint)
		box(Vector3(s * (HALF - 0.02), 0.05, mid), Vector3(0.04, 0.1, depth), Color("4b5450"))
	box(Vector3(0, 0.48, FRONT + 0.01), Vector3(HALF * 2, 0.96, 0.02), mint)
	box(Vector3(0, 0.05, FRONT + 0.03), Vector3(HALF * 2, 0.1, 0.02), Color("4b5450"))
	# pillar on the left, as in the photo
	box(Vector3(-HALF + 0.12, HEIGHT * 0.5, -3.55), Vector3(0.24, HEIGHT, 0.55), wall, true)
	box(Vector3(-HALF + 0.245, 0.48, -3.55), Vector3(0.02, 0.96, 0.56), mint)

func _build_front() -> void:
	var z := FRONT + 0.04
	var ink := Color("2c3036")
	# whiteboard
	box(Vector3(-0.75, 1.72, z), Vector3(3.5, 1.5, 0.05), Color("8d9498"))
	box(Vector3(-0.75, 1.72, z + 0.02), Vector3(3.4, 1.4, 0.04), Color("f7f9f8"))
	box(Vector3(-0.75, 0.95, z + 0.07), Vector3(3.3, 0.04, 0.1), Color("9aa0a4"))
	text3d("3. 알고리즘과 순서도", Vector3(-1.35, 2.22, z + 0.06), 0.17, Color("1f4f9a"))
	text3d("입력 - 처리 - 출력", Vector3(-1.45, 1.93, z + 0.06), 0.14, ink)
	text3d("for i in range(10):", Vector3(-1.55, 1.64, z + 0.06), 0.12, ink)
	text3d("수업 중 게임 금지!", Vector3(-1.45, 1.3, z + 0.06), 0.15, Color("c63b32"))
	box(Vector3(0.55, 1.55, z + 0.06), Vector3(0.34, 0.44, 0.01), Color("ffffff"))
	# electronic board with today's slide
	box(Vector3(2.35, 1.72, z + 0.03), Vector3(2.5, 1.55, 0.08), Color("23262b"))
	box(Vector3(2.35, 1.72, z + 0.08), Vector3(2.34, 1.39, 0.02), Color("f8e7f6"), false, Vector3.ZERO, true)
	text3d("정보 시간입니다", Vector3(2.35, 2.12, z + 0.11), 0.25, ink, 0.0, 2.1)
	text3d("- 순서도로 생각하기 -", Vector3(2.35, 1.82, z + 0.11), 0.15, Color("554a66"))
	var flow := [Color("7fc6a4"), Color("f2c14e"), Color("ee7b6c")]
	for i in 3:
		box(Vector3(1.7 + i * 0.65, 1.4, z + 0.1), Vector3(0.45, 0.24, 0.01), flow[i], false, Vector3.ZERO, true)
		text3d(["시작", "생각", "끝"][i], Vector3(1.7 + i * 0.65, 1.4, z + 0.12), 0.13, ink)
	# TV in the top left corner
	box(Vector3(-3.55, 2.4, z + 0.2), Vector3(1.6, 0.95, 0.09), Color("1b1d21"), true)
	box(Vector3(-3.55, 2.4, z + 0.255), Vector3(1.5, 0.85, 0.01), Color("eef1f6"), false, Vector3.ZERO, true)
	text3d("정보 3차시", Vector3(-3.55, 2.55, z + 0.28), 0.2, ink)
	text3d("알고리즘 놀이", Vector3(-3.55, 2.27, z + 0.28), 0.15, Color("3a6ea5"))
	_cyl(Vector3(-3.55, 3.0, z + 0.2), 0.03, 0.4, Color("33363a"))
	# flag and framed mottos
	box(Vector3(0.35, 2.8, z), Vector3(0.62, 0.42, 0.03), Color("6b6256"))
	box(Vector3(0.35, 2.8, z + 0.02), Vector3(0.56, 0.36, 0.02), Color.WHITE, false, Vector3.ZERO, true)
	_disc(Vector3(0.35, 2.8, z + 0.035), 0.09, Color("cd2e3a"), false)
	_disc(Vector3(0.35, 2.8, z + 0.036), 0.09, Color("0047a0"), true)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			box(Vector3(0.35 + sx * 0.18, 2.8 + sy * 0.1, z + 0.036), Vector3(0.08, 0.055, 0.004), Color("222222"), false, Vector3(0, 0, -sx * sy * 0.6), true)
	for data: Array in [[-1.0, "바른 마음"], [1.7, "성실 · 창조"]]:
		box(Vector3(data[0], 2.78, z), Vector3(0.75, 0.34, 0.03), Color("8a7a5c"))
		box(Vector3(data[0], 2.78, z + 0.02), Vector3(0.69, 0.28, 0.02), Color("f4f1e6"))
		text3d(data[1], Vector3(data[0], 2.78, z + 0.045), 0.13, ink)
	# banner
	box(Vector3(4.12, 1.9, z), Vector3(1.0, 0.62, 0.03), Color("fdfdf8"))
	box(Vector3(4.12, 2.16, z + 0.02), Vector3(1.0, 0.1, 0.01), Color("f4b63f"))
	box(Vector3(4.12, 1.64, z + 0.02), Vector3(1.0, 0.1, 0.01), Color("f4b63f"))
	text3d("학습코칭 프로그램", Vector3(4.12, 1.9, z + 0.04), 0.17, Color("1c56a8"), 0.0, 0.9)
	# digital clock
	box(Vector3(2.9, 2.82, z), Vector3(0.46, 0.2, 0.06), Color("17181b"))
	text3d("2:40", Vector3(2.9, 2.82, z + 0.05), 0.15, Color("ff4238"))
	# teacher's platform, desk and cabinet
	box(Vector3(-0.3, 0.05, FRONT + 0.75), Vector3(5.2, 0.1, 1.4), Color("9c7a55"), true)
	box(Vector3(2.45, 0.6, -4.55), Vector3(1.0, 1.0, 0.55), Color("c39561"), true)
	box(Vector3(2.45, 1.13, -4.55), Vector3(1.1, 0.06, 0.62), Color("a97a48"), true)
	box(Vector3(2.3, 1.17, -4.5), Vector3(0.42, 0.02, 0.3), Color("b7bcc2"), true)
	box(Vector3(2.3, 1.31, -4.66), Vector3(0.42, 0.28, 0.02), Color("b7bcc2"), true, Vector3(-0.2, 0, 0))
	box(Vector3(-3.7, 0.65, -4.8), Vector3(0.75, 1.3, 0.55), Color("e9ebe9"), true)
	box(Vector3(-3.7, 1.33, -4.8), Vector3(0.8, 0.05, 0.6), Color("cfd3d1"), true)
	box(Vector3(-3.55, 1.45, -4.8), Vector3(0.3, 0.2, 0.18), Color("222327"), true)

func _disc(pos: Vector3, radius: float, color: Color, lower: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := 0.0 if lower else PI
	for i in 12:
		var a := from + PI * i / 12.0
		var b := from + PI * (i + 1) / 12.0
		for v: Vector3 in [Vector3.ZERO, Vector3(cos(a), -sin(a), 0) * radius, Vector3(cos(b), -sin(b), 0) * radius]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(v)
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := mat(color, 1.0, 0.0, true).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	add_child(mi)

func _outside_texture() -> ImageTexture:
	var img := Image.create_empty(256, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		img.fill_rect(Rect2i(0, y, 256, 1), Color("cfe8f5").lerp(Color("eef6ea"), y / 127.0))
	var greens := [Color("3f7a3a"), Color("5d9a48"), Color("86b95c"), Color("2f5f34"), Color("a8cf74")]
	for i in 900:
		var x := _rng.randi_range(0, 255)
		var y := int(40 + pow(_rng.randf(), 0.7) * 85 + sin(x * 0.05) * 14)
		var r := _rng.randi_range(2, 7)
		var c: Color = greens[_rng.randi() % greens.size()]
		for dy in range(-r, r + 1):
			var w := int(sqrt(float(r * r - dy * dy)))
			var rect := Rect2i(x - w, y + dy, w * 2 + 1, 1).intersection(Rect2i(0, 0, 256, 128))
			if rect.has_area():
				img.fill_rect(rect, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _build_left_windows() -> void:
	var x := -HALF + 0.02
	var glass := StandardMaterial3D.new()
	glass.albedo_texture = _outside_texture()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var frame := Color("8e9a98")
	for i in 4:
		var z := -2.3 + i * 2.2
		var quad := QuadMesh.new()
		quad.size = Vector2(1.95, 1.6)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = glass
		mi.position = Vector3(x + 0.005, 1.95, z)
		mi.rotation.y = PI * 0.5
		add_child(mi)
		for dy: float in [-0.82, 0.3, 0.82]:
			box(Vector3(x + 0.04, 1.95 + dy, z), Vector3(0.07, 0.07, 2.05), frame)
		for dz: float in [-1.0, 0.0, 1.0]:
			box(Vector3(x + 0.04, 1.95, z + dz), Vector3(0.08, 1.68, 0.07), frame)
		box(Vector3(x + 0.1, 1.08, z), Vector3(0.2, 0.05, 2.1), Color("d9dcda"))
		# striped blind
		var drop: int = [13, 6, 4, 4][i]
		for k in drop:
			var shade := Color("a3a9ab") if k % 2 == 0 else Color("c9cdce")
			box(Vector3(x + 0.11, 2.76 - k * 0.1, z), Vector3(0.015, 0.095, 2.0), shade)
		box(Vector3(x + 0.11, 2.84, z), Vector3(0.09, 0.09, 2.05), Color("e6e8e8"))

func _build_right_wall() -> void:
	var x := HALF - 0.02
	var wood := Color("b9713a")
	for z: float in [-4.1, 4.9]:
		box(Vector3(x, 1.15, z), Vector3(0.06, 2.3, 1.05), Color("8d5128"))
		box(Vector3(x - 0.03, 1.13, z), Vector3(0.03, 2.2, 0.92), wood)
		box(Vector3(x - 0.05, 1.6, z + 0.12), Vector3(0.01, 0.6, 0.28), Color("9fc4cc"))
		_cyl(Vector3(x - 0.09, 1.05, z - 0.32), 0.022, 0.16, Color("c9ccd0"), Vector3(PI * 0.5, 0, 0), false)
		box(Vector3(x, 2.65, z), Vector3(0.05, 0.55, 1.05), Color("9fb8bf"))
	for z: float in [-1.9, 1.7]:
		box(Vector3(x, 1.95, z), Vector3(0.04, 1.55, 2.55), Color("e9ebea"))
		for k in 3:
			box(Vector3(x - 0.02, 1.68, z - 0.82 + k * 0.82), Vector3(0.03, 0.9, 0.76), Color("94b2bc"))
			box(Vector3(x - 0.02, 2.45, z - 0.82 + k * 0.82), Vector3(0.03, 0.44, 0.76), Color("b4ccd2"))
	# calendar between the windows
	box(Vector3(x - 0.02, 2.15, -0.15), Vector3(0.02, 0.72, 0.52), Color("fbfaf5"))
	box(Vector3(x - 0.035, 2.44, -0.15), Vector3(0.01, 0.12, 0.52), Color("d8483e"))
	text3d("12월", Vector3(x - 0.05, 2.22, -0.15), 0.18, Color("2a2a2a"), -PI * 0.5)
	for r in 4:
		for c in 6:
			box(Vector3(x - 0.035, 2.05 - r * 0.07, -0.34 + c * 0.076), Vector3(0.008, 0.03, 0.035), Color("6d7278"))

func _build_ceiling() -> void:
	box(Vector3(0, HEIGHT + 0.1, (FRONT + BACK) * 0.5), Vector3(HALF * 2 + 0.4, 0.2, BACK - FRONT), Color("c4c8c7"), false, Vector3.ZERO, true)
	for x: float in [-2.8, 0.2, 3.0]:
		for z: float in [-3.6, -0.8, 2.0, 4.8]:
			box(Vector3(x, HEIGHT - 0.01, z), Vector3(1.25, 0.04, 0.3), Color("9a9e9e"))
			box(Vector3(x, HEIGHT - 0.04, z), Vector3(1.18, 0.03, 0.22), Color("fffdf4"), false, Vector3.ZERO, true)
	box(Vector3(1.5, HEIGHT - 0.06, -2.2), Vector3(0.95, 0.12, 0.95), Color("eceeee"))
	for k in 5:
		box(Vector3(1.5, HEIGHT - 0.125, -2.5 + k * 0.15), Vector3(0.6, 0.01, 0.05), Color("5d6266"))

# ---------------------------------------------------------------- furniture and people

func _desk(p: Vector3) -> void:
	var lime := Color("bfd36c")
	var rim := Color("33383a")
	var steel := Color("d5d8da")
	box(p + Vector3(0, 0.72, 0), Vector3(0.92, 0.04, 0.56), rim, true)
	box(p + Vector3(0, 0.745, 0), Vector3(0.87, 0.015, 0.51), lime)
	box(p + Vector3(0, 0.62, -0.02), Vector3(0.74, 0.1, 0.4), Color("596064"), true)
	for s: float in [-1.0, 1.0]:
		_cyl(p + Vector3(s * 0.38, 0.37, -0.1), 0.025, 0.7, steel)
		box(p + Vector3(s * 0.38, 0.03, 0.0), Vector3(0.05, 0.04, 0.55), steel, true)
		box(p + Vector3(s * 0.38, 0.03, 0.27), Vector3(0.065, 0.055, 0.07), rim)
		box(p + Vector3(s * 0.38, 0.03, -0.27), Vector3(0.065, 0.055, 0.07), rim)
	# things on the desk
	var roll := _rng.randf()
	if roll < 0.65:
		box(p + Vector3(_rng.randf_range(-0.2, 0.2), 0.758, -0.04), Vector3(0.22, 0.006, 0.3), Color("fbfbf7"), false, Vector3(0, _rng.randf_range(-0.4, 0.4), 0))
	if roll > 0.45:
		var cols := [Color("f29bb5"), Color("7aa7e0"), Color("f2d16b"), Color("e9e9e9")]
		_capsule(p + Vector3(0.28, 0.79, -0.12), 0.035, 0.22, cols[_rng.randi() % cols.size()], Vector3(0, 0, PI * 0.5))

func _chair(p: Vector3) -> void:
	var lime := Color("b3c862")
	var steel := Color("d5d8da")
	var rim := Color("303436")
	box(p + Vector3(0, 0.44, 0), Vector3(0.44, 0.045, 0.4), lime, true)
	box(p + Vector3(0, 0.76, 0.225), Vector3(0.45, 0.24, 0.035), lime, true)
	box(p + Vector3(0, 0.83, 0.245), Vector3(0.13, 0.04, 0.008), Color("5f6b30"))
	for s: float in [-1.0, 1.0]:
		_cyl(p + Vector3(s * 0.18, 0.54, 0.215), 0.02, 0.34, steel)
		_cyl(p + Vector3(s * 0.2, 0.22, 0.14), 0.022, 0.42, steel)
		box(p + Vector3(s * 0.2, 0.03, 0.02), Vector3(0.045, 0.035, 0.48), steel, true)
		box(p + Vector3(s * 0.2, 0.03, 0.27), Vector3(0.06, 0.05, 0.06), rim)
		box(p + Vector3(s * 0.2, 0.03, -0.22), Vector3(0.06, 0.05, 0.06), rim)

func _student(p: Vector3, head_meshes: Array[ArrayMesh]) -> void:
	var tops := [Color("232c44"), Color("232c44"), Color("232c44"), Color("1d1f26"), Color("8fb2d4"), Color("e8e6e0"), Color("3c5378"), Color("d8cbb4")]
	var top: Color = tops[_rng.randi() % tops.size()]
	var skin := Color("eebd99")
	_capsule(p + Vector3(0, 0.78, -0.02), 0.19, 0.62, top, Vector3(-0.08, 0, 0), 0.72)
	for s: float in [-1.0, 1.0]:
		_capsule(p + Vector3(s * 0.21, 0.84, -0.1), 0.062, 0.36, top, Vector3(0.6, 0, s * 0.2))
		_capsule(p + Vector3(s * 0.19, 0.775, -0.3), 0.048, 0.3, top, Vector3(PI * 0.5, s * 0.5, 0))
		_capsule(p + Vector3(s * 0.11, 0.778, -0.45), 0.038, 0.1, skin, Vector3(PI * 0.5, 0, 0))
		_capsule(p + Vector3(s * 0.11, 0.5, -0.2), 0.085, 0.46, Color("20242e"), Vector3(PI * 0.5, 0, 0))
		_capsule(p + Vector3(s * 0.11, 0.27, -0.4), 0.07, 0.46, Color("20242e"))
		box(p + Vector3(s * 0.11, 0.04, -0.44), Vector3(0.11, 0.08, 0.2), Color("e9e9e9"), true)
	if _rng.randf() < 0.45:
		var bags := [Color("17181c"), Color("17181c"), Color("3a3f4d"), Color("7d2f3a")]
		var bag: Color = bags[_rng.randi() % bags.size()]
		_capsule(p + Vector3(0.02, 0.62, 0.36), 0.17, 0.46, bag, Vector3.ZERO, 0.6)
		_capsule(p + Vector3(0.02, 0.53, 0.45), 0.11, 0.26, bag.lightened(0.08), Vector3(0, 0, PI * 0.5), 0.5)
	var head := MeshInstance3D.new()
	head.mesh = head_meshes[_rng.randi() % head_meshes.size()]
	head.position = p + Vector3(0, 1.24, -0.06)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(head)
	heads.append(head)
	_turn.append(_rng.randf())

## Heads face -Z (the board). One surface with vertex colours, so a head is one draw.
func _head_mesh(style: int) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 8
	var source := ball.get_mesh_arrays()
	var verts: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(color: Color, at: Vector3, s: Vector3) -> void:
		for index: int in indices:
			st.set_color(color)
			st.set_normal((normals[index] / s).normalized())
			st.add_vertex(at + verts[index] * s)
	var skin := Color("eebd99")
	var hair: Color = [Color("1b1512"), Color("201816"), Color("34241a")][style]
	var face := Color("2a1b18")
	put.call(skin, Vector3.ZERO, Vector3(0.165, 0.17, 0.16))
	put.call(skin, Vector3(0, -0.15, 0.01), Vector3(0.06, 0.08, 0.06))
	put.call(hair, Vector3(0, 0.045, 0.04), Vector3(0.185, 0.165, 0.165))
	if style == 0:  # short
		put.call(hair, Vector3(0, -0.01, 0.06), Vector3(0.17, 0.13, 0.13))
		put.call(hair, Vector3(0.02, 0.13, -0.06), Vector3(0.14, 0.07, 0.12))
	elif style == 1:  # long
		put.call(hair, Vector3(0, -0.1, 0.075), Vector3(0.18, 0.24, 0.11))
		put.call(hair, Vector3(0, 0.1, -0.08), Vector3(0.16, 0.08, 0.1))
	else:  # bob
		put.call(hair, Vector3(0, -0.035, 0.06), Vector3(0.2, 0.15, 0.13))
		put.call(hair, Vector3(0, 0.09, -0.09), Vector3(0.17, 0.085, 0.09))
	for side: float in [-1.0, 1.0]:
		put.call(face, Vector3(side * 0.058, -0.012, -0.155), Vector3(0.02, 0.027, 0.012))
	put.call(face, Vector3(0, -0.082, -0.145), Vector3(0.027, 0.012, 0.012))
	st.index()
	var mesh := st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.6
	mesh.surface_set_material(0, material)
	return mesh
