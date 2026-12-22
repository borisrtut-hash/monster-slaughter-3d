extends RefCounted
class_name WolfBuilder

# =====================================================================
#  Три волка, собранные из примитивов Godot.
#  Стилизованные, но с мордой, ушами, пальцами, хвостом и одеждой.
#  Ноги на Y=0, лицом в +Z. Натуральный рост ~1.8–2.0 м.
# =====================================================================

static var _cache := {}

const NATURAL := {"skater": 1.85, "wolf": 1.98, "redhood": 1.82}

static func build(kind: String, target_height := 1.75) -> Node3D:
	var root := Node3D.new()
	var names := {"skater": "Wolf_Skater", "wolf": "Werewolf", "redhood": "Red_Hood_Wolf"}
	root.name = String(names.get(kind, "Wolf"))
	match kind:
		"skater":
			_skater(root)
			_detail_skater(root)
		"wolf":
			_werewolf(root)
			_detail_werewolf(root)
		"redhood":
			_redhood(root)
			_detail_redhood(root)
	var h := float(NATURAL.get(kind, 1.85))
	root.scale = Vector3.ONE * (target_height / h)
	return root

# ---------------------------------------------------------------- помощники
static func M(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), rough, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m

static func box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func sphere(p: Node3D, r: float, pos: Vector3, m: Material, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 18
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func capsule(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 6
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func cyl(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, sides := 16, top := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if top < 0 else top
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func cone(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, sides := 8) -> MeshInstance3D:
	return cyl(p, r, h, pos, m, rot, sides, 0.006)

static func torus(p: Node3D, major: float, minor: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = major
	tm.outer_radius = major + minor * 2.0
	tm.rings = 20
	tm.ring_segments = 8
	mi.mesh = tm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func limb(p: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, m: Material, sides := 10) -> MeshInstance3D:
	var d := b - a
	var mid := (a + b) * 0.5
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = ra
	cm.top_radius = rb
	cm.height = maxf(0.001, d.length())
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	var dir := d.normalized()
	var basis := Basis(Quaternion(Vector3.UP, dir))
	if dir.dot(Vector3.UP) < -0.999:
		basis = Basis(Vector3.RIGHT, PI)
	mi.transform = Transform3D(basis, mid)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func softlimb(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var d := b - a
	var mid := (a + b) * 0.5
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = maxf(d.length(), r * 2.1)
	cm.radial_segments = 12
	cm.rings = 5
	mi.mesh = cm
	mi.material_override = m
	var dir := d.normalized()
	var basis := Basis(Quaternion(Vector3.UP, dir))
	if dir.dot(Vector3.UP) < -0.999:
		basis = Basis(Vector3.RIGHT, PI)
	mi.transform = Transform3D(basis, mid)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

static func ear(p: Node3D, x: float, y: float, z: float, r: float, h: float, fur: Material, inner: Material, tilt := 0.0) -> void:
	cone(p, r, h, Vector3(x, y, z), fur, Vector3(0, 0, tilt), 5)
	cone(p, r * 0.58, h * 0.72, Vector3(x, y + 0.01, z + 0.035), inner, Vector3(0, 0, tilt), 5)

static func eyes(p: Node3D, y: float, z: float, spread: float, iris: Color, angry := false, size := 1.0) -> void:
	for sx in [-1.0, 1.0]:
		var x := float(sx) * spread
		sphere(p, 0.052 * size, Vector3(x, y, z), M(Color(0.93, 0.91, 0.84), 0.25), Vector3(1, 1, 0.55))
		sphere(p, 0.030 * size, Vector3(x, y, z + 0.030), M(iris, 0.3), Vector3(1, 1, 0.45))
		sphere(p, 0.013 * size, Vector3(x, y, z + 0.045), M(Color(0.02, 0.02, 0.02), 0.2), Vector3(1, 1, 0.5))
		sphere(p, 0.006 * size, Vector3(x - 0.010, y + 0.010, z + 0.052), M(Color(1, 1, 1), 0.1))
		if angry:
			box(p, Vector3(0.10, 0.028, 0.03), Vector3(x, y + 0.075, z + 0.005), M(Color(0.10, 0.10, 0.10), 0.9), Vector3(0, 0, sx * 18.0))

static func muzzle(p: Node3D, y: float, z0: float, z1: float, r0: float, r1: float, fur: Material, nose: Material, mouth: Material) -> void:
	limb(p, Vector3(0, y, z0), Vector3(0, y - 0.02, z1), r0, r1, fur, 12)
	sphere(p, r1 * 1.05, Vector3(0, y + 0.01, z1 + 0.015), nose, Vector3(1.0, 0.75, 0.8))
	box(p, Vector3(r1 * 2.0, 0.022, 0.12), Vector3(0, y - 0.085, z1 - 0.03), mouth)

static func fangs(p: Node3D, y: float, z: float, sep: float) -> void:
	for sx in [-1.0, 1.0]:
		cone(p, 0.016, 0.055, Vector3(sx * sep, y, z), M(Color(0.95, 0.93, 0.84), 0.35), Vector3(180, 0, 0), 6)

static func claws(p: Node3D, y: float, z: float, xs: Array, dir_z := 1.0) -> void:
	for x in xs:
		cone(p, 0.020, 0.075, Vector3(x, y, z), M(Color(0.85, 0.82, 0.70), 0.4), Vector3(80.0 * dir_z, 0, 0), 6)

static func fingers(p: Node3D, wrist: Vector3, mat: Material, side: float) -> void:
	for i in 3:
		var fx := wrist.x + side * (0.015 + i * 0.026)
		limb(p, Vector3(fx, wrist.y - 0.02, wrist.z), Vector3(fx, wrist.y - 0.10, wrist.z + 0.035), 0.017, 0.013, mat, 6)

static func tail(p: Node3D, pts: Array, radii: Array, mat: Material, tip_mat: Material) -> void:
	for i in range(pts.size() - 1):
		limb(p, pts[i], pts[i + 1], radii[i], radii[i + 1], mat, 10)
		sphere(p, radii[i + 1], pts[i + 1], mat if i < pts.size() - 2 else tip_mat)

# ---------------------------------------------------------------- голова
static func head(p: Node3D, y: float, fur: Material, light: Material, iris: Color, opts := {}) -> void:
	var s := float(opts.get("scale", 1.0))
	var angry := bool(opts.get("angry", false))
	var fangs_on := bool(opts.get("fangs", false))
	var ears_on := bool(opts.get("ears", true))
	var tufts := bool(opts.get("tufts", true))
	var hood := bool(opts.get("hood", false))
	var hood_col := Color(0.62, 0.12, 0.15)
	if opts.has("hood_color"):
		hood_col = opts["hood_color"]
	var inner_col := Color(0.65, 0.40, 0.40)
	if opts.has("inner_ear"):
		inner_col = opts["inner_ear"]
	# череп
	sphere(p, 0.205 * s, Vector3(0, y, 0.02), fur, Vector3(1.0, 0.96, 1.02))
	# морда
	muzzle(p, y - 0.03, 0.14 * s, 0.36 * s, 0.105 * s, 0.072 * s, light,
		M(Color(0.07, 0.06, 0.06), 0.35), M(Color(0.16, 0.08, 0.08), 0.8))
	# глаза
	eyes(p, y + 0.055 * s, 0.175 * s, 0.078 * s, iris, angry, s)
	if fangs_on:
		fangs(p, y - 0.115 * s, 0.30 * s, 0.045 * s)
	# уши
	if ears_on:
		for sx in [-1.0, 1.0]:
			ear(p, sx * 0.125 * s, y + 0.205 * s, 0.015, 0.072 * s, 0.22 * s,
				fur, M(inner_col, 0.85), sx * 18.0)
	# щёки
	if tufts:
		for sx in [-1.0, 1.0]:
			cone(p, 0.050 * s, 0.16 * s, Vector3(sx * 0.195 * s, y - 0.06 * s, -0.02),
				fur, Vector3(0, 0, sx * 78.0), 6)
			cone(p, 0.035 * s, 0.12 * s, Vector3(sx * 0.175 * s, y - 0.14 * s, 0.0),
				light, Vector3(0, 0, sx * 92.0), 6)
	# капюшон
	if hood:
		sphere(p, 0.30 * s, Vector3(0, y + 0.03, -0.10), M(hood_col, 0.9), Vector3(1.0, 1.05, 0.85))
		torus(p, 0.19 * s, 0.045, Vector3(0, y + 0.02, 0.15), M(hood_col.darkened(0.15), 0.9), Vector3(90, 0, 0))

# ---------------------------------------------------------------- скелет/лапы
static func leg(p: Node3D, side: float, hip_y: float, knee_y: float, ankle_y: float, r: float,
		fur: Material, foot_mat: Material, foot_z := 0.09, clawed := false, digitigrade := false) -> void:
	var x := side * 0.14
	var hip := Vector3(x, hip_y, 0.0)
	var knee := Vector3(x + side * 0.03, knee_y, 0.10 if digitigrade else 0.03)
	var ankle := Vector3(x + side * 0.01, ankle_y, -0.06 if digitigrade else 0.0)
	sphere(p, r * 0.95, hip, fur)
	limb(p, hip, knee, r, r * 0.78, fur)
	sphere(p, r * 0.70, knee, fur)
	limb(p, knee, ankle, r * 0.78, r * 0.55, fur)
	sphere(p, r * 0.50, ankle, fur)
	limb(p, ankle, Vector3(ankle.x, 0.10, foot_z * 0.55), r * 0.55, r * 0.52, fur)
	# лапа
	box(p, Vector3(r * 2.1, r * 0.9, 0.30), Vector3(x, 0.065, foot_z), foot_mat)
	sphere(p, r * 0.55, Vector3(x, 0.08, foot_z + 0.11), foot_mat)
	if clawed:
		claws(p, 0.045, foot_z + 0.28, [x - 0.055, x, x + 0.055])

static func arm(p: Node3D, side: float, shoulder_y: float, wrist_y: float, r: float,
		sleeve: Material, fur: Material, hand_mat: Material, clawed := false) -> void:
	var sx := side * 0.30
	var sh := Vector3(sx, shoulder_y, 0.0)
	var el := Vector3(sx + side * 0.06, shoulder_y - 0.33, 0.03)
	var wr := Vector3(sx + side * 0.09, wrist_y, 0.10)
	limb(p, sh, el, r, r * 0.82, sleeve)
	limb(p, el, wr, r * 0.82, r * 0.62, fur)
	sphere(p, r * 0.68, wr, hand_mat)
	fingers(p, wr, hand_mat, side)
	if clawed:
		claws(p, wr.y - 0.13, wr.z + 0.03, [wr.x - 0.045, wr.x, wr.x + 0.045])

# =====================================================================
#  ВОЛК-СКЕЙТЕР
# =====================================================================
static func _skater(p: Node3D) -> void:
	var fur := M(Color(0.44, 0.47, 0.50), 0.9)
	var fur_d := M(Color(0.26, 0.28, 0.31), 0.9)
	var light := M(Color(0.80, 0.79, 0.74), 0.9)
	var hoodie := M(Color(0.20, 0.43, 0.66), 0.85)
	var hoodie_d := M(Color(0.13, 0.31, 0.50), 0.85)
	var denim := M(Color(0.25, 0.38, 0.52), 0.9)
	var denim_l := M(Color(0.45, 0.58, 0.68), 0.9)
	var shoe := M(Color(0.14, 0.15, 0.17), 0.7)
	var sole := M(Color(0.88, 0.87, 0.82), 0.6)
	var metal := M(Color(0.55, 0.57, 0.60), 0.3, 0.8)

	# ноги
	for side in [-1.0, 1.0]:
		leg(p, side, 0.92, 0.50, 0.16, 0.10, fur, shoe, 0.10)
		# кеды
		box(p, Vector3(0.19, 0.075, 0.34), Vector3(side * 0.14, 0.038, 0.12), sole)
		box(p, Vector3(0.17, 0.10, 0.26), Vector3(side * 0.14, 0.11, 0.10), shoe)
		for i in 3:
			box(p, Vector3(0.03, 0.012, 0.15), Vector3(side * 0.14, 0.165, 0.10 + i * 0.05), sole)
	# шорты
	cyl(p, 0.245, 0.10, Vector3(0, 0.97, 0), denim)
	for side in [-1.0, 1.0]:
		cyl(p, 0.135, 0.24, Vector3(side * 0.13, 0.81, 0.01), denim)
		for i in 3:
			box(p, Vector3(0.05, 0.05, 0.03), Vector3(side * (0.07 + i * 0.055), 0.685, 0.10), denim_l)
	# носки
	for side in [-1.0, 1.0]:
		cyl(p, 0.074, 0.09, Vector3(side * 0.14, 0.18, 0.05), sole, Vector3.ZERO, 10)
	# худи
	cyl(p, 0.275, 0.52, Vector3(0, 1.28, 0), hoodie, Vector3.ZERO, 18, 0.30)
	cyl(p, 0.285, 0.06, Vector3(0, 1.03, 0), hoodie_d, Vector3.ZERO, 18)
	sphere(p, 0.34, Vector3(0, 1.44, -0.18), hoodie, Vector3(1.0, 0.68, 0.92))
	torus(p, 0.16, 0.050, Vector3(0, 1.48, 0.02), hoodie_d)
	for side in [-1.0, 1.0]:
		sphere(p, 0.13, Vector3(side * 0.28, 1.49, 0.0), hoodie)
	box(p, Vector3(0.30, 0.16, 0.055), Vector3(0, 1.14, 0.265), hoodie_d)
	box(p, Vector3(0.022, 0.42, 0.03), Vector3(0, 1.27, 0.295), hoodie_d)
	for sx in [-1.0, 1.0]:
		limb(p, Vector3(sx * 0.055, 1.44, 0.28), Vector3(sx * 0.070, 1.24, 0.30), 0.010, 0.010, sole, 6)
		sphere(p, 0.012, Vector3(sx * 0.070, 1.23, 0.30), hoodie_d)
	# руки
	for side in [-1.0, 1.0]:
		arm(p, side, 1.45, 0.88, 0.095, hoodie, fur, fur)
		cyl(p, 0.10, 0.06, Vector3(side * 0.36, 0.93, 0.08), hoodie_d, Vector3(0, 0, 90), 12)
	# хвост
	tail(p, [Vector3(0, 0.95, -0.22), Vector3(0.07, 1.00, -0.44), Vector3(0.02, 1.10, -0.62), Vector3(-0.06, 1.20, -0.70)],
		[0.085, 0.075, 0.060, 0.040], fur, light)
	# голова
	head(p, 1.68, fur, light, Color(0.85, 0.62, 0.22), {"ears": true, "tufts": true})
	# скейт
	var sk := Node3D.new()
	sk.position = Vector3(0.52, 0.0, 0.18)
	sk.rotation_degrees = Vector3(0, -28, 0)
	p.add_child(sk)
	box(sk, Vector3(0.95, 0.05, 0.24), Vector3(0, 0.13, 0), M(Color(0.13, 0.35, 0.55), 0.7))
	box(sk, Vector3(0.95, 0.012, 0.24), Vector3(0, 0.163, 0), M(Color(0.08, 0.08, 0.09), 0.95))
	for sx in [-0.32, 0.32]:
		box(sk, Vector3(0.12, 0.04, 0.18), Vector3(sx, 0.09, 0), metal)
		for sz in [-0.11, 0.11]:
			cyl(sk, 0.055, 0.05, Vector3(sx, 0.035, sz), M(Color(0.85, 0.83, 0.76), 0.6), Vector3(0, 0, 90), 10)

# =====================================================================
#  ОБОРОТЕНЬ
# =====================================================================
static func _werewolf(p: Node3D) -> void:
	var fur := M(Color(0.30, 0.32, 0.33), 0.92)
	var fur_d := M(Color(0.18, 0.19, 0.20), 0.9)
	var light := M(Color(0.62, 0.61, 0.56), 0.9)
	var vest := M(Color(0.55, 0.22, 0.16), 0.85)
	var vest_d := M(Color(0.36, 0.13, 0.10), 0.85)
	var pants := M(Color(0.42, 0.31, 0.23), 0.9)
	var belt := M(Color(0.16, 0.11, 0.08), 0.7)
	var gold := M(Color(0.78, 0.60, 0.24), 0.3, 0.8)

	# ноги
	for side in [-1.0, 1.0]:
		leg(p, side, 1.00, 0.62, 0.24, 0.125, fur, fur_d, 0.10, true, true)
		for i in 3:
			cone(p, 0.028, 0.09, Vector3(side * 0.14 + (i - 1) * 0.06, 0.04, 0.30), M(Color(0.82, 0.79, 0.66), 0.4), Vector3(78, 0, 0), 6)
	# шорты и пояс
	cyl(p, 0.30, 0.34, Vector3(0, 0.95, 0), pants, Vector3.ZERO, 18, 0.31)
	cyl(p, 0.315, 0.075, Vector3(0, 1.00, 0), belt, Vector3.ZERO, 18)
	box(p, Vector3(0.11, 0.10, 0.04), Vector3(0, 1.00, 0.315), gold)
	box(p, Vector3(0.06, 0.05, 0.02), Vector3(0, 1.00, 0.335), belt)
	# торс
	cyl(p, 0.26, 0.56, Vector3(0, 1.34, 0), fur, Vector3.ZERO, 18, 0.38)
	sphere(p, 0.30, Vector3(0, 1.30, 0.10), fur, Vector3(0.95, 0.9, 0.62))
	# грудь и пресс
	sphere(p, 0.19, Vector3(0, 1.34, 0.25), M(Color(0.48, 0.47, 0.43), 0.9), Vector3(0.95, 1.05, 0.28))
	for side in [-1.0, 1.0]:
		sphere(p, 0.10, Vector3(side * 0.09, 1.39, 0.27), M(Color(0.52, 0.51, 0.46), 0.9), Vector3(1.0, 0.9, 0.35))
	box(p, Vector3(0.018, 0.24, 0.02), Vector3(0, 1.28, 0.30), M(Color(0.38, 0.37, 0.33), 0.9))
	for i in 3:
		cone(p, 0.045, 0.13, Vector3(-0.10 + i * 0.10, 1.20, 0.30), M(Color(0.50, 0.49, 0.44), 0.9), Vector3(180, 0, 0), 6)
	# жилет
	for side in [-1.0, 1.0]:
		box(p, Vector3(0.17, 0.46, 0.055), Vector3(side * 0.17, 1.34, 0.275), vest, Vector3(0, 0, side * 4.0))
		box(p, Vector3(0.11, 0.19, 0.045), Vector3(side * 0.12, 1.51, 0.29), vest_d, Vector3(0, 0, side * 26.0))
		box(p, Vector3(0.17, 0.10, 0.03), Vector3(side * 0.17, 1.12, 0.30), vest_d)
		box(p, Vector3(0.022, 0.46, 0.02), Vector3(side * 0.075, 1.34, 0.305), vest_d)
	box(p, Vector3(0.50, 0.55, 0.05), Vector3(0, 1.34, -0.27), vest)
	# плечи и руки
	for side in [-1.0, 1.0]:
		sphere(p, 0.16, Vector3(side * 0.36, 1.53, 0.0), fur)
		cone(p, 0.06, 0.16, Vector3(side * 0.38, 1.62, -0.02), fur_d, Vector3(0, 0, side * 145.0), 6)
		arm(p, side, 1.50, 0.84, 0.14, fur, fur, fur, true)
		cone(p, 0.05, 0.15, Vector3(side * 0.42, 1.42, -0.02), fur_d, Vector3(0, 0, side * 105.0), 6)
	# лапы шорт
	for side in [-1.0, 1.0]:
		cyl(p, 0.145, 0.10, Vector3(side * 0.16, 0.80, 0.0), pants, Vector3.ZERO, 12)
		box(p, Vector3(0.10, 0.06, 0.03), Vector3(side * 0.18, 0.76, 0.16), pants)
	# хвост
	tail(p, [Vector3(0, 1.00, -0.30), Vector3(0.09, 0.88, -0.55), Vector3(0.03, 0.78, -0.78), Vector3(-0.08, 0.86, -0.96)],
		[0.125, 0.105, 0.080, 0.045], fur, fur_d)
	# шея и воротник
	cyl(p, 0.145, 0.18, Vector3(0, 1.65, 0.02), fur)
	for sx in [-1.0, 0.0, 1.0]:
		cone(p, 0.055, 0.16, Vector3(sx * 0.14, 1.62, -0.02), fur_d, Vector3(0, 0, sx * 55.0), 6)
	# голова
	head(p, 1.80, fur, light, Color(0.95, 0.78, 0.25), {"angry": true, "fangs": true, "scale": 1.08})
	# шрам
	box(p, Vector3(0.012, 0.16, 0.02), Vector3(0.13, 1.79, 0.21), M(Color(0.55, 0.40, 0.35), 0.7), Vector3(0, 0, -18))
	# нашивки на жилете
	box(p, Vector3(0.05, 0.16, 0.02), Vector3(0.17, 1.30, 0.31), vest_d, Vector3(0, 0, 20))

# =====================================================================
#  КРАСНАЯ ШАПОЧКА
# =====================================================================
static func _redhood(p: Node3D) -> void:
	var fur := M(Color(0.55, 0.58, 0.58), 0.9)
	var light := M(Color(0.86, 0.83, 0.73), 0.9)
	var fur_d := M(Color(0.34, 0.36, 0.37), 0.9)
	var cloak := M(Color(0.62, 0.12, 0.15), 0.85)
	var cloak_d := M(Color(0.42, 0.07, 0.10), 0.85)
	var blouse := M(Color(0.84, 0.80, 0.68), 0.9)
	var bodice := M(Color(0.38, 0.25, 0.18), 0.8)
	var skirt := M(Color(0.42, 0.30, 0.20), 0.9)
	var boot := M(Color(0.25, 0.16, 0.11), 0.7)
	var wicker := M(Color(0.62, 0.45, 0.24), 0.9)
	var wicker_d := M(Color(0.40, 0.27, 0.14), 0.9)
	var gold := M(Color(0.78, 0.60, 0.24), 0.3, 0.8)

	# ноги и боты
	for side in [-1.0, 1.0]:
		leg(p, side, 0.90, 0.50, 0.16, 0.075, fur, boot, 0.08)
		cyl(p, 0.085, 0.30, Vector3(side * 0.13, 0.24, 0.0), boot, Vector3.ZERO, 12)
		box(p, Vector3(0.16, 0.10, 0.28), Vector3(side * 0.13, 0.06, 0.10), boot)
		box(p, Vector3(0.17, 0.03, 0.20), Vector3(side * 0.13, 0.12, 0.02), gold)
	# юбка
	cyl(p, 0.34, 0.36, Vector3(0, 0.72, 0), skirt, Vector3.ZERO, 18, 0.26)
	cyl(p, 0.345, 0.05, Vector3(0, 0.55, 0), M(Color(0.58, 0.44, 0.30), 0.9), Vector3.ZERO, 18)
	# блуза
	cyl(p, 0.24, 0.48, Vector3(0, 1.24, 0), blouse, Vector3.ZERO, 18, 0.26)
	# корсет
	cyl(p, 0.265, 0.34, Vector3(0, 1.20, 0), bodice, Vector3.ZERO, 18, 0.245)
	for i in 4:
		var yy := 1.08 + i * 0.07
		box(p, Vector3(0.16, 0.012, 0.02), Vector3(0, yy, 0.265), M(Color(0.75, 0.66, 0.50), 0.7), Vector3(0, 0, 32))
		box(p, Vector3(0.16, 0.012, 0.02), Vector3(0, yy, 0.265), M(Color(0.75, 0.66, 0.50), 0.7), Vector3(0, 0, -32))
	# пояс
	cyl(p, 0.27, 0.06, Vector3(0, 0.99, 0), boot, Vector3.ZERO, 18)
	box(p, Vector3(0.09, 0.07, 0.03), Vector3(0, 0.99, 0.27), gold)
	# руки
	for side in [-1.0, 1.0]:
		arm(p, side, 1.44, 0.86, 0.075, blouse, fur, fur)
		cyl(p, 0.085, 0.05, Vector3(side * 0.36, 0.91, 0.08), blouse, Vector3(0, 0, 90), 12)
	# плащ
	box(p, Vector3(0.52, 0.82, 0.05), Vector3(0, 1.02, -0.27), cloak, Vector3(6, 0, 0))
	for side in [-1.0, 1.0]:
		box(p, Vector3(0.18, 0.78, 0.05), Vector3(side * 0.31, 1.02, -0.10), cloak, Vector3(0, side * 16.0, 0))
	box(p, Vector3(0.62, 0.22, 0.34), Vector3(0, 1.46, -0.12), cloak_d, Vector3(12, 0, 0))
	sphere(p, 0.30, Vector3(0, 1.72, -0.14), cloak, Vector3(0.95, 1.02, 0.82))
	cone(p, 0.13, 0.20, Vector3(0, 1.94, -0.20), cloak, Vector3(-18, 0, 0), 8)
	torus(p, 0.185, 0.042, Vector3(0, 1.70, 0.15), M(Color(0.72, 0.16, 0.18), 0.85), Vector3(90, 0, 0))
	sphere(p, 0.035, Vector3(0, 1.50, 0.19), gold)
	for side in [-1.0, 1.0]:
		sphere(p, 0.14, Vector3(side * 0.29, 1.48, -0.02), cloak)
	# голова
	head(p, 1.68, fur, light, Color(0.55, 0.48, 0.30), {"scale": 0.96, "tufts": false})
	# коса
	var braid := [Vector3(0.12, 1.62, -0.12), Vector3(0.20, 1.50, 0.06), Vector3(0.24, 1.36, 0.13),
		Vector3(0.25, 1.22, 0.16), Vector3(0.24, 1.08, 0.16)]
	for i in range(braid.size() - 1):
		limb(p, braid[i], braid[i + 1], 0.055 - i * 0.005, 0.050 - i * 0.005, M(Color(0.36, 0.23, 0.14), 0.95), 10)
	for i in range(1, braid.size()):
		sphere(p, 0.055 - i * 0.006, braid[i], M(Color(0.40, 0.26, 0.16), 0.95), Vector3(1, 0.8, 1))
	sphere(p, 0.03, braid[4] + Vector3(0, -0.04, 0), M(Color(0.62, 0.12, 0.15), 0.8))
	# корзинка
	var bk := Node3D.new()
	bk.position = Vector3(-0.40, 0.72, 0.16)
	p.add_child(bk)
	cyl(bk, 0.16, 0.18, Vector3(0, 0, 0), wicker, Vector3.ZERO, 14)
	cyl(bk, 0.165, 0.03, Vector3(0, 0.09, 0), wicker_d, Vector3.ZERO, 14)
	cyl(bk, 0.165, 0.03, Vector3(0, -0.09, 0), wicker_d, Vector3.ZERO, 14)
	torus(bk, 0.13, 0.018, Vector3(0, 0.12, 0), wicker_d, Vector3(90, 0, 0))
	box(bk, Vector3(0.22, 0.05, 0.20), Vector3(0, 0.10, 0), M(Color(0.88, 0.85, 0.76), 0.9))
	sphere(bk, 0.06, Vector3(0, 0.13, 0), M(Color(0.62, 0.44, 0.22), 0.9), Vector3(1.4, 0.8, 1.0))
	# хвост
	tail(p, [Vector3(0, 0.90, -0.24), Vector3(0.06, 0.98, -0.45), Vector3(0.02, 1.10, -0.60), Vector3(-0.05, 1.22, -0.66)],
		[0.095, 0.090, 0.070, 0.045], fur, light)


# =====================================================================
#  ДОПОЛНИТЕЛЬНАЯ ДЕТАЛИЗАЦИЯ ПЕРСОНАЖЕЙ
#  Отдельные геометрические слои: швы, складки, мех, фурнитура.
#  Они остаются обычной геометрией Godot и не требуют внешних ассетов.
# =====================================================================
static func _detail_skater(p: Node3D) -> void:
	var denim := M(Color(0.20, 0.32, 0.45), 0.92)
	var denim_hi := M(Color(0.39, 0.51, 0.62), 0.9)
	var seam := M(Color(0.66, 0.67, 0.64), 0.8)
	var rubber := M(Color(0.08, 0.09, 0.10), 0.88)
	var fur := M(Color(0.44, 0.47, 0.50), 0.95)
	var hoodie := M(Color(0.16, 0.37, 0.59), 0.9)
	# Длинные джинсы поверх базовых ног, с манжетами и потёртыми коленями.
	for side in [-1.0, 1.0]:
		softlimb(p, Vector3(side * 0.14, 0.78, 0.005), Vector3(side * 0.14, 0.39, 0.025), 0.083, denim)
		softlimb(p, Vector3(side * 0.14, 0.40, 0.025), Vector3(side * 0.14, 0.18, 0.045), 0.067, denim)
		cyl(p, 0.075, 0.045, Vector3(side * 0.14, 0.205, 0.045), denim_hi, Vector3.ZERO, 12)
		# Потёртые разрывы на коленях.
		box(p, Vector3(0.075, 0.035, 0.012), Vector3(side * 0.14, 0.51, 0.104), rubber, Vector3(0, 0, side * 8.0))
		for j in range(3):
			box(p, Vector3(0.045, 0.008, 0.008), Vector3(side * 0.14 + (j - 1) * 0.018, 0.51 + (j % 2) * 0.012, 0.113), seam)
		# Наружные швы джинсов.
		box(p, Vector3(0.012, 0.48, 0.012), Vector3(side * 0.215, 0.49, 0.045), denim_hi)
		# Мех над кедами.
		for j in range(3):
			cone(p, 0.018, 0.075, Vector3(side * 0.14 + (j - 1) * 0.035, 0.27, 0.035), fur, Vector3(0, 0, (j - 1) * 12.0), 5)
	# Молния, швы и карманы толстовки.
	box(p, Vector3(0.012, 0.34, 0.012), Vector3(0, 1.30, 0.304), seam)
	for side in [-1.0, 1.0]:
		box(p, Vector3(0.19, 0.012, 0.012), Vector3(side * 0.13, 1.08, 0.294), hoodie)
		box(p, Vector3(0.012, 0.12, 0.012), Vector3(side * 0.225, 1.15, 0.294), hoodie)
		# Люверсы шнурков и металлические наконечники.
		sphere(p, 0.018, Vector3(side * 0.055, 1.43, 0.315), seam, Vector3(1, 1, 0.45))
		sphere(p, 0.012, Vector3(side * 0.07, 1.20, 0.315), seam)
	# Текстурные пряди на щеках и затылке.
	for side in [-1.0, 1.0]:
		for j in range(3):
			cone(p, 0.025, 0.12, Vector3(side * (0.19 + j * 0.012), 1.61 - j * 0.055, -0.06), fur, Vector3(0, 0, side * (65 + j * 9)), 5)

static func _detail_werewolf(p: Node3D) -> void:
	var fur := M(Color(0.30, 0.32, 0.33), 0.98)
	var fur_hi := M(Color(0.48, 0.49, 0.46), 0.96)
	var leather := M(Color(0.40, 0.15, 0.11), 0.92)
	var stitch := M(Color(0.78, 0.57, 0.40), 0.82)
	var dark := M(Color(0.12, 0.09, 0.08), 0.85)
	var metal := M(Color(0.62, 0.52, 0.34), 0.35, 0.72)
	# Рваная фактура меха на плечах, локтях и предплечьях.
	for side in [-1.0, 1.0]:
		for j in range(5):
			var x := float(side) * (0.29 + float(j % 2) * 0.055)
			var y := 1.60 - float(j) * 0.055
			cone(p, 0.040, 0.16, Vector3(x, y, 0.02), fur_hi if j % 2 == 0 else fur, Vector3(0, 0, side * (95 + j * 8)), 5)
		for j in range(4):
			cone(p, 0.028, 0.12, Vector3(side * (0.40 + j * 0.012), 1.08 - j * 0.07, 0.09), fur_hi, Vector3(0, 0, side * 72), 5)
		# Кожаные заплатки на шортах и швы жилета.
		box(p, Vector3(0.12, 0.16, 0.014), Vector3(side * 0.20, 0.83, 0.205), leather, Vector3(0, 0, side * 8))
		for j in range(5):
			sphere(p, 0.010, Vector3(side * (0.24), 1.18 + j * 0.075, 0.316), stitch)
		# Заклёпки на плечах.
		for j in range(2):
			sphere(p, 0.022, Vector3(side * (0.34 + j * 0.055), 1.53 - j * 0.025, 0.10), metal)
	# Рельефная фактура груди и живота.
	for row in range(2):
		for side in [-1.0, 1.0]:
			sphere(p, 0.065, Vector3(side * 0.085, 1.28 - row * 0.10, 0.282), fur_hi, Vector3(1.0, 0.62, 0.30))
	# Декоративные швы и воротник жилета.
	for side in [-1.0, 1.0]:
		box(p, Vector3(0.012, 0.43, 0.012), Vector3(side * 0.255, 1.34, 0.309), stitch)
		box(p, Vector3(0.10, 0.035, 0.025), Vector3(side * 0.13, 1.60, 0.285), leather, Vector3(0, 0, side * 28))
	for j in range(3):
		sphere(p, 0.018, Vector3(-0.18 + j * 0.18, 1.13, 0.31), metal)
	# Когти темнее у основания и светлее на кончиках.
	for side in [-1.0, 1.0]:
		for j in range(3):
			cone(p, 0.018, 0.075, Vector3(side * 0.14 + (j - 1) * 0.045, 0.035, 0.34), dark, Vector3(82, 0, 0), 6)

static func _detail_redhood(p: Node3D) -> void:
	var cloak := M(Color(0.50, 0.075, 0.10), 0.94)
	var cloak_hi := M(Color(0.76, 0.20, 0.22), 0.9)
	var thread := M(Color(0.88, 0.67, 0.48), 0.82)
	var leather := M(Color(0.30, 0.19, 0.13), 0.92)
	var wicker := M(Color(0.48, 0.31, 0.16), 0.96)
	var gold := M(Color(0.80, 0.64, 0.31), 0.38, 0.7)
	# Кант плаща, складки и нижняя декоративная строчка.
	for side in [-1.0, 1.0]:
		box(p, Vector3(0.018, 0.68, 0.016), Vector3(side * 0.365, 1.03, -0.065), cloak_hi, Vector3(0, 0, side * 5))
		for j in range(6):
			sphere(p, 0.009, Vector3(side * (0.36 - j * 0.012), 0.72, -0.035), thread)
		# Небольшие складки ткани по краям капюшона.
		for j in range(3):
			box(p, Vector3(0.012, 0.20, 0.014), Vector3(side * (0.20 + j * 0.035), 1.69, 0.125), cloak_hi, Vector3(0, 0, side * (8 + j * 4)))
	# Шнуровка корсета и металлические люверсы.
	for j in range(5):
		var y := 1.08 + j * 0.065
		sphere(p, 0.012, Vector3(-0.055, y, 0.284), gold)
		sphere(p, 0.012, Vector3(0.055, y, 0.284), gold)
	# Плетение корзины: тонкие обручи и вертикальные прутья.
	var basket := Node3D.new()
	basket.position = Vector3(-0.40, 0.72, 0.16)
	p.add_child(basket)
	for j in range(4):
		torus(basket, 0.145, 0.008, Vector3(0, -0.065 + j * 0.043, 0), wicker, Vector3(90, 0, 0))
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var pt := Vector3(cos(a) * 0.15, 0, sin(a) * 0.15)
		var pt2 := Vector3(cos(a) * 0.15, 0.12, sin(a) * 0.15)
		limb(basket, pt, pt2, 0.008, 0.008, thread, 5)
	# Пряжка плаща и небольшие пуговицы.
	sphere(p, 0.032, Vector3(0, 1.49, 0.205), gold)
	for side in [-1.0, 1.0]:
		for j in range(3):
			sphere(p, 0.014, Vector3(side * 0.12, 1.24 - j * 0.07, 0.275), gold)
