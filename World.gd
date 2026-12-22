extends Node3D
class_name MSWorld

# =====================================================================
#  Р СљР ВР В : Р Т‘Р С•РЎРѓР С”Р В°, РЎвЂ¦Р С‘Р В¶Р С‘Р Р…Р В°, Р СР ВµР В±Р ВµР В»РЎРЉ, РЎРѓР Р†Р ВµРЎвЂљ
# =====================================================================

const WALL_H := 3.0
const WALL_T := 0.16
const ATTIC_Y := 3.3
const CELLAR_Y := -3.25

var mats := {}
var tex := {}
var levels := {}
var room_centers := {}
var room_rects := {}
var room_levels := {}
var room_names := {}
var room_order := ["hall", "living", "kitchen", "bedroom", "bath", "attic", "cellar"]

var grass: MeshInstance3D
var house: Node3D
var flicker_lights := []
var _time := 0.0

func build() -> void:
	_make_textures()
	_make_materials()
	_build_environment()
	_build_board()
	_register_rooms()
	house = Node3D.new()
	house.name = "House"
	add_child(house)
	_build_ground()
	_build_attic()
	_build_cellar()
	switch_level(0)

# ---------------------------------------------------------------- РЎвЂљР ВµР С”РЎРѓРЎвЂљРЎС“РЎР‚РЎвЂ№
func _make_textures() -> void:
	tex["wood"] = _wood_tex(Color(0.42, 0.26, 0.14), Color(0.24, 0.13, 0.06))
	tex["wood_dark"] = _wood_tex(Color(0.27, 0.17, 0.10), Color(0.13, 0.075, 0.04))
	tex["wall_yellow"] = _wallpaper_tex(Color(0.78, 0.62, 0.28), Color(0.48, 0.26, 0.14), 0)
	tex["wall_red"] = _wallpaper_tex(Color(0.55, 0.18, 0.15), Color(0.82, 0.62, 0.38), 1)
	tex["wall_blue"] = _wallpaper_tex(Color(0.16, 0.25, 0.36), Color(0.38, 0.52, 0.62), 2)
	tex["tiles"] = _tiles_tex(Color(0.82, 0.86, 0.86), Color(0.38, 0.55, 0.62))
	tex["stone"] = _stone_tex(Color(0.34, 0.33, 0.32))
	tex["dirt"] = _dirt_tex(Color(0.28, 0.21, 0.15))
	tex["grass"] = _grass_tex(Color(0.11, 0.20, 0.12))
	tex["rug"] = _rug_tex()

func _wood_tex(base: Color, dark: Color) -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in 128:
		if y % 16 == 0:
			for x in 128:
				im.set_pixel(x, y, dark)
		else:
			for i in 14:
				var x := rng.randi_range(0, 127)
				im.set_pixel(x, y, base.lerp(dark, 0.28))
	return ImageTexture.create_from_image(im)

func _wallpaper_tex(base: Color, accent: Color, style: int) -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(base)
	if style == 0:
		for y in 128:
			for x in 128:
				if absi((x % 32) - 16) + absi((y % 32) - 16) < 3:
					im.set_pixel(x, y, accent)
	elif style == 1:
		for cy in range(16, 128, 32):
			for cx in range(16, 128, 32):
				for dy in range(-5, 6):
					for dx in range(-5, 6):
						if dx * dx + dy * dy <= 17:
							im.set_pixel(cx + dx, cy + dy, accent)
	else:
		for x in 128:
			if int(x / 16) % 2 == 0:
				for y in 128:
					im.set_pixel(x, y, accent)
	return ImageTexture.create_from_image(im)

func _tiles_tex(a: Color, b: Color) -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var cell := (int(x / 32) + int(y / 32)) % 2
			var c := a if cell == 0 else b
			if x % 32 == 0 or y % 32 == 0:
				c = a.darkened(0.35)
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)

func _stone_tex(base: Color) -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 40:
		var cx := rng.randi_range(0, 127)
		var cy := rng.randi_range(0, 127)
		var r := rng.randi_range(4, 13)
		var c := base.lightened(rng.randf_range(0.05, 0.22))
		for y in range(maxi(0, cy - r), mini(127, cy + r)):
			for x in range(maxi(0, cx - r), mini(127, cx + r)):
				if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
					im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)

func _dirt_tex(base: Color) -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in 900:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		im.set_pixel(x, y, base.lightened(rng.randf_range(-0.1, 0.18)))
	return ImageTexture.create_from_image(im)

func _grass_tex(base: Color) -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 1400:
		var x := rng.randi_range(0, 127)
		var y := rng.randi_range(0, 127)
		var c := base.lightened(rng.randf_range(-0.12, 0.2))
		im.set_pixel(x, y, c)
		if y + 1 < 128 and rng.randf() < 0.4:
			im.set_pixel(x, y + 1, c.darkened(0.2))
	return ImageTexture.create_from_image(im)

func _rug_tex() -> ImageTexture:
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	var red := Color(0.45, 0.09, 0.10)
	var gold := Color(0.72, 0.55, 0.25)
	im.fill(red)
	for i in 128:
		im.set_pixel(i, 6, gold)
		im.set_pixel(i, 121, gold)
		im.set_pixel(6, i, gold)
		im.set_pixel(121, i, gold)
	for y in range(16, 112):
		for x in range(16, 112):
			if (x + y) % 24 < 2 or (x - y + 256) % 24 < 2:
				im.set_pixel(x, y, gold)
	return ImageTexture.create_from_image(im)

