extends Node3D

# =====================================================================
#  МОНСТРОБОЙНЯ 3D — Godot 4.8
#  Правила: 7 комнат, 5 подростков, 2 семьи по 3 монстра,
#  тайный порядок жертв, 2 действия на монстра, 2d6 на атаку.
# =====================================================================

const NEI := {
	"hall": ["living", "kitchen", "bedroom"],
	"living": ["hall", "kitchen", "bath"],
	"kitchen": ["hall", "living", "bedroom", "attic"],
	"bedroom": ["hall", "kitchen", "cellar"],
	"bath": ["living", "attic"],
	"attic": ["kitchen", "bath", "cellar"],
	"cellar": ["bedroom", "attic"],
}

const TEEN_DEFS := [
	{"id": "t1", "name": "Джок", "shirt": Color(0.62, 0.12, 0.13), "hair": Color(0.08, 0.07, 0.07)},
	{"id": "t2", "name": "Сьюзи", "shirt": Color(0.85, 0.65, 0.20), "hair": Color(0.85, 0.72, 0.35)},
	{"id": "t3", "name": "Майк", "shirt": Color(0.85, 0.42, 0.10), "hair": Color(0.20, 0.12, 0.06), "cap": true},
	{"id": "t4", "name": "Нэнси", "shirt": Color(0.42, 0.24, 0.62), "hair": Color(0.30, 0.09, 0.12)},
	{"id": "t5", "name": "Томми", "shirt": Color(0.13, 0.34, 0.60), "hair": Color(0.45, 0.32, 0.14)},
]

const MONSTER_DEFS := {
	"father": {"name": "Отец", "prefix": "ww_", "color": Color(0.76, 0.10, 0.10)},
	"mother": {"name": "Мать", "prefix": "rh_", "color": Color(0.20, 0.35, 0.75)},
	"child": {"name": "Сын", "prefix": "sk_", "color": Color(0.65, 0.65, 0.65)},
}

const USE_GODOT_WOLVES := true
const USE_VAMPIRE_FAMILY := true

var world: MSWorld
var cam: Camera3D
var cam_focus: Node3D
var cam_yaw := 0.82
var cam_pitch := 0.78
var cam_dist := 17.0

var actors_root: Node3D
var wolf_parts := {}
var select_ring: MeshInstance3D
var select_light: OmniLight3D

var ui_root: Control
var top_title: Label
var hud_round: Label
var hud_turn: Label
var hud_dead: Label
var hud_scores: RichTextLabel
var hint_label: Label
var actions_box: HBoxContainer
var log_label: RichTextLabel
var level_buttons := {}
var modal: Control
var modal_panel: PanelContainer
var modal_vbox: VBoxContainer
var modal_dim: ColorRect

var phase := "menu"
var mode := "hotseat"
var players := []
var teens := []
var round := 0
var turn := 0
var selected := ""
var actions_left := 0
var current_level := 0
var ai_running := false
var order_player := 0
var order_chosen := []
var demo := false

var dragging := false
var drag_moved := 0.0

# =====================================================================
func _ready() -> void:
	world = MSWorld.new()
	world.name = "World"
	add_child(world)
	world.build()

	actors_root = Node3D.new()
	actors_root.name = "Actors"
	add_child(actors_root)

	if not USE_GODOT_WOLVES and not USE_VAMPIRE_FAMILY:
		_collect_wolf_parts()
	_build_camera()
	_build_ring()
	_build_ui()

	if "--flowtest" in OS.get_cmdline_user_args():
		demo = true
		_flow_test()
		await _take_shot()
	elif "--aitest" in OS.get_cmdline_user_args():
		await _ai_test()
		await _take_shot()
	elif "--shot-menu" in OS.get_cmdline_user_args():
		_show_mode_menu()
		await _take_shot()
	elif "--shot" in OS.get_cmdline_user_args():
		demo = true
		_demo_setup()
		await _take_shot()
	else:
		_show_mode_menu()

func _collect_wolf_parts() -> void:
	var ps := load("res://wolves_sculta.glb") as PackedScene
	if ps == null:
		return
	var inst: Node = ps.instantiate()
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var nm := String(n.name)
			for pre in ["sk_", "ww_", "rh_"]:
				if nm.begins_with(pre):
					var mi := n as MeshInstance3D
					var aabb := _xf_aabb(mi.mesh.get_aabb(), mi.transform)
					if not wolf_parts.has(pre):
						wolf_parts[pre] = []
					wolf_parts[pre].append({"mesh": mi.mesh, "xf": mi.transform, "aabb": aabb})
					break
	inst.free()

func _xf_aabb(aabb: AABB, xf: Transform3D) -> AABB:
	var out := AABB(xf * aabb.position, Vector3.ZERO)
	for i in 8:
		var p := aabb.position + Vector3(
			aabb.size.x * (1.0 if (i & 1) else 0.0),
			aabb.size.y * (1.0 if (i & 2) else 0.0),
			aabb.size.z * (1.0 if (i & 4) else 0.0))
		out = out.expand(xf * p)
	return out

