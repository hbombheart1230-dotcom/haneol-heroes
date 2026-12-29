extends SetPiecePainter
## 4군 숲 매복 (33, AmbushSceneData): 양옆 숨는 곳(구역마다 다름, AmbushCovers)이 흔들림 → 숨 멈춤 → 군사들이 튀어나와 저마다 한 적 앞에 멈춰 칼을 들고 기다렸다 벰 → 겨눈 채 섰다가 나온 쪽으로 물러남.
## 군사는 땅에 붙어 있다 (처음 화면 자리에 박음). 달리기는 RunGait: 나간 거리로 칸을 넘기고 닿은 발은 땅에 박는다. 군사는 셋(칼·창·큰 칼). 그리기: 그림자·먼지·군사·칼 붓획 각각 한 번 + 숨는 곳 그림마다 한 번.

const FAR := 1.0e9

var d: AmbushSceneData
var _crowd: SetPieceCrowd
var _dust := SetPieceBatch.new()
var _shade := SetPieceBatch.new()
var _cuts := SetPieceBatch.new()
var _covers: AmbushCovers
var _hidden := false  ## 숨는 곳 자리를 잡았나
var _men: Array[AmbushPlan.Man] = []
var _gaits: Array[RunGait] = []
var _cut := PackedInt32Array()  ## 앞 틀에 베던 칸 (-1 = 달림)
var _at := PackedVector2Array()  ## 이 틀의 발 자리 (화면 왼쪽 위 기준)
var _who := {}  ## 적의 처음 자리 → 적
var _shook := false
var _high := {}  ## 소품 꼭대기에 멈춘 군사


## data = 다른 장면이 이 군사를 빌려 쓸 때 (대마도 목책, palisade_guard.gd). 비면 제 장면.
func _init(owner_show: Node2D, data: AmbushSceneData = null) -> void:
	super(owner_show)
	d = data if data else owner_show.data.scene as AmbushSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_covers = AmbushCovers.new(d)


func begin() -> void:
	super()
	_men.clear()
	_gaits.clear()
	_cut.clear()
	_who.clear()
	_high.clear()
	_shook = false
	_hidden = false
	_covers.clear()


func paint(_part: int) -> void:
	var u: float = show.u
	var burst: float = sweep().strokes[0].from_u
	if u < burst - d.cover_lead:
		return
	var o := pin(0)
	var size := view().size
	reds.look()
	if not _hidden:
		_hidden = true
		_covers.begin(show.ev.host.zone if show.ev.host else 0, size, _bodies(o), AmbushCovers.floor_boxes(show.ev.host, o))
	_shade.open()
	_covers.paint(_shade, u, burst, o, view().position, size, 0.45 if reds.big else 1.0)  # 처음 자리의 땅에 박음. 큰 붉은 예고가 있으면 옅게
	_men_paint(u, burst, o, size)
	_shade.flush(show._cv, d.shadow)
	_dust.flush(show._cv, d.dust_tex)
	_crowd.flush(show._cv)
	_cuts.flush(show._cv, d.cut_tex)
	_covers.flush(show._cv)


func _men_paint(u: float, burst: float, o: Vector2, size: Vector2) -> void:
	for b in [_dust, _cuts]:
		b.open()
	_crowd.open()
	if u < burst - 0.4:
		return
	if _men.is_empty():
		_men = AmbushPlan.make(d, sweep(), _foes(o, size, false), size, _foes(o, size, true), props(o))
		for i in _men.size():
			_gaits.append(RunGait.new(d.gait, _men[i].side, _crowd.scale[i]))
			_cut.append(-1)
	if not _shook and u >= burst:
		_shook = true
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)
	_at.resize(_men.size())
	var lag := view().position - o
	var order: Array[int] = []
	var stands: Array[bool] = []
	for i in _men.size():
		stands.append(_cut[i] >= 0)
		var m := _men[i]
		if m.target and u < m.hit_u:
			_mind(i, m, u, o, size)
		var at := o + AmbushPlan.foot(d, m, u, _crowd.speed[i], lag)
		_at[i] = _around_hero(at, i)
	var push := AmbushPlan.apart(_at, d.gap, stands)
	for i in _men.size():
		_at[i] = _around_hero(_at[i] + dodge_ease(100 + i, Vector2(0.0, push[i])), 200 + i)  # 벌리다 영웅 위로 밀려나지 않게 한 번 더
		_step(i, u)
		if u >= _men[i].go_u and _at[i].x > o.x + lag.x - 170.0 and _at[i].x < o.x + lag.x + size.x + 170.0:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _at[a].y < _at[b].y)  # 뒷줄 먼저
	for i in order:
		_man(i, _men[i], u, o, clampf((_at[i].y - o.y - lag.y) / size.y, 0.0, 1.0))