# ---------------------------------------------------------------- Р СР В°РЎвЂљР ВµРЎР‚Р С‘Р В°Р В»РЎвЂ№
func _make_materials() -> void:
	mats["floor"] = _textured(tex["wood"], 4.0, 0.8)
	mats["floor_dark"] = _textured(tex["wood_dark"], 4.0, 0.85)
	mats["wall_yellow"] = _textured(tex["wall_yellow"], 2.0, 0.9)
	mats["wall_red"] = _textured(tex["wall_red"], 2.0, 0.9)
	mats["wall_blue"] = _textured(tex["wall_blue"], 2.0, 0.9)
	mats["tiles"] = _textured(tex["tiles"], 3.0, 0.55)
	mats["stone"] = _textured(tex["stone"], 3.0, 0.95)
	mats["dirt"] = _textured(tex["dirt"], 4.0, 1.0)
	mats["grass"] = _textured(tex["grass"], 14.0, 0.95)
	mats["rug"] = _textured(tex["rug"], 1.0, 0.95)
	mats["wood"] = _solid(Color(0.30, 0.18, 0.09), 0.8)
	mats["wood_dark"] = _solid(Color(0.16, 0.095, 0.05), 0.9)
	mats["wood_light"] = _solid(Color(0.55, 0.36, 0.18), 0.75)
	mats["trim"] = _solid(Color(0.82, 0.78, 0.68), 0.7)
	mats["white"] = _solid(Color(0.90, 0.90, 0.86), 0.45)
	mats["porcelain"] = _solid(Color(0.93, 0.94, 0.92), 0.25)
	mats["black"] = _solid(Color(0.045, 0.045, 0.05), 0.5)
	mats["metal"] = _solid(Color(0.55, 0.56, 0.58), 0.35, 0.75)
	mats["brass"] = _solid(Color(0.72, 0.55, 0.22), 0.35, 0.7)
	mats["fabric_red"] = _solid(Color(0.42, 0.10, 0.11), 0.95)
	mats["fabric_green"] = _solid(Color(0.18, 0.30, 0.20), 0.95)
	mats["fabric_blue"] = _solid(Color(0.16, 0.24, 0.38), 0.95)
	mats["stone_dark"] = _solid(Color(0.22, 0.22, 0.23), 0.9)
	mats["glass"] = _glass(Color(0.55, 0.72, 0.85, 0.35))
	mats["water"] = _glass(Color(0.25, 0.55, 0.75, 0.65))
	mats["fire"] = _emissive(Color(1.0, 0.45, 0.10), 4.0)
	mats["bulb"] = _emissive(Color(1.0, 0.78, 0.45), 3.0)
	mats["leaf"] = _solid(Color(0.09, 0.23, 0.10), 0.95)
	mats["leaf2"] = _solid(Color(0.13, 0.30, 0.13), 0.95)
	mats["trunk"] = _solid(Color(0.20, 0.12, 0.06), 0.95)
	mats["path"] = _solid(Color(0.42, 0.40, 0.36), 0.95)
	mats["paper"] = _solid(Color(0.90, 0.88, 0.80), 0.85)