func _make_wolf(prefix: String) -> Node3D:
	if USE_VAMPIRE_FAMILY:
		var vk := {"ww_": "father", "rh_": "mother", "sk_": "son"}
		var th := 0.78 if prefix == "sk_" else 1.55
		return CharacterBuilder.build(String(vk.get(prefix, "son")), th)
	if USE_GODOT_WOLVES:
		var kinds := {"ww_": "wolf", "rh_": "redhood", "sk_": "skater"}
		return WolfBuilder.build(String(kinds.get(prefix, "skater")), 1.55)
	var root := Node3D.new()
	var holder := Node3D.new()
	root.add_child(holder)
	if not wolf_parts.has(prefix):
		# запасной вариант, если GLB не импортировался
		world._add_cyl(holder, 0.35, 1.0, Vector3(0, 0.5, 0), world.mats["wood_light"], 10)
		world._add_sphere(holder, 0.28, Vector3(0, 1.15, 0.1), world.mats["wood_light"])
		return root
	var combined := AABB()
	var first := true
	for part in wolf_parts[prefix]:
		var a: AABB = part.aabb
		if first:
			combined = a
			first = false
		else:
			combined = combined.merge(a)
		var mi := MeshInstance3D.new()
		mi.mesh = part.mesh
		mi.transform = part.xf
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(mi)
	var h := maxf(0.01, combined.size.y)
	var s := 1.55 / h
	root.scale = Vector3.ONE * s
	holder.position = Vector3(-combined.get_center().x, -combined.position.y, -combined.get_center().z)
	return root

# =====================================================================
#  Камера
# =====================================================================
func _build_camera() -> void:
	cam_focus = Node3D.new()
	cam_focus.position = world.level_target(0)
	add_child(cam_focus)
	cam = Camera3D.new()
	cam.fov = 46.0
	cam.near = 0.1
	cam.far = 160.0
	add_child(cam)
	_update_camera()

func _update_camera() -> void:
	var off := Vector3(
		cos(cam_pitch) * sin(cam_yaw),
		sin(cam_pitch),
		cos(cam_pitch) * cos(cam_yaw)) * cam_dist
	cam.position = cam_focus.position + off
	cam.look_at(cam_focus.position, Vector3.UP)

func _set_level(lv: int, animate := true) -> void:
	current_level = lv
	world.switch_level(lv)
	for k in level_buttons.keys():
		var b: Button = level_buttons[k]
		b.modulate = Color(1, 1, 1, 1) if int(k) == lv else Color(0.65, 0.62, 0.58, 1)
	var yaw := 0.82
	var pitch := 0.78
	match lv:
		1:
			yaw = 0.78
			pitch = 0.56
		-1:
			yaw = 2.15
			pitch = 0.62
	if animate:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(cam_focus, "position", world.level_target(lv), 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(self, "cam_dist", world.level_distance(lv), 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(self, "cam_yaw", yaw, 0.5)
		tw.tween_property(self, "cam_pitch", pitch, 0.5)
	else:
		cam_focus.position = world.level_target(lv)
		cam_dist = world.level_distance(lv)
		cam_yaw = yaw
		cam_pitch = pitch
	_update_camera()
	_apply_visibility()

func _apply_visibility() -> void:
	if not players.size():
		return
	for p in players:
		for m in p.monsters:
			var lv: int = world.room_level(m.room)
			m.node.visible = m.alive and (lv == current_level or (current_level == 1 and lv == 0))
	for t in teens:
		var lv: int = world.room_level(t.room)
		var vis: bool = (not t.dead) and (lv == current_level or (current_level == 1 and lv == 0))
		t.node.visible = vis
		t.body.visible = t.revealed
		t.marker.visible = (not t.revealed) and (not t.dead)
	_update_ring()

# =====================================================================
#  UI
# =====================================================================
func _build_ui() -> void:
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = _make_theme()
	add_child(ui_root)

	# верхняя панель
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = 10
	top.offset_bottom = 72
	ui_root.add_child(top)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	top.add_child(hb)
	top_title = Label.new()
	top_title.text = "МОНСТРОБОЙНЯ 3D"
	top_title.add_theme_font_size_override("font_size", 26)
	top_title.add_theme_color_override("font_color", Color(0.93, 0.85, 0.66))
	hb.add_child(top_title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)
	hud_round = _hud_label("Раунд: 1")
	hud_turn = _hud_label("Ход: —")
	hud_dead = _hud_label("Жертв: 5")
	hb.add_child(hud_round)
	hb.add_child(hud_turn)
	hb.add_child(hud_dead)
	hud_scores = RichTextLabel.new()
	hud_scores.bbcode_enabled = true
	hud_scores.fit_content = true
	hud_scores.scroll_active = false
	hud_scores.custom_minimum_size = Vector2(330, 0)
	hud_scores.add_theme_font_size_override("normal_font_size", 16)
	hb.add_child(hud_scores)

	# переключатель уровней
	var lvbox := VBoxContainer.new()
	lvbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lvbox.offset_left = -150
	lvbox.offset_right = -16
	lvbox.offset_top = 86
	lvbox.offset_bottom = 240
	lvbox.add_theme_constant_override("separation", 6)
	ui_root.add_child(lvbox)
	for item in [[-1, "Подвал"], [0, "Дом"], [1, "Чердак"]]:
		var b := _button(item[1])
		b.pressed.connect(_on_level_pressed.bind(item[0]))
		lvbox.add_child(b)
		level_buttons[item[0]] = b

	# лог
	var log_panel := PanelContainer.new()
	log_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	log_panel.offset_left = 14
	log_panel.offset_top = -196
	log_panel.offset_right = 384
	log_panel.offset_bottom = -14
	ui_root.add_child(log_panel)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_active = true
	log_label.scroll_following = true
	log_label.add_theme_font_size_override("normal_font_size", 14)
	log_panel.add_child(log_label)

	# нижняя панель действий
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_left = -340
	bottom.offset_right = 340
	bottom.offset_top = -116
	bottom.offset_bottom = -14
	ui_root.add_child(bottom)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 8)
	bottom.add_child(bv)
	hint_label = Label.new()
	hint_label.text = "Выбери монстра"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 16)
	bv.add_child(hint_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 52)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bv.add_child(scroll)
	actions_box = HBoxContainer.new()
	actions_box.add_theme_constant_override("separation", 8)
	actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(actions_box)

	# модальное окно
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(modal)
	modal_dim = ColorRect.new()
	modal_dim.color = Color(0.01, 0.01, 0.02, 0.72)
	modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(modal_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	modal_panel = PanelContainer.new()
	modal_panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(modal_panel)
	var mm := MarginContainer.new()
	mm.add_theme_constant_override("margin_left", 26)
	mm.add_theme_constant_override("margin_right", 26)
	mm.add_theme_constant_override("margin_top", 22)
	mm.add_theme_constant_override("margin_bottom", 22)
	modal_panel.add_child(mm)
	modal_vbox = VBoxContainer.new()
	modal_vbox.add_theme_constant_override("separation", 12)
	mm.add_child(modal_vbox)
	modal.visible = false

func _hud_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.82, 0.79, 0.70))
	return l

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 17
	var p := StyleBoxFlat.new()
	p.bg_color = Color(0.055, 0.055, 0.075, 0.92)
	p.corner_radius_top_left = 10
	p.corner_radius_top_right = 10
	p.corner_radius_bottom_left = 10
	p.corner_radius_bottom_right = 10
	p.border_width_left = 1
	p.border_width_right = 1
	p.border_width_top = 1
	p.border_width_bottom = 1
	p.border_color = Color(0.28, 0.25, 0.22, 0.9)
	p.content_margin_left = 14
	p.content_margin_right = 14
	p.content_margin_top = 8
	p.content_margin_bottom = 8
	th.set_stylebox("panel", "PanelContainer", p)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var b := StyleBoxFlat.new()
		b.corner_radius_top_left = 7
		b.corner_radius_top_right = 7
		b.corner_radius_bottom_left = 7
		b.corner_radius_bottom_right = 7
		b.content_margin_left = 14
		b.content_margin_right = 14
		b.content_margin_top = 8
		b.content_margin_bottom = 8
		match state:
			"normal":
				b.bg_color = Color(0.16, 0.15, 0.19, 0.97)
				b.border_color = Color(0.34, 0.30, 0.25)
			"hover":
				b.bg_color = Color(0.24, 0.21, 0.24, 1.0)
				b.border_color = Color(0.52, 0.42, 0.28)
			"pressed":
				b.bg_color = Color(0.36, 0.16, 0.17, 1.0)
				b.border_color = Color(0.72, 0.36, 0.30)
			"disabled":
				b.bg_color = Color(0.10, 0.10, 0.12, 0.9)
				b.border_color = Color(0.22, 0.21, 0.20)
		b.border_width_left = 1
		b.border_width_right = 1
		b.border_width_top = 1
		b.border_width_bottom = 1
		th.set_stylebox(state, "Button", b)
	th.set_color("font_color", "Button", Color(0.90, 0.85, 0.74))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.92, 0.74))
	th.set_color("font_pressed_color", "Button", Color(1.0, 0.95, 0.85))
	th.set_color("font_disabled_color", "Button", Color(0.45, 0.43, 0.40))
	th.set_color("default_color", "RichTextLabel", Color(0.82, 0.79, 0.72))
	return th

