class_name HeroSelectFx
extends RefCounted
## 영웅 고르기 화면 그림 효과 (HeroSelect가 부른다): 카드 둘레 기운(영웅마다), 고를 때 번쩍·터짐·붓 획 넘김.
## 전부 시간 t에서 바로 계산하는 그리기 함수 (상태 없음, 시험·캡처에서 t만 주면 같은 그림). 붉은 인주는 쓰지 않는다.


## 0~1 난수 (조각 번호 → 고정된 값).
static func rnd(i: int, salt: int = 0) -> float:
	return fposmod(sin(float(i * 127 + salt * 311) * 12.9898) * 43758.5453, 1.0)


## 숨 쉬는 배율 (1 ± breath_amount).
static func breath_scale(t: float, phase: float, f: HeroSelectFeel) -> float:
	return 1.0 + sin(t * TAU * f.breath_hz + phase) * f.breath_amount


## 카드 r 둘레 기운. a = 전체 진하기 (고른 카드는 1, 못 쓰는 영웅은 0).
static func draw_aura(c: CanvasItem, r: Rect2, aura: HeroSelectAura, t: float, a: float, f: HeroSelectFeel) -> void:
	var al := a * f.aura_alpha
	if aura == null or al <= 0.0:  # 꺼짐 (HeroSelectFeel.aura_alpha 0)
		return
	match aura.kind:
		HeroSelectAura.Kind.WAVE:
			_waves(c, r, aura, t, al)
		HeroSelectAura.Kind.LIGHTNING:
			_bolts(c, r, aura, t, al)
		HeroSelectAura.Kind.GLYPH:
			_glyphs(c, r, aura, t, al)
		HeroSelectAura.Kind.PETAL:
			_petals(c, r, aura, t, al)


## 물결: 카드 아래에서 퍼지는 큰 호가 위로 올라가며 옅어진다.
static func _waves(c: CanvasItem, r: Rect2, au: HeroSelectAura, t: float, al: float) -> void:
	var base := Vector2(r.get_center().x, r.end.y - 70.0)
	for i in au.count:
		var k := fposmod(t * 0.35 * au.speed + float(i) / au.count, 1.0)
		var rad := r.size.x * (0.25 + k * 0.6)
		c.draw_arc(base, rad, PI * 1.12, PI * 1.88, 28, Color(au.color, al * (1.0 - k) * 0.8), 3.0 + 3.0 * (1.0 - k))


## 번개: 몸 둘레에서 가끔 번쩍이는 꺾인 줄 (한 번에 한두 줄만, 깜박임).
static func _bolts(c: CanvasItem, r: Rect2, au: HeroSelectAura, t: float, al: float) -> void:
	for i in au.count:
		var slot := floori(t * 1.6 * au.speed + rnd(i, 1) * 5.0)
		var life := fposmod(t * 1.6 * au.speed + rnd(i, 1) * 5.0, 1.0)
		if life > 0.35:
			continue
		var side := -1.0 if rnd(i + slot, 2) < 0.5 else 1.0
		var p := Vector2(r.get_center().x + side * r.size.x * (0.3 + rnd(i + slot, 3) * 0.14), r.position.y + r.size.y * (0.18 + rnd(i + slot, 4) * 0.4))
		var pts := PackedVector2Array([p])
		for j in 5:
			p += Vector2((rnd(i + slot, 10 + j) - 0.5) * 36.0, 26.0 + rnd(i + slot, 20 + j) * 20.0)
			pts.append(p)
		var f := 1.0 - life / 0.35
		c.draw_polyline(pts, Color(au.color, al * f), 5.0)
		c.draw_polyline(pts, Color(au.color2, al * f), 2.0)


