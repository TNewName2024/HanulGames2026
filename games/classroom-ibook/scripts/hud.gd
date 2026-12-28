class_name Hud
extends CanvasLayer
## Score, demerits, the teacher's words and the title, pause and result screens.

signal start_pressed
signal retry_pressed
signal resume_pressed
signal pause_pressed
signal home_pressed

const INK := Color("22304a")
const PAPER := Color("fffaf0")
const ACCENT := Color("ffc93c")
const RED := Color("d1262b")

var font: Font
var stamp_font: Font
var laptop: Laptop

var _root := Control.new()
var _top: Control
var _score: Label
var _demerit: Label
var _dots: Array[Panel] = []
var _bar: ProgressBar
var _pill: PanelContainer
var _pill_label: Label
var _bubble: PanelContainer
var _bubble_text: Label
var _bubble_sub: Label
var _toast: Label
var _title: Control
var _pause: Control
var _result: Control
var _card: PanelContainer
var _result_info: Label
var _stamp := Stamp.new()
var _retry: Button
var _start: Button
var _resume: Button
var _flash := ColorRect.new()
var _toast_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 26
	theme.set_color("font_color", "Label", INK)
	theme.set_stylebox("panel", "PanelContainer", _box(PAPER, 18, 20, INK, 4))
	theme.set_stylebox("normal", "Button", _box(ACCENT, 14, 18, INK, 4))
	theme.set_stylebox("hover", "Button", _box(ACCENT.lightened(0.3), 14, 18, INK, 4))
	theme.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.15), 14, 18, INK, 4))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	_root.theme = theme
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_full(_root)

	_flash.color = Color(1, 0.1, 0.1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_full(_flash)
	laptop = Laptop.new()
	laptop.font = font
	_root.add_child(laptop)
	_build_top()
	_build_pill()
	_build_bubble()
	_toast = _label("", 44, Color.WHITE)
	_toast.add_theme_color_override("font_outline_color", INK)
	_toast.add_theme_constant_override("outline_size", 12)
	_toast.modulate.a = 0.0
	_root.add_child(_toast)
	_build_title()
	_build_pause()
	_build_result()
	get_viewport().size_changed.connect(layout)
	layout()

func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _box(color: Color, radius: int, pad: int, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	b.border_color = border
	b.set_border_width_all(bw)
	b.shadow_color = Color(0, 0, 0, 0.22)
	b.shadow_size = 6
	b.shadow_offset = Vector2(0, 4)
	return b

func _label(text: String, px: int, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button(text: String, px: int, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", px)
	b.custom_minimum_size = Vector2(260, 76)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	return b

func _column(parent: Control, sep: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(v)
	return v

func _build_top() -> void:
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top)
	_full(_top)

	var left := PanelContainer.new()
	left.name = "ScorePanel"
	left.position = Vector2(16, 14)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(left)
	var lv := _column(left, 2)
	_score = _label("게임 점수 0점", 32)
	_score.custom_minimum_size.x = 232
	lv.add_child(_score)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 16
	_bar.custom_minimum_size = Vector2(232, 14)
	_bar.add_theme_stylebox_override("background", _box(Color("d9d4c6"), 7, 0))
	_bar.add_theme_stylebox_override("fill", _box(Color("39b36b"), 7, 0))
	lv.add_child(_bar)
	lv.add_child(_label("15점을 넘기면 성공!", 18, Color("5c6880")))

	var right := PanelContainer.new()
	right.name = "DemeritPanel"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(right)
	var rv := _column(right, 6)
	_demerit = _label("감점 0회", 30, RED)
	_demerit.custom_minimum_size.x = 150
	rv.add_child(_demerit)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	rv.add_child(row)
	for i in 3:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(30, 30)
		row.add_child(dot)
		_dots.append(dot)

	var pause := _button("II", 28, func() -> void: pause_pressed.emit())
	pause.name = "PauseButton"
	pause.custom_minimum_size = Vector2(72, 68)
	pause.focus_mode = Control.FOCUS_NONE
	_top.add_child(pause)

func _build_pill() -> void:
	_pill = PanelContainer.new()
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pill)
	_pill_label = _label("", 24)
	_pill_label.custom_minimum_size.x = 320
	_pill.add_child(_pill_label)

func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", _box(Color.WHITE, 36, 16, RED, 6))
	_root.add_child(_bubble)
	var v := _column(_bubble, 0)
	v.add_child(_label("정보 선생님", 22, Color("5c6880")))
	_bubble_text = _label("너 1점 감점", 60, RED)
	v.add_child(_bubble_text)
	_bubble_sub = _label("", 24)
	v.add_child(_bubble_sub)
	_bubble.hide()

func _overlay(dim: float) -> Control:
	var c := ColorRect.new()
	c.color = Color(0.06, 0.08, 0.14, dim)
	_root.add_child(c)
	_full(c)
	return c

func _build_title() -> void:
	_title = _overlay(0.12)
	var head := PanelContainer.new()
	head.name = "Head"
	_title.add_child(head)
	var v := _column(head, 2)
	v.add_child(_label("정보 시간, 몰래 한 판", 24, Color("5c6880")))
	var big := _label("선생님 몰래 아이북", 58)
	big.add_theme_font_override("font", stamp_font)
	v.add_child(big)

	var foot := PanelContainer.new()
	foot.name = "Foot"
	_title.add_child(foot)
	var f := _column(foot, 8)
	f.add_child(_label("화면 꾹 누르기 / Space = 게임 (1초에 1점)", 24))
	f.add_child(_label("선생님이 돌아보기 전에 손 떼기!", 24, RED))
	f.add_child(_label("15점을 넘기면 정보 이수 / 감점은 2번까지", 21, Color("5c6880")))
	_start = _button("수업 시작", 36, func() -> void: start_pressed.emit())
	f.add_child(_start)
	_start.grab_focus.call_deferred()

func _build_pause() -> void:
	_pause = _overlay(0.6)
	var centre := CenterContainer.new()
	_pause.add_child(centre)
	_full(centre)
	var p := PanelContainer.new()
	centre.add_child(p)
	var v := _column(p, 14)
	var t := _label("잠깐 멈춤", 48)
	t.custom_minimum_size.x = 360
	v.add_child(t)
	_resume = _button("계속하기", 30, func() -> void: resume_pressed.emit())
	v.add_child(_resume)
	v.add_child(_button("처음 화면", 26, func() -> void: home_pressed.emit()))
	_pause.hide()

func _build_result() -> void:
	_result = _overlay(0.62)
	var centre := CenterContainer.new()
	_result.add_child(centre)
	_full(centre)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _box(PAPER, 20, 26, INK, 4))
	centre.add_child(_card)
	var v := _column(_card, 16)
	v.add_child(_label("2학년 정보 교과 / 수업 태도 확인서", 24, Color("5c6880")))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(560, 310)
	v.add_child(holder)
	_stamp.font = stamp_font
	_stamp.size = Vector2(520, 250)
	_stamp.position = Vector2(20, 30)
	_stamp.pivot_offset = _stamp.size * 0.5
	holder.add_child(_stamp)
	_result_info = _label("", 28)
	v.add_child(_result_info)
	_retry = _button("다시시도", 36, func() -> void: retry_pressed.emit())
	v.add_child(_retry)
	_result.hide()

# ---------------------------------------------------------------- layout

func layout() -> void:
	var view := _root.get_viewport_rect().size
	var portrait := view.y > view.x
	var right := _top.get_node("DemeritPanel") as Control
	right.reset_size()
	right.position = Vector2(view.x - right.size.x - 16, 14)
	var pause := _top.get_node("PauseButton") as Control
	if portrait:
		pause.position = Vector2(view.x - 88, right.position.y + right.size.y + 14)
	else:
		pause.position = Vector2(right.position.x - 90, 18)

	var lw := minf(view.x * 0.96, 690.0) if portrait else minf(view.x * 0.37, view.y * 0.66)
	laptop.size = Vector2(lw, lw * Laptop.H / Laptop.W)
	laptop.position = Vector2((view.x - lw) * 0.5, view.y - laptop.size.y - (130.0 if portrait else 4.0))

	_pill.reset_size()
	if portrait:
		_pill.position = Vector2((view.x - _pill.size.x) * 0.5, view.y - _pill.size.y - 30)
	else:
		_pill.position = Vector2(24, view.y - _pill.size.y - 24)
		if _pill.size.x + 40 > laptop.position.x:
			_pill.position.y = laptop.position.y - _pill.size.y - 6

	_bubble.reset_size()
	_bubble.position = Vector2((view.x - _bubble.size.x) * 0.5, view.y - _bubble.size.y - (150.0 if portrait else 22.0))
	_bubble.pivot_offset = _bubble.size * 0.5

	_toast.size = Vector2(view.x, 60)
	_toast.position = Vector2(0, view.y * (0.22 if portrait else 0.19))

	var head := _title.get_node("Head") as Control
	var foot := _title.get_node("Foot") as Control
	head.reset_size()
	foot.reset_size()
	if portrait:
		head.position = Vector2((view.x - head.size.x) * 0.5, 40)
		foot.position = Vector2((view.x - foot.size.x) * 0.5, view.y - foot.size.y - 60)
	else:
		# Off to the sides, so the teacher and the five columns of desks stay in view.
		head.position = Vector2(24, 24)
		foot.position = view - foot.size - Vector2(24, 24)

# ---------------------------------------------------------------- state

func show_title() -> void:
	_title.show()
	_top.hide()
	_pill.hide()
	_bubble.hide()
	_result.hide()
	_pause.hide()
	laptop.hide()
	_start.grab_focus()
	layout()

func show_play() -> void:
	_title.hide()
	_result.hide()
	_pause.hide()
	_bubble.hide()
	_top.show()
	_pill.show()
	laptop.show()
	get_viewport().gui_release_focus()
	layout()

func pointer_on_pause() -> bool:
	var pause := _top.get_node("PauseButton") as Control
	return pause.get_global_rect().grow(8.0).has_point(pause.get_global_mouse_position())

func set_score(value: int) -> void:
	_score.text = "게임 점수 %d점" % value
	_bar.value = value

func pop_score() -> void:
	_score.pivot_offset = _score.size * 0.5
	var t := create_tween()
	_score.scale = Vector2(1.18, 1.18)
	t.tween_property(_score, "scale", Vector2.ONE, 0.2)

func set_demerits(n: int) -> void:
	_demerit.text = "감점 %d회" % n
	for i in 3:
		var fill := RED if i < n else Color("e4dfd2")
		var box := _box(fill, 15, 0, RED if i == 2 else INK, 3)
		box.shadow_size = 0
		_dots[i].add_theme_stylebox_override("panel", box)

func set_activity(playing: bool) -> void:
	var text := "게임 중!  손 떼면 숨기기" if playing else "공부하는 척... 꾹 눌러 게임"
	if _pill_label.text == text:
		return
	_pill_label.text = text
	_pill.add_theme_stylebox_override("panel", _box(Color("ffe08a") if playing else PAPER, 30, 12, INK, 4))

func say_caught(n: int) -> void:
	_bubble_sub.text = "감점 %d회 / 게임 점수는 그대로!" % n if n < 3 else "감점 3회... 더는 안 됩니다!"
	_bubble.show()
	_pill.hide()
	layout()
	_bubble.scale = Vector2(0.4, 0.4)
	var t := create_tween()
	t.tween_property(_bubble, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flash.color.a = 0.5
	create_tween().tween_property(_flash, "color:a", 0.0, 0.6)

func hide_caught() -> void:
	_bubble.hide()
	_pill.show()

func slide_laptop(down: bool) -> void:
	var view := _root.get_viewport_rect().size
	var portrait := view.y > view.x
	var rest := view.y - laptop.size.y - (130.0 if portrait else 4.0)
	create_tween().tween_property(laptop, "position:y", view.y + 20.0 if down else rest, 0.25).set_trans(Tween.TRANS_SINE)

func toast(text: String, color := Color.WHITE) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(0.8)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)

func show_pause(on: bool) -> void:
	_pause.visible = on
	if on:
		_resume.grab_focus()
	else:
		get_viewport().gui_release_focus()

func show_result(success: bool, score: int, demerits: int, on_stamp: Callable) -> void:
	_toast.modulate.a = 0.0
	_bubble.hide()
	_pill.hide()
	_top.hide()
	laptop.hide()
	_result.show()
	if success:
		_stamp.setup("선생님 몰래 컴퓨터하면서", "정보 이수", RED)
	else:
		_stamp.setup("", "정보 미이수", Color("b3141c"))
	_result_info.text = "게임 점수 %d점  /  감점 %d회" % [score, demerits]
	_retry.disabled = true
	_retry.modulate.a = 0.0
	_stamp.modulate.a = 0.0
	var view := _root.get_viewport_rect().size
	_card.reset_size()
	var fit := minf(1.0, minf((view.x - 24.0) / _card.size.x, (view.y - 24.0) / _card.size.y))
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(fit, fit)
	var t := create_tween()
	t.tween_interval(0.45)
	t.tween_callback(func() -> void:
		_stamp.scale = Vector2(2.4, 2.4)
		_stamp.rotation = -0.4)
	t.tween_property(_stamp, "modulate:a", 1.0, 0.08)
	t.parallel().tween_property(_stamp, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_stamp, "rotation", -0.12, 0.2)
	t.tween_callback(on_stamp)
	t.tween_property(_card, "scale", Vector2(fit, fit) * 1.04, 0.05)
	t.tween_property(_card, "scale", Vector2(fit, fit), 0.12)
	t.tween_interval(0.35)
	t.tween_callback(func() -> void:
		_retry.disabled = false
		_retry.grab_focus())
	t.tween_property(_retry, "modulate:a", 1.0, 0.2)