func _button(text: String, min_w := 100.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 40)
	return b

# ---------------------------------------------------------------- модалка
func _modal_begin(title: String, subtitle := "") -> VBoxContainer:
	modal_vbox.queue_free()
	modal_vbox = VBoxContainer.new()
	modal_vbox.add_theme_constant_override("separation", 12)
	var mm := modal_panel.get_child(0) as MarginContainer
	mm.add_child(modal_vbox)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", Color(0.94, 0.87, 0.68))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_vbox.add_child(t)
	if subtitle != "":
		var s := Label.new()
		s.text = subtitle
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_theme_color_override("font_color", Color(0.76, 0.73, 0.66))
		modal_vbox.add_child(s)
	modal.visible = true
	return modal_vbox

func _modal_hide() -> void:
	modal.visible = false

# =====================================================================
#  МЕНЮ И ПОРЯДОК ЖЕРТВ
# =====================================================================
func _show_mode_menu() -> void:
	phase = "menu"
	_modal_hide()
	_clear_actors()
	var v := _modal_begin("МОНСТРОБОЙНЯ", "Хижина в лесу. Пятеро подростков. Две семьи монстров.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)

	var rules := RichTextLabel.new()
	rules.bbcode_enabled = true
	rules.scroll_active = true
	rules.custom_minimum_size = Vector2(340, 380)
	rules.add_theme_font_size_override("normal_font_size", 14)
	rules.add_theme_constant_override("line_separation", 4)
	rules.text = "\n".join(PackedStringArray([
		"[color=#e8c979][b]Как играть[/b][/color]",
		"[b]Цель:[/b] убить пятерых подростков в своём тайном порядке и набрать больше очков.",
		"[b]Монстры:[/b] у каждого игрока Отец, Мать и Сын. У монстра 2 действия за ход.",
		"[b]Действия:[/b] переместиться, обыскать, атаковать, напугать.",
		"[b]Атака:[/b] 2d6, успех на 6+.",
		"[b]Очки:[/b] +1 за убийство, +3 если жертва следующая в порядке, +5 за весь порядок.",
		"[b]Порядок жертв:[/b] в начале тайно расставь Джока, Сьюзи, Майка, Нэнси и Томми. Есть кнопка «Случайно».",
		"[b]Победа:[/b] когда все подростки мертвы — у кого больше очков.",
	]))
	row.add_child(rules)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(200, 0)
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	var choose := Label.new()
	choose.text = "Выбери режим"
	choose.add_theme_font_size_override("font_size", 20)
	choose.add_theme_color_override("font_color", Color(0.93, 0.85, 0.66))
	right.add_child(choose)
	var b1 := _button("2 игрока", 200)
	b1.pressed.connect(_start_new_game.bind("hotseat"))
	right.add_child(b1)
	var b2 := _button("Против ИИ", 200)
	b2.pressed.connect(_start_new_game.bind("ai"))
	right.add_child(b2)
	var hint := Label.new()
	hint.text = "2 игрока — по очереди за одним устройством.\nИИ — второй семьёй управляет компьютер."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.62, 0.60, 0.55))
	hint.custom_minimum_size = Vector2(200, 0)
	right.add_child(hint)
	modal.visible = true

