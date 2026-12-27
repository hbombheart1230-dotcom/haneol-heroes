extends SetPiecePainter
## 안위의 배 (33, AnwiBreakData): 배 한 척이 가로지르고 물마루가 양옆으로 갈라져 나간다. 물길·물마루의 앞은 판정의 획과 같은 때에 그 자리를 지난다.
## 배·물길은 몸 아래, 물마루 덩이는 적 위 (영웅·적장 둘레는 몸 아래).

var d: AnwiBreakData
var _ship: AllyShipMesh
var _crest: SetPieceCrowd
var _wake: AllyWake
var _size := Vector2.ZERO
var _o := Vector2.ZERO  ## 화면 왼쪽 위
var _path: SetPieceStroke


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as AnwiBreakData
	_ship = AllyShipMesh.new(show.data)
	_wake = AllyWake.new(d.wake)
	_crest = SetPieceCrowd.new(d.crest, 1_597)


func paint(part: int) -> void:
	var v := view()
	_o = v.position
	_size = v.size
	_path = sweep().strokes[0]
	reds.look()
	var gone := smoothstep(d.leave.x, d.leave.y, show.u)
	if part != AllyShow.Part.FIRE:
		_foams(1.0 - gone)
		_crests(true, 1.0 - gone)
		_draw_ship()
	if reds.tops(part):
		_crests(false, 1.0 - gone)


## 길 위 몫 s에서 갈라진 물이 age초 뒤 밀려간 자리 (side = 길의 왼쪽 -1 / 오른쪽 +1). 물 앞과 같은 빠르기로 떠나 reach(화면 폭 몫)에서 선다.
func _slide(key: int, s: float, side: float, age: float, far: float) -> Vector2:
	var out := far * (1.0 - exp(-maxf(age, 0.0) / maxf(far * _path.spread, 0.01)))
	return pin(key) + _path.at(s, _size) + _dir(s).orthogonal() * side * out * _size.x


## 뱃머리가 길 위 몫 s를 지나는 때.
func _pass_u(s: float) -> float:
	return lerpf(_path.from_u, _path.to_u, s)


func _dir(s: float) -> Vector2:
	return (_path.at(minf(s + 0.02, 1.0), _size) - _path.at(maxf(s - 0.02, 0.0), _size)).normalized()


## 갈라진 물: 뱃머리가 지난 자리마다 흰 거품 획이 양옆으로 밀려나다 저마다 다른 거리에서 서고, 밖으로 마르며 끊긴다. 사이로 바닥이 비친다.
func _foams(alpha: float) -> void:
	var u: float = show.u
	_wake.open(_size.x)
	if alpha > 0.0:
		for i in d.rows * 4:
			var side := -1.0 if i % 2 == 0 else 1.0
			var s := (i / 4 + 0.2 + 0.6 * AllyWake.dice(i, 1.0)) / d.rows
			var age := u - _pass_u(s)
			var life := lerpf(d.dry.x, d.dry.y, AllyWake.dice(i, 2.0))
			if age <= 0.0 or age >= life:
				continue
			var half := 0.5 * float((i / 2) % 2)
			var far := lerpf(d.reach.x, d.reach.y, half + 0.5 * AllyWake.dice(i, 3.0))
			_wake.dash(_slide(1000 + i, s, side, age, far), _dir(s).rotated(side * d.turn), side, age / life, i, d.foam_size, alpha)
	var part := (u - _path.from_u) / maxf(_path.to_u - _path.from_u, 0.01)
	if part > 0.0 and part < 1.15:
		var way := _dir(clampf(part, 0.0, 1.0))
		_wake.deep(_o + _path.at(minf(part, 1.0), _size) - way * d.ship_width * _size.x * 0.55, way, d.ship_width / AllyWake.REF, 1.0)
	show.stamps += _wake.flush(show._cv)