## 이 틀의 걸음: 옆모습이라 위아래는 비스듬한 길로만. 멈추고 다시 나설 때 흙이 밀린다.
func _step(i: int, u: float) -> void:
	var m := _men[i]
	var g := _gaits[i]
	var cut := AmbushPlan.cut_cell(d, m, u)
	if u < m.go_u + d.crouch:  # 아직 화면 밖: 높이를 미리 맞춰 둔다 (나선 뒤엔 비스듬한 길로만)
		g.stand(_at[i])
		return
	var at := g.path(_at[i])
	_at[i] = at
	if cut >= 0:
		if _cut[i] < 0:
			g.puff(at + Vector2(m.side * 30.0, 0.0), u, 1.5)
			_high[i] = PropOccluders.side_step(at, props()) != 0.0  # 영웅·이웃을 비키다 소품 꼭대기에 멈췄다: 옅게
		elif cut == d.cut_strike and _cut[i] < cut:
			g.puff(at + Vector2(m.side * 34.0, 0.0), u, 1.2)
		g.stand(at)
	else:
		if _cut[i] >= 0:  # 돌아서서 물러난다
			g.side = -m.side
			g.start(at, u)
		g.run(at, u)
	_cut[i] = cut


func _man(i: int, m: AmbushPlan.Man, u: float, o: Vector2, low: float) -> void:
	var at := _at[i]
	var g := _gaits[i]
	var sc := g.scale
	var row := m.body * d.crowd.cells.x
	var ground := Color(d.shadow_color, d.shadow_color.a * (1.0 - 0.5 * g.air))
	_shade.quad(g.foot + Vector2(0, 1), d.shadow_size * sc * (1.0 - 0.3 * g.air), 0.0, ground)
	var tone := d.far_tint.lerp(d.body_tint, clampf(low * 1.6 - 0.3, 0.0, 1.0))
	tone.a = clampf((d.after - u) / 0.15, 0.0, 1.0)  # 화면이 따라와 아직 안에 있으면 툭 사라지지 않고 옅어진다
	var near := (at - _hero() - Vector2(0, 16)).abs() / Vector2(70.0, d.hero_clear * 0.8)  # 영웅이 달려들어 못 비키면 옅게: 영웅을 덮지 않는다
	tone.a *= lerpf(d.hero_fade, 1.0, smoothstep(0.7, 1.0, maxf(near.x, near.y)))
	tone.a *= fade(300 + i, d.hero_fade if _high.get(i, false) else 1.0, d.hero_fade)
	if _cut[i] >= 0:
		_crowd.stride(row + d.cut_first + _cut[i], at, m.side, sc * d.cut_scale[m.body], tone, Vector2.ZERO, d.gait.hip)
	else:
		var tall := 0.94 if u < m.go_u + d.crouch else 1.0
		_crowd.stride(row + g.column(), at - Vector2(0, g.up), g.side, sc, tone, g.lean, d.gait.hip, tall)
	for p in g.puffs:
		var q := (u - p.z) / (d.dust_time * maxf(p.w, 0.8))
		if q < 1.0:
			var puff := d.dust_size * p.w * Vector2(0.45 + 0.75 * q, 0.6 + 0.6 * q)
			_dust.quad(Vector2(p.x - g.side * puff.x * 0.25 * q, p.y + 3.0 - puff.y * 0.5), puff, 0.0, Color(d.dust_color, d.dust_color.a * (1.0 - q * q)), g.side > 0.0)
	var t := (u - m.hit_u) / d.cut_stay
	if m.target and t >= 0.0 and t < 1.0:
		_slash(i, m, at, o + m.foe + Vector2(0, -52), t, sc)


