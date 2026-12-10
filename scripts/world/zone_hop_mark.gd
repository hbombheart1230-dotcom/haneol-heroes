class_name ZoneHopMark
extends RefCounted
## 구역 넘기 표시를 먹 붓 그림풍으로 그린다 (ZoneHopView._draw가 부른다, 값은 ZoneHopMarkData).
## 있는 붓 그림만 쓴다: Ink.stroke(끝이 가는 붓 획·영웅 대사 먹 띠), Ink.blob(붓 찍기), InkPaint.tail·wash·WAVE(먹 꼬리·번짐·물결 획).
## 붉은 인주는 쓰지 않는다 (적 위험 전용).


## at: 영웅 자리, dir: 넘어갈 쪽, rail: 난간 자리(없으면 INF), t: 흐른 시간(초), pulse: 0~1 깜박임.
## 안내 글 기준 자리(영웅 자리)를 돌려준다.
static func draw(c: CanvasItem, m: ZoneHopMarkData, feel: ZoneHopFeel, at: Vector2, dir: Vector2, rail: Vector2,
		t: float, pulse: float) -> Vector2:
	match m.look:
		ZoneHopMarkData.Look.BRUSH_ARROW:
			return _brush_arrows(c, m, feel, at, dir, rail, pulse)
		ZoneHopMarkData.Look.STEPS:
			return _steps(c, m, feel, at, dir, rail, t)
		ZoneHopMarkData.Look.BANNER:
			return _banner(c, m, feel, at, dir, rail, t, pulse)
	return at + dir * feel.arrow_dist


## (가) 먹 붓 화살 획: 굵게 그었다 빠지는 몸통 + 끝에서 뒤로 두 번 친 머리 (영웅 앞 하나). 난간 자리엔 옅은 번짐과 가로 붓 획.
static func _brush_arrows(c: CanvasItem, m: ZoneHopMarkData, feel: ZoneHopFeel, at: Vector2, dir: Vector2,
		rail: Vector2, pulse: float) -> Vector2:
	var tip := at + dir * (feel.arrow_dist + m.arrow_slide * pulse)
	_brush_arrow(c, m, tip, dir, 1.0, 0.7 + 0.3 * pulse)
	if rail != Vector2.INF:
		_spot(c, m, rail, dir, 0.6 + 0.4 * pulse)
	return at


static func _brush_arrow(c: CanvasItem, m: ZoneHopMarkData, tip: Vector2, dir: Vector2, k: float, a: float) -> void:
	var L := m.arrow_length * k
	var th := m.arrow_thick * k
	var head := L * m.head_frac
	InkPaint.wash(c, tip - dir * L * 0.4, L * 0.5, Color(m.ink_color, m.ink_color.a * a))  # 밑 먹 번짐 (어두운 갑판에서 획이 떠 보이게)
	var col := Color(m.stroke_color, m.stroke_color.a * a)
	InkPaint.tail(c, tip - dir * th * 0.3, -dir, L, th * 0.8, col)  # 몸통: 머리 쪽이 굵고 뒤로 빠짐
	for s in [1.0, -1.0]:  # 머리: 끝에서 뒤로 비스듬히 친 두 획 (끝이 굵고 빠짐)
		var d := (-dir).rotated(0.62 * s)
		InkPaint.tail(c, tip, d, head, th, col)
		InkPaint.tail(c, tip, d, head * 0.7, th * 0.28, Color(m.core_color, a))  # 금빛 속심
	InkPaint.tail(c, tip - dir * th * 0.3, -dir, L * 0.75, th * 0.22, Color(m.core_color, a * 0.9))


## 난간 넘는 자리: 옅은 먹 번짐 위 가로 붓 한 획 (금빛 속심).
static func _spot(c: CanvasItem, m: ZoneHopMarkData, p: Vector2, dir: Vector2, a: float) -> void:
	var side := dir.orthogonal()
	var w := m.arrow_length * 0.7
	InkPaint.wash(c, p, w * 0.7, Color(m.ink_color, m.ink_color.a * a))
	Ink.stroke(c, p - side * w * 0.5, p + side * w * 0.5, m.arrow_thick * 0.8, Color(m.stroke_color, m.stroke_color.a * a))
	Ink.stroke(c, p - side * w * 0.35, p + side * w * 0.35, m.arrow_thick * 0.2, Color(m.core_color, a))