func _solid(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _textured(t: ImageTexture, uv: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.uv1_scale = Vector3(uv, uv, 1.0)
	m.roughness = rough
	return m

func _glass(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.1
	return m

func _emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

# ---------------------------------------------------------------- РЎРѓРЎР‚Р ВµР Т‘Р В°
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.035, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.46, 0.66)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.06, 0.11)
	env.fog_density = 0.006
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.58, 0.68, 0.95)
	moon.light_energy = 0.9
	moon.rotation_degrees = Vector3(-58, -38, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 55.0
	add_child(moon)

# ---------------------------------------------------------------- Р Т‘Р С•РЎРѓР С”Р В°
func _build_board() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(34, 26)
	g.mesh = pm
	g.material_override = mats["grass"]
	g.position = Vector3(0, -0.02, 1.0)
	add_child(g)
	grass = g

	# Р Т‘Р С•РЎР‚Р С•Р В¶Р С”Р В° Р С•РЎвЂљ Р С”РЎР‚РЎвЂ№Р В»РЎРЉРЎвЂ Р В°
	for i in 9:
		var z := 4.9 + i * 0.62
		_add_cyl(self, 0.42, 0.05, Vector3(3.0 + sin(i * 1.3) * 0.12, 0.01, z), mats["path"], 10)

	# Р Т‘Р С•РЎР‚Р С•Р В¶Р С”Р В° Р Р†Р С•Р С”РЎР‚РЎС“Р С– Р Т‘Р С•Р СР В°
	for i in 22:
		var a := TAU * i / 22.0
		var p := Vector3(cos(a) * 13.5, 0.01, 1.0 + sin(a) * 9.2)
		_add_cyl(self, 0.34, 0.045, p, mats["path"], 8)

	# Р ВµР В»Р С‘
	var tree_pos := [
		Vector3(-13, 0, -7), Vector3(-10, 0, -10), Vector3(-6, 0, -12), Vector3(-1, 0, -12.5),
		Vector3(5, 0, -12), Vector3(10, 0, -10), Vector3(13.5, 0, -6), Vector3(15, 0, 1),
		Vector3(13, 0, 8), Vector3(8, 0, 11), Vector3(-8, 0, 11), Vector3(-13, 0, 8),
		Vector3(-15, 0, 2), Vector3(-11, 0, -1.5), Vector3(11.5, 0, -1.5)
	]
	for p in tree_pos:
		_pine(p)

	# Р С”Р С•Р В»Р С•Р Т‘Р В° Р С”Р В°РЎР‚РЎвЂљ Р С‘ Р С”РЎС“Р В±Р С‘Р С”Р С‘
	_deck(Vector3(-10.5, 0, 8.0), Color(0.55, 0.10, 0.12))
	_deck(Vector3(-9.0, 0, 8.8), Color(0.15, 0.25, 0.45))
	_deck(Vector3(-10.0, 0, 9.6), Color(0.55, 0.42, 0.15))
	_die(Vector3(11.5, 0.22, 9.0))
	_die(Vector3(12.4, 0.22, 9.6))
	_die(Vector3(6.0, 0.22, 7.4))

func _pine(p: Vector3) -> void:
	var h := 3.2 + fmod(absf(p.x * 0.7 + p.z * 0.3), 1.6)
	_add_cyl(self, 0.20, h * 0.45, p + Vector3(0, h * 0.22, 0), mats["trunk"], 8)
	for i in 3:
		var y := h * (0.38 + i * 0.20)
		var r := 1.35 - i * 0.33
		_cone(self, r, 1.6, p + Vector3(0, y, 0), mats["leaf"] if i % 2 == 0 else mats["leaf2"], 8)

func _deck(p: Vector3, top: Color) -> void:
	_add_box(self, Vector3(1.0, 0.28, 1.4), p + Vector3(0, 0.14, 0), mats["paper"])
	var m := _solid(top, 0.7)
	_add_box(self, Vector3(0.96, 0.03, 1.36), p + Vector3(0, 0.29, 0), m)
	_add_box(self, Vector3(0.86, 0.02, 1.26), p + Vector3(0, 0.31, 0), mats["paper"])

func _die(p: Vector3) -> void:
	_add_box(self, Vector3(0.42, 0.42, 0.42), p, mats["white"], Vector3(12, 20, 8))
	for i in 3:
		_add_sphere(self, 0.045, p + Vector3(0.13 * (i - 1), 0.215, 0.02), mats["black"])

# ---------------------------------------------------------------- Р Т‘Р С•Р С: Р С—Р С•Р В»
func _build_ground() -> void:
	var lvl := Node3D.new()
	lvl.name = "Ground"
	house.add_child(lvl)
	levels[0] = lvl

	# РЎвЂћРЎС“Р Р…Р Т‘Р В°Р СР ВµР Р…РЎвЂљ Р С‘ Р С—Р С•Р В»РЎвЂ№
	_add_box(lvl, Vector3(12.4, 0.35, 9.4), Vector3(0, -0.17, 0), mats["stone_dark"])
	for room in ["kitchen", "bedroom", "living", "hall"]:
		var r: Rect2 = _rect(room)
		_add_box(lvl, Vector3(r.size.x, 0.08, r.size.y), Vector3(r.position.x + r.size.x * 0.5, 0.04, r.position.y + r.size.y * 0.5), mats["floor"])
	# Р Р†Р В°Р Р…Р Р…Р В°РЎРЏ-Р С—РЎР‚Р С‘РЎРѓРЎвЂљРЎР‚Р С•Р в„–Р С”Р В°
	_add_box(lvl, Vector3(2.5, 0.08, 2.5), Vector3(-4.75, 0.04, 5.75), mats["tiles"])

	_build_ground_walls(lvl)

	# РЎРѓР Р†Р ВµРЎвЂљ Р С—Р С• Р С”Р С•Р СР Р…Р В°РЎвЂљР В°Р С
	_room_light(lvl, Vector3(-3, 2.55, -2.5), Color(1.0, 0.78, 0.52), 3.8, 6.5)
	_room_light(lvl, Vector3(3, 2.55, -2.5), Color(1.0, 0.66, 0.42), 3.0, 6.0)
	_room_light(lvl, Vector3(-3, 2.55, 2.0), Color(1.0, 0.70, 0.40), 3.8, 7.0)
	_room_light(lvl, Vector3(3, 2.55, 2.0), Color(1.0, 0.82, 0.58), 3.5, 6.5)
	_room_light(lvl, Vector3(-4.75, 2.45, 5.75), Color(0.95, 0.92, 0.80), 2.2, 4.5)

	_furn_bath(lvl)
	_furn_kitchen(lvl)
	_furn_bedroom(lvl)
	_furn_living(lvl)
	_furn_hall(lvl)

	# РЎвЂљР В°Р В±Р В»Р С‘РЎвЂЎР С”Р С‘ Р С”Р С•Р СР Р…Р В°РЎвЂљ
	for room in ["kitchen", "bedroom", "living", "hall", "bath"]:
		var c: Vector3 = room_centers.get(room, Vector3.ZERO)
		var l := Label3D.new()
		l.text = room_names.get(room, room)
		l.font_size = 34
		l.pixel_size = 0.0038
		l.modulate = Color(0.93, 0.86, 0.68)
		l.outline_size = 10
		l.outline_modulate = Color(0.05, 0.04, 0.03, 0.9)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = c + Vector3(0, 2.6, 0)
		lvl.add_child(l)

func _build_ground_walls(p: Node3D) -> void:
	var wy := WALL_H
	# Р Р…Р В°РЎР‚РЎС“Р В¶Р Р…РЎвЂ№Р Вµ
	_wall_x(p, -4.5, -6.0, 6.0, [], 0.0, wy, mats["wall_yellow"])
	_wall_z(p, -6.0, -4.5, 4.5, [], 0.0, wy, mats["wall_yellow"])
	_wall_z(p, 6.0, -4.5, 4.5, [], 0.0, wy, mats["wall_red"])
	_wall_x(p, 4.5, -3.5, 6.0, [Vector2(2.35, 3.55)], 0.0, wy, mats["wall_red"])
	_wall_x(p, 4.5, -6.0, -3.5, [Vector2(-5.35, -4.35)], 0.0, wy, mats["wall_yellow"])
	# Р С—РЎР‚Р С‘РЎРѓРЎвЂљРЎР‚Р С•Р в„–Р С”Р В°-Р Р†Р В°Р Р…Р Р…Р В°РЎРЏ
	_wall_z(p, -6.0, 4.5, 7.0, [Vector2(5.2, 6.0)], 0.0, 2.2, mats["wall_blue"])
	_wall_x(p, 7.0, -6.0, -3.5, [Vector2(-5.35, -4.35)], 0.0, 2.2, mats["wall_blue"])
	_wall_z(p, -3.5, 4.5, 7.0, [], 0.0, 2.2, mats["wall_blue"])
	# Р Р†Р Р…РЎС“РЎвЂљРЎР‚Р ВµР Р…Р Р…Р С‘Р Вµ
	_wall_z(p, 0.0, -4.5, -0.5, [Vector2(-3.7, -2.7)], 0.0, wy, mats["wall_yellow"])
	_wall_x(p, -0.5, -6.0, 0.0, [Vector2(-4.7, -3.7), Vector2(-0.55, 0.0)], 0.0, wy, mats["wall_yellow"])
	_wall_x(p, -0.5, 0.0, 6.0, [Vector2(0.0, 0.55), Vector2(2.4, 3.4)], 0.0, wy, mats["wall_red"])
	_wall_z(p, 0.0, -0.5, 4.5, [Vector2(0.8, 3.4)], 0.0, wy, mats["wall_red"])

	# Р Р…Р В°РЎР‚РЎС“Р В¶Р Р…Р В°РЎРЏ Р С•Р В±РЎв‚¬Р С‘Р Р†Р С”Р В°
	_ext_panel_x(p, -4.5, -6.0, 6.0, 0.0, wy)
	_ext_panel_z(p, -6.0, -4.5, 4.5, 0.0, wy)
	_ext_panel_z(p, 6.0, -4.5, 4.5, 0.0, wy)
	_ext_panel_x(p, 4.5, -3.5, 2.3, 0.0, wy)
	_ext_panel_x(p, 4.5, 3.6, 6.0, 0.0, wy)
	_ext_panel_z(p, -6.0, 4.5, 7.0, 0.0, wy)
	_ext_panel_x(p, 7.0, -6.0, -3.5, 0.0, wy)
	_ext_panel_z(p, -3.5, 4.5, 7.0, 0.0, wy)

	# Р С•Р С”Р Р…Р В°
	_window_x(p, -4.5, -4.2, 1.65)
	_window_x(p, -4.5, 1.0, 1.65)
	_window_z(p, -6.0, -2.9, 1.65)
	_window_z(p, 6.0, -2.9, 1.65)
	_window_x(p, 4.5, -0.6, 1.65)
	_window_x(p, 7.0, -4.85, 1.45)
	_window_z(p, -3.5, 5.75, 1.40)

	# Р Т‘Р Р†Р ВµРЎР‚РЎРЉ Р Р†РЎвЂ¦Р С•Р Т‘Р Р…Р В°РЎРЏ (Р С—РЎР‚Р С‘Р С•РЎвЂљР С”РЎР‚РЎвЂ№РЎвЂљР В°)
	var door := _add_box(p, Vector3(1.1, 2.35, 0.08), Vector3(2.95, 1.18, 4.42), mats["wood"], Vector3(0, -28, 0))
	_add_sphere(p, 0.05, Vector3(3.38, 1.05, 4.38), mats["brass"])

	# фонари у входа и ванной
	_porch_lamp(p, Vector3(2.05, 2.45, 4.62), Color(1.0, 0.78, 0.48))
	_porch_lamp(p, Vector3(-4.75, 2.05, 7.08), Color(1.0, 0.82, 0.55))

	# Р С—Р В»Р С‘Р Р…РЎвЂљРЎС“РЎРѓРЎвЂ№
	for room in ["kitchen", "bedroom", "living", "hall"]:
		pass

func _wall_x(p: Node3D, z: float, x0: float, x1: float, gaps: Array, y0: float, h: float, m: Material) -> void:
	var spans := _spans(x0, x1, gaps)
	for s in spans:
		var w: float = s.y - s.x
		_add_box(p, Vector3(w, h, WALL_T), Vector3((s.x + s.y) * 0.5, y0 + h * 0.5, z), m)
		_add_box(p, Vector3(w, 0.13, WALL_T + 0.05), Vector3((s.x + s.y) * 0.5, y0 + 0.065, z), mats["trim"])
	for g in gaps:
		_door_frame_x(p, z, g.x, g.y, y0, h)

func _wall_z(p: Node3D, x: float, z0: float, z1: float, gaps: Array, y0: float, h: float, m: Material) -> void:
	var spans := _spans(z0, z1, gaps)
	for s in spans:
		var d: float = s.y - s.x
		_add_box(p, Vector3(WALL_T, h, d), Vector3(x, y0 + h * 0.5, (s.x + s.y) * 0.5), m)
		_add_box(p, Vector3(WALL_T + 0.05, 0.13, d), Vector3(x, y0 + 0.065, (s.x + s.y) * 0.5), mats["trim"])
	for g in gaps:
		_door_frame_z(p, x, g.x, g.y, y0, h)

func _spans(a: float, b: float, gaps: Array) -> Array:
	var out := []
	var cur := a
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(u, v): return u.x < v.x)
	for g in sorted:
		if g.x > cur:
			out.append(Vector2(cur, minf(g.x, b)))
		cur = maxf(cur, g.y)
	if cur < b:
		out.append(Vector2(cur, b))
	return out

