extends RefCounted
class_name CharacterBuilder

# =====================================================================
#  Три гуманоидных персонажа по референсам:
#  эльф-бард, вампир, колдунья.
#  Собраны из примитивов Godot, ноги на Y=0, лицом в +Z.
# =====================================================================

const NATURAL := {"son": 1.05, "father": 1.90, "mother": 1.82, "bard": 1.72, "vampire": 1.90, "sorceress": 1.82}

static func build(kind: String, target_height := 1.75) -> Node3D:
	var root := Node3D.new()
	var names := {"son": "Vampire_Son", "father": "Vampire_Father", "mother": "Vampire_Mother", "bard": "Vampire_Son", "vampire": "Vampire_Father", "sorceress": "Vampire_Mother"}
	root.name = String(names.get(kind, "Vampire"))
	match kind:
		"son":
			_vampire_son(root)
		"bard":
			_bard(root)
		"father", "vampire":
			_vampire(root)
		"mother", "sorceress":
			_sorceress(root)
	var h := float(NATURAL.get(kind, 1.75))
	root.scale = Vector3.ONE * (target_height / h)
	return root

# ---------------------------------------------------------------- обёртки
static func _m(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	return WolfBuilder.M(c, rough, metal)

static func _box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return WolfBuilder.box(p, size, pos, m, rot)

static func _sphere(p: Node3D, r: float, pos: Vector3, m: Material, scl := Vector3.ONE) -> MeshInstance3D:
	return WolfBuilder.sphere(p, r, pos, m, scl)

static func _capsule(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return WolfBuilder.capsule(p, r, h, pos, m, rot)

static func _cyl(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, sides := 16, top := -1.0) -> MeshInstance3D:
	return WolfBuilder.cyl(p, r, h, pos, m, rot, sides, top)

static func _cone(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, sides := 8) -> MeshInstance3D:
	return WolfBuilder.cone(p, r, h, pos, m, rot, sides)

static func _torus(p: Node3D, major: float, minor: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return WolfBuilder.torus(p, major, minor, pos, m, rot)

static func _soft(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	return WolfBuilder.softlimb(p, a, b, r, m)

# ---------------------------------------------------------------- база
static func _legs(p: Node3D, pants: Material, boot: Material, boot_top: float, sole: Material, heel := false, trim: Material = null) -> void:
	for side in [-1.0, 1.0]:
		var s := float(side)
		var hip := Vector3(s * 0.10, 0.90, 0.0)
		var knee := Vector3(s * 0.105, 0.49, 0.025)
		var ankle := Vector3(s * 0.105, 0.12, 0.02)
		_soft(p, hip, knee, 0.075, pants)
		_soft(p, knee, ankle, 0.062, pants)
		if boot_top > 0.2:
			_cyl(p, 0.078, boot_top - 0.10, Vector3(s * 0.105, (boot_top + 0.10) * 0.5, 0.01), boot, Vector3.ZERO, 12)
			if trim != null:
				_cyl(p, 0.082, 0.035, Vector3(s * 0.105, boot_top - 0.02, 0.01), trim, Vector3.ZERO, 12)
		else:
			_cyl(p, 0.072, 0.16, Vector3(s * 0.105, 0.20, 0.01), boot, Vector3.ZERO, 12)
		_box(p, Vector3(0.135, 0.07, 0.27), Vector3(s * 0.105, 0.045, 0.09), boot)
		_box(p, Vector3(0.145, 0.025, 0.29), Vector3(s * 0.105, 0.012, 0.09), sole)
		if heel:
			_box(p, Vector3(0.06, 0.09, 0.06), Vector3(s * 0.105, 0.045, -0.015), sole)

static func _arms(p: Node3D, shoulder_y: float, wrist_y: float, r: float, upper: Material, lower: Material, skin: Material, cuff: Material = null, glove: Material = null) -> void:
	for side in [-1.0, 1.0]:
		var s := float(side)
		var sh := Vector3(s * 0.21, shoulder_y, 0.0)
		var el := Vector3(s * 0.245, shoulder_y - 0.28, 0.02)
		var wr := Vector3(s * 0.26, wrist_y, 0.055)
		_soft(p, sh, el, r, upper)
		_soft(p, el, wr, r * 0.82, lower)
		if cuff != null:
			_cyl(p, r * 0.95, 0.035, el + Vector3(0, 0.01, 0), cuff, Vector3(0, 0, 90 * s), 12)
			_cyl(p, r * 0.88, 0.035, wr + Vector3(0, 0.02, 0), cuff, Vector3.ZERO, 12)
		# ладонь
		_sphere(p, 0.045, wr, skin, Vector3(0.85, 1.1, 0.55))
		# пальцы
		for i in 4:
			var bx := wr.x + (float(i) - 1.5) * 0.018
			var base := Vector3(bx, wr.y - 0.015, wr.z + 0.005)
			var tip := Vector3(bx, wr.y - 0.085, wr.z + 0.02)
			_soft(p, base, tip, 0.009, skin)
		_soft(p, Vector3(wr.x - s * 0.02, wr.y - 0.01, wr.z + 0.01), Vector3(wr.x - s * 0.045, wr.y - 0.06, wr.z + 0.04), 0.010, skin)
		if glove != null:
			_box(p, Vector3(0.07, 0.06, 0.035), wr + Vector3(0, -0.005, 0.035), glove)

static func _torso(p: Node3D, waist_y: float, shoulder_y: float, rw: float, rc: float, mat: Material, shoulders: Material = null) -> void:
	_cyl(p, rw, shoulder_y - waist_y, Vector3(0, (waist_y + shoulder_y) * 0.5, 0), mat, Vector3.ZERO, 18, rc)
	_sphere(p, rw * 1.05, Vector3(0, waist_y, 0), mat, Vector3(1.0, 0.55, 0.75))
	var sm: Material = mat if shoulders == null else shoulders
	for side in [-1.0, 1.0]:
		_sphere(p, 0.075, Vector3(float(side) * 0.20, shoulder_y, 0), sm, Vector3(1.0, 0.9, 0.9))

static func _head(p: Node3D, y: float, skin: Material, hair: Material, eye: Color, mouth: Color, elf_ears := false, fangs := false, eyeshadow := false) -> void:
	_sphere(p, 0.135, Vector3(0, y, 0.01), skin, Vector3(0.95, 1.05, 0.95))
	_sphere(p, 0.085, Vector3(0, y - 0.095, 0.045), skin, Vector3(1.0, 0.75, 0.85))
	_sphere(p, 0.022, Vector3(0, y - 0.02, 0.135), skin, Vector3(0.8, 1.3, 1.0))
	for side in [-1.0, 1.0]:
		var s := float(side)
		_sphere(p, 0.032, Vector3(s * 0.055, y + 0.02, 0.112), _m(Color(0.95, 0.94, 0.90), 0.3), Vector3(1.0, 1.0, 0.45))
		_sphere(p, 0.017, Vector3(s * 0.055, y + 0.02, 0.132), _m(eye, 0.3), Vector3(1.0, 1.0, 0.45))
		_sphere(p, 0.008, Vector3(s * 0.055, y + 0.02, 0.143), _m(Color(0.03, 0.02, 0.02), 0.2))
		_sphere(p, 0.004, Vector3(s * 0.052, y + 0.028, 0.149), _m(Color(1, 1, 1), 0.1))
		_box(p, Vector3(0.065, 0.012, 0.012), Vector3(s * 0.055, y + 0.070, 0.125), hair, Vector3(0, 0, -s * 7.0))
		if elf_ears:
			_cone(p, 0.042, 0.22, Vector3(s * 0.19, y + 0.04, 0.0), skin, Vector3(0, 0, s * 75.0), 6)
			_cone(p, 0.024, 0.15, Vector3(s * 0.195, y + 0.04, 0.02), _m(Color(0.72, 0.48, 0.45), 0.8), Vector3(0, 0, s * 75.0), 6)
		else:
			_cone(p, 0.025, 0.09, Vector3(s * 0.13, y + 0.03, 0.0), skin, Vector3(0, 0, s * 75.0), 6)
		if eyeshadow:
			_box(p, Vector3(0.065, 0.018, 0.01), Vector3(s * 0.055, y + 0.046, 0.122), _m(Color(0.16, 0.08, 0.12), 0.7), Vector3(0, 0, -s * 6.0))
	_box(p, Vector3(0.060, 0.010, 0.010), Vector3(0, y - 0.075, 0.135), _m(mouth, 0.6))
	if fangs:
		for side in [-1.0, 1.0]:
			_cone(p, 0.008, 0.035, Vector3(float(side) * 0.025, y - 0.085, 0.138), _m(Color(0.96, 0.94, 0.86), 0.3), Vector3(180, 0, 0), 5)

static func _hair_cap(p: Node3D, y: float, hair: Material, back := 0.0, flat := 0.8) -> void:
	_sphere(p, 0.145, Vector3(0, y + 0.075, -0.02 + back), hair, Vector3(1.0, flat, 1.05))

static func _head_group(p: Node3D, y: float, hs: float, skin: Material, hair: Material, eye: Color, mouth: Color, elf_ears := false, fangs := false, eyeshadow := false) -> Node3D:
	var g := Node3D.new()
	g.position = Vector3(0, y, 0)
	g.scale = Vector3.ONE * hs
	p.add_child(g)
	_head(g, 0, skin, hair, eye, mouth, elf_ears, fangs, eyeshadow)
	return g

# =====================================================================
#  ВАМПИР-СЫН — ребёнок: большая голова, короткие конечности
# =====================================================================
static func _vampire_son(p: Node3D) -> void:
	var skin := _m(Color(0.78, 0.57, 0.40), 0.85)
	var hair := _m(Color(0.48, 0.22, 0.09), 0.95)
	var hair_d := _m(Color(0.30, 0.13, 0.05), 0.95)
	var red := _m(Color(0.58, 0.16, 0.13), 0.9)
	var red_d := _m(Color(0.40, 0.10, 0.08), 0.9)
	var cream := _m(Color(0.86, 0.80, 0.68), 0.9)
	var vest := _m(Color(0.36, 0.24, 0.16), 0.85)
	var vest_d := _m(Color(0.24, 0.15, 0.09), 0.85)
	var denim := _m(Color(0.24, 0.31, 0.36), 0.92)
	var denim_hi := _m(Color(0.38, 0.46, 0.50), 0.9)
	var boot := _m(Color(0.28, 0.18, 0.11), 0.8)
	var sole := _m(Color(0.10, 0.08, 0.07), 0.9)
	var gold := _m(Color(0.72, 0.56, 0.26), 0.3, 0.75)
	var wood := _m(Color(0.56, 0.37, 0.18), 0.7)
	var wood_d := _m(Color(0.32, 0.19, 0.09), 0.8)

	# короткие ножки в джинсах и ботинках
	for side in [-1.0, 1.0]:
		var s := float(side)
		var hip := Vector3(s * 0.065, 0.42, 0.0)
		var knee := Vector3(s * 0.07, 0.23, 0.012)
		var ankle := Vector3(s * 0.07, 0.07, 0.01)
		_soft(p, hip, knee, 0.050, denim)
		_soft(p, knee, ankle, 0.042, denim)
		_cyl(p, 0.050, 0.11, Vector3(s * 0.07, 0.145, 0.01), boot, Vector3.ZERO, 10)
		_box(p, Vector3(0.095, 0.05, 0.18), Vector3(s * 0.07, 0.032, 0.06), boot)
		_box(p, Vector3(0.10, 0.02, 0.19), Vector3(s * 0.07, 0.009, 0.06), sole)
		_box(p, Vector3(0.045, 0.045, 0.008), Vector3(s * 0.07, 0.20, 0.055), denim_hi)
		_cyl(p, 0.052, 0.028, Vector3(s * 0.07, 0.205, 0.01), denim_hi, Vector3.ZERO, 10)
		for i in 2:
			_box(p, Vector3(0.05, 0.006, 0.008), Vector3(s * 0.07, 0.09 + i * 0.025, 0.085), cream)

	# маленький торс
	_torso(p, 0.42, 0.64, 0.095, 0.115, red)
	_box(p, Vector3(0.065, 0.09, 0.015), Vector3(0, 0.61, 0.095), cream)
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.055, 0.10, 0.015), Vector3(float(side) * 0.035, 0.62, 0.10), red_d, Vector3(0, 0, float(side) * 24.0))
	# жилет
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.06, 0.18, 0.025), Vector3(float(side) * 0.055, 0.52, 0.10), vest, Vector3(0, 0, float(side) * 3.0))
		_sphere(p, 0.007, Vector3(float(side) * 0.035, 0.56, 0.118), gold)
	_box(p, Vector3(0.17, 0.19, 0.022), Vector3(0, 0.52, -0.085), vest_d)
	# ремень
	_cyl(p, 0.102, 0.035, Vector3(0, 0.43, 0), vest_d, Vector3.ZERO, 14)
	_box(p, Vector3(0.055, 0.040, 0.02), Vector3(0, 0.43, 0.105), gold)

	# короткие руки
	_arms(p, 0.64, 0.37, 0.045, red, skin, skin, cream, vest)
	for side in [-1.0, 1.0]:
		_cyl(p, 0.050, 0.05, Vector3(float(side) * 0.14, 0.48, 0.02), red_d, Vector3(0, 0, float(side) * 10.0), 10)

	# шея и большая голова
	_cyl(p, 0.042, 0.10, Vector3(0, 0.71, 0), skin, Vector3.ZERO, 10)
	var hg := _head_group(p, 0.82, 1.38, skin, hair, Color(0.35, 0.45, 0.22), Color(0.45, 0.22, 0.18), true, true)
	# волосы и повязка — в масштабе головы
	_hair_cap(hg, 0.0, hair, -0.02, 0.70)
	for i in 6:
		var a := -1.2 + i * 0.48
		_cone(hg, 0.042, 0.12, Vector3(sin(a) * 0.09, 0.17, cos(a) * 0.07 - 0.03), hair, Vector3(cos(a) * 24.0, 0, sin(a) * 32.0), 6)
	for side in [-1.0, 1.0]:
		_box(hg, Vector3(0.04, 0.11, 0.035), Vector3(float(side) * 0.125, 0.05, -0.02), hair_d, Vector3(0, 0, float(side) * 8.0))
	_torus(hg, 0.120, 0.014, Vector3(0, 0.07, 0.0), cream)
	for i in 10:
		var a := TAU * i / 10.0
		_box(hg, Vector3(0.015, 0.018, 0.01), Vector3(cos(a) * 0.123, 0.07, sin(a) * 0.123), _m(Color(0.45, 0.30, 0.20), 0.8), Vector3(0, -a, 0))
	_sphere(hg, 0.032, Vector3(0, 0.055, -0.14), cream)
	_box(hg, Vector3(0.045, 0.12, 0.02), Vector3(0.035, -0.01, -0.155), cream, Vector3(0, 0, 18))
	_box(hg, Vector3(0.045, 0.10, 0.02), Vector3(-0.025, -0.02, -0.155), cream, Vector3(0, 0, -14))
	# веснушки
	for side in [-1.0, 1.0]:
		for i in 3:
			_sphere(hg, 0.006, Vector3(float(side) * (0.060 + i * 0.016), -0.045 + i * 0.010, 0.128), _m(Color(0.55, 0.34, 0.22), 0.8))

	# маленькая гитара за спиной
	var g := Node3D.new()
	g.position = Vector3(0.10, 0.54, -0.16)
	g.rotation_degrees = Vector3(0, 0, -32)
	g.scale = Vector3(0.58, 0.58, 0.58)
	p.add_child(g)
	_cyl(g, 0.17, 0.055, Vector3(0, 0, 0), wood, Vector3(90, 0, 0), 16)
	_cyl(g, 0.125, 0.05, Vector3(0, -0.11, 0.005), wood_d, Vector3(90, 0, 0), 16)
	_cyl(g, 0.045, 0.01, Vector3(0, 0.015, 0.032), _m(Color(0.08, 0.05, 0.03), 0.9), Vector3(90, 0, 0), 14)
	_box(g, Vector3(0.045, 0.52, 0.025), Vector3(0, 0.36, 0.01), wood_d)
	for i in 6:
		_box(g, Vector3(0.05, 0.006, 0.028), Vector3(0, 0.16 + i * 0.06, 0.012), cream)
	_box(g, Vector3(0.085, 0.12, 0.028), Vector3(0, 0.64, 0.005), wood_d)
	for i in 3:
		for side in [-1.0, 1.0]:
			_cyl(g, 0.007, 0.03, Vector3(float(side) * 0.045, 0.58 + i * 0.035, 0.0), gold, Vector3(0, 0, 90), 6)
	for i in 3:
		_box(g, Vector3(0.003, 0.62, 0.004), Vector3(-0.015 + i * 0.015, 0.33, 0.026), cream)
	# ремень гитары
	_box(p, Vector3(0.04, 0.30, 0.015), Vector3(-0.07, 0.55, 0.075), vest_d, Vector3(0, 0, 24))