## (나) 붓 발자국·물결 획: 영웅에서 난간까지 붓으로 찍은 발자국이 번갈아 놓이고 불빛이 앞으로 흐른다. 난간 자리엔 물결 획.
static func _steps(c: CanvasItem, m: ZoneHopMarkData, feel: ZoneHopFeel, at: Vector2, dir: Vector2, rail: Vector2,
		t: float) -> Vector2:
	var end := rail if rail != Vector2.INF else at + dir * (feel.arrow_dist + m.no_rail_reach)
	var from := at + dir * m.step_start
	var side := dir.orthogonal()
	var n := maxi(m.steps, 2)
	var head := fposmod(t * m.step_flow, 1.0) * (n + 1)  # 앞으로 흐르는 밝은 자리
	for i in n:
		var f := float(i + 1) / (n + 1)
		var p := from.lerp(end - dir * m.step_stop, f) + side * m.step_side * (1.0 if i % 2 == 0 else -1.0)
		var lit := clampf(1.0 - absf(head - (i + 1)) / 1.5, 0.0, 1.0)
		var a := 0.45 + 0.55 * lit
		var r := m.step_size * (0.85 + 0.25 * f)
		_dab(c, p + Vector2(3, 5), dir, r * 1.15, Color(m.ink_color, m.ink_color.a * 1.2))
		_dab(c, p, dir, r, Color(m.stroke_color, m.stroke_color.a * a), float(i) * 1.7)
		if lit > 0.5:
			_dab(c, p, dir, r * 0.4, Color(m.core_color, lit))
	_spot_mark(c, m, end, dir, t)
	return at


## 발자국 하나: 넘어갈 쪽으로 길쭉한 붓 찍기 (앞 꿈치 + 뒤 꿈치).
static func _dab(c: CanvasItem, p: Vector2, dir: Vector2, r: float, col: Color, seed: float = 0.0) -> void:
	c.draw_set_transform(p, dir.angle(), Vector2.ONE)
	Ink.blob(c, Vector2(r * 0.45, 0), r * 0.62, col, seed, 0.1, 0.6)  # 앞꿈치 (길쭉)
	Ink.blob(c, Vector2(-r * 0.6, 0), r * 0.36, col, seed + 2.0, 0.1, 0.85)  # 뒤꿈치
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 넘는 자리 획 (그 땅에 맞게: ZoneHopMarkData.spot).
static func _spot_mark(c: CanvasItem, m: ZoneHopMarkData, at: Vector2, dir: Vector2, t: float) -> void:
	match m.spot:
		ZoneHopMarkData.Spot.DUST:
			_rows(c, m, at, dir, t, InkPaint.STREAK, 4.0)
		ZoneHopMarkData.Spot.STAIRS:
			_stairs(c, m, at, dir)
		ZoneHopMarkData.Spot.GRASS:
			_grass(c, m, at, dir, t)
		_:
			_rows(c, m, at, dir, t, InkPaint.WAVE, 10.0)


## 가로 붓 획 몇 줄 (물결 = ink_wave 천천히 출렁, 흙먼지 = ink_streak 마른 붓 살짝 흔들림).
static func _rows(c: CanvasItem, m: ZoneHopMarkData, at: Vector2, dir: Vector2, t: float, tex: Texture2D, sway: float) -> void:
	var side := dir.orthogonal()
	for k in m.wave_rows:
		var p := at + dir * (k * m.wave_thick * 1.1) + side * sin(t * 2.0 + k) * sway
		var a := 0.95 - k * 0.3
		var w := m.wave_length * (1.0 - k * 0.15)
		c.draw_set_transform(p, side.angle(), Vector2.ONE)
		var r := Rect2(-w * 0.5, -m.wave_thick * 0.5, w, m.wave_thick)
		c.draw_texture_rect(tex, r.grow(6.0), false, Color(m.ink_color, m.ink_color.a * a))
		c.draw_texture_rect(tex, r, false, Color(m.spot_color, m.spot_color.a * a))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 돌계단: 화면 가로로 위로 갈수록 짧아지는 붓 획 세 층 (밑 먹 그림자). 넘는 자리 바로 앞(아래)에서 시작한다.
static func _stairs(c: CanvasItem, m: ZoneHopMarkData, at: Vector2, _dir: Vector2) -> void:
	var side := Vector2.RIGHT
	var n := maxi(m.stair_layers, 1)
	for k in n:
		var p := at + Vector2.DOWN * ((n - 1 - k) * m.wave_thick * 0.9)
		var hw := m.wave_length * (0.5 - 0.2 * k / maxf(n - 1, 1))  # 3층이면 0.5·0.4·0.3
		Ink.stroke(c, p - side * hw + Vector2(3, 6), p + side * hw + Vector2(3, 6), m.wave_thick * 0.7, Color(m.ink_color, m.ink_color.a * 1.2))
		Ink.stroke(c, p - side * hw, p + side * hw, m.wave_thick * 0.6, Color(m.spot_color, m.spot_color.a * (1.0 - k * 0.2)))


