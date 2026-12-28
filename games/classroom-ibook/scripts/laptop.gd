class_name Laptop
extends Control
## The school 아이북 on the player's desk, drawn after the photo. Its screen shows a
## runner game while the button is held, and class notes when it is not.

enum Mode { DESKTOP, GAME, NOTES }

const W := 520.0
const H := 364.0
const SCREEN := Rect2(56, 16, 408, 190)

var font: Font
var mode := Mode.DESKTOP
var game_score := 0
var jump_sound: AudioStream

var _t := 0.0
var _run := 0.0
var _jump := 0.0
var _vy := 0.0
var _obstacles: Array[float] = [420.0, 640.0]
var _flash := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func reset() -> void:
	_run = 0.0
	_jump = 0.0
	_vy = 0.0
	_obstacles = [420.0, 640.0]
	mode = Mode.DESKTOP

func set_mode(m: Mode) -> void:
	if m != mode:
		mode = m
		_flash = 1.0

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 8.0)
	if mode == Mode.GAME:
		_run += delta
		var speed := 190.0 + minf(_run, 20.0) * 4.0
		for i in _obstacles.size():
			_obstacles[i] -= speed * delta
			if _obstacles[i] < -20.0:
				_obstacles[i] = maxf(_obstacles.max(), 300.0) + randf_range(170.0, 280.0)
			if _jump <= 0.0 and _obstacles[i] > 90.0 and _obstacles[i] < 90.0 + speed * 0.27:
				_vy = 250.0
				_jump = 0.01
				if jump_sound:
					GameAudio.play(jump_sound, -14.0)
		if _jump > 0.0:
			_vy -= 900.0 * delta
			_jump = maxf(0.0, _jump + _vy * delta)
	queue_redraw()

func _text(at: Vector2, s: String, px: int, c: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, at, s, align, width, px, c)