func _door_frame_x(p: Node3D, z: float, a: float, b: float, y0: float, h: float) -> void:
	_add_box(p, Vector3(0.09, h, WALL_T + 0.08), Vector3(a, y0 + h * 0.5, z), mats["trim"])
	_add_box(p, Vector3(0.09, h, WALL_T + 0.08), Vector3(b, y0 + h * 0.5, z), mats["trim"])
	_add_box(p, Vector3(b - a + 0.18, 0.12, WALL_T + 0.08), Vector3((a + b) * 0.5, y0 + h - 0.06, z), mats["trim"])

func _door_frame_z(p: Node3D, x: float, a: float, b: float, y0: float, h: float) -> void:
	_add_box(p, Vector3(WALL_T + 0.08, h, 0.09), Vector3(x, y0 + h * 0.5, a), mats["trim"])
	_add_box(p, Vector3(WALL_T + 0.08, h, 0.09), Vector3(x, y0 + h * 0.5, b), mats["trim"])
	_add_box(p, Vector3(WALL_T + 0.08, 0.12, b - a + 0.18), Vector3(x, y0 + h - 0.06, (a + b) * 0.5), mats["trim"])

func _ext_panel_x(p: Node3D, z: float, x0: float, x1: float, y0: float, h: float) -> void:
	_add_box(p, Vector3(x1 - x0, h, 0.06), Vector3((x0 + x1) * 0.5, y0 + h * 0.5, z + 0.11), mats["wood"])

func _ext_panel_z(p: Node3D, x: float, z0: float, z1: float, y0: float, h: float) -> void:
	_add_box(p, Vector3(0.06, h, z1 - z0), Vector3(x + 0.11, y0 + h * 0.5, (z0 + z1) * 0.5), mats["wood"])

func _porch_lamp(p: Node3D, pos: Vector3, col: Color) -> void:
	_add_box(p, Vector3(0.06, 0.06, 0.22), pos + Vector3(0, 0.16, 0), mats["metal"])
	_add_sphere(p, 0.10, pos, mats["bulb"])
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.6
	l.omni_range = 5.0
	l.position = pos + Vector3(0, 0.05, 0.18)
	p.add_child(l)

func _window_x(p: Node3D, z: float, x: float, y: float) -> void:
	_add_box(p, Vector3(1.0, 1.1, 0.05), Vector3(x, y, z + 0.09), mats["glass"])
	_add_box(p, Vector3(1.14, 0.08, 0.08), Vector3(x, y + 0.58, z + 0.10), mats["trim"])
	_add_box(p, Vector3(1.14, 0.08, 0.08), Vector3(x, y - 0.58, z + 0.10), mats["trim"])
	_add_box(p, Vector3(0.08, 1.22, 0.08), Vector3(x - 0.56, y, z + 0.10), mats["trim"])
	_add_box(p, Vector3(0.08, 1.22, 0.08), Vector3(x + 0.56, y, z + 0.10), mats["trim"])
	_add_box(p, Vector3(0.06, 1.1, 0.06), Vector3(x, y, z + 0.10), mats["trim"])

func _window_z(p: Node3D, x: float, z: float, y: float) -> void:
	_add_box(p, Vector3(0.05, 1.1, 1.0), Vector3(x + 0.09, y, z), mats["glass"])
	_add_box(p, Vector3(0.08, 0.08, 1.14), Vector3(x + 0.10, y + 0.58, z), mats["trim"])
	_add_box(p, Vector3(0.08, 0.08, 1.14), Vector3(x + 0.10, y - 0.58, z), mats["trim"])
	_add_box(p, Vector3(0.08, 1.22, 0.08), Vector3(x + 0.10, y, z - 0.56), mats["trim"])
	_add_box(p, Vector3(0.08, 1.22, 0.08), Vector3(x + 0.10, y, z + 0.56), mats["trim"])

