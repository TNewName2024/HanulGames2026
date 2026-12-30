extends Node3D
## Hold to play on the 아이북, let go before the teacher sees you.

enum State { TITLE, PLAY, CAUGHT, WON, LOST }
enum Teacher { WRITE, WARN, LOOK }

const GOAL := 16  # "15점을 넘기면 성공"
const MAX_DEMERITS := 3
const TEACHER_HOME := Vector3(0.45, 0.1, -4.55)

var state := State.TITLE
var teacher_state := Teacher.WRITE
var score_time := 0.0
var score := 0
var demerits := 0
var playing_game := false
var teacher_timer := 3.0

var _need_release := false
var _look_age := 0.0
var _caught_time := 0.0
var _released_late := false
var _warn_length := 0.8
var _fakes := 0
var _t := 0.0

var room: Classroom
var hud: Hud
var camera: Camera3D
var teacher := Node3D.new()
var sprite := Sprite3D.new()
var mark := Label3D.new()
var _tex: Dictionary = {}
var _sounds: Dictionary = {}
var _writing := AudioStreamPlayer.new()
var _typing := AudioStreamPlayer.new()
var _voice := AudioStreamPlayer.new()
var _cam_pos := Vector3.ZERO
var _cam_target := Vector3.ZERO
var _cam_fov := 50.0
var _flip := 1.0

func _ready() -> void:
	add_to_group("game")
	var font := load("res://assets/fonts/jua/Jua-Regular.ttf") as FontFile
	var stamp_font := load("res://assets/fonts/blackhan/BlackHanSans-Regular.ttf") as FontFile
	for n: String in ["front", "back", "peek", "angry"]:
		_tex[n] = load("res://assets/teacher/%s.svg" % n)
	_sounds["caught_voice"] = _blip(390, 90, 0.65, 0.4)
	_sounds["fail_voice"] = _blip(215, 60, 0.83, 0.4)
	_sounds["hmm"] = _blip(155, 275, 0.44, 0.32)
	_sounds["writing"] = _blip(1240, 720, 0.29, 0.045)
	_sounds["typing"] = _blip(185, 55, 0.099, 0.15)
	_sounds["stamp"] = _blip(119, 39, 0.21, 0.7)
	_sounds["win"] = _blip(460, 1390, 0.62, 0.32)
	_sounds["bell"] = _blip(1290, 1240, 0.54, 0.22)
	_sounds["tick"] = _blip(880.0, 1320.0, 0.09, 0.3)
	_sounds["jump"] = _blip(300.0, 700.0, 0.12, 0.35)
	_sounds["alert"] = _blip(520.0, 130.0, 0.5, 0.55)

	_build_world(font)
	hud = Hud.new()
	hud.font = font
	hud.stamp_font = stamp_font
	add_child(hud)
	hud.laptop.jump_sound = _sounds["jump"]
	hud.start_pressed.connect(start_game)
	hud.retry_pressed.connect(start_game)
	hud.resume_pressed.connect(func() -> void: set_paused(false))
	hud.pause_pressed.connect(func() -> void: set_paused(true))
	hud.home_pressed.connect(go_home)

	for p: AudioStreamPlayer in [_writing, _typing, _voice]:
		p.bus = &"SFX"
		add_child(p)
	for key in ["writing", "typing"]:
		var sound := _sounds[key] as AudioStreamWAV
		sound.loop_end = sound.data.size() >> 1
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_writing.stream = _sounds["writing"]
	_writing.volume_db = -12.0
	_typing.stream = _sounds["typing"]
	_typing.volume_db = -6.0

	get_window().size_changed.connect(_fit_window)
	_fit_window()
	go_home()
	_snap_camera()

func _build_world(font: Font) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("cfd6d6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("eef0ff")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-62), deg_to_rad(-24), 0)
	sun.light_color = Color("fff3e2")
	sun.light_energy = 0.34
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 18.0
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-15), deg_to_rad(35), 0)
	fill.light_energy = 0.14
	add_child(fill)

	room = Classroom.new()
	room.font = font
	add_child(room)

	add_child(teacher)
	teacher.position = TEACHER_HOME
	var shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.005
	shadow.mesh = disc
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0, 0, 0, 0.3)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override = sm
	shadow.position.y = 0.01
	teacher.add_child(shadow)
	sprite.texture = _tex["back"]
	sprite.pixel_size = 2.3 / 940.0
	sprite.offset = Vector2(0, 470)
	sprite.shaded = false
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	teacher.add_child(sprite)
	mark.font = font
	mark.font_size = 160
	mark.pixel_size = 0.0042
	mark.outline_size = 40
	mark.outline_modulate = Color("22304a")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.render_priority = 4
	mark.outline_render_priority = 3
	mark.position = Vector3(0.65, 2.2, 0)
	teacher.add_child(mark)

	camera = Camera3D.new()
	camera.near = 0.1
	camera.far = 40.0
	add_child(camera)
	camera.current = true