## 물마루 덩이: 뱃머리가 지난 곳마다 하나씩 솟아 양옆으로 달리다, 저마다 다른 때에 부서져 물보라가 된다.
func _crests(low: bool, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var u: float = show.u
	var bodies := leads()
	_crest.open()
	var broken: Array = []
	for i in d.crest.count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var s := (i + 0.5) / d.crest.count
		var age := u - _pass_u(s) - 0.02
		var life := lerpf(d.crest_life.x, d.crest_life.y, _crest.phase[i])
		if age < 0.0:
			continue
		var far := lerpf(d.reach.x * 2.0, d.reach.y * 1.6, _crest.phase[(i * 7 + 3) % d.crest.count])
		var at := _slide(i, s, side, age, far) + _crest.shift[i]
		var short := reds.squat(i, at, d.crest.size.y) if low else reds.now(i)  # 아래 층을 먼저 그리며 잰다
		if (near_lead(at, bodies, d.hero_clear, d.crest.size.y) or reds.is_low(i)) != low:
			continue
		if age >= life:
			broken.append([at, age - life, i])
			continue
		var up := short * smoothstep(0.0, d.crest_rise, age) * (1.0 - 0.7 * smoothstep(life * 0.6, life, age))
		up *= 1.0 + 0.12 * sin((u * _crest.pace[i] * 2.2 + _crest.phase[i]) * TAU)
		var out := _dir(s).orthogonal() * side
		var lean := clampf(out.y, -0.6, 0.6) * signf(out.x) * 0.5
		var box := d.crest.size * _crest.scale[i] * Vector2(1.0, up)
		_crest.quad(0, Transform2D(lean, Vector2(signf(out.x), 1.0), 0.0, at), Rect2(-d.crest.foot * box, box), Color(1, 1, 1, alpha))
	show.stamps += _crest.flush(show._cv)
	for b: Array in broken:
		_foam(b[0], b[1], d.break_foam * _crest.scale[b[2]], alpha)


func _draw_ship() -> void:
	var u: float = show.u
	var a: AllyShowData = show.data
	var s := (u - _path.from_u) / maxf(_path.to_u - _path.from_u, 0.01)  # 길 끝을 지나서도 그대로 나아간다
	if s < 0.0 or s > 1.6:
		return
	var way := _dir(clampf(s, 0.0, 1.0))
	var at := _o + _path.at(clampf(s, 0.0, 1.0), _size) + way * maxf(s - 1.0, 0.0) * _path.curve(_size).get_baked_length()
	var width := d.ship_width * _size.x
	var size := Vector2(width, width * a.body_region.size.y / a.body_region.size.x)
	var beat := u * d.pitch.y * TAU
	at += Vector2(0, sin(beat) * d.heave * _size.x)
	var face := -1.0 if way.x >= 0.0 else 1.0  # -1 = 뱃머리가 오른쪽
	var ang := face * deg_to_rad(d.climb_deg + cos(beat) * d.pitch.x)
	var bow := at + Vector2(-face * width * 0.42, size.y * 0.3).rotated(ang)
	at -= way * width * 0.38  # 뱃머리가 획의 머리에 오게
	bow -= way * width * 0.38
	_ship.open()
	_ship.add(at, ang, size, face, u, 0.0, d.sail_sway, d.row_hz, 1.0)
	show._stamp(a.body_region, at + Vector2(0, size.y * 0.5), PI + ang, size * Vector2(0.95, 0.42), Color(0.03, 0.06, 0.12, 0.42), face < 0.0)
	show.stamps += _ship.flush(show._cv)
	for k in 2:  # 뱃머리가 물을 가르는 물보라 (번갈아 되풀이)
		var span := d.foam_frame * 5.0
		_foam(bow + Vector2(0, k * 14.0), fposmod(u + k * span * 0.5, span), d.bow_foam * (1.0 - 0.25 * k), 1.0)


func _foam(at: Vector2, age: float, width: float, alpha: float) -> void:
	var f := floori(age / d.foam_frame)
	if f < 0 or f > 5 or alpha <= 0.0:
		return
	var cell := d.foam_tex.get_size() / Vector2(3, 2)
	var s := width * _size.x
	show._cv.draw_texture_rect_region(d.foam_tex, Rect2(at - Vector2(s * 0.5, s * 0.7), Vector2(s, s)), Rect2(Vector2(f % 3, f / 3) * cell, cell), Color(1, 1, 1, alpha))
	show.stamps += 1