func _start_new_game(m: String) -> void:
	mode = m
	order_player = 0
	order_chosen = []
	_build_game_data()
	_set_level(0, false)
	phase = "order"
	_modal_hide()
	_show_order(0)

func _build_game_data() -> void:
	players = [
		{"id": 0, "name": "Игрок 1", "human": true, "color": Color(0.85, 0.20, 0.20), "score": 0, "order": [], "monsters": []},
		{"id": 1, "name": "ИИ" if mode == "ai" else "Игрок 2", "human": mode != "ai", "color": Color(0.28, 0.45, 0.85), "score": 0, "order": [], "monsters": []},
	]
	teens = []
	for d in TEEN_DEFS:
		var room: String = world.room_order[randi() % world.room_order.size()]
		teens.append({"id": d.id, "name": d.name, "room": room, "revealed": false, "dead": false})
	_free_actor_nodes()
	for p in players:
		for t in ["father", "mother", "child"]:
			var node := _make_wolf(MONSTER_DEFS[t].prefix)
			node.rotation_degrees.y = randi_range(0, 359)
			actors_root.add_child(node)
			var m := {
				"id": "%d-%s" % [p.id, t], "type": t, "name": MONSTER_DEFS[t].name,
				"room": "hall", "owner": p.id, "alive": true, "used": false, "node": node,
			}
			p.monsters.append(m)
	for t in teens:
		var td := _teen_def(t.id)
		var node := _make_teen(td)
		actors_root.add_child(node)
		t["node"] = node
		t["body"] = node.get_node("Body")
		t["marker"] = node.get_node("Marker")
	for p in players:
		for m in p.monsters:
			_layout_room(m.room, false)
	for r in world.room_order:
		_layout_room(r, false)
	_apply_visibility()
	_update_hud()
	_log("Ночь начинается. Дом просыпается…", Color(0.75, 0.72, 0.65))
	_rebuild_actions()

func _teen_def(id: String) -> Dictionary:
	for d in TEEN_DEFS:
		if d.id == id:
			return d
	return TEEN_DEFS[0]