## 빛 글자: 금빛 짧은 획 무늬가 천천히 떠올라 사라진다.
static func _glyphs(c: CanvasItem, r: Rect2, au: HeroSelectAura, t: float, al: float) -> void:
	for i in au.count:
		var k := fposmod(t * 0.18 * au.speed + rnd(i, 5), 1.0)
		var x := r.position.x + r.size.x * (0.1 + rnd(i, 6) * 0.8)
		var y := r.end.y - 90.0 - k * r.size.y * 0.75
		var s := 8.0 + rnd(i, 7) * 8.0
		var col := Color(au.color, al * sin(k * PI))
		c.draw_line(Vector2(x - s, y), Vector2(x + s, y), col, 3.0)  # ㅡ
		c.draw_line(Vector2(x, y), Vector2(x, y + s * 1.2), col, 3.0)  # ㅣ
		c.draw_circle(Vector2(x + s * 1.6, y + s * 0.5), 3.0, Color(au.color2, col.a))  # ㅇ 점


## 먹과 꽃잎: 분홍 꽃잎이 흔들리며 떨어지고 먹 점이 번진다.
static func _petals(c: CanvasItem, r: Rect2, au: HeroSelectAura, t: float, al: float) -> void:
	for i in au.count:
		var k := fposmod(t * 0.14 * au.speed + rnd(i, 8), 1.0)
		var x := r.position.x + r.size.x * (0.06 + rnd(i, 9) * 0.88) + sin(t * 1.1 + float(i)) * 14.0
		var y := r.position.y + 20.0 + k * (r.size.y - 110.0)
		var col := Color(au.color, al * sin(k * PI))
		c.draw_circle(Vector2(x, y), 5.0 + rnd(i, 11) * 3.0, col)
		c.draw_circle(Vector2(x + 5.0, y - 3.0), 3.0, col)
		if i % 3 == 0:  # 먹 점
			c.draw_circle(Vector2(x * 0.6 + r.get_center().x * 0.4, y + 30.0), 4.0, Color(au.color2, al * 0.6 * sin(k * PI)))


## 고를 때: 사방으로 터지는 기운 줄. p = 0~1 진행.
static func draw_burst(c: CanvasItem, center: Vector2, reach: float, aura: HeroSelectAura, p: float, count: int) -> void:
	if aura == null or count <= 0 or p <= 0.0 or p >= 1.0:
		return
	var e := 1.0 - pow(1.0 - p, 3.0)
	for i in count:
		var ang := TAU * float(i) / count + rnd(i, 30) * 0.3
		var d := Vector2.from_angle(ang)
		var r0 := reach * e * (0.25 + rnd(i, 31) * 0.2)
		var r1 := reach * e * (0.7 + rnd(i, 32) * 0.3)
		c.draw_line(center + d * r0, center + d * r1, Color(aura.color, (1.0 - p) * 0.9), 4.0 * (1.0 - p) + 1.0)


## 흰 번쩍: 가운데(at)가 가장 센 종 모양. p = 0~1.
static func flash_alpha(p: float, f: HeroSelectFeel) -> float:
	var d := (p - f.flash_at) / 0.22
	return f.flash_alpha * exp(-d * d)


## 붓 획 넘김: p(0~1) 만큼 화면을 가로로 덮는 먹 띠 두 겹 (고른 뒤 다음 화면으로 넘어가는 느낌).
static func draw_wipe(c: CanvasItem, vp: Vector2, p: float) -> void:
	if p <= 0.0:
		return
	var e := smoothstep(0.0, 1.0, p)
	var w := vp.x * 1.3 * e
	if w < 20.0:  # 막 시작할 때 다섯 점 다각형의 아래 변이 왼쪽 변을 넘어 꼬인다 (triangulation failed)
		return
	var x0 := -vp.x * 0.15
	for band in 2:
		var y := vp.y * (-0.05 + 0.5 * band)
		var h := vp.y * 0.6
		var pts := PackedVector2Array([Vector2(x0, y), Vector2(x0 + w, y - 30.0), Vector2(x0 + w + 40.0, y + h * 0.5), Vector2(x0 + w - 20.0, y + h + 30.0), Vector2(x0, y + h)])
		c.draw_colored_polygon(pts, Color(0.05, 0.04, 0.04, 0.96))