# ---------------------------------------------------------------- Р СР ВµР В±Р ВµР В»РЎРЉ
func _furn_bath(p: Node3D) -> void:
	# Р Р†Р В°Р Р…Р Р…Р В°
	var tub := Node3D.new(); tub.position = Vector3(-5.0, 0.25, 6.25); p.add_child(tub)
	_add_box(tub, Vector3(1.65, 0.12, 0.85), Vector3(0, 0, 0), mats["porcelain"])
	_add_box(tub, Vector3(1.65, 0.55, 0.10), Vector3(0, 0.30, -0.38), mats["porcelain"])
	_add_box(tub, Vector3(1.65, 0.55, 0.10), Vector3(0, 0.30, 0.38), mats["porcelain"])
	_add_box(tub, Vector3(0.10, 0.55, 0.85), Vector3(-0.78, 0.30, 0), mats["porcelain"])
	_add_box(tub, Vector3(0.10, 0.55, 0.85), Vector3(0.78, 0.30, 0), mats["porcelain"])
	_add_box(tub, Vector3(1.45, 0.02, 0.66), Vector3(0, 0.30, 0), mats["water"])
	for sx in [-0.65, 0.65]:
		for sz in [-0.30, 0.30]:
			_add_cyl(tub, 0.06, 0.18, Vector3(sx, -0.12, sz), mats["brass"], 8)
	# РЎР‚Р В°Р С”Р С•Р Р†Р С‘Р Р…Р В°
	_add_cyl(p, 0.12, 0.75, Vector3(-3.75, 0.45, 6.55), mats["porcelain"], 10)
	_add_cyl(p, 0.38, 0.12, Vector3(-3.75, 0.86, 6.55), mats["porcelain"], 14)
	# РЎС“Р Р…Р С‘РЎвЂљР В°Р В·
	_add_box(p, Vector3(0.42, 0.55, 0.22), Vector3(-5.55, 0.35, 4.85), mats["porcelain"])
	_add_cyl(p, 0.30, 0.40, Vector3(-5.55, 0.20, 5.10), mats["porcelain"], 12)
	# Р В·Р ВµРЎР‚Р С”Р В°Р В»Р С•
	_add_box(p, Vector3(0.70, 0.90, 0.04), Vector3(-4.75, 1.65, 6.92), mats["glass"])

func _furn_kitchen(p: Node3D) -> void:
	# Р С”РЎС“РЎвЂ¦Р С•Р Р…Р Р…РЎвЂ№Р в„– Р С–Р В°РЎР‚Р Р…Р С‘РЎвЂљРЎС“РЎР‚ Р Р†Р Т‘Р С•Р В»РЎРЉ Р В·Р В°Р Т‘Р Р…Р ВµР в„– РЎРѓРЎвЂљР ВµР Р…РЎвЂ№
	_add_box(p, Vector3(4.6, 0.88, 0.62), Vector3(-3.4, 0.44, -4.10), mats["wood_light"])
	_add_box(p, Vector3(4.7, 0.08, 0.68), Vector3(-3.4, 0.92, -4.10), mats["stone_dark"])
	for i in 4:
		_add_box(p, Vector3(0.9, 0.72, 0.04), Vector3(-5.2 + i * 1.12, 0.42, -3.78), mats["wood"])
		_add_sphere(p, 0.035, Vector3(-5.2 + i * 1.12, 0.45, -3.74), mats["brass"])
	# Р С—Р В»Р С‘РЎвЂљР В°
	_add_box(p, Vector3(0.95, 0.90, 0.64), Vector3(-1.35, 0.45, -4.10), mats["white"])
	for dx in [-0.22, 0.22]:
		for dz in [-0.16, 0.16]:
			_add_cyl(p, 0.10, 0.02, Vector3(-1.35 + dx, 0.92, -4.10 + dz), mats["black"], 12)
	# РЎвЂ¦Р С•Р В»Р С•Р Т‘Р С‘Р В»РЎРЉР Р…Р С‘Р С”
	_add_box(p, Vector3(0.85, 1.95, 0.70), Vector3(-5.55, 0.98, -4.05), mats["white"])
	_add_box(p, Vector3(0.03, 0.55, 0.06), Vector3(-5.12, 1.25, -3.70), mats["metal"])
	# РЎРѓРЎвЂљР С•Р В» Р С‘ РЎРѓРЎвЂљРЎС“Р В»РЎРЉРЎРЏ
	_add_box(p, Vector3(1.55, 0.08, 0.95), Vector3(-3.0, 0.78, -1.85), mats["wood_light"])
	for sx in [-0.65, 0.65]:
		for sz in [-0.35, 0.35]:
			_add_box(p, Vector3(0.09, 0.75, 0.09), Vector3(-3.0 + sx, 0.37, -1.85 + sz), mats["wood"])
	_chair(p, Vector3(-3.0, 0, -1.10), 0)
	_chair(p, Vector3(-3.0, 0, -2.60), 180)
	# Р С—Р С•Р В»Р С”Р В°
	_add_box(p, Vector3(1.30, 0.06, 0.30), Vector3(-5.2, 1.45, -1.0), mats["wood"])
	for i in 4:
		_add_cyl(p, 0.07, 0.20, Vector3(-5.65 + i * 0.30, 1.58, -1.0), mats["brass"], 8)

func _furn_bedroom(p: Node3D) -> void:
	# Р С”РЎР‚Р С•Р Р†Р В°РЎвЂљРЎРЉ
	var bed := Node3D.new(); bed.position = Vector3(4.4, 0, -3.0); p.add_child(bed)
	_add_box(bed, Vector3(2.0, 0.30, 1.55), Vector3(0, 0.30, 0), mats["wood"])
	_add_box(bed, Vector3(1.92, 0.24, 1.47), Vector3(0, 0.57, 0), mats["white"])
	_add_box(bed, Vector3(1.92, 0.10, 1.10), Vector3(0, 0.70, 0.16), mats["fabric_red"])
	_add_box(bed, Vector3(0.55, 0.14, 0.80), Vector3(-0.45, 0.72, -0.22), mats["white"])
	_add_box(bed, Vector3(0.55, 0.14, 0.80), Vector3(0.45, 0.72, -0.22), mats["white"])
	_add_box(bed, Vector3(2.05, 1.10, 0.10), Vector3(0, 0.55, -0.80), mats["wood"])
	# РЎв‚¬Р С”Р В°РЎвЂћ
	_add_box(p, Vector3(1.30, 2.15, 0.65), Vector3(1.15, 1.08, -4.05), mats["wood_light"])
	_add_box(p, Vector3(0.60, 1.95, 0.04), Vector3(0.84, 1.08, -3.70), mats["wood"])
	_add_box(p, Vector3(0.60, 1.95, 0.04), Vector3(1.47, 1.08, -3.70), mats["wood"])
	_add_sphere(p, 0.04, Vector3(1.08, 1.08, -3.66), mats["brass"])
	_add_sphere(p, 0.04, Vector3(1.23, 1.08, -3.66), mats["brass"])
	# РЎвЂљРЎС“Р СР В±Р В° Р С‘ Р В»Р В°Р СР С—Р В°
	_add_box(p, Vector3(0.55, 0.55, 0.45), Vector3(3.1, 0.28, -4.15), mats["wood"])
	_add_cyl(p, 0.12, 0.35, Vector3(3.1, 0.72, -4.15), mats["brass"], 10)
	_lampshade(p, Vector3(3.1, 0.95, -4.15), Color(1.0, 0.80, 0.5))
	# Р С”Р С•Р Р†РЎР‚Р С‘Р С”
	_add_box(p, Vector3(2.2, 0.02, 1.5), Vector3(4.0, 0.09, -0.9), mats["rug"])