func _make_teen(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var skin := Color(0.86, 0.68, 0.53)
	var shirt: Color = d.shirt
	var hair: Color = d.hair
	# ноги
	for sx in [-0.10, 0.10]:
		var leg := CapsuleMesh.new()
		leg.radius = 0.075
		leg.height = 0.52
		var lm := MeshInstance3D.new()
		lm.mesh = leg
		lm.material_override = world._solid(Color(0.20, 0.20, 0.24), 0.9)
		lm.position = Vector3(sx, 0.28, 0)
		body.add_child(lm)
		var shoe := world._add_box(body, Vector3(0.15, 0.10, 0.24), Vector3(sx, 0.06, 0.03), world.mats["black"])
	# туловище
	var torso := CapsuleMesh.new()
	torso.radius = 0.20
	torso.height = 0.55
	var tm := MeshInstance3D.new()
	tm.mesh = torso
	tm.material_override = world._solid(shirt, 0.9)
	tm.position = Vector3(0, 0.78, 0)
	body.add_child(tm)
	# руки
	for sx in [-0.27, 0.27]:
		var arm := CapsuleMesh.new()
		arm.radius = 0.06
		arm.height = 0.45
		var am := MeshInstance3D.new()
		am.mesh = arm
		am.material_override = world._solid(shirt, 0.9)
		am.position = Vector3(sx, 0.80, 0)
		am.rotation_degrees = Vector3(0, 0, 12 if sx > 0 else -12)
		body.add_child(am)
		var hand := world._add_sphere(body, 0.055, Vector3(sx * 1.02, 0.57, 0), world._solid(skin, 0.8))
	# голова
	var head := world._add_sphere(body, 0.175, Vector3(0, 1.14, 0), world._solid(skin, 0.8))
	var hair_m := world._add_sphere(body, 0.185, Vector3(0, 1.20, -0.015), world._solid(hair, 0.95))
	hair_m.scale = Vector3(1.0, 0.75, 1.0)
	if d.get("cap", false):
		var cap := world._add_cyl(body, 0.19, 0.10, Vector3(0, 1.32, -0.01), world._solid(Color(0.12, 0.30, 0.55), 0.9), 12)
		var brim := world._add_box(body, Vector3(0.30, 0.03, 0.18), Vector3(0, 1.27, 0.16), world._solid(Color(0.12, 0.30, 0.55), 0.9))
	# глаза
	for sx in [-0.065, 0.065]:
		world._add_sphere(body, 0.028, Vector3(sx, 1.15, 0.155), world.mats["black"])
		world._add_sphere(body, 0.010, Vector3(sx - 0.008, 1.155, 0.177), world.mats["white"])
	# маркер «?»
	var marker := Label3D.new()
	marker.name = "Marker"
	marker.text = "?"
	marker.font_size = 110
	marker.pixel_size = 0.006
	marker.modulate = Color(0.92, 0.85, 0.62)
	marker.outline_size = 18
	marker.outline_modulate = Color(0.05, 0.04, 0.03, 0.95)
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.position = Vector3(0, 1.65, 0)
	marker.no_depth_test = false
	root.add_child(marker)
	root.scale = Vector3.ONE * 0.82
	return root

func _clear_actors() -> void:
	_free_actor_nodes()
	players = []
	teens = []

func _free_actor_nodes() -> void:
	if actors_root == null:
		return
	for c in actors_root.get_children():
		c.queue_free()

func _show_order(pi: int) -> void:
	var p: Dictionary = players[pi]
	if not p.human:
		var ids: Array = []
		for t in teens:
			ids.append(t.id)
		ids.shuffle()
		p.order = ids
		if pi == 0:
			_show_order(1)
		else:
			_start_play()
		return
	order_player = pi
	order_chosen = []
	_build_order_ui()

func _build_order_ui() -> void:
	var p: Dictionary = players[order_player]
	var v := _modal_begin("%s, порядок жертв" % p.name,
		"Тайно расставь подростков: в каком порядке ты хочешь их убить.\nЗа попадание в свой порядок — больше очков.")
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		var l := Label.new()
		l.custom_minimum_size = Vector2(64, 54)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 20)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.10, 0.13, 0.9)
		sb.corner_radius_top_left = 8
		sb.corner_radius_top_right = 8
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.40, 0.34, 0.24)
		l.add_theme_stylebox_override("normal", sb)
		if i < order_chosen.size():
			var td := _teen_def(order_chosen[i])
			l.text = td.name
			l.add_theme_color_override("font_color", Color(0.95, 0.88, 0.70))
		else:
			l.text = str(i + 1)
			l.add_theme_color_override("font_color", Color(0.45, 0.43, 0.40))
		slots.add_child(l)
	v.add_child(slots)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for t in teens:
		var b := _button(t.name, 110)
		if order_chosen.has(t.id):
			b.disabled = true
		b.pressed.connect(_on_order_pick.bind(t.id))
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var rnd := _button("Случайно", 130)
	rnd.pressed.connect(_on_order_random)
	row.add_child(rnd)
	var clr := _button("Сбросить", 120)
	clr.disabled = order_chosen.is_empty()
	clr.pressed.connect(_on_order_clear)
	row.add_child(clr)
	var ok := _button("Подтвердить", 170)
	ok.disabled = order_chosen.size() < 5
	ok.pressed.connect(_on_order_confirm)
	row.add_child(ok)
	v.add_child(row)
	if mode == "hotseat" and order_player == 1:
		var warn := Label.new()
		warn.text = "Игрок 1, отвернись!"
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn.add_theme_color_override("font_color", Color(0.95, 0.55, 0.40))
		v.add_child(warn)
	modal.visible = true

func _on_order_pick(id: String) -> void:
	if order_chosen.size() >= 5 or order_chosen.has(id):
		return
	order_chosen.append(id)
	_build_order_ui()

func _on_order_random() -> void:
	order_chosen = ["t1", "t2", "t3", "t4", "t5"]
	order_chosen.shuffle()
	_build_order_ui()

func _on_order_clear() -> void:
	order_chosen = []
	_build_order_ui()

func _on_order_confirm() -> void:
	players[order_player].order = order_chosen.duplicate()
	if order_player == 0:
		if mode == "ai":
			_show_order(1)
		else:
			_modal_hide()
			var v := _modal_begin("Передай устройство", "Теперь порядок жертв выбирает Игрок 2.")
			var b := _button("Готов", 200)
			b.pressed.connect(func():
				_modal_hide()
				_show_order(1))
			v.add_child(b)
			modal.visible = true
	else:
		_modal_hide()
		_start_play()

func _start_play() -> void:
	phase = "play"
	round = 1
	turn = 0
	selected = ""
	actions_left = 0
	_modal_hide()
	_log("Порядок жертв установлен. Охота начинается.", Color(0.85, 0.72, 0.45))
	_begin_turn()

func _begin_turn() -> void:
	if phase != "play":
		return
	var p: Dictionary = players[turn]
	for m in p.monsters:
		m.used = false
	selected = ""
	actions_left = 0
	_update_hud()
	_rebuild_actions()
	hint_label.text = "%s: выбери монстра" % p.name
	if not p.human:
		_ai_turn()

# =====================================================================
#  ДЕЙСТВИЯ
# =====================================================================
func _current_player() -> Dictionary:
	return players[turn]

func _selected_monster() -> Dictionary:
	for m in _current_player().monsters:
		if m.id == selected:
			return m
	return {}

