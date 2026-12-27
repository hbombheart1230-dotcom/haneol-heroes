extends SetPiecePainter
## 신라 고구려 보병 벽 (33, InfantryWallSceneData): 화면 폭 가득 선 보병이 판정 획(strokes[0])의 머리를 따라 아래 → 위로 북 세 번에 세 걸음씩 오른다.
## 군사 한 명씩: 걷는 칸·걸음 빠르기·크기·자리가 달라 (SetPieceCrowd, 한 장 시트, 그리기 한 번). 북에서 다 함께 멈춘다.
## 깃대가 있는 깃발과 북마다 이는 먼지는 SetPieceBatch로 한 번씩.

var d: InfantryWallSceneData
var _crowd: SetPieceCrowd
var _slots := PackedVector2Array()  ## 군사마다 줄 안 자리 (x = 화면 폭 몫, y = 앞줄 뒤 화면 높이 몫)
var _order: Array[int] = []  ## 위쪽 군사부터 (아래가 앞에 겹침)
var _poles := SetPieceBatch.new()
var _cloth := SetPieceBatch.new()
var _dust := SetPieceBatch.new()
var _beat := 0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as InfantryWallSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_make_slots()


func begin() -> void:
	_beat = 0


func _make_slots() -> void:
	_slots.clear()
	var span := 1.0 + d.margin * 2.0
	for r in d.rows:
		for c in d.cols:
			var x := -d.margin + (c + 0.5 + (d.stagger * (r % 2) - d.stagger * 0.5)) / d.cols * span
			_slots.append(Vector2(x, r * d.row_gap))
	_order.clear()
	for i in mini(_slots.size(), d.crowd.count):
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return _slots[a].y < _slots[b].y)


## 걸음마다 서는 머리의 진행 (0~1): 북 때마다 잠깐 멎고 다시 나아간다 (surge 1 = 완전히 멈춤).
func stepped(p: float) -> float:
	return p - d.surge * sin(TAU * d.steps * p) / (TAU * d.steps)


## 북이 치는 때 u (k = 1..steps): 머리가 k/steps 만큼 간 때.
func beat_u(k: int) -> float:
	var s := sweep().strokes[0]
	return lerpf(s.from_u, s.to_u, float(k) / d.steps)


func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var a := s.at(0.0, v.size)
	var b := s.at(1.0, v.size)
	var head := a + (b - a) * stepped((u - s.from_u) / maxf(s.to_u - s.from_u, 0.001))  # 끝점 밖은 같은 빠르기로 그대로
	var slot := _slots[i]
	return v.position + Vector2(slot.x * v.size.x + _crowd.shift[i].x, head.y + slot.y * v.size.y + _crowd.shift[i].y + (_crowd.speed[i] - 1.0) * 60.0)


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	var t := u + warn()
	var s := sweep().strokes[0]
	while _beat < d.steps and u >= beat_u(_beat + 1):  # 북마다 한 번 흔들림
		_beat += 1
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)
	_paint_dust(u, v, s)
	_crowd.open()
	_poles.open()
	_cloth.open()
	for i in _order:
		var at := foot(i, u, v)
		if at.y < v.position.y - 260.0 or at.y > v.end.y + 260.0:
			continue
		var sc: float = _crowd.scale[i]
		var bounce := Vector2(0.0, -d.hop * absf(sin(t * _crowd.d.fps * _crowd.pace[i] * 0.5 + i)))
		if d.shadow:
			show._cv.draw_texture_rect(d.shadow, Rect2(at - d.shadow_size * sc * 0.5 + Vector2(0, 4), d.shadow_size * sc), false, d.shadow_color)
		var cs: Vector2 = _crowd.d.size * sc
		_crowd.quad(_cell(i, u), Transform2D(0.0, at + bounce), Rect2(-_crowd.d.foot * cs, cs), Color.WHITE)
		if d.banner_every > 0 and i % d.banner_every == 0:
			_banner(at + bounce, sc, t, i)
	_crowd.flush(show._cv)
	_poles.flush(show._cv, d.pole_tex)
	_cloth.flush(show._cv, d.cloth_tex)


## 이 군사의 지금 칸: 간 거리(걸음 곡선)를 따라 제 빠르기·시작 칸으로 걷는다 → 북에서 멈추면 발도 멈춘다.
func _cell(i: int, u: float) -> int:
	var s := sweep().strokes[0]
	var p := stepped(clampf((u - s.from_u) / maxf(s.to_u - s.from_u, 0.001), -0.5, 1.5))
	return _crowd.d.first_cell + posmod(floori(_crowd.phase[i] + p * d.cycles * _crowd.d.frames * _crowd.pace[i]), _crowd.d.frames)


## 북마다 앞줄 폭 가득 부드럽게 일었다 걷히는 먼지.
func _paint_dust(u: float, v: Rect2, s: SetPieceStroke) -> void:
	if d.dust_tex == null:
		return
	_dust.open()
	for k in range(1, d.steps + 1):
		var age := u - beat_u(k)
		if age < 0.0 or age > d.dust_life:
			continue
		var ph := age / d.dust_life
		var y := v.position.y + s.at(float(k) / d.steps, v.size).y
		var col := Color(d.dust_tint.r, d.dust_tint.g, d.dust_tint.b, d.dust_tint.a * (1.0 - ph) * minf(ph * 8.0, 1.0))
		for c in 7:
			var x := v.position.x + (c + 0.5) / 7.0 * v.size.x
			_dust.quad(Vector2(x, y + 8.0 - 30.0 * ph), Vector2.ONE * d.dust_size * (0.7 + 0.9 * ph), c * 1.3, col)
	_dust.flush(show._cv, d.dust_tex)


## 깃대(먹 획) 끝에 깃발(붓 획 띠)이 펄럭인다. 깃대는 손에서 위로 곧게.
func _banner(at: Vector2, sc: float, t: float, i: int) -> void:
	if d.pole_tex == null or d.cloth_tex == null:
		return
	var base := at + Vector2(30.0, -20.0) * sc
	var top := base + Vector2(0.0, -d.pole_len * sc)
	_poles.quad((base + top) * 0.5, Vector2(d.pole_len * sc, 7.0), PI * 0.5, d.pole_color)
	var pts := PackedVector2Array()
	var half := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in 7:
		var f := k / 6.0
		pts.append(top + Vector2(d.cloth_len * sc * f, d.cloth_width * sc * 0.5 + d.cloth_wave * sc * sin(t * 8.0 - f * 4.0 + i) * f))
		half.append(d.cloth_width * sc * 0.5 * (1.0 - 0.3 * f))
		cols.append(Color(d.cloth_color.r, d.cloth_color.g, d.cloth_color.b, d.cloth_color.a * (1.0 - 0.25 * f)))
	_cloth.strip(pts, half, cols)