# =====================================================================
#  ЭЛЬФ-БАРД
# =====================================================================
static func _bard(p: Node3D) -> void:
	var skin := _m(Color(0.76, 0.55, 0.38), 0.85)
	var hair := _m(Color(0.48, 0.22, 0.09), 0.95)
	var hair_d := _m(Color(0.30, 0.13, 0.05), 0.95)
	var red := _m(Color(0.55, 0.16, 0.13), 0.9)
	var red_d := _m(Color(0.38, 0.10, 0.08), 0.9)
	var cream := _m(Color(0.86, 0.80, 0.68), 0.9)
	var vest := _m(Color(0.36, 0.24, 0.16), 0.85)
	var vest_d := _m(Color(0.24, 0.15, 0.09), 0.85)
	var denim := _m(Color(0.24, 0.31, 0.36), 0.92)
	var denim_hi := _m(Color(0.38, 0.46, 0.50), 0.9)
	var boot := _m(Color(0.28, 0.18, 0.11), 0.8)
	var sole := _m(Color(0.10, 0.08, 0.07), 0.9)
	var gold := _m(Color(0.72, 0.56, 0.26), 0.3, 0.75)
	var wood := _m(Color(0.56, 0.37, 0.18), 0.7)
	var wood_d := _m(Color(0.32, 0.19, 0.09), 0.8)

	# ноги: джинсы, высокие ботинки с отворотами
	_legs(p, denim, boot, 0.25, sole)
	for side in [-1.0, 1.0]:
		var s := float(side)
		# заплатки и отвороты
		_box(p, Vector3(0.07, 0.075, 0.01), Vector3(s * 0.105, 0.36, 0.075), denim_hi)
		_box(p, Vector3(0.055, 0.05, 0.01), Vector3(s * 0.105, 0.62, 0.065), denim_hi)
		_cyl(p, 0.082, 0.035, Vector3(s * 0.105, 0.255, 0.01), denim_hi, Vector3.ZERO, 12)
		# шнуровка ботинок
		for i in 3:
			_box(p, Vector3(0.07, 0.008, 0.01), Vector3(s * 0.105, 0.13 + i * 0.032, 0.12), cream)

	# рубашка
	_torso(p, 1.00, 1.42, 0.145, 0.175, red)
	# воротник-стойка и V-вырез
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.06, 0.10, 0.02), Vector3(float(side) * 0.055, 1.40, 0.145), red_d, Vector3(0, 0, float(side) * 24.0))
	_box(p, Vector3(0.10, 0.14, 0.02), Vector3(0, 1.38, 0.145), cream, Vector3(0, 0, 0))
	# жилет
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.105, 0.36, 0.035), Vector3(float(side) * 0.085, 1.20, 0.145), vest, Vector3(0, 0, float(side) * 3.0))
		_box(p, Vector3(0.10, 0.05, 0.03), Vector3(float(side) * 0.085, 1.05, 0.17), vest_d)
		_sphere(p, 0.010, Vector3(float(side) * 0.055, 1.28, 0.168), gold)
	_box(p, Vector3(0.28, 0.38, 0.03), Vector3(0, 1.22, -0.14), vest_d)
	# ремень
	_cyl(p, 0.165, 0.05, Vector3(0, 0.99, 0), vest_d, Vector3.ZERO, 16)
	_box(p, Vector3(0.09, 0.06, 0.03), Vector3(0, 0.99, 0.17), _m(Color(0.62, 0.62, 0.58), 0.4, 0.6))
	for i in 5:
		_sphere(p, 0.008, Vector3(-0.12 + i * 0.06, 0.99, 0.175), gold)

	# руки: закатанные рукава, кожаные перчатки без пальцев
	_arms(p, 1.42, 0.90, 0.062, red, skin, skin, cream, vest)
	for side in [-1.0, 1.0]:
		_cyl(p, 0.070, 0.08, Vector3(float(side) * 0.21, 1.17, 0.02), red_d, Vector3(0, 0, float(side) * 12.0), 12)

	# голова
	var hy := 1.62
	_head(p, hy, skin, hair, Color(0.35, 0.45, 0.22), Color(0.45, 0.22, 0.18), true, true)
	# веснушки
	for side in [-1.0, 1.0]:
		for i in 3:
			_sphere(p, 0.006, Vector3(float(side) * (0.065 + i * 0.018), hy - 0.045 + i * 0.012, 0.128), _m(Color(0.55, 0.34, 0.22), 0.8))
	# волосы: взлохмаченные пряди
	_hair_cap(p, hy, hair, -0.03, 0.65)
	for i in 6:
		var a := -1.2 + i * 0.48
		_cone(p, 0.045, 0.13, Vector3(sin(a) * 0.10, hy + 0.17, cos(a) * 0.08 - 0.04), hair, Vector3(cos(a) * 26.0, 0, sin(a) * 34.0), 6)
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.045, 0.13, 0.04), Vector3(float(side) * 0.13, hy + 0.06, -0.02), hair_d, Vector3(0, 0, float(side) * 8.0))
	# повязка на голове
	_torus(p, 0.124, 0.014, Vector3(0, hy + 0.07, 0.0), cream)
	for i in 10:
		var a := TAU * i / 10.0
		_box(p, Vector3(0.016, 0.020, 0.01), Vector3(cos(a) * 0.127, hy + 0.07, sin(a) * 0.127), _m(Color(0.45, 0.30, 0.20), 0.8), Vector3(0, -a, 0))
	_sphere(p, 0.035, Vector3(0, hy + 0.06, -0.145), cream)
	_box(p, Vector3(0.05, 0.14, 0.02), Vector3(0.04, hy - 0.01, -0.16), cream, Vector3(0, 0, 18))
	_box(p, Vector3(0.05, 0.12, 0.02), Vector3(-0.03, hy - 0.02, -0.16), cream, Vector3(0, 0, -14))

	# гитара за спиной
	var g := Node3D.new()
	g.position = Vector3(0.16, 1.12, -0.22)
	g.rotation_degrees = Vector3(0, 0, -32)
	p.add_child(g)
	_cyl(g, 0.17, 0.055, Vector3(0, 0, 0), wood, Vector3(90, 0, 0), 18)
	_cyl(g, 0.125, 0.05, Vector3(0, -0.11, 0.005), wood_d, Vector3(90, 0, 0), 18)
	_cyl(g, 0.045, 0.01, Vector3(0, 0.015, 0.032), _m(Color(0.08, 0.05, 0.03), 0.9), Vector3(90, 0, 0), 16)
	_box(g, Vector3(0.045, 0.52, 0.025), Vector3(0, 0.36, 0.01), wood_d)
	for i in 8:
		_box(g, Vector3(0.05, 0.007, 0.028), Vector3(0, 0.14 + i * 0.055, 0.012), cream)
	_box(g, Vector3(0.085, 0.12, 0.028), Vector3(0, 0.64, 0.005), wood_d)
	for i in 3:
		for side in [-1.0, 1.0]:
			_cyl(g, 0.007, 0.03, Vector3(float(side) * 0.045, 0.58 + i * 0.035, 0.0), gold, Vector3(0, 0, 90), 6)
	for i in 3:
		_box(g, Vector3(0.003, 0.62, 0.004), Vector3(-0.015 + i * 0.015, 0.33, 0.026), cream)
	# ремень гитары
	_box(p, Vector3(0.055, 0.62, 0.02), Vector3(-0.12, 1.22, 0.10), vest_d, Vector3(0, 0, 24))