func _select_monster(mid: String) -> void:
	var p: Dictionary = _current_player()
	for m in p.monsters:
		if m.id == mid and not m.used and m.alive:
			selected = mid
			actions_left = 2
			_log("%s выходит на охоту." % m.name, Color(0.82, 0.78, 0.66))
			_rebuild_actions()
			_update_ring()
			return

func _on_monster_pressed(mid: String) -> void:
	_select_monster(mid)

func _spend() -> void:
	actions_left -= 1
	var m := _selected_monster()
	if m.is_empty():
		return
	if actions_left <= 0:
		m.used = true
		selected = ""
		_log("%s закончил." % m.name, Color(0.55, 0.55, 0.52))
		_rebuild_actions()
		_update_ring()
		if not _has_unused(_current_player()):
			_end_turn()
		return
	_rebuild_actions()
	_update_ring()

func _has_unused(p: Dictionary) -> bool:
	for m in p.monsters:
		if m.alive and not m.used:
			return true
	return false

func _end_turn() -> void:
	if phase != "play":
		return
	selected = ""
	var next := (turn + 1) % 2
	if next == 0:
		round += 1
	turn = next
	_update_hud()
	_begin_turn()

func _move_monster(m: Dictionary, room: String) -> void:
	m.room = room
	_layout_room(room)
	if world.room_level(room) != current_level:
		_set_level(world.room_level(room))
	_apply_visibility()
	_log("%s крадётся в «%s»." % [m.name, world.room_name(room)], Color(0.78, 0.76, 0.70))
	_spend()

func _on_move_pressed(room: String) -> void:
	var m := _selected_monster()
	if m.is_empty():
		return
	if room in NEI.get(m.room, []):
		_move_monster(m, room)

func _on_move_menu() -> void:
	var m := _selected_monster()
	if m.is_empty():
		return
	_rebuild_actions(true)

func _do_search() -> void:
	var m := _selected_monster()
	if m.is_empty():
		return
	var found := []
	for t in teens:
		if t.room == m.room and not t.dead:
			t.revealed = true
			found.append(t.name)
	if found.is_empty():
		_log("%s шарит в темноте — никого." % m.name, Color(0.62, 0.60, 0.55))
	else:
		_log("%s находит: %s!" % [m.name, ", ".join(found)], Color(0.88, 0.70, 0.42))
	_apply_visibility()
	_spend()

func _do_attack() -> void:
	var m := _selected_monster()
	if m.is_empty():
		return
	var target: Dictionary = {}
	for t in teens:
		if t.room == m.room and not t.dead:
			target = t
			break
	if target.is_empty():
		_log("Не по кому бить.", Color(0.62, 0.60, 0.55))
		return
	var d1 := randi_range(1, 6)
	var d2 := randi_range(1, 6)
	var total := d1 + d2
	_log("Бросок: %d + %d = %d" % [d1, d2, total], Color(0.72, 0.70, 0.62))
	if total >= 6:
		target.dead = true
		target.revealed = true
		var p: Dictionary = _current_player()
		var killed := 0
		for t in teens:
			if p.order.has(t.id) and t.dead:
				killed += 1
		var idx: int = p.order.find(target.id)
		var pts := 1
		if idx != -1 and idx == killed - 1:
			pts = 3
		p.score += pts
		_log("%s разрывает %s! +%d очк." % [m.name, target.name, pts], Color(0.95, 0.45, 0.35))
		if _order_done(p):
			p.score += 5
			_log("%s выполнил весь порядок! +5" % p.name, Color(0.95, 0.75, 0.35))
		_apply_visibility()
		if _all_dead():
			_game_over()
			return
	else:
		_log("%s бьёт, но %s вырывается." % [m.name, target.name], Color(0.70, 0.62, 0.52))
	_spend()

func _do_scare() -> void:
	var m := _selected_monster()
	if m.is_empty():
		return
	var target: Dictionary = {}
	for t in teens:
		if t.room == m.room and not t.dead:
			target = t
			break
	if target.is_empty():
		_log("Некого пугать.", Color(0.62, 0.60, 0.55))
		return
	var opts: Array = NEI.get(target.room, [])
	if opts.is_empty():
		return
	var dest: String = opts[randi() % opts.size()]
	target.room = dest
	_layout_room(dest)
	_log("%s в ужасе бежит в «%s»." % [target.name, world.room_name(dest)], Color(0.80, 0.68, 0.48))
	_apply_visibility()
	_spend()

func _order_done(p: Dictionary) -> bool:
	for id in p.order:
		var found := false
		for t in teens:
			if t.id == id and t.dead:
				found = true
		if not found:
			return false
	return p.order.size() == 5

func _all_dead() -> bool:
	for t in teens:
		if not t.dead:
			return false
	return true

func _game_over() -> void:
	phase = "over"
	selected = ""
	_rebuild_actions()
	var sorted := players.duplicate()
	sorted.sort_custom(func(a, b): return a.score > b.score)
	var title := "Победа: %s" % sorted[0].name
	if sorted.size() > 1 and sorted[0].score == sorted[1].score:
		title = "Ничья!"
	var sub := ""
	for p in players:
		sub += "%s: %d очк.\n" % [p.name, p.score]
	var v := _modal_begin(title, sub)
	var b := _button("Сыграть ещё", 200)
	b.pressed.connect(_show_mode_menu)
	v.add_child(b)
	modal.visible = true
	_log(title, Color(0.95, 0.78, 0.40))