static func _blip(from_hz: float, to_hz: float, seconds: float, gain: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(seconds * rate)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var part := float(i) / count
		phase += from_hz * pow(to_hz / from_hz, part) / rate
		var wave := signf(sin(phase * TAU)) * 0.5 + sin(phase * TAU) * 0.5
		var envelope := minf(part * 40.0, 1.0) * pow(1.0 - part, 1.5)
		bytes.encode_s16(i * 2, int(wave * envelope * gain * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream

func _fit_window() -> void:
	var win := get_window()
	var portrait := win.size.y > win.size.x
	var base := Vector2i(720, 1280) if portrait else Vector2i(1280, 720)
	if win.content_scale_size != base:
		win.content_scale_size = base

# ---------------------------------------------------------------- flow

func go_home() -> void:
	get_tree().paused = false
	state = State.TITLE
	_reset_values()
	hud.show_title()

func _reset_values() -> void:
	score_time = 0.0
	score = 0
	demerits = 0
	playing_game = false
	_need_release = true
	_fakes = 0
	_released_late = false
	room.stare(false)
	_writing.stop()
	_typing.stop()
	_voice.stop()
	hud.laptop.reset()
	hud.laptop.game_score = 0
	hud.set_score(0)
	hud.set_demerits(0)
	teacher.position = TEACHER_HOME
	_set_teacher(Teacher.WRITE)
	teacher_timer = 3.4

func start_game() -> void:
	get_tree().paused = false
	_reset_values()
	state = State.PLAY
	hud.show_play()
	hud.laptop.set_mode(Laptop.Mode.NOTES)
	hud.set_activity(false)
	hud.toast("선생님이 판서할 때 꾹!")
	_voice.stream = _sounds["bell"]
	_voice.volume_db = -10.0
	_voice.play()
	_writing.play()

func set_paused(on: bool) -> void:
	if state != State.PLAY and state != State.CAUGHT:
		return
	get_tree().paused = on
	_need_release = true
	hud.show_pause(on)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		set_paused(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud != null and state == State.PLAY:
		set_paused(true)

func _set_teacher(s: Teacher) -> void:
	teacher_state = s
	var difficulty := clampf(float(score) / GOAL + demerits * 0.12, 0.0, 1.0)
	match s:
		Teacher.WRITE:
			teacher_timer = randf_range(1.9, 3.8) - difficulty * 0.9
			_change_pose("back")
			mark.text = ""
			if state == State.PLAY:
				_writing.play()
		Teacher.WARN:
			_warn_length = lerpf(0.9, 0.52, difficulty)
			teacher_timer = _warn_length
			_change_pose("peek")
			mark.text = "?"
			mark.modulate = Color("ffd23f")
			_writing.stop()
			_voice.stream = _sounds["hmm"]
			_voice.volume_db = 0.0
			_voice.play()
		Teacher.LOOK:
			teacher_timer = randf_range(1.1, 2.0) + difficulty * 0.35
			_look_age = 0.0
			_change_pose("front")
			mark.text = "!"
			mark.modulate = Color("ff5a4d")
			GameAudio.play(_sounds["tick"], -6.0)

func _change_pose(n: String) -> void:
	if sprite.texture != _tex[n]:
		sprite.texture = _tex[n]
		_flip = 0.0

func _step_teacher(delta: float) -> void:
	teacher_timer -= delta
	if teacher_state == Teacher.LOOK:
		_look_age += delta
	if teacher_timer > 0.0:
		return
	match teacher_state:
		Teacher.WRITE:
			_set_teacher(Teacher.WARN)
		Teacher.WARN:
			# Sometimes she only pretends and goes back to the board.
			if score >= 3 and _fakes < 1 and randf() < 0.28:
				_fakes += 1
				_set_teacher(Teacher.WRITE)
				hud.toast("휴, 페이크였다!", Color("aee6ff"))
			else:
				_fakes = 0
				_set_teacher(Teacher.LOOK)
		Teacher.LOOK:
			_set_teacher(Teacher.WRITE)

func _physics_process(delta: float) -> void:
	_t += delta
	if state == State.PLAY:
		_step_play(delta)
	elif state == State.CAUGHT:
		_caught_time -= delta
		if _caught_time <= 0.0:
			_after_caught()
	elif state == State.TITLE:
		_step_teacher(delta)

func _step_play(delta: float) -> void:
	var pointer := Input.is_action_pressed("action") and not hud.pointer_on_pause()
	var held := pointer or Input.is_action_pressed("jump")
	# A fresh press always counts, even if an earlier release was lost.
	if not held or Input.is_action_just_pressed("jump") or (pointer and Input.is_action_just_pressed("action")):
		_need_release = false
	var now := held and not _need_release
	if now != playing_game:
		playing_game = now
		hud.laptop.set_mode(Laptop.Mode.GAME if now else Laptop.Mode.NOTES)
		hud.set_activity(now)
		if now:
			_typing.play()
		else:
			_typing.stop()
			var close := (teacher_state == Teacher.WARN and teacher_timer < 0.28) or (teacher_state == Teacher.LOOK and _look_age < 0.14)
			if close:
				hud.toast("아슬아슬!", Color("9dffb0"))
				GameAudio.play(_sounds["tick"], -4.0)

	_step_teacher(delta)

	# A short moment of grace as she turns round.
	if playing_game and teacher_state == Teacher.LOOK and _look_age > 0.14:
		_caught()
		return

	if playing_game:
		score_time += delta
		var s := int(score_time + 0.0001)
		if s > score:
			score = s
			hud.set_score(score)
			hud.pop_score()
			hud.laptop.game_score = score
			GameAudio.play(_sounds["tick"], -12.0)
			if score >= GOAL:
				_win()

func _caught() -> void:
	demerits += 1
	state = State.CAUGHT
	playing_game = false
	_need_release = true
	_caught_time = 2.5 if demerits < MAX_DEMERITS else 2.1
	_typing.stop()
	_writing.stop()
	_change_pose("angry")
	mark.text = ""
	hud.set_demerits(demerits)
	hud.say_caught(demerits)
	hud.slide_laptop(true)
	room.stare(true)
	GameAudio.play(_sounds["alert"], -4.0)
	_voice.stream = _sounds["caught_voice"]
	_voice.volume_db = 2.0
	_voice.play()

func _after_caught() -> void:
	room.stare(false)
	if demerits >= MAX_DEMERITS:
		state = State.LOST
		hud.show_result(false, score, demerits, func() -> void:
			GameAudio.play(_sounds["stamp"], 2.0)
			_voice.stream = _sounds["fail_voice"]
			_voice.play())
		return
	state = State.PLAY
	hud.hide_caught()
	hud.slide_laptop(false)
	hud.laptop.set_mode(Laptop.Mode.NOTES)
	hud.set_activity(false)
	_set_teacher(Teacher.WRITE)
	teacher_timer = 2.6

func _win() -> void:
	state = State.WON
	playing_game = false
	_typing.stop()
	_writing.stop()
	mark.text = ""
	hud.show_result(true, score, demerits, func() -> void:
		GameAudio.play(_sounds["stamp"], 2.0)
		GameAudio.play(_sounds["win"], -2.0))

# ---------------------------------------------------------------- picture

func _camera_goal() -> Array:
	var portrait := get_window().size.y > get_window().size.x
	var seat := Vector3(Classroom.COL_X[Classroom.PLAYER_COL], 2.48, Classroom.ROW_Z[Classroom.PLAYER_ROW] + 1.35)
	if state == State.TITLE:
		var sway := sin(_t * 0.25) * 0.35
		if portrait:
			return [Vector3(sway * 0.5, 3.0, 6.45), Vector3(0, 0.45, -0.6), 56.0]
		return [Vector3(sway, 3.02, 6.4), Vector3(0, 0.95, -0.4), 60.0]
	var head := teacher.position + Vector3(0, 1.45, 0)
	if state == State.CAUGHT:
		return [seat, head + Vector3(0, -0.22, 0), 24.0 if portrait else 23.0]
	var lean := 1.0 if playing_game else 0.0
	if portrait:
		return [seat, Vector3(0.25, 0.5, -3.6), 38.0 - lean * 1.5]
	return [seat, Vector3(0.1, 0.72, -3.6), 37.0 - lean * 1.5]

func _snap_camera() -> void:
	var g := _camera_goal()
	_cam_pos = g[0]
	_cam_target = g[1]
	_cam_fov = g[2]
	_apply_camera()

func _apply_camera() -> void:
	var portrait := get_window().size.y > get_window().size.x
	# The fov is horizontal in a tall window, so that the whole front wall stays in view.
	camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	camera.fov = _cam_fov
	camera.position = _cam_pos
	camera.look_at(_cam_target)

func _process(delta: float) -> void:
	var g := _camera_goal()
	var k := 1.0 - exp(-delta * (7.0 if state == State.CAUGHT else 4.0))
	_cam_pos = _cam_pos.lerp(g[0], k)
	_cam_target = _cam_target.lerp(g[1], k)
	_cam_fov = lerpf(_cam_fov, g[2], k)
	_apply_camera()
	if get_tree().paused:
		return
	# A paper-doll turn when the pose changes, and a little life while she stands.
	_flip = minf(1.0, _flip + delta * 7.0)
	sprite.scale = Vector3(0.35 + 0.65 * _flip, 1.0 + sin(_t * 2.4) * 0.006, 1.0)
	var sway := 0.0
	if teacher_state == Teacher.WRITE and state != State.CAUGHT:
		sway = sin(_t * 1.3) * 0.35
	teacher.position.x = lerpf(teacher.position.x, TEACHER_HOME.x + sway, 1.0 - exp(-delta * 3.0))
	sprite.position.y = absf(sin(_t * 9.0)) * 0.012 if teacher_state == Teacher.WRITE else 0.0
	mark.scale = Vector3.ONE * (1.0 + sin(_t * 12.0) * 0.08)