func _furn_living(p: Node3D) -> void:
	# Р С”Р С•Р Р†РЎвЂРЎР‚
	_add_box(p, Vector3(3.3, 0.025, 2.4), Vector3(-2.6, 0.095, 2.2), mats["rug"])
	# Р Т‘Р С‘Р Р†Р В°Р Р…
	var sofa := Node3D.new(); sofa.position = Vector3(-5.1, 0, 2.3); p.add_child(sofa)
	_add_box(sofa, Vector3(0.95, 0.40, 2.20), Vector3(0, 0.35, 0), mats["fabric_green"])
	_add_box(sofa, Vector3(0.30, 0.95, 2.20), Vector3(-0.35, 0.60, 0), mats["fabric_green"])
	for sz in [-0.95, 0.95]:
		_add_box(sofa, Vector3(0.95, 0.62, 0.22), Vector3(0, 0.52, sz), mats["fabric_green"])
	for i in 3:
		_add_box(sofa, Vector3(0.62, 0.14, 0.62), Vector3(0.10, 0.56, -0.66 + i * 0.66), mats["fabric_blue"])
	# Р В¶РЎС“РЎР‚Р Р…Р В°Р В»РЎРЉР Р…РЎвЂ№Р в„– РЎРѓРЎвЂљР С•Р В»Р С‘Р С”
	_add_box(p, Vector3(1.5, 0.08, 0.85), Vector3(-2.7, 0.42, 2.1), mats["wood_light"])
	for sx in [-0.62, 0.62]:
		for sz in [-0.32, 0.32]:
			_add_box(p, Vector3(0.08, 0.38, 0.08), Vector3(-2.7 + sx, 0.21, 2.1 + sz), mats["wood"])
	_add_box(p, Vector3(0.35, 0.05, 0.25), Vector3(-2.5, 0.49, 2.0), mats["fabric_red"])
	_add_box(p, Vector3(0.32, 0.04, 0.22), Vector3(-2.55, 0.53, 2.02), mats["paper"])
	# Р С”РЎР‚Р ВµРЎРѓР В»Р С•
	_add_box(p, Vector3(0.85, 0.38, 0.85), Vector3(-1.0, 0.33, 3.5), mats["fabric_blue"])
	_add_box(p, Vector3(0.85, 0.85, 0.18), Vector3(-1.0, 0.65, 3.90), mats["fabric_blue"])
	# Р С”Р В°Р СР С‘Р Р… Р Р…Р В° Р В»Р ВµР Р†Р С•Р в„– РЎРѓРЎвЂљР ВµР Р…Р Вµ
	var fp := Node3D.new(); fp.position = Vector3(-5.75, 0, 0.9); p.add_child(fp)
	_add_box(fp, Vector3(0.55, 1.65, 1.85), Vector3(0, 0.83, 0), mats["stone_dark"])
	_add_box(fp, Vector3(0.16, 0.95, 1.05), Vector3(0.26, 0.50, 0), mats["black"])
	_add_box(fp, Vector3(0.65, 0.14, 2.05), Vector3(0, 1.72, 0), mats["wood_light"])
	_add_box(fp, Vector3(0.10, 0.10, 0.9), Vector3(0.28, 0.18, 0), mats["wood"])
	for i in 3:
		_add_box(fp, Vector3(0.14, 0.12, 0.22), Vector3(0.30, 0.28 + i * 0.10, -0.18 + i * 0.18), mats["fire"], Vector3(0, 0, 18))
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.48, 0.15); fl.light_energy = 3.5; fl.omni_range = 4.0
	fl.position = Vector3(0.5, 0.8, 0.0); fp.add_child(fl)
	flicker_lights.append(fl)
	# Р С”Р Р…Р С‘Р В¶Р Р…РЎвЂ№Р в„– РЎв‚¬Р С”Р В°РЎвЂћ
	_add_box(p, Vector3(0.40, 2.10, 1.60), Vector3(-5.65, 1.05, -1.1), mats["wood"])
	for i in 5:
		_add_box(p, Vector3(0.34, 0.05, 1.44), Vector3(-5.64, 0.35 + i * 0.36, -1.1), mats["wood_dark"])
		for j in 3:
			_add_box(p, Vector3(0.20, 0.26, 0.16), Vector3(-5.60, 0.48 + i * 0.36, -1.55 + j * 0.28), _solid(Color.from_hsv(fmod(i * 0.21 + j * 0.13, 1.0), 0.45, 0.55), 0.9))

func _furn_hall(p: Node3D) -> void:
	# Р В»Р ВµРЎРѓРЎвЂљР Р…Р С‘РЎвЂ Р В° Р Р…Р В° РЎвЂЎР ВµРЎР‚Р Т‘Р В°Р С”
	var st := Node3D.new(); st.position = Vector3(5.15, 0, -2.2); p.add_child(st)
	for i in 9:
		_add_box(st, Vector3(1.0, 0.16, 0.30), Vector3(0, 0.12 + i * 0.30, 1.2 - i * 0.30), mats["wood"])
	_add_box(st, Vector3(0.10, 3.0, 0.10), Vector3(-0.55, 1.5, 0.0), mats["wood"], Vector3(-38, 0, 0))
	_add_box(st, Vector3(0.10, 3.0, 0.10), Vector3(0.55, 1.5, 0.0), mats["wood"], Vector3(-38, 0, 0))
	# Р Р†Р ВµРЎв‚¬Р В°Р В»Р С”Р В°
	_add_box(p, Vector3(0.8, 0.08, 0.25), Vector3(1.0, 1.9, 4.05), mats["wood"])
	_add_cyl(p, 0.05, 1.9, Vector3(1.0, 0.95, 4.05), mats["wood"], 8)
	# Р С”Р С•Р Р…РЎРѓР С•Р В»РЎРЉ
	_add_box(p, Vector3(0.9, 0.08, 0.35), Vector3(5.55, 0.95, 1.2), mats["wood_light"])
	_add_box(p, Vector3(0.08, 0.90, 0.30), Vector3(5.55, 0.48, 1.2), mats["wood"])
	_add_cyl(p, 0.10, 0.30, Vector3(5.55, 1.12, 1.2), mats["brass"], 10)
	# Р С”Р С•Р Р†РЎР‚Р С•Р Р†Р В°РЎРЏ Р Т‘Р С•РЎР‚Р С•Р В¶Р С”Р В°
	_add_box(p, Vector3(1.4, 0.02, 3.8), Vector3(2.9, 0.09, 2.2), mats["rug"])

func _chair(p: Node3D, pos: Vector3, yaw: float) -> void:
	var c := Node3D.new(); c.position = pos; c.rotation_degrees.y = yaw; p.add_child(c)
	_add_box(c, Vector3(0.44, 0.06, 0.44), Vector3(0, 0.46, 0), mats["wood_light"])
	_add_box(c, Vector3(0.44, 0.55, 0.06), Vector3(0, 0.75, -0.19), mats["wood_light"])
	for sx in [-0.17, 0.17]:
		for sz in [-0.17, 0.17]:
			_add_box(c, Vector3(0.05, 0.45, 0.05), Vector3(sx, 0.23, sz), mats["wood"])