# =====================================================================
#  ИИ
# =====================================================================
func _ai_turn() -> void:
	if ai_running or phase != "play":
		return
	ai_running = true
	await get_tree().create_timer(0.7).timeout
	while phase == "play" and turn == 1:
		var p: Dictionary = players[1]
		var m: Dictionary = {}
		for mm in p.monsters:
			if mm.alive and not mm.used:
				m = mm
				break
		if m.is_empty():
			_end_turn()
			break
		_select_monster(m.id)
		await get_tree().create_timer(0.6).timeout
		while actions_left > 0 and phase == "play" and selected != "":
			var here := []
			for t in teens:
				if t.room == m.room and not t.dead:
					here.append(t)
			if here.size() > 0:
				if not here[0].revealed:
					_do_search()
				else:
					_do_attack()
			else:
				var target: Dictionary = {}
				for t in teens:
					if not t.dead:
						target = t
						break
				if target.is_empty():
					break
				var path := _bfs(m.room, target.room)
				if path.size() > 1:
					_move_monster(m, path[1])
				else:
					_spend()
			await get_tree().create_timer(0.7).timeout
		if turn != 1 or phase != "play":
			break
	ai_running = false

func _bfs(a: String, b: String) -> Array:
	var q: Array = [[a]]
	var seen := {a: true}
	while not q.is_empty():
		var path: Array = q.pop_front()
		var last: String = path[path.size() - 1]
		if last == b:
			return path
		for n in NEI.get(last, []):
			if not seen.has(n):
				seen[n] = true
				var np: Array = path.duplicate()
				np.append(n)
				q.append(np)
	return [a]

# =====================================================================
#  Размещение и подсветка
# =====================================================================
func _layout_room(room: String, animate := true) -> void:
	if room == "":
		return
	var list := []
	for p in players:
		for m in p.monsters:
			if m.alive and m.room == room and m.node:
				list.append(m.node)
	for t in teens:
		if not t.dead and t.room == room and t.node:
			list.append(t.node)
	var c: Vector3 = world.room_center(room)
	var n := list.size()
	for i in n:
		var ang := TAU * float(i) / maxf(1.0, float(n)) + 0.35
		var rad := 0.65 if n <= 2 else 0.95
		var target := c + Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		if animate:
			var tw := create_tween()
			tw.tween_property(list[i], "position", target, 0.35).set_trans(Tween.TRANS_SINE)
		else:
			list[i].position = target

func _build_ring() -> void:
	select_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.52
	t.outer_radius = 0.62
	t.rings = 24
	t.ring_segments = 8
	select_ring.mesh = t
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.55, 0.25)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.2)
	m.emission_energy_multiplier = 1.8
	select_ring.material_override = m
	select_ring.visible = false
	add_child(select_ring)
	select_light = OmniLight3D.new()
	select_light.light_color = Color(1.0, 0.78, 0.52)
	select_light.light_energy = 1.8
	select_light.omni_range = 3.8
	select_light.visible = false
	add_child(select_light)

func _update_ring() -> void:
	if select_ring == null:
		return
	var m := _selected_monster()
	if m.is_empty():
		select_ring.visible = false
		if select_light:
			select_light.visible = false
		return
	select_ring.visible = m.node.visible
	select_ring.position = m.node.position + Vector3(0, 0.04, 0)
	select_ring.rotation_degrees = Vector3.ZERO
	if select_light:
		select_light.visible = m.node.visible
		select_light.position = m.node.position + Vector3(0, 1.1, 0)

func _process(_dt: float) -> void:
	_update_camera()
	if players.size() > 0:
		_update_ring()

# =====================================================================
#  HUD / лог / действия
# =====================================================================
func _update_hud() -> void:
	if players.is_empty():
		hud_round.text = "Раунд: —"
		hud_turn.text = "Ход: —"
		hud_dead.text = "Жертв: 5"
		hud_scores.text = ""
		return
	hud_round.text = "Раунд: %d" % round
	hud_turn.text = "Ход: %s" % players[turn].name
	var dead := 0
	for t in teens:
		if t.dead:
			dead += 1
	hud_dead.text = "Жертв: %d" % dead
	var s := ""
	for p in players:
		var col: Color = p.color
		s += "[color=#%s]%s[/color]: %d   " % [col.to_html(false), p.name, p.score]
	hud_scores.text = s

func _log(text: String, col: Color) -> void:
	if log_label == null:
		return
	log_label.append_text("[color=#%s]%s[/color]\n" % [col.to_html(false), text])
	log_label.scroll_to_line(maxi(0, log_label.get_line_count() - 1))

func _clear_actions() -> void:
	for c in actions_box.get_children():
		c.queue_free()