## 풀: 넘는 자리를 따라 위로 치켜 그은 풀잎 획 (바람에 살랑).
static func _grass(c: CanvasItem, m: ZoneHopMarkData, at: Vector2, dir: Vector2, t: float) -> void:
	var side := dir.orthogonal()
	var n := maxi(m.grass_blades, 2)
	for i in n:
		var f := float(i) / (n - 1) - 0.5
		var base := at + side * f * m.wave_length
		var h := m.wave_thick * (1.6 + 0.6 * sin(i * 2.3))
		var lean := Vector2(sin(t * 2.0 + i) * 6.0 + f * 18.0, 0)
		Ink.stroke(c, base + Vector2(3, 4), base + Vector2.UP * h + lean + Vector2(3, 4), m.grass_thick + 2.0, Color(m.ink_color, m.ink_color.a))
		Ink.stroke(c, base, base + Vector2.UP * h + lean, m.grass_thick, m.spot_color)


## (다) 깃발 소품: 난간 자리에 붓으로 그린 깃대와 펄럭이는 금빛 깃발 (영웅 앞엔 짧은 붓 화살 하나).
static func _banner(c: CanvasItem, m: ZoneHopMarkData, feel: ZoneHopFeel, at: Vector2, dir: Vector2, rail: Vector2,
		t: float, pulse: float) -> Vector2:
	var spot := rail if rail != Vector2.INF else at + dir * (feel.arrow_dist + m.no_rail_reach * 1.5)
	_brush_arrow(c, m, at + dir * (feel.arrow_dist * 0.7 + m.arrow_slide * pulse), dir, 0.6, 0.6 + 0.4 * pulse)
	var foot := spot + Vector2.DOWN * m.pole_height * 0.85  # 난간 앞 갑판에 꽂는다 (깃발이 화면 위로 안 잘리게)
	var top := foot + Vector2.UP * m.pole_height
	InkPaint.wash(c, foot, 70.0, Color(m.ink_color, m.ink_color.a))  # 깃대 밑 먹 번짐
	Ink.stroke(c, foot + Vector2(0, 8), top, 20.0, Color(m.ink_color, 0.9))
	Ink.stroke(c, foot, top, 12.0, Color(m.stroke_color, 0.95))
	var face := 1.0 if dir.x >= 0.0 else -1.0  # 깃발은 넘어갈 쪽으로 나부낀다
	var pts := PackedVector2Array()
	var n := 10
	for i in n + 1:  # 윗변
		var f := float(i) / n
		pts.append(top + Vector2(face * m.flag_w * f, sin(t * TAU * m.flag_wave - f * 4.0) * 9.0 * f))
	for i in range(n, -1, -1):  # 아랫변 (끝이 갈라진 깃발 꼬리)
		var f := float(i) / n
		var notch := 0.35 if i == n else 0.0
		pts.append(top + Vector2(face * m.flag_w * (f - notch * 0.25), m.flag_h * (1.0 - notch) + sin(t * TAU * m.flag_wave - f * 4.0) * 9.0 * f))
	var shadow := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(4, 6))
	c.draw_colored_polygon(shadow, Color(m.ink_color, 0.7))
	c.draw_colored_polygon(pts, m.flag_color)
	var mid := top + Vector2(face * m.flag_w * 0.45, m.flag_h * 0.5)
	Ink.stroke(c, mid - Vector2(face * 26, -16), mid + Vector2(face * 22, -14), 12.0, Color(m.ink_color, 0.85))  # 깃발 위 붓 한 획
	Ink.blob(c, top + Vector2(0, -6), 9.0, Color(m.stroke_color, 0.95), 1.0)
	return at


## 안내 글 밑 먹 띠 (영웅 대사 먹 띠와 같은 그림, HeroLineView).
static func band(c: CanvasItem, m: ZoneHopMarkData, mid: Vector2, w: float, px: int) -> void:
	var h := px * m.band_height
	var hw := w * 0.5 + m.band_pad_x * 0.5
	Ink.stroke(c, mid - Vector2(hw * 1.24, 0), mid + Vector2(hw * 1.24, 0), h * 1.35, Color(m.band_color, m.band_soft_alpha))
	Ink.stroke(c, mid - Vector2(hw, 0), mid + Vector2(hw, 0), h, m.band_color)