# =====================================================================
#  ВАМПИР
# =====================================================================
static func _vampire(p: Node3D) -> void:
	var skin := _m(Color(0.85, 0.80, 0.75), 0.8)
	var skin_d := _m(Color(0.66, 0.60, 0.56), 0.85)
	var hair := _m(Color(0.06, 0.055, 0.06), 0.9)
	var black := _m(Color(0.055, 0.05, 0.06), 0.85)
	var black_l := _m(Color(0.10, 0.09, 0.11), 0.85)
	var red := _m(Color(0.42, 0.08, 0.10), 0.85)
	var red_d := _m(Color(0.24, 0.03, 0.05), 0.9)
	var cream := _m(Color(0.90, 0.87, 0.80), 0.9)
	var gold := _m(Color(0.72, 0.56, 0.24), 0.3, 0.8)
	var sole := _m(Color(0.04, 0.04, 0.05), 0.9)

	# ноги: чёрные брюки и туфли
	_legs(p, black, black_l, 0.18, sole)
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.09, 0.03, 0.03), Vector3(float(side) * 0.105, 0.16, 0.12), gold)
		_box(p, Vector3(0.06, 0.045, 0.02), Vector3(float(side) * 0.105, 0.10, 0.135), gold)

	# торс: чёрный костюм
	_torso(p, 1.00, 1.50, 0.15, 0.19, black)
	# жилет
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.115, 0.34, 0.035), Vector3(float(side) * 0.085, 1.28, 0.16), red, Vector3(0, 0, float(side) * 3.0))
		_box(p, Vector3(0.03, 0.34, 0.02), Vector3(float(side) * 0.145, 1.28, 0.165), gold)
		for i in 3:
			_sphere(p, 0.010, Vector3(float(side) * 0.055, 1.17 + i * 0.09, 0.182), gold)
	# жабо
	_sphere(p, 0.075, Vector3(0, 1.47, 0.13), cream, Vector3(1.2, 0.8, 0.5))
	for i in 3:
		_box(p, Vector3(0.11 - i * 0.02, 0.035, 0.03), Vector3(0, 1.44 - i * 0.045, 0.15), cream, Vector3(0, 0, 0))
	# цепь с камнем
	for i in 5:
		_sphere(p, 0.008, Vector3(-0.07 + i * 0.035, 1.39, 0.17), gold)
	_sphere(p, 0.022, Vector3(0, 1.34, 0.175), _m(Color(0.55, 0.06, 0.12), 0.35), Vector3(1.0, 1.2, 0.6))

	# руки с бледными кистями и кольцами
	_arms(p, 1.50, 0.96, 0.060, black, black, skin, cream)
	for side in [-1.0, 1.0]:
		_torus(p, 0.018, 0.004, Vector3(float(side) * 0.26, 0.88, 0.06), gold, Vector3(90, 0, 0))
		# длинные ногти
		for i in 3:
			_cone(p, 0.006, 0.028, Vector3(float(side) * 0.26 + (i - 1) * 0.018, 0.80, 0.07), _m(Color(0.12, 0.08, 0.08), 0.5), Vector3(180, 0, 0), 5)

	# голова
	var hy := 1.70
	_head(p, hy, skin, hair, Color(0.35, 0.04, 0.06), Color(0.28, 0.06, 0.08), false, true)
	# зализанные волосы и вдовий пик
	_hair_cap(p, hy, hair, -0.01, 0.62)
	_cone(p, 0.045, 0.13, Vector3(0, hy + 0.12, 0.11), hair, Vector3(0, 0, 0), 6)
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.035, 0.13, 0.035), Vector3(float(side) * 0.12, hy + 0.05, -0.03), hair, Vector3(0, 0, float(side) * 8.0))
	# впалые скулы
	for side in [-1.0, 1.0]:
		_sphere(p, 0.035, Vector3(float(side) * 0.085, hy - 0.05, 0.115), skin_d, Vector3(1.0, 0.7, 0.35))

	# высокий воротник и плащ
	for side in [-1.0, 1.0]:
		var s := float(side)
		_box(p, Vector3(0.16, 0.38, 0.035), Vector3(s * 0.17, 1.68, -0.10), black, Vector3(0, 0, s * 22.0))
		_box(p, Vector3(0.13, 0.32, 0.02), Vector3(s * 0.155, 1.67, -0.075), red_d, Vector3(0, 0, s * 22.0))
		# полы плаща
		_box(p, Vector3(0.24, 1.05, 0.04), Vector3(s * 0.23, 0.98, -0.16), black, Vector3(0, s * 8.0, 0))
		_box(p, Vector3(0.18, 0.95, 0.025), Vector3(s * 0.21, 0.98, -0.135), red_d, Vector3(0, s * 8.0, 0))
		for i in 3:
			_cone(p, 0.06, 0.16, Vector3(s * (0.16 + i * 0.05), 0.46, -0.16), black, Vector3(180, 0, 0), 5)
	_box(p, Vector3(0.55, 1.05, 0.04), Vector3(0, 0.98, -0.24), black)
	_box(p, Vector3(0.48, 0.95, 0.025), Vector3(0, 0.98, -0.215), red_d)
	for side in [-1.0, 1.0]:
		_box(p, Vector3(0.05, 0.95, 0.02), Vector3(float(side) * 0.14, 0.98, -0.125), red_d, Vector3(0, 0, 0))
	_box(p, Vector3(0.60, 0.18, 0.32), Vector3(0, 1.50, -0.10), black_l, Vector3(10, 0, 0))
	# застёжка
	_sphere(p, 0.028, Vector3(0, 1.47, 0.15), gold, Vector3(1.4, 0.6, 0.5))