func _rebuild_actions(show_moves := false) -> void:
	if actions_box == null:
		return
	_clear_actions()
	if phase != "play":
		hint_label.text = ""
		return
	var p: Dictionary = _current_player()
	if selected == "":
		var any := false
		for m in p.monsters:
			if m.alive and not m.used:
				any = true
				var b := _button("%s (%d)" % [m.name, 2], 130)
				b.pressed.connect(_on_monster_pressed.bind(m.id))
				actions_box.add_child(b)
		if not any:
			var b := _button("Завершить ход", 160)
			b.pressed.connect(_end_turn)
			actions_box.add_child(b)
			hint_label.text = "Все монстры сходили"
		else:
			hint_label.text = "%s: выбери монстра" % p.name
		return
	var m := _selected_monster()
	if m.is_empty():
		return
	hint_label.text = "%s · «%s» · действий: %d" % [m.name, world.room_name(m.room), actions_left]
	if show_moves:
		for r in NEI.get(m.room, []):
			var b := _button(world.room_name(r), 110)
			b.pressed.connect(_on_move_pressed.bind(r))
			actions_box.add_child(b)
		var c := _button("Отмена", 90)
		c.pressed.connect(func(): _rebuild_actions(false))
		actions_box.add_child(c)
		return
	var move := _button("Переместиться", 130)
	move.pressed.connect(_on_move_menu)
	actions_box.add_child(move)
	var search := _button("Обыскать", 110)
	search.pressed.connect(_do_search)
	actions_box.add_child(search)
	var atk := _button("Атаковать", 110)
	atk.disabled = not _has_teen(m.room)
	atk.pressed.connect(_do_attack)
	actions_box.add_child(atk)
	var scare := _button("Напугать", 105)
	scare.disabled = not _has_teen(m.room)
	scare.pressed.connect(_do_scare)
	actions_box.add_child(scare)
	var done := _button("Готово", 90)
	done.pressed.connect(func():
		selected = ""
		_rebuild_actions()
		_update_ring())
	actions_box.add_child(done)

func _has_teen(room: String) -> bool:
	for t in teens:
		if t.room == room and not t.dead:
			return true
	return false

# =====================================================================
#  Ввод
# =====================================================================
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				dragging = true
				drag_moved = 0.0
			else:
				if dragging and drag_moved < 6.0:
					_on_click(e.position)
				dragging = false
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			cam_dist = clampf(cam_dist - 1.2, 8.0, 28.0)
			_update_camera()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			cam_dist = clampf(cam_dist + 1.2, 8.0, 28.0)
			_update_camera()
	elif e is InputEventMouseMotion and dragging:
		drag_moved += absf(e.relative.x) + absf(e.relative.y)
		cam_yaw -= e.relative.x * 0.005
		cam_pitch = clampf(cam_pitch - e.relative.y * 0.004, 0.22, 1.32)
		_update_camera()

func _on_click(pos: Vector2) -> void:
	if phase != "play" or modal.visible or selected == "":
		return
	var m := _selected_monster()
	if m.is_empty():
		return
	var origin := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	var y: float = world.room_center(m.room).y
	var plane := Plane(Vector3.UP, y)
	var hit = plane.intersects_ray(origin, dir)
	if hit == null:
		return
	var room: String = world.room_at(hit, current_level)
	if room == "":
		return
	if room in NEI.get(m.room, []):
		_move_monster(m, room)
	else:
		_log("Слишком далеко: из «%s» туда не пройти." % world.room_name(m.room), Color(0.62, 0.55, 0.48))

func _on_level_pressed(lv: int) -> void:
	_set_level(lv)

# =====================================================================
#  Скриншот-режим
# =====================================================================
func _demo_setup() -> void:
	mode = "hotseat"
	_build_game_data()
	players[0].order = ["t1", "t2", "t3", "t4", "t5"]
	players[1].order = ["t3", "t1", "t5", "t2", "t4"]
	phase = "play"
	turn = 0
	round = 2
	teens[0].revealed = true
	teens[1].revealed = true
	teens[2].dead = true
	teens[3].revealed = true
	players[0].score = 7
	players[1].score = 4
	for t in teens:
		if t.dead:
			t.node.visible = false
			t.marker.visible = false
	_update_hud()
	_begin_turn()
	var lv := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			lv = int(a.split("=")[1])
		if a.begins_with("--yaw="):
			cam_yaw = float(a.split("=")[1])
		if a.begins_with("--pitch="):
			cam_pitch = float(a.split("=")[1])
		if a == "--noui":
			ui_root.visible = false
	_set_level(lv, false)
	_update_camera()
	_apply_visibility()
	_select_monster(players[0].monsters[0].id)
	_rebuild_actions()
	_log("Демо-кадр: карта и персонажи.", Color(0.85, 0.75, 0.5))

func _flow_test() -> void:
	_start_new_game("hotseat")
	_on_order_random()
	print("FLOW random_order=", order_chosen)
	_on_order_confirm()
	_modal_hide()
	_show_order(1)
	_on_order_random()
	_on_order_confirm()
	print("FLOW phase=", phase, " turn=", turn, " orders=", players[0].order, players[1].order)
	_select_monster(players[0].monsters[0].id)
	print("FLOW selected=", selected, " actions=", actions_left)
	_on_move_menu()
	_on_move_pressed(NEI["hall"][0])
	print("FLOW after_move room=", players[0].monsters[0].room, " actions=", actions_left, " phase=", phase)
	await get_tree().create_timer(0.4).timeout

func _ai_test() -> void:
	mode = "ai"
	_build_game_data()
	players[0].order = ["t1", "t2", "t3", "t4", "t5"]
	players[1].order = ["t3", "t1", "t5", "t2", "t4"]
	phase = "play"
	turn = 0
	round = 1
	_update_hud()
	_end_turn()
	await get_tree().create_timer(14.0).timeout
	print("AITEST phase=", phase, " turn=", turn, " round=", round, " score=", players[0].score, "/", players[1].score)
	for t in teens:
		print("AITEST teen ", t.name, " room=", t.room, " dead=", t.dead, " revealed=", t.revealed)

func _take_shot() -> void:
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://preview.png")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	img.save_png(out)
	print("SHOT_SAVED ", out)
	get_tree().quit()
