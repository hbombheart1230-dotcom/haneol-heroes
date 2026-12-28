extends SetPiecePainter
## 만주 고구려 기병 돌격 (33, CavalrySceneData): 쐐기 끝이 판정 획(strokes[0])의 머리를 따라 왼쪽 → 오른쪽으로 달리고,
## 말은 저마다 다른 칸·박자·크기·빛깔·자리로 그 뒤에 줄줄이 달린다 (SetPieceCrowd: 한 장 시트, 그리기 한 번). 때는 판정과 같다.
## 말 아래에 발굽 흙먼지(말마다 튀는 덩이)와 뒤로 길게 남는 두 줄 먼지, 위에 쪽빛 깃발(머리 셋·뒤 둘)과 앞으로 겨눈 창끝.

var d: CavalrySceneData
var _crowd: SetPieceCrowd
var _gait: SetPieceGait
var _slots := PackedVector2Array()  ## 말마다 쐐기 안 자리 (x = 앞머리 뒤로 화면 폭 몫 음수, y = 높이 몫)
var _order: Array[int] = []  ## 위쪽 말부터 (아래 말이 앞에 겹침)
var _lanes := PackedFloat32Array()  ## 말마다 화면에 들어올 때 땅에 정한 높이 (월드 y, NAN = 아직 화면 밖)
var _lead := 0.0  ## 아직 화면 밖인 말의 줄을 졸병 쪽으로 옮긴 px (아래 +)
var _off := 0.0  ## 졸병이 모인 높이가 화면 가운데에서 떨어진 px (마지막으로 본 값)
var _run := 0.0  ## 화면이 위아래로 움직이는 빠르기 (px/초, 부드럽게 잰 값)
var _seen := Vector2.INF  ## 지난 틀의 (때 u, 화면 가운데 y)
var _dust := SetPieceBatch.new()
var _trail := SetPieceBatch.new()
var _lances := SetPieceBatch.new()
var _shadows := SetPieceBatch.new()
var _shook := false


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as CavalrySceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_gait = SetPieceGait.new(d.crowd.gait, d.crowd.size, d.crowd.foot)
	_make_slots()


func begin() -> void:
	super()
	_shook = false
	_lead = 0.0
	_run = 0.0
	_off = 0.0
	_seen = Vector2.INF
	_lanes.resize(_slots.size())
	_lanes.fill(NAN)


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
## 위아래는 화면에 들어올 때의 땅에 붙는다: 영웅이 위아래로 달려도 발이 끌리지 않고, 아직 밖에 있는 말만 지금 화면을 따른다.
func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var head := _head(s, u, v.size)
	var slot := _slots[i]
	var fwd := (head.x - s.at(0.0, v.size).x) / v.size.x  # 지금까지 나아간 화면 폭 몫
	var at := v.position + head - Vector2(d.nose_back, 0.0) + Vector2(slot.x + (_crowd.speed[i] - 1.0) * fwd * d.drift * 4.0 + _crowd.shift[i].x / v.size.x, slot.y + _crowd.shift[i].y / v.size.y) * v.size
	at.y = _lanes[i] if i < _lanes.size() and not is_nan(_lanes[i]) else at.y + _lead
	return at


## 화면 밖 말의 줄을 영웅이 달려가는 쪽 졸병이 모인 높이로 앞세울 px: 영웅이 lead_time 동안 달릴 거리까지만 (서 있으면 0, 쐐기 그대로).
## 졸병이 뒤에서 쫓아오면 0: 말은 땅에 붙어 저절로 뒤에 남고, 더 뒤로 보내면 화면 밖으로 빠진다.
static func lead_of(run: float, off: float, time: float, most: float) -> float:
	var far := minf(absf(run) * time, most)
	return clampf(off, -far, far) if off * run > 0.0 else 0.0