func _lampshade(p: Node3D, pos: Vector3, col: Color) -> void:
	_add_cyl(p, 0.24, 0.30, pos, _solid(col, 0.8), 12, 0.15)
	var l := OmniLight3D.new()
	l.light_color = col; l.light_energy = 1.4; l.omni_range = 3.2; l.position = pos
	p.add_child(l)

# ---------------------------------------------------------------- РЎвЂЎР ВµРЎР‚Р Т‘Р В°Р С”
func _build_attic() -> void:
	var lvl := Node3D.new()
	lvl.name = "Attic"
	house.add_child(lvl)
	levels[1] = lvl
	var y := ATTIC_Y
	# Р С—Р С•Р В»
	_add_box(lvl, Vector3(9.6, 0.18, 4.4), Vector3(0, y - 0.09, -2.4), mats["floor"])
	# РЎвЂћРЎР‚Р С•Р Р…РЎвЂљР С•Р Р…Р Р…РЎвЂ№Р Вµ РЎРѓРЎвЂљР ВµР Р…РЎвЂ№
	_wall_x(lvl, -4.6, -4.8, 4.8, [], y, 1.9, mats["wall_blue"])
	_wall_z(lvl, -4.8, -4.6, -0.2, [], y, 1.9, mats["wood_dark"])
	_wall_z(lvl, 4.8, -4.6, -0.2, [], y, 1.9, mats["wood_dark"])
	# Р В±Р В°Р В»Р С”Р С‘ Р С”РЎР‚РЎвЂ№РЎв‚¬Р С‘
	for i in 6:
		var x := -4.2 + i * 1.68
		_add_box(lvl, Vector3(0.12, 0.12, 4.6), Vector3(x, y + 2.55, -2.4), mats["wood_dark"])
	for s in [-1, 1]:
		_add_box(lvl, Vector3(10.2, 0.12, 0.12), Vector3(0, y + 2.55, -2.4 + s * 2.2), mats["wood_dark"])
	for i in 5:
		var x := -4.0 + i * 2.0
		_add_box(lvl, Vector3(0.10, 0.10, 4.4), Vector3(x, y + 1.2, -2.4), mats["wood_dark"], Vector3(0, 0, 8))
	# РЎРѓР В»РЎС“РЎвЂ¦Р С•Р Р†Р С•Р Вµ Р С•Р С”Р Р…Р С•
	# ограждение чердака
	for i in 9:
		var bx := -4.4 + i * 1.1
		_add_box(lvl, Vector3(0.07, 0.85, 0.07), Vector3(bx, y + 0.45, -0.24), mats["wood_dark"])
	_add_box(lvl, Vector3(9.4, 0.08, 0.10), Vector3(0, y + 0.90, -0.24), mats["wood_light"])
	_add_box(lvl, Vector3(0.9, 0.9, 0.06), Vector3(0, y + 1.2, -4.58), mats["glass"])
	# РЎвЂ¦Р В»Р В°Р С
	_add_box(lvl, Vector3(1.0, 0.8, 0.8), Vector3(-3.4, y + 0.4, -3.2), mats["wood_light"], Vector3(0, 18, 0))
	_add_box(lvl, Vector3(0.8, 0.6, 0.7), Vector3(-2.6, y + 0.3, -3.6), mats["wood_light"], Vector3(0, -12, 0))
	_add_box(lvl, Vector3(1.2, 0.6, 0.7), Vector3(2.9, y + 0.3, -3.3), mats["wood"], Vector3(0, 8, 0))
	_add_box(lvl, Vector3(1.1, 0.05, 0.65), Vector3(2.9, y + 0.62, -3.3), mats["brass"], Vector3(0, 8, 0))
	# РЎРѓРЎвЂљР В°РЎР‚Р С•Р Вµ Р С”РЎР‚Р ВµРЎРѓР В»Р С•
	_add_box(lvl, Vector3(0.8, 0.35, 0.8), Vector3(-0.2, y + 0.30, -1.2), mats["fabric_red"])
	_add_box(lvl, Vector3(0.8, 0.8, 0.15), Vector3(-0.2, y + 0.62, -0.82), mats["fabric_red"])
	# Р В»Р В°Р СР С—Р В°
	_add_cyl(lvl, 0.02, 1.4, Vector3(0, y + 1.9, -2.4), mats["black"], 6)
	_add_sphere(lvl, 0.12, Vector3(0, y + 1.25, -2.4), mats["bulb"])
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42); l.light_energy = 2.6; l.omni_range = 5.5
	l.position = Vector3(0, y + 1.25, -2.4); lvl.add_child(l)
	var lab := Label3D.new()
	lab.text = "Чердак"; lab.font_size = 40; lab.pixel_size = 0.004
	lab.modulate = Color(0.93, 0.86, 0.68); lab.outline_size = 10
	lab.outline_modulate = Color(0.05, 0.04, 0.03, 0.9)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = Vector3(0, y + 2.05, -2.4)
	lvl.add_child(lab)

