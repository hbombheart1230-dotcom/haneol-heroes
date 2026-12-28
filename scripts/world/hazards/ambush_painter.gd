extends SetPiecePainter
## 4군 숲 매복 (33, AmbushSceneData): 양옆 풀숲이 흔들림 → 숨 멈춤 → 군사들이 튀어나와 저마다 한 적을 찌름 → 반대쪽 풀숲으로.
## 군사·덤불은 땅에 붙어 있다 (처음 화면 자리에 박음). 그리기: 먼지·군사·칼 붓획·풀숲 각각 한 번 + 그림자.

const FAR := 1.0e9

var d: AmbushSceneData
var _crowd: SetPieceCrowd
var _dust := SetPieceBatch.new()
var _shade := SetPieceBatch.new()
var _cuts := SetPieceBatch.new()
var _bush := SetPieceBatch.new()
var _men: Array[AmbushPlan.Man] = []
var _at := PackedVector2Array()  ## 이 틀의 발 자리 (화면 왼쪽 위 기준)
var _who := {}  ## 적의 처음 자리 → 적
var _shook := false


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as AmbushSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)


func begin() -> void:
	super()
	_men.clear()
	_who.clear()
	_shook = false


func paint(_part: int) -> void:
	var u: float = show.u
	var burst: float = sweep().strokes[0].from_u
	if u < burst - d.bush_lead:
		return
	var o := pin(0)
	var size := view().size
	reds.look()
	_men_paint(u, burst, o, size)
	_bushes(u, burst, view().position, size)  # 풀숲은 늘 지금 화면의 양 끝 (영웅이 달려도 가운데로 들어오지 않게)


func _men_paint(u: float, burst: float, o: Vector2, size: Vector2) -> void:
	if u < burst - 0.12:
		return
	if _men.is_empty():
		_men = AmbushPlan.make(d, sweep(), _foes(o, size, false), size, _foes(o, size, true))
	if not _shook and u >= burst:
		_shook = true
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)
	for b in [_dust, _shade, _cuts]:
		b.open()
	_crowd.open()
	_at.resize(_men.size())
	var lag := view().position - o
	var order: Array[int] = []
	for i in _men.size():
		var m := _men[i]
		if u < m.hit_u:
			_follow(m, o)
		var at := o + AmbushPlan.foot(d, m, u, _crowd.speed[i], lag)
		_at[i] = _around_hero(at, i)
	var push := AmbushPlan.apart(_at, d.gap)
	for i in _men.size():
		_at[i] += dodge_ease(100 + i, Vector2(0.0, push[i]))
		if u >= _men[i].go_u and _at[i].x > o.x + lag.x - 170.0 and _at[i].x < o.x + lag.x + size.x + 170.0:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _at[a].y < _at[b].y)  # 뒷줄 먼저
	for i in order:
		_man(i, _men[i], u, o, clampf((_at[i].y - o.y - lag.y) / size.y, 0.0, 1.0))
	_shade.flush(show._cv, d.shadow)
	_dust.flush(show._cv, d.dust_tex)
	_crowd.flush(show._cv)
	_cuts.flush(show._cv, d.cut_tex)


func _man(i: int, m: AmbushPlan.Man, u: float, o: Vector2, low: float) -> void:
	var at := _at[i]
	var sc: float = _crowd.scale[i]
	var cs: Vector2 = d.crowd.size * sc
	var cut := AmbushPlan.cut_cell(d, m, u)
	var cell := d.cut_first + cut if cut >= 0 else _crowd.cell(i, u - m.go_u)
	_shade.quad(at + Vector2(0, 2), d.shadow_size * sc, 0.0, d.shadow_color)
	var tone := d.far_tint.lerp(d.body_tint, clampf(low * 1.6 - 0.3, 0.0, 1.0))
	tone.a = clampf((d.after - u) / 0.15, 0.0, 1.0)  # 화면이 따라와 아직 안에 있으면 툭 사라지지 않고 옅어진다
	_crowd.quad(cell, Transform2D(0.0, Vector2(m.side, 1.0), 0.0, at), Rect2(-d.crowd.foot * cs, cs), tone)
	if cut < 0:  # 달리는 발 뒤 먼지: 저마다 다른 때에 하나씩
		var p := fposmod((u - m.go_u) * 5.0 * _crowd.pace[i] + i * 0.37, 1.0)
		_dust.quad(at + Vector2(-m.side * (22.0 + 40.0 * p), -8.0 * p), Vector2(1.3, 0.8) * d.dust_size * sc * (0.6 + 0.8 * p), 0.0, Color(d.dust_color, d.dust_color.a * (1.0 - p)))
	var t := (u - m.hit_u) / d.cut_stay
	if m.target and t >= 0.0 and t < 1.0:
		_thrust(i, m, at + Vector2(m.side * 46.0, -84.0) * sc, o + m.foe + Vector2(0, -58), t, sc)


