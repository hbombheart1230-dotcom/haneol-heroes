extends SetPiecePainter
## 만주 고구려 기병 돌격 (33, CavalrySceneData): 쐐기 끝이 판정 획(strokes[0])의 머리를 따라 왼쪽 → 오른쪽으로 달리고,
## 말은 저마다 다른 칸·박자·크기·빛깔·자리로 그 뒤에 줄줄이 달린다 (SetPieceCrowd: 한 장 시트, 그리기 한 번). 때는 판정과 같다.
## 말 아래에 발굽 흙먼지(말마다 튀는 덩이)와 뒤로 길게 남는 두 줄 먼지, 위에 쪽빛 깃발(머리 셋·뒤 둘)과 앞으로 겨눈 창끝.

var d: CavalrySceneData
var _crowd: SetPieceCrowd
var _slots := PackedVector2Array()  ## 말마다 쐐기 안 자리 (x = 앞머리 뒤로 화면 폭 몫 음수, y = 높이 몫)
var _order: Array[int] = []  ## 위쪽 말부터 (아래 말이 앞에 겹침)
var _dust := CavalryBatch.new()
var _trail := CavalryBatch.new()
var _flags := CavalryBatch.new()
var _lances := CavalryBatch.new()
var _shook := false


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as CavalrySceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_make_slots()


func begin() -> void:
	_shook = false


func _make_slots() -> void:
	_slots.clear()
	var r := 0
	for row in d.rows:
		var gap := d.lane_gap + r * d.lane_grow
		for j in row:
			var y := (j - (row - 1) * 0.5) * gap
			_slots.append(Vector2(-r * d.row_gap - absf(y) * d.tip_back, y))
		r += 1
	_order.clear()
	for i in mini(_slots.size(), d.crowd.count):
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return _slots[a].y < _slots[b].y)


## 이 말이 u 때에 발을 딛는 자리 (월드). 앞머리 = 판정 획의 머리를 달리는 쪽으로 그대로 이어 간 자리.
func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var head := _head(s, u, v.size)
	var slot := _slots[i]
	var fwd := (head.x - s.at(0.0, v.size).x) / v.size.x  # 지금까지 나아간 화면 폭 몫
	return v.position + head + Vector2(slot.x + (_crowd.speed[i] - 1.0) * fwd * d.drift * 4.0 + _crowd.shift[i].x / v.size.x, slot.y + _crowd.shift[i].y / v.size.y) * v.size


## 획의 머리: 끝점 안은 판정과 같고, 끝점을 지난 뒤는 같은 빠르기로 그대로 나간다 (꼬리가 다 빠질 때까지).
func _head(s: SetPieceStroke, u: float, size: Vector2) -> Vector2:
	var a := s.at(0.0, size)
	var b := s.at(1.0, size)
	return a + (b - a) * ((u - s.from_u) / maxf(s.to_u - s.from_u, 0.001))


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	var t := u + warn()
	var s := sweep().strokes[0]
	var head := v.position + _head(s, u, v.size)
	if not _shook and head.x >= v.get_center().x:  # 머리가 화면 가운데에 닿는 순간 한 번 흔들림
		_shook = true
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.RIGHT)
	_paint_trails(u, v, head)
	_paint_dust(u, v, t)
	_crowd.open()
	_flags.open()
	_lances.open()
	for i in _order:
		var at := foot(i, u, v)
		if at.x < v.position.x - 330.0 or at.x > v.end.x + 330.0:
			continue
		var sc: float = _crowd.scale[i]
		var bounce := Vector2(0.0, -d.hop * absf(sin(t * _crowd.d.fps * _crowd.pace[i] * 0.55 + i)))
		if d.shadow:
			show._cv.draw_texture_rect(d.shadow, Rect2(at - d.shadow_size * sc * 0.5 + Vector2(0, 6), d.shadow_size * sc), false, d.shadow_color)
		var n := d.horse_rows[i % d.horse_rows.size()] * _crowd.d.cells.x + _crowd.cell(i, t)
		var cs: Vector2 = _crowd.d.size * sc
		_crowd.quad(n, Transform2D(0.0, at + bounce), Rect2(-_crowd.d.foot * cs, cs), Color.WHITE)
		if d.flag_horses.has(i):
			_flag(at + bounce, sc, t, i)
		if i < 3:
			_lance(at + bounce, sc)
	_crowd.flush(show._cv)
	_lances.flush(show._cv, d.lance_tex)
	_flags.flush(show._cv, d.flag_tex)