## 벤 자국 한 줄 (칼 = 위에서 앞으로 내려온 호, 창 = 곧은 획): 적 몸에 닿는 끝이 가장 진하고 지나온 쪽은 가늘게 마른다. 맞은 자리에는 짧은 흰 튐 셋.
func _slash(i: int, m: AmbushPlan.Man, at: Vector2, body: Vector2, t: float, sc: float) -> void:
	var own := fposmod(i * 0.618034, 1.0)
	var pts := PackedVector2Array()
	for k in 13:
		var f := k / 12.0
		if m.body == 1:
			var way := (body - at - Vector2(m.side * 30.0, -72.0) * sc).normalized().rotated((own - 0.5) * 0.12)
			pts.append(body + way * d.cut_size.x * sc * (0.8 + 0.4 * own) * (0.35 - f) * (1.0 - 0.3 * t))
		else:
			var to := deg_to_rad(d.cut_arc.z + (own - 0.5) * 16.0)
			var ang := lerpf(to, deg_to_rad(d.cut_arc.y), f * lerpf(1.0, d.cut_arc.w, t) * (0.85 + 0.3 * own))
			pts.append(at + Vector2(m.side * (14.0 + cos(ang) * d.cut_arc.x), -74.0 + sin(ang) * d.cut_arc.x * 0.62) * sc)
	var a := 1.0 - t * t
	var wide := d.cut_size.y * sc * (1.0 - 0.45 * t)
	_cuts.brush(pts, wide * 1.7, a, 0.3, d.cut_edge)
	_cuts.brush(pts, wide, a, 0.3, d.cut_pale)
	for k in 3:
		var out := Vector2(m.side, -0.15).rotated((k - 1) * 0.7 + 0.5 * (own - 0.5)).normalized()
		var from := body + out * d.fleck.x * (0.3 + 0.9 * sqrt(t))
		_cuts.brush(PackedVector2Array([from, from + out * d.fleck.x * 0.4, from + out * d.fleck.x * (0.75 + 0.25 * own)]), d.fleck.y, a, 0.5, d.cut_pale)


## 칼이 닿기 전까지 맡은 적을 지켜본다: 쓰러질 때가 바뀌면 맞추고, 헛칼질이 될 군사는 베지 않고 받치기만 한다.
func _mind(i: int, m: AmbushPlan.Man, u: float, o: Vector2, size: Vector2) -> void:
	if not _who.has(m.foe):
		return
	var stop := AmbushPlan.stop_u(d, m)
	var e: Variant = _who[m.foe]
	if not is_instance_valid(e) or (e is Enemy and (e.health == null or not e.health.is_alive())):
		if u >= stop + d.wind:  # 칼을 들고 섰을 때 쓰러졌다: 바로 벤다
			m.wait -= m.hit_u - u
			m.hit_u = u
		else:
			m.target = false
		return
	if m.strong or u < stop:  # 멈춰 디딘 뒤엔 발을 안 옮긴다
		_follow(m, o)
	else:
		var now: Vector2 = e.global_position - o
		_who[now] = e
		m.foe = now
	if not m.strong:
		AmbushPlan.retime(d, m, sweep().land_u(e.global_position - view().position, size), size.x)
	if u >= stop:
		var off := m.foe - (_at[i] - o)
		if absf(off.y) > 74.0 or not is_equal_approx(clampf(off.x * m.side, 50.0, 230.0), off.x * m.side):  # 영웅을 비키느라 밀렸거나 적이 밀려났다
			m.target = false


## 맡은 적이 살아 움직이면 치는 자리도 따라간다 (멈칫이 풀린 정예·중장).
func _follow(m: AmbushPlan.Man, o: Vector2) -> void:
	if not m.target or not is_instance_valid(_who.get(m.foe)):
		return
	var now: Vector2 = _who[m.foe].global_position - o
	m.hit += now - m.foe
	if show.u < m.go_u + d.crouch:  # 나서기 전엔 나올 높이도 함께
		m.from.y += now.y - m.foe.y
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


## 숨는 곳이 비켜야 할 적 모두 (화면 왼쪽 위 기준): 장면이 못 건드리는 대장까지.
func _bodies(o: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e in show.ev.host.enemies() if show.ev.host else []:
		out.append((e as Node2D).global_position - o)
	return out


## 영웅 둘레는 비운다: 옆으로 달리는 군사는 위아래로 비켜 지나간다.
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero() + Vector2(0, 16)  # 발 자리끼리 재니 조금 아래로: 아래쪽 군사의 머리가 영웅 몸을 안 덮게
	var off := at - hero
	var wide := clampf(absf(off.x) / (d.hero_clear * 2.8), 0.0, 1.0)  # 멀리서부터 완만하게 비켜 오른다: 옆모습이 위아래로 미끄러지지 않게
	var room := d.hero_clear * (1.0 - smoothstep(0.25, 1.0, wide))
	var inside := absf(off.y) < room
	var side := dodge_side(i, 1.0 if off.y > 0.0 or (is_zero_approx(off.y) and i % 2 == 0) else -1.0, inside)
	at.y += dodge_ease(i, Vector2(0.0, side * room - off.y if inside else 0.0)).y
	return at


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center() + Vector2(0, FAR)