func _round(rect: Rect2, c: Color, radius: int, border := Color.TRANSPARENT, bw := 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	draw_style_box(sb, rect)

func _draw() -> void:
	if font == null:
		return
	var s := minf(size.x / W, size.y / H)
	draw_set_transform(Vector2((size.x - W * s) * 0.5, size.y - H * s), 0.0, Vector2(s, s))
	# shadow on the desk
	draw_colored_polygon(PackedVector2Array([Vector2(36, 224), Vector2(492, 224), Vector2(540, 372), Vector2(-20, 372)]), Color(0, 0, 0, 0.28))
	# lid
	_round(Rect2(40, 0, 440, 232), Color("55585e"), 14)
	_round(Rect2(43, 3, 434, 226), Color("101114"), 12)
	draw_circle(Vector2(260, 9), 3.0, Color("d8452f") if mode == Mode.GAME else Color("2b3038"))
	_draw_screen()
	_text(Vector2(160, 224), "아이북", 15, Color("c9ccd2"), 200, HORIZONTAL_ALIGNMENT_CENTER)
	# hinges
	for x: float in [120.0, 372.0]:
		_round(Rect2(x, 226, 28, 18), Color("8b8f96"), 3)
	# keyboard deck
	var deck := PackedVector2Array([Vector2(36, 236), Vector2(484, 236), Vector2(522, 350), Vector2(-2, 350)])
	draw_colored_polygon(deck, Color("26282e"))
	draw_colored_polygon(PackedVector2Array([Vector2(-2, 350), Vector2(522, 350), Vector2(516, 362), Vector2(4, 362)]), Color("15161a"))
	draw_polyline(PackedVector2Array([Vector2(36, 236), Vector2(484, 236), Vector2(522, 350), Vector2(-2, 350), Vector2(36, 236)]), Color("4a4e56"), 1.5, true)
	var glyphs := "ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔㅁㄴㅇㄹㅎㅗㅓㅏㅣㅋㅌㅊㅍㅠㅜㅡ"
	var g := 0
	for row in 5:
		var y := 243.0 + row * 14.5
		var left := 48.0 - row * 5.0
		var right := 472.0 + row * 5.0
		var n := 14 - (1 if row == 4 else 0)
		var kw := (right - left) / n
		for k in n:
			var key := Rect2(left + k * kw + 1.5, y, kw - 3.0, 12.0)
			if row == 4 and k == 4:
				key.size.x = kw * 2.0 - 3.0
			elif row == 4 and k > 4:
				key.position.x += kw
			var down := mode == Mode.GAME and int(_t * 11.0 + k * 7 + row * 3) % 23 == 0
			draw_rect(key, Color("5a6f9c") if down else Color("101115"))
			if row >= 1 and row <= 3 and k > 0 and k < 11 and g < glyphs.length():
				_text(key.position + Vector2(5, 10), glyphs[g], 9, Color("b9bcc4"))
				g += 1
	# trackpad and stickers
	_round(Rect2(190, 318, 140, 28), Color("1a1b20"), 4, Color("3c4048"), 1)
	_round(Rect2(36, 322, 22, 22), Color("2d7fd3"), 3)
	_round(Rect2(62, 322, 22, 22), Color("dfe3e8"), 3)
	_text(Vector2(64, 337), "HD", 10, Color("222222"))
	_round(Rect2(346, 318, 150, 30), Color("f4f4ee"), 2)
	draw_line(Vector2(346, 333), Vector2(496, 333), Color("8d96a6"), 1.0)
	draw_line(Vector2(376, 318), Vector2(376, 348), Color("8d96a6"), 1.0)
	_text(Vector2(350, 330), "학교", 11, Color("1e3a6e"))
	_text(Vector2(350, 345), "이름", 11, Color("1e3a6e"))
	_text(Vector2(384, 330), "몰래중  2-3", 11, Color("333333"))
	_text(Vector2(384, 345), "나  (15번)", 11, Color("333333"))
	_draw_hands()

func _draw_hands() -> void:
	var skin := Color("efc1a0")
	var shade := Color("d69e7d")
	var playing := mode == Mode.GAME
	for side: float in [-1.0, 1.0]:
		var base := Vector2(260.0 + side * 135.0, 330.0)
		if not playing:
			base += Vector2(side * 40.0, 20.0)
		var bob := sin(_t * 23.0 + side) * 3.0 if playing else 0.0
		var wrist := base + Vector2(side * 30.0, 44.0)
		draw_line(wrist + Vector2(side * 28.0, 80.0), wrist, Color("1f2740"), 62.0, true)
		draw_line(wrist + Vector2(side * 2.0, 6.0), wrist - Vector2(side * 3.0, 9.0), Color("e8e8ea"), 50.0, true)
		draw_circle(base + Vector2(side * 14.0, 18.0), 27.0, skin)
		for f in 4:
			var tap := maxf(0.0, sin(_t * 19.0 + f * 1.9 + side * 2.0)) * 6.0 if playing else 0.0
			var tip := base + Vector2(-side * (30.0 - f * 17.0), -24.0 + absf(f - 1.5) * 6.0 + tap + bob)
			var root := base + Vector2(-side * (14.0 - f * 13.0), 12.0)
			draw_line(root, tip, shade, 17.0, true)
			draw_circle(tip, 8.5, shade)
			draw_line(root, tip, skin, 13.0, true)
			draw_circle(tip, 6.5, skin)

func _draw_screen() -> void:
	var o := SCREEN.position
	match mode:
		Mode.DESKTOP:
			draw_rect(SCREEN, Color("1676d2"))
			draw_colored_polygon(PackedVector2Array([o + Vector2(150, 190), o + Vector2(285, 70), o + Vector2(408, 30), o + Vector2(408, 190)]), Color(1, 1, 1, 0.08))
			for i in 4:
				var p := o + Vector2(250 + (i % 2) * 44, 52 + int(i / 2.0) * 34)
				draw_rect(Rect2(p, Vector2(41, 31)), Color("bfe6ff"))
			for i in 4:
				_round(Rect2(o + Vector2(10, 10 + i * 36), Vector2(22, 22)), [Color("f2c94c"), Color("eeeeee"), Color("eb5757"), Color("6fcf97")][i], 4)
			_taskbar(o)
		Mode.GAME:
			draw_rect(SCREEN, Color("7fd3f7"))
			for i in 4:
				var cx := fposmod(i * 130.0 - _run * 25.0, 480.0) - 40.0
				for k in 3:
					var c := o + Vector2(cx + k * 16.0, 45.0 + (i % 2) * 22.0 - (5.0 if k == 1 else 0.0))
					if c.x > o.x + 14 and c.x < o.x + 394:
						draw_circle(c, 13.0, Color(1, 1, 1, 0.85))
			var ground := o.y + 156.0
			draw_rect(Rect2(o.x, ground, 408, 34), Color("c8834a"))
			draw_rect(Rect2(o.x, ground, 408, 8), Color("5fbf4a"))
			for i in 12:
				var gx := fposmod(i * 36.0 - _run * 200.0, 432.0)
				if gx < 392.0:
					draw_rect(Rect2(o.x + gx, ground + 16, 14, 6), Color("a86632"))
			for ox: float in _obstacles:
				if ox > 0.0 and ox < 388.0:
					_round(Rect2(o.x + ox, ground - 28, 20, 28), Color("e2483d"), 4, Color("7d1f1a"), 2)
					draw_rect(Rect2(o.x + ox + 4, ground - 21, 4, 4), Color.WHITE)
					draw_rect(Rect2(o.x + ox + 12, ground - 21, 4, 4), Color.WHITE)
			var hero := Vector2(o.x + 70.0, ground - 36.0 - _jump)
			_round(Rect2(hero, Vector2(30, 30)), Color("ffd23f"), 8, Color("6b4a00"), 2)
			draw_circle(hero + Vector2(19, 11), 3.5, Color("222222"))
			draw_line(hero + Vector2(14, 21), hero + Vector2(26, 20), Color("6b4a00"), 2.5)
			var leg := sin(_run * 24.0) * 5.0 if _jump <= 0.0 else 3.0
			draw_line(hero + Vector2(9, 30), hero + Vector2(9 + leg, 37), Color("6b4a00"), 4.0)
			draw_line(hero + Vector2(21, 30), hero + Vector2(21 - leg, 37), Color("6b4a00"), 4.0)
			_text(o + Vector2(12, 24), "점프 점프 런", 17, Color("15405c"))
			_text(o + Vector2(280, 24), "SCORE %02d" % game_score, 18, Color("15405c"), 116, HORIZONTAL_ALIGNMENT_RIGHT)
		Mode.NOTES:
			draw_rect(SCREEN, Color("fbfbf8"))
			draw_rect(Rect2(o, Vector2(408, 24)), Color("2b579a"))
			_text(o + Vector2(10, 17), "정보_필기.hwp  -  열심히 공부 중", 13, Color.WHITE)
			_text(o + Vector2(16, 50), "3단원. 알고리즘", 19, Color("1c2733"))
			_text(o + Vector2(16, 76), "· 문제를 해결하는 절차와 방법", 14, Color("333f4c"))
			_text(o + Vector2(16, 98), "· 순차 · 선택 · 반복 구조", 14, Color("333f4c"))
			draw_rect(Rect2(o + Vector2(16, 108), Vector2(232, 58)), Color("eef1f4"))
			_text(o + Vector2(24, 128), "for i in range(10):", 14, Color("7a2e8c"))
			_text(o + Vector2(24, 148), "    print(\"선생님 최고\")", 14, Color("21643a"))
			if fmod(_t, 0.8) < 0.45:
				draw_rect(Rect2(o + Vector2(196, 136), Vector2(2, 15)), Color("111111"))
			_round(Rect2(o + Vector2(300, 46), Vector2(72, 28)), Color("cfe8d8"), 14)
			_text(o + Vector2(300, 65), "시작", 14, Color("222222"), 72, HORIZONTAL_ALIGNMENT_CENTER)
			_round(Rect2(o + Vector2(300, 94), Vector2(72, 30)), Color("fde6a8"), 3)
			_text(o + Vector2(300, 114), "생각", 14, Color("222222"), 72, HORIZONTAL_ALIGNMENT_CENTER)
			_round(Rect2(o + Vector2(300, 144), Vector2(72, 20)), Color("f7c6bd"), 10)
			draw_line(o + Vector2(336, 74), o + Vector2(336, 94), Color("444444"), 2.0)
			draw_line(o + Vector2(336, 124), o + Vector2(336, 144), Color("444444"), 2.0)
			_taskbar(o)
	if _flash > 0.0:
		draw_rect(SCREEN, Color(1, 1, 1, _flash * 0.5))

func _taskbar(o: Vector2) -> void:
	draw_rect(Rect2(o + Vector2(0, 174), Vector2(408, 16)), Color("12202e"))
	for i in 6:
		draw_rect(Rect2(o + Vector2(6 + i * 18, 177), Vector2(10, 10)), Color("9fc3e8") if i == 0 else Color("6d7f92"))
	_text(o + Vector2(350, 187), "14:40", 11, Color.WHITE)