# =====================================================================
#  КОЛДУНЬЯ
# =====================================================================
static func _sorceress(p: Node3D) -> void:
	var skin := _m(Color(0.86, 0.80, 0.82), 0.8)
	var skin_d := _m(Color(0.65, 0.55, 0.60), 0.85)
	var hair := _m(Color(0.045, 0.035, 0.05), 0.9)
	var hood := _m(Color(0.16, 0.10, 0.15), 0.9)
	var hood_d := _m(Color(0.10, 0.06, 0.10), 0.9)
	var red := _m(Color(0.44, 0.08, 0.12), 0.9)
	var red_l := _m(Color(0.58, 0.14, 0.18), 0.9)
	var red_d := _m(Color(0.28, 0.04, 0.07), 0.9)
	var black := _m(Color(0.06, 0.05, 0.065), 0.85)
	var gold := _m(Color(0.78, 0.60, 0.26), 0.3, 0.8)
	var gem := _m(Color(0.55, 0.03, 0.10), 0.3)
	var sole := _m(Color(0.04, 0.04, 0.05), 0.9)

	# ноги: чёрные ботфорты
	_legs(p, black, black, 0.62, sole, true, gold)
	for side in [-1.0, 1.0]:
		var s := float(side)
		for i in 3:
			_box(p, Vector3(0.06, 0.012, 0.012), Vector3(s * 0.105, 0.30 + i * 0.07, 0.095), gold, Vector3(0, 0, s * 8.0))

	# платье: расклешённая юбка с разрезом
	_cyl(p, 0.35, 0.80, Vector3(0, 0.58, 0), red, Vector3.ZERO, 20, 0.17)
	_cyl(p, 0.30, 0.68, Vector3(0, 0.62, 0), red_d, Vector3.ZERO, 20, 0.16)
	for i in 8:
		var a := TAU * float(i) / 8.0
		_box(p, Vector3(0.028, 0.74, 0.02), Vector3(cos(a) * 0.30, 0.58, sin(a) * 0.30), red_l, Vector3(0, -a * 57.3, 0))
	_cyl(p, 0.355, 0.035, Vector3(0, 0.19, 0), gold, Vector3.ZERO, 20)
	# разрез и выставленная нога
	_box(p, Vector3(0.10, 0.68, 0.02), Vector3(0.0, 0.57, 0.30), red_d)
	_soft(p, Vector3(0.10, 0.74, 0.20), Vector3(0.10, 0.20, 0.30), 0.065, black)
	_box(p, Vector3(0.13, 0.07, 0.27), Vector3(0.10, 0.05, 0.36), black)
	_box(p, Vector3(0.14, 0.025, 0.29), Vector3(0.10, 0.012, 0.36), sole)

	# корсет
	_torso(p, 1.02, 1.44, 0.14, 0.175, red)
	_cyl(p, 0.165, 0.30, Vector3(0, 1.22, 0), black, Vector3.ZERO, 18)
	# шнуровка
	for i in 4:
		var yy := 1.10 + i * 0.07
		_box(p, Vector3(0.12, 0.010, 0.02), Vector3(0, yy, 0.155), red_l, Vector3(0, 0, 32))
		_box(p, Vector3(0.12, 0.010, 0.02), Vector3(0, yy, 0.155), red_l, Vector3(0, 0, -32))
	_box(p, Vector3(0.25, 0.025, 0.02), Vector3(0, 1.40, 0.155), gold)
	_box(p, Vector3(0.22, 0.025, 0.02), Vector3(0, 1.05, 0.155), gold)
	# вырез и золотая цепь
	for side in [-1.0, 1.0]:
		_sphere(p, 0.055, Vector3(float(side) * 0.065, 1.36, 0.13), red, Vector3(1.0, 0.9, 0.5))
	for i in 7:
		_sphere(p, 0.006, Vector3(-0.075 + i * 0.025, 1.38 - sin(float(i) / 6.0 * PI) * 0.03, 0.17), gold)
	_sphere(p, 0.020, Vector3(0, 1.33, 0.175), gem, Vector3(0.8, 1.2, 0.5))

	# руки: открытые плечи, пышные рукава
	_arms(p, 1.44, 0.92, 0.058, red, red, skin, gold)
	for side in [-1.0, 1.0]:
		var s := float(side)
		_sphere(p, 0.085, Vector3(s * 0.21, 1.41, 0.0), red_l, Vector3(1.0, 0.85, 0.9))
		_cyl(p, 0.065, 0.045, Vector3(s * 0.20, 1.33, 0.0), gold, Vector3.ZERO, 12)
		_sphere(p, 0.018, Vector3(s * 0.26, 0.94, 0.06), gem, Vector3(1.0, 1.2, 0.6))

	# голова
	var hy := 1.62
	_head(p, hy, skin, hair, Color(0.55, 0.04, 0.08), Color(0.28, 0.03, 0.06), false, false, true)
	# длинные волосы из-под капюшона
	_soft(p, Vector3(0.10, hy + 0.02, -0.10), Vector3(0.16, 1.18, -0.16), 0.035, hair)
	_soft(p, Vector3(-0.10, hy + 0.02, -0.10), Vector3(-0.15, 1.20, -0.17), 0.035, hair)
	_soft(p, Vector3(0, hy + 0.02, -0.13), Vector3(0, 1.12, -0.20), 0.045, hair)
	# капюшон
	_sphere(p, 0.185, Vector3(0, hy + 0.06, -0.07), hood, Vector3(1.05, 1.10, 0.95))
	_torus(p, 0.145, 0.025, Vector3(0, hy + 0.02, 0.115), hood_d, Vector3(90, 0, 0))
	_torus(p, 0.150, 0.010, Vector3(0, hy + 0.02, 0.118), gold, Vector3(90, 0, 0))
	# рога
	for side in [-1.0, 1.0]:
		var s := float(side)
		_cone(p, 0.045, 0.16, Vector3(s * 0.13, hy + 0.22, -0.02), hood_d, Vector3(0, 0, s * 35.0), 6)
		_cone(p, 0.030, 0.14, Vector3(s * 0.20, hy + 0.30, -0.02), hood_d, Vector3(0, 0, s * 60.0), 6)
		_cone(p, 0.018, 0.10, Vector3(s * 0.26, hy + 0.36, -0.02), hood_d, Vector3(0, 0, s * 80.0), 6)
		_sphere(p, 0.012, Vector3(s * 0.16, hy + 0.26, -0.02), gold)
	# украшение на лбу
	_sphere(p, 0.015, Vector3(0, hy + 0.10, 0.14), gold, Vector3(1.4, 0.7, 0.5))
	_sphere(p, 0.010, Vector3(0, hy + 0.10, 0.15), gem, Vector3(1.0, 1.2, 0.5))
	# золотые серьги
	for side in [-1.0, 1.0]:
		_sphere(p, 0.010, Vector3(float(side) * 0.13, hy - 0.06, 0.06), gold)
	# тёмные губы
	_box(p, Vector3(0.045, 0.012, 0.01), Vector3(0, hy - 0.075, 0.140), _m(Color(0.35, 0.02, 0.06), 0.6))
	# бледные скулы
	for side in [-1.0, 1.0]:
		_sphere(p, 0.03, Vector3(float(side) * 0.08, hy - 0.03, 0.11), skin_d, Vector3(1.0, 0.6, 0.3))