# ---------------------------------------------------------------- Р С—Р С•Р Т‘Р Р†Р В°Р В»
func _build_cellar() -> void:
	var lvl := Node3D.new()
	lvl.name = "Cellar"
	house.add_child(lvl)
	levels[-1] = lvl
	var y := CELLAR_Y
	# Р С—Р С•Р В» Р С‘ РЎРѓРЎвЂљР ВµР Р…РЎвЂ№
	_add_box(lvl, Vector3(9.0, 0.16, 8.0), Vector3(0, y - 0.08, 1.0), mats["dirt"])
	_wall_x(lvl, -3.0, -4.5, 4.5, [], y, 2.6, mats["stone"])
	_wall_x(lvl, 5.0, -4.5, 4.5, [], y, 2.6, mats["stone"])
	_wall_z(lvl, -4.5, -3.0, 5.0, [], y, 2.6, mats["stone"])
	_wall_z(lvl, 4.5, -3.0, 5.0, [], y, 2.6, mats["stone"])
	# Р В±Р В°Р В»Р С”Р С‘ Р С—Р С•РЎвЂљР С•Р В»Р С”Р В°
	for i in 5:
		_add_box(lvl, Vector3(9.2, 0.16, 0.18), Vector3(0, y + 2.55, -2.4 + i * 1.7), mats["wood_dark"])
	# РЎРѓРЎвЂљР ВµР В»Р В»Р В°Р В¶Р С‘
	for s in [-1, 1]:
		var x := -4.15 if s < 0 else 4.15
		_add_box(lvl, Vector3(0.35, 1.9, 3.4), Vector3(x, y + 0.95, 1.0), mats["wood"])
		for i in 4:
			_add_box(lvl, Vector3(0.32, 0.05, 3.2), Vector3(x, y + 0.30 + i * 0.42, 1.0), mats["wood_dark"])
			for j in 5:
				_add_cyl(lvl, 0.09, 0.24, Vector3(x + s * 0.05, y + 0.45 + i * 0.42, -0.4 + j * 0.62), _solid(Color.from_hsv(fmod(i * 0.19 + j * 0.11, 1.0), 0.35, 0.4), 0.7), 8)
	# Р В±Р С•РЎвЂЎР С”Р С‘
	for dz in [3.2, 3.9]:
		_add_cyl(lvl, 0.36, 0.85, Vector3(-2.6, y + 0.43, dz), mats["wood_light"], 14)
		_add_cyl(lvl, 0.37, 0.08, Vector3(-2.6, y + 0.70, dz), mats["metal"], 14)
		_add_cyl(lvl, 0.37, 0.08, Vector3(-2.6, y + 0.18, dz), mats["metal"], 14)
	# Р С—Р ВµРЎвЂЎРЎРЉ
	_add_box(lvl, Vector3(1.5, 1.7, 1.3), Vector3(2.9, y + 0.85, -1.9), mats["stone_dark"])
	_add_box(lvl, Vector3(0.8, 0.6, 0.10), Vector3(2.9, y + 0.55, -1.24), mats["fire"])
	_add_cyl(lvl, 0.13, 1.2, Vector3(2.9, y + 2.2, -1.9), mats["metal"], 10)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.42, 0.12); fl.light_energy = 2.8; fl.omni_range = 4.5
	fl.position = Vector3(2.9, y + 0.9, -1.0); lvl.add_child(fl)
	flicker_lights.append(fl)
	# Р В»Р ВµРЎРѓРЎвЂљР Р…Р С‘РЎвЂ Р В° РЎРѓР Р†Р ВµРЎР‚РЎвЂ¦РЎС“
	for i in 7:
		_add_box(lvl, Vector3(0.9, 0.14, 0.28), Vector3(0.0, y + 0.10 + i * 0.30, 4.4 - i * 0.28), mats["wood"])
	# Р В»Р В°Р СР С—Р В°
	_add_cyl(lvl, 0.02, 1.0, Vector3(0, y + 2.0, 2.0), mats["black"], 6)
	_add_sphere(lvl, 0.11, Vector3(0, y + 1.48, 2.0), mats["bulb"])
	var l2 := OmniLight3D.new()
	l2.light_color = Color(1.0, 0.75, 0.45); l2.light_energy = 2.8; l2.omni_range = 5.5
	l2.position = Vector3(0, y + 1.5, 2.0); lvl.add_child(l2)
	var lab := Label3D.new()
	lab.text = "Подвал"; lab.font_size = 40; lab.pixel_size = 0.004
	lab.modulate = Color(0.93, 0.86, 0.68); lab.outline_size = 10
	lab.outline_modulate = Color(0.05, 0.04, 0.03, 0.9)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = Vector3(0, y + 2.2, 1.0)
	lvl.add_child(lab)

# ---------------------------------------------------------------- Р С”Р С•Р СР Р…Р В°РЎвЂљРЎвЂ№
func _rect(id: String) -> Rect2:
	match id:
		"kitchen": return Rect2(-6, -4.5, 6, 4)
		"bedroom": return Rect2(0, -4.5, 6, 4)
		"living": return Rect2(-6, -0.5, 6, 5)
		"hall": return Rect2(0, -0.5, 6, 5)
		"bath": return Rect2(-6, 4.5, 2.5, 2.5)
		"attic": return Rect2(-4.8, -4.6, 9.6, 4.4)
		"cellar": return Rect2(-4.5, -3.0, 9.0, 8.0)
	return Rect2()

func _register_rooms() -> void:
	room_names = {
		"hall": "Прихожая", "living": "Гостиная", "kitchen": "Кухня",
		"bedroom": "Спальня", "bath": "Ванная", "attic": "Чердак", "cellar": "Подвал"
	}
	room_levels = {"hall": 0, "living": 0, "kitchen": 0, "bedroom": 0, "bath": 0, "attic": 1, "cellar": -1}
	for id in room_order:
		var r := _rect(id)
		room_rects[id] = r
		var y := 0.1
		if id == "attic": y = ATTIC_Y + 0.1
		if id == "cellar": y = CELLAR_Y + 0.1
		room_centers[id] = Vector3(r.position.x + r.size.x * 0.5, y, r.position.y + r.size.y * 0.5)

func room_level(id: String) -> int:
	return room_levels.get(id, 0)

func room_center(id: String) -> Vector3:
	return room_centers.get(id, Vector3.ZERO)

func room_name(id: String) -> String:
	return room_names.get(id, id)

func rect_for(id: String) -> Rect2:
	return room_rects.get(id, Rect2())

func room_at(world_pos: Vector3, level: int) -> String:
	for id in room_order:
		if room_levels[id] != level and not (level == 1 and room_levels[id] == 0):
			continue
		var r: Rect2 = room_rects[id]
		if r.has_point(Vector2(world_pos.x, world_pos.z)):
			var y: float = room_centers[id].y
			if absf(world_pos.y - y) < 1.6:
				return id
	return ""

func switch_level(lv: int) -> void:
	if levels.has(0): levels[0].visible = lv >= 0
	if levels.has(1): levels[1].visible = lv == 1
	if levels.has(-1): levels[-1].visible = lv == -1
	if grass: grass.visible = lv != -1

func level_target(lv: int) -> Vector3:
	if lv == 1: return Vector3(0, ATTIC_Y + 1.0, -2.2)
	if lv == -1: return Vector3(0, CELLAR_Y + 1.0, 1.0)
	return Vector3(0, 1.1, 0.8)

func level_distance(lv: int) -> float:
	if lv == 1: return 12.0
	if lv == -1: return 13.0
	return 17.0

# ---------------------------------------------------------------- Р С—РЎР‚Р С‘Р СР С‘РЎвЂљР С‘Р Р†РЎвЂ№
func _add_box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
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

func _add_cyl(p: Node3D, r: float, h: float, pos: Vector3, m: Material, sides := 14, top_r := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if top_r < 0 else top_r
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

func _add_sphere(p: Node3D, r: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

func _cone(p: Node3D, r: float, h: float, pos: Vector3, m: Material, sides := 10) -> MeshInstance3D:
	return _add_cyl(p, r, h, pos, m, sides, 0.02)

func _room_light(p: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	l.shadow_enabled = false
	p.add_child(l)

func _process(dt: float) -> void:
	_time += dt
	for l in flicker_lights:
		if is_instance_valid(l):
			l.light_energy = 2.6 + sin(_time * 7.0 + l.position.x) * 0.35 + sin(_time * 13.0) * 0.18