## 칼끝에서 짧게 뻗는 붓획: 칼 쪽은 뾰족하고 가운데가 도톰하며, 길이가 다른 가는 털 둘이 더 나가 끝이 마른 붓결로 풀린다. 먹에 흰 결.
## 방향은 칼끝에서 그 적의 몸으로 (군사마다 조금씩 더 기운다).
func _thrust(i: int, m: AmbushPlan.Man, tip: Vector2, body: Vector2, t: float, sc: float) -> void:
	var slope := clampf(atan2(body.y - tip.y, maxf(absf(body.x - tip.x), 40.0)), -0.45, 0.45) + 0.28 * sin(i * 2.4)
	var dir := Vector2(m.side * cos(slope), sin(slope))
	var across := dir.orthogonal()
	var grow := minf(t / 0.3, 1.0)
	var wet := 1.0 - maxf(t - 0.35, 0.0) / 0.65
	var sz := Vector2(d.cut_size.x * (0.4 + 0.6 * grow), d.cut_size.y * (0.55 + 0.45 * wet)) * sc
	var ink := Color(d.cut_ink, d.cut_ink.a * wet)
	var pale := Color(d.cut_pale, d.cut_pale.a * wet)
	var hair := sz.y * d.cut_hair
	_hair(tip, dir, sz, ink)
	_hair(tip + dir * sz.x * 0.3 + across * sz.y * 0.22, dir.rotated(0.05), Vector2(sz.x * 0.92, hair), ink)
	_hair(tip + dir * sz.x * 0.36 - across * sz.y * 0.2, dir.rotated(-0.07), Vector2(sz.x * 0.76, hair), ink)
	_hair(tip + dir * sz.x * 0.2 - across * sz.y * 0.07, dir, Vector2(sz.x * 0.66, hair * 1.15), pale)
	_hair(tip + dir * sz.x * 0.42 + across * sz.y * 0.14, dir.rotated(0.03), Vector2(sz.x * 0.5, hair * 0.7), pale)


## 붓 한 가닥: 뾰족한 끝이 from, 갈라진 털이 dir 쪽 (그림은 털이 왼쪽이라 반대로 돌려 놓는다).
func _hair(from: Vector2, dir: Vector2, sz: Vector2, col: Color) -> void:
	_cuts.quad(from + dir * sz.x * 0.5, sz, dir.angle() + PI, col)


## 맡은 적이 살아 움직이면 치는 자리도 따라간다 (멈칫이 풀린 정예·중장).
func _follow(m: AmbushPlan.Man, o: Vector2) -> void:
	if not m.target or not is_instance_valid(_who.get(m.foe)):
		return
	var now: Vector2 = _who[m.foe].global_position - o
	m.hit += now - m.foe
	_who[now] = _who[m.foe]
	m.foe = now


## 화면 안 졸병 자리 (장면이 온전히 쓰러뜨리는 몫), strong이면 정예·중장 자리.
func _foes(o: Vector2, size: Vector2, strong: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pair in SetPieceReact.targets(show.ev):
		var p: Vector2 = pair[0].global_position - o
		if (pair[1] < 1.0) == strong and Rect2(Vector2.ZERO, size).has_point(p):
			out.append(p)
			_who[p] = pair[0]
	return out


## 영웅 둘레는 비운다: 옆으로 달리는 군사는 위아래로 비켜 지나간다.
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero() + Vector2(0, 16)  # 발 자리끼리 재니 조금 아래로: 아래쪽 군사의 머리가 영웅 몸을 안 덮게
	var off := at - hero
	var wide := off.x / (d.hero_clear * 1.5)  # 옆으로 넓은 타원: 다가오며 미리 비킨다
	var room := d.hero_clear * sqrt(maxf(1.0 - wide * wide, 0.0))
	var inside := absf(off.y) < room
	var side := dodge_side(i, 1.0 if off.y > 0.0 or (is_zero_approx(off.y) and i % 2 == 0) else -1.0, inside)
	at.y += dodge_ease(i, Vector2(0.0, side * room - off.y if inside else 0.0)).y
	return at


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center() + Vector2(0, FAR)


## 양옆 풀숲: 밑동에서 돋아 먼저 흔들리고, 숨을 멈췄다가, 군사가 나올 때와 들어갈 때 크게 젖혀진다. 군사 앞에 그려 몸을 숨긴다.
func _bushes(u: float, burst: float, o: Vector2, size: Vector2) -> void:
	var t := u - (burst - d.bush_lead)
	var gone := clampf((d.after - u) / 0.25, 0.0, 1.0)
	_bush.open()
	var thin := 0.45 if reds.big else 1.0  # 큰 붉은 예고가 있으면 옅게
	for k in d.bush_count * 2:
		var side := 1.0 if k % 2 == 0 else -1.0
		var row := k / 2
		var own := fposmod(k * 0.618034, 1.0)
		var up := clampf((t - own * 0.07) / 0.1, 0.0, 1.0) * gone
		if up <= 0.0:
			continue
		var y := lerpf(d.lane.x, d.lane.y + 0.04, (row + 0.5 + (own - 0.5) * 0.5) / d.bush_count) * size.y
		var base := o + Vector2(size.x * 0.5 - side * (size.x * 0.5 - 14.0 - 34.0 * own), y + 20.0)
		var early := clampf(1.0 - (t - d.bush_shake) / 0.06, 0.0, 1.0)  # 먼저 흔들림 → 딱 멈춤
		var ang := sin(t * 44.0 + k * 1.9) * d.bush_sway * early
		var out := u - burst - own * d.burst_wait
		if out > 0.0:  # 뛰쳐나온 쪽으로 확 젖혀졌다 되돌아옴
			ang += side * 0.55 * exp(-out * 5.0) * cos(out * 17.0)
		var back := u - 0.12 - own * 0.2
		if back > 0.0:  # 반대쪽 군사가 뛰어듦: 바깥으로
			ang -= side * 0.4 * exp(-back * 6.0) * cos(back * 17.0)
		var sz := d.bush_size * (0.82 + 0.36 * own) * Vector2(1.0, up)
		var tone := d.bush_color.darkened(0.22 * fposmod(k * 0.37, 1.0))
		_bush.quad(base + Vector2(0, -sz.y * 0.5).rotated(ang), sz, ang, Color(tone, minf(up * 2.0, 1.0) * thin), own > 0.5)
	_bush.flush(show._cv, d.bush_tex)