func _aim(u: float, v: Rect2) -> void:
	var mid := v.get_center().y
	var dt := u - _seen.x if _seen != Vector2.INF else 0.0
	if dt > 0.0:
		_run = lerpf(_run, clampf((mid - _seen.y) / dt, -500.0, 500.0), 1.0 - exp(-dt / 0.2))
		if _waiting():
			var ys := _grunts(v)
			if not ys.is_empty():  # 다 쓰러졌으면 마지막으로 본 자리 그대로
				_off = 0.0
				for y in ys:
					_off += (y - mid) / ys.size()
			_lead = lerpf(_lead, lead_of(_run, _off, d.lead_time, d.lead_most * v.size.y), 1.0 - exp(-dt / 0.12))
	_seen = Vector2(u, mid)


## 아직 화면 밖에서 들어올 말이 있는가.
func _waiting() -> bool:
	for y in _lanes:
		if is_nan(y):
			return true
	return false


## 화면 안에 산 졸병들의 높이 (월드 y).
func _grunts(v: Rect2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if show.ev.host == null:
		return out
	for pair: Array in SetPieceReact.targets(show.ev):
		var at: Vector2 = pair[0].global_position
		if pair[1] >= 1.0 and v.has_point(at):
			out.append(at.y)
	return out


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
	_aim(u, v)
	_paint_trails(u, v)
	_paint_dust(u, v, t)
	_crowd.open()
	_lances.open()
	_shadows.open()
	var row_y := {}
	for i in _order:
		var at := foot(i, u, v)
		if is_nan(_lanes[i]) and at.x > v.position.x - 260.0:
			_lanes[i] = at.y
		row_y[i] = snappedf(at.y - _crowd.shift[i].y, 4.0) + row_y.size() * 0.01  # 같은 높이면 늘 같은 차례
	var order := _order.duplicate()
	order.sort_custom(func(a: int, b: int) -> bool: return row_y[a] < row_y[b])
	for i: int in order:
		var at := foot(i, u, v)
		var sc: float = _crowd.scale[i]
		var stride := _gait.g.stride * sc
		var turns := turns_of(i, at, Vector2.RIGHT, stride, (at.x - v.position.x) / stride + _crowd.phase[i] / d.crowd.frames)  # 칸은 땅에서 나간 거리로 (35)
		if at.x < v.position.x - 330.0 or at.x > v.end.x + 330.0:
			continue
		var row: int = d.horse_rows[i % d.horse_rows.size()]
		_gait.at(turns, row, Vector2.RIGHT)
		at = _around_hero(at, i)
		var under := _gait.under * sc
		var hold := hold_foot(i, _gait.steps, at + under) if _gait.grounded else loosen_foot(i, _gait.part)
		var see := fade(i, veil(at, _hero(), Vector3(190.0, 140.0, 150.0), d.hero_fade), d.hero_fade)
		var near := 1.0 - 0.2 * _gait.lift
		var pull := _gait.slip * sc + hold - Vector2(0.0, d.hoof_gap * _gait.lift * sc)  # 뜬 칸에서도 발굽은 땅 줄 바로 위
		_shadows.quad(at, d.shadow_size * sc * near, 0.0, Color(d.shadow_color, d.shadow_color.a * near * see))
		_shadows.quad(at + under + hold, d.hoof_size * sc * near, 0.0, Color(d.hoof_color, d.hoof_color.a * near * see))  # 발굽 바로 밑
		var n: int = row * _crowd.d.cells.x + _gait.cell
		var cs: Vector2 = _crowd.d.size * sc
		_crowd.quad(n, Transform2D(0.0, at), Rect2(-_crowd.d.foot * cs, cs), Color(1.0, 1.0, 1.0, see), Rect2(0, 0, 1, 1), _gait.low(pull))
		if i < 3:
			_lance(at, sc, see)
	_shadows.flush(show._cv, d.shadow)
	_crowd.flush(show._cv)
	_lances.flush(show._cv, d.lance_tex)


## 영웅 둘레는 비우고: 영웅 줄에 선 말은 멀리서부터 조금씩 위·아래로 비켜 지나간다. 발이 영웅 아래인 말은 몸이 위로 솟아 영웅을 덮으니 더 넓게.
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero()
	var dy := at.y - hero.y
	var share := dodge_share(at.x - hero.x, 150.0, d.dodge_from)
	var side := dodge_side(i, 1.0 if (dy > 0.0 or (absf(dy) < 1.0 and i % 2 == 0)) else -1.0, share > 0.0)
	if share > 0.0 and side * dy < -d.hero_clear * 0.6:  # 영웅이 달려 줄을 가로질렀다
		side = turn_side(i)
	var room := d.hero_clear * (1.67 if side > 0.0 else 1.55)  # 위로 비킨 말은 발굽 그림자가 영웅 머리에 얹히지 않게 영웅 키만큼
	at.y += dodge_ease(i, Vector2(0.0, maxf(room - side * dy, 0.0) * side * share), d.dodge_step, _gait.steps if _gait.grounded else LOOSE).y
	return at


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()


## 말마다 튀는 흙 덩이: 발굽 자리에서 떠나 뒤(왼쪽)·위로 날다 가라앉는다. 월드에 서 있는 덩이라 말이 앞으로 가면 뒤에 남는다.
func _paint_dust(u: float, v: Rect2, t: float) -> void:
	if d.dust_tex == null:
		return
	_dust.open()
	var n: int = d.dust_per_horse
	for i in _order:
		for j in n:
			var ph := fposmod(t / d.dust_life + float(j) / n + i * 0.37, 1.0)
			var at := foot(i, u - ph * d.dust_life, v)
			if at.x < v.position.x - 200.0 or at.x > v.end.x + 200.0:
				continue
			var lift := Vector2(-30.0 * ph - 40.0, -26.0 * ph)
			var size := d.dust_size * (0.5 + 0.6 * sqrt(ph)) * _crowd.scale[i]
			var col := Color(d.dust_tint.r, d.dust_tint.g, d.dust_tint.b, d.dust_tint.a * (1.0 - ph) * minf(ph * 8.0, 1.0))
			_dust.quad(at + lift, size, 0.12 + 0.16 * j, col, true)  # 뭉친 머리가 발굽 쪽, 갈라진 꼬리가 뒤·위로
	_dust.flush(show._cv, d.dust_tex)


## 뒤로 끌리는 두 줄 마른 붓 먼지: 쐐기 맨 위·맨 아래 바깥 말 뒤에서 길게 갈라졌다 trail_life초 안에 걷힌다. 말 뒤쪽에만 (월드에 서 있는 덩이).
func _paint_trails(u: float, v: Rect2) -> void:
	if d.trail_tex == null:
		return
	_trail.open()
	var top := _order[0]
	var bottom := _order[_order.size() - 1]
	for i in [top, bottom]:
		for j in d.trail_puffs:
			var ph := fposmod(show.u / d.trail_life + float(j) / d.trail_puffs + i * 0.21, 1.0)
			var at := foot(i, u - ph * d.trail_life, v)
			if at.x < v.position.x - 200.0 or at.x > v.end.x + 200.0:
				continue
			var size := d.trail_size * (0.5 + 0.7 * sqrt(ph))
			var col := Color(d.trail_tint.r, d.trail_tint.g, d.trail_tint.b, d.trail_tint.a * (1.0 - ph) * minf(ph * 10.0, 1.0))
			_trail.quad(at + Vector2(-50.0 * ph - 110.0, -6.0 - 16.0 * ph), size, 0.05 + 0.05 * (j % 3), col, true)
	_trail.flush(show._cv, d.trail_tex)


## 앞으로 겨눈 창끝: 손 앞으로 뻗은 짧은 먹 획.
func _lance(at: Vector2, sc: float, see: float) -> void:
	if d.lance_tex == null:
		return
	var c := at + Vector2(62.0 + d.lance_len * 0.5, -170.0) * sc
	_lances.quad(c, Vector2(d.lance_len, d.lance_len * 0.13) * sc, 0.12, Color(d.lance_color, d.lance_color.a * see))