## 말마다 튀는 흙 덩이: 발굽 자리에서 떠나 뒤(왼쪽)·위로 날다 가라앉는다. 월드에 서 있는 덩이라 말이 앞으로 가면 뒤에 남는다.
func _paint_dust(u: float, v: Rect2, t: float) -> void:
	if d.dust_tex == null:
		return
	_dust.open()
	var n := d.dust_per_horse
	for i in _order:
		for j in n:
			var ph := fposmod(t / d.dust_life + float(j) / n + i * 0.37, 1.0)
			var at := foot(i, u - ph * d.dust_life, v)
			if at.x < v.position.x - 200.0 or at.x > v.end.x + 200.0:
				continue
			var lift := Vector2(-26.0 * ph, -70.0 * ph * (1.2 - ph))
			var sz := d.dust_size * (0.55 + 0.7 * ph) * _crowd.scale[i]
			var col := Color(d.dust_tint.r, d.dust_tint.g, d.dust_tint.b, d.dust_tint.a * (1.0 - ph) * minf(ph * 8.0, 1.0))
			_dust.quad(at + lift + Vector2(0.0, -8.0), Vector2(sz, sz * 1.03), -0.35 + j * 0.9, col, j % 2 == 1)
	_dust.flush(show._cv, d.dust_tex)


## 뒤로 길게 남는 두 줄 먼지: 쐐기 맨 바깥 옆 두 말 발밑에서 뒤쪽으로, 끝으로 갈수록 옅어진다.
func _paint_trails(u: float, v: Rect2, head: Vector2) -> void:
	if d.trail_tex == null:
		return
	_trail.open()
	var back := d.trail_len * v.size.x
	for sgn: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		var half := PackedFloat32Array()
		var cols := PackedColorArray()
		var y := head.y + sgn * d.trail_side * v.size.y
		var x0 := head.x - 0.2 * v.size.x
		for k in 9:
			var f := k / 8.0
			pts.append(Vector2(x0 - back * f, y + sin(u * 5.0 + f * 5.0 + sgn) * 5.0))
			half.append(d.trail_width * (0.5 + 0.6 * f))
			cols.append(Color(d.dust_tint.r, d.dust_tint.g, d.dust_tint.b, d.dust_tint.a * 0.55 * (1.0 - f) * minf(f * 9.0 + 0.2, 1.0)))
		_trail.strip(pts, half, cols)
	_trail.flush(show._cv, d.trail_tex)


## 등 뒤에 꽂은 쪽빛 긴 깃발: 이어진 붓 획 한 줄이 뒤로 펄럭 (메시 띠).
func _flag(at: Vector2, sc: float, t: float, i: int) -> void:
	var anchor := at + Vector2(-26.0, -250.0) * sc
	var pts := PackedVector2Array()
	var half := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in 8:
		var f := k / 7.0
		pts.append(anchor + Vector2(-d.flag_len * sc * f, d.flag_wave * sc * sin(t * 9.0 - f * 5.0 + i) * f + 14.0 * f))
		half.append(d.flag_width * sc * 0.5 * (1.0 - 0.45 * f))
		cols.append(Color(d.flag_color.r, d.flag_color.g, d.flag_color.b, d.flag_color.a * (1.0 - 0.35 * f)))
	_flags.strip(pts, half, cols)


## 앞으로 겨눈 창끝: 손 앞으로 뻗은 짧은 먹 획.
func _lance(at: Vector2, sc: float) -> void:
	if d.lance_tex == null:
		return
	var c := at + Vector2(62.0 + d.lance_len * 0.5, -170.0) * sc
	_lances.quad(c, Vector2(d.lance_len, d.lance_len * 0.13) * sc, 0.12, d.lance_color)
