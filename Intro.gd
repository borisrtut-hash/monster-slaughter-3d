extends Control

# Стартовое интро: ролик с броском костей.
# После ролика (или по кнопке) — переход в главное меню.

const NEXT_SCENE := "res://Main.tscn"

var video: VideoStreamPlayer
var fade: ColorRect
var skip: Button
var finished := false
var shot_mode := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.004, 0.004, 0.008, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Заголовок-подложка: виден, если видео не загрузилось.
	var title := Label.new()
	title.text = "МОНСТРОБОЙНЯ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.88, 0.79, 0.60))
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03))
	title.add_theme_constant_override("outline_size", 10)
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title)

	video = VideoStreamPlayer.new()
	video.stream = load("res://intro.ogv")
	video.expand = true
	video.autoplay = true
	video.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(video)
	video.finished.connect(_finish)

	skip = Button.new()
	skip.text = "Пропустить"
	skip.add_theme_font_size_override("font_size", 18)
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -196
	skip.offset_top = -66
	skip.offset_right = -24
	skip.offset_bottom = -24
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.07, 0.65)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.38, 0.25, 0.8)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	skip.add_theme_stylebox_override("normal", sb)
	skip.add_theme_stylebox_override("hover", sb)
	skip.add_theme_stylebox_override("pressed", sb)
	skip.add_theme_color_override("font_color", Color(0.90, 0.85, 0.74))
	skip.pressed.connect(_finish)
	add_child(skip)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(0, 0, 0, 0), 0.8)

	shot_mode = "--shot-intro" in OS.get_cmdline_user_args()
	if shot_mode:
		await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://intro_preview.png"))
		print("INTRO_SHOT_SAVED")
		get_tree().quit()
		return

	# Страховка, если ролик не запустился.
	await get_tree().create_timer(12.0).timeout
	_finish()

func _finish() -> void:
	if finished:
		return
	finished = true
	if video:
		video.stop()
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(0, 0, 0, 1), 0.6)
	await tw.finished
	get_tree().change_scene_to_file(NEXT_SCENE)
