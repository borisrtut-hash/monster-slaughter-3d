extends Node3D

# Лаборатория трёх вампиров: сын, отец, мать.
# --shot   — превью
# --export — GLB через GLTFDocument

var lineup: Node3D

func _ready() -> void:
	_build_studio()
	lineup = Node3D.new()
	lineup.name = "VampireFamily"
	add_child(lineup)

	var kinds := [
		["son", -2.35, "Вампир Сын"],
		["father", 0.0, "Вампир Отец"],
		["mother", 2.35, "Вампир Мать"],
	]
	for item in kinds:
		var target_h := 1.82
		if item[0] == "son":
			target_h = 0.91
		var c: Node3D = CharacterBuilder.build(item[0], target_h)
		c.position = Vector3(item[1], 0, 0)
		lineup.add_child(c)
		var l := Label3D.new()
		l.text = item[2]
		l.font_size = 40
		l.pixel_size = 0.0042
		l.modulate = Color(0.92, 0.85, 0.68)
		l.outline_size = 10
		l.outline_modulate = Color(0.04, 0.03, 0.02, 0.9)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(item[1], target_h + 0.36, 0)
		add_child(l)

	if "--export" in OS.get_cmdline_user_args():
		_export_glb()
	if "--shot" in OS.get_cmdline_user_args():
		await _shot()

func _build_studio() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.055, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.18
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 24)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.16, 0.15, 0.16)
	fm.roughness = 0.9
	floor_mi.material_override = fm
	floor_mi.position = Vector3(0, 0, 0)
	add_child(floor_mi)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.68)
	key.light_energy = 2.2
	key.rotation_degrees = Vector3(-48, -28, 0)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	add_child(key)

	var fill := OmniLight3D.new()
	fill.light_color = Color(0.55, 0.66, 0.95)
	fill.light_energy = 3.0
	fill.omni_range = 16.0
	fill.position = Vector3(-5, 3.5, 4)
	add_child(fill)

	var rim := OmniLight3D.new()
	rim.light_color = Color(1.0, 0.62, 0.38)
	rim.light_energy = 4.0
	rim.omni_range = 14.0
	rim.position = Vector3(4, 3.0, -4)
	add_child(rim)

	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.position = Vector3(0, 1.45, 6.6)
	add_child(cam)
	cam.look_at(Vector3(0, 1.02, 0), Vector3.UP)

func _export_glb() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(lineup, state)
	if err == OK:
		err = doc.write_to_filesystem(state, "res://characters_godot.glb")
	print("EXPORT_GLB err=", err)

func _shot() -> void:
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://characters_preview.png")
	img.save_png(out)
	print("CHAR_SHOT ", out)
	get_tree().quit()
