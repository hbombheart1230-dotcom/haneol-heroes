extends SetPiecePainter
## 솟는 목책 (33 → 37, PalisadeLineData · PalisadePlan): 통나무 토막이 졸병 발밑에서 흙을 뚫고 솟아 튀었다 멈추고, 옆으로 번져 울타리가 된다.
## 튕긴 졸병이 떨어지는 때에 틈의 군사가 한 사람씩 친다 (palisade_guard.gd). 모두 적·영웅 몸 아래 층이라 영웅과 붉은 예고를 덮지 않는다.
## 그리기: 흙먼지, 발 높이 차례로 (그림자 · 토막 묶음 · 군사)를 군사 수 + 1번, 튀는 흙, 발밑 먼지, 칼 획.

const GAP := Vector2(0.012, 0.004)  ## 말뚝 사이 금의 반폭 (칸의 몫)
const GUARD := "res://scripts/world/hazards/palisade_guard.gd"

var d: PalisadeLineData
var wall: Array[PalisadePlan.Piece] = []
var guard: RefCounted
var _wood: SetPieceCrowd
var _soil: SetPieceCrowd
var _shade := SetPieceBatch.new()
var _dust := SetPieceBatch.new()
var _foes: Array[Enemy] = []  ## 번호 → 졸병
var _known := {}  ## 자리를 정한 졸병: instance id → 번호
var _next := 0  ## 다음 토막 번호
var _solid: Array[Rect2] = []  ## 큰 소품 그림 칸 (화면 왼쪽 위 기준, 시작할 때)
var _seen_u := INF
var _tone := Color.WHITE  ## 무대 바닥과 같은 색 보정을 받은 나무 빛


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as PalisadeLineData
	_wood = SetPieceCrowd.new(d.wood, 1_419)
	_soil = SetPieceCrowd.new(d.soil, 1_419)
	guard = load(GUARD).new(show, d.guard)
	guard.late = d.late


func begin() -> void:
	super()
	_foes.clear()
	_known.clear()
	_seen_u = INF
	_tone = d.wood_color
	if StageLook.now:
		var to := FloorGrade.apply(d.wood_mean, StageLook.now)
		_tone *= Color.WHITE.lerp(Color(to.r / d.wood_mean.r, to.g / d.wood_mean.g, to.b / d.wood_mean.b), d.graded)
	var o := pin(0)
	var size := view().size
	var at: Array[Vector2] = []
	for e in _grunts():
		_known[e.get_instance_id()] = _foes.size()
		_foes.append(e)
		at.append(e.global_position - o)
	var hero := _hero() - o
	_solid = props(o)
	wall = PalisadePlan.pieces(d, sweep(), at, size, hero, facing, _solid)
	_next = wall.size()
	var men := PalisadePlan.men(d, sweep(), at, size, hero, warn(), wall, _solid)
	wall = PalisadePlan.open_gaps(d, wall, men)
	_sort()
	guard.enlist(men, _foes)


func _sort() -> void:
	wall.sort_custom(func(p: PalisadePlan.Piece, q: PalisadePlan.Piece) -> bool: return p.at.y < q.at.y)


## 화면 안에서 온전히 쓰러질 졸병.
func _grunts() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if show.ev is BattleEvent:
		for pair in SetPieceReact.targets(show.ev):
			if pair[1] >= 1.0 and view().has_point(pair[0].global_position):
				out.append(pair[0])
	return out


func _hero() -> Vector2:
	var h: Node = show.ev.host
	var p: Variant = h.player if h else null
	return (p as Node2D).global_position if is_instance_valid(p) else Vector2.INF


## 적 쪽 (±1, 화면 자리 at에서): 우두머리가 있으면 그쪽, 없으면 영웅에게서 바깥쪽.
func facing(at: Vector2) -> float:
	var o := pin(0)
	if show.ev.host:
		for n in show.ev.host.enemies():
			var e := n as Enemy
			if e and is_instance_valid(e) and e.data and e.data.is_boss and e.health and e.health.is_alive():
				return 1.0 if e.global_position.x - o.x >= at.x else -1.0
	return 1.0 if at.x >= _hero().x - o.x else -1.0


func paint(part: int) -> void:
	if part == AllyShow.Part.FIRE:
		return
	reds.look()
	_watch(show.u)
	guard.paint_rear(show.u)
	_fence(show.u)
	guard.paint_cuts()


## 아직 안 솟은 토막은 제 졸병을 따라간다 (화면이 움직이면 쓰러지는 때도 달라진다). 늦게 들어온 졸병 밑에도 토막 하나.
func _watch(u: float) -> void:
	if u == _seen_u or u > 0.1:
		return
	_seen_u = u
	var o := pin(0)
	var v := view()
	for p in wall:
		if p.foe < 0 or u >= p.up_u:
			continue
		var e := MetaRef.valid(_foes[p.foe]) as Enemy
		if e and e.health and e.health.is_alive():
			if u < p.up_u - d.crack:  # 땅이 갈라진 뒤엔 자리를 안 옮긴다
				p.at = e.global_position - o + p.lean
			p.up_u = maxf(sweep().land_u(e.global_position - v.position, v.size), u)
	var hero := _hero() - o
	wall = wall.filter(func(p: PalisadePlan.Piece) -> bool:  # 아직 안 솟았는데 영웅이 왔거나 졸병이 배 앞으로 밀려갔으면 거둔다
		return u >= p.up_u - d.crack or not (PalisadePlan.near(d, p.at, hero) or p.foe >= 0 and PalisadePlan.blocked(d, p.at, _solid)))
	_sort()
	for e in _grunts():
		if u < 0.0 and not _known.has(e.get_instance_id()):
			_add(e, e.global_position, maxf(sweep().land_u(e.global_position - v.position, v.size), u))
	_catch(u)


## 판정이 그림보다 먼저 돈다: 방금 튕긴 몸은 여기서 본다. 토막이 아직이면 바로 솟고, 들어오자마자 튕겨 토막이 없으면 그 밑에 하나.
func _catch(u: float) -> void:
	if not show.ev is BattleEvent:
		return
	var s := show.ev.sweep as SetPieceSweep
	for one: Array in s._air:
		var e := instance_from_id(one[0]) as Enemy
		if e == null:
			continue
		var t := minf(one[1] / s.d.fell_toss.y, 1.0)
		var ground := e.global_position + Vector2(0.0, 4.0 * s.d.fell_toss.x * t * (1.0 - t))
		var own := false
		for p in wall:
			if p.foe >= 0 and p.foe == _known.get(one[0], -1):
				own = true
				if p.up_u > u:
					p.up_u = u - minf(one[1], d.rise * 0.5)
		if own or one[1] > 0.12:
			continue
		var at := ground - pin(0)  # 영웅 곁·이웃 때문에 제 토막이 없던 졸병: 둘레에 선 것이 없으면 이제 하나
		if not _known.has(one[0]) or not wall.any(func(q: PalisadePlan.Piece) -> bool: return q.up_u <= u + 0.05 and absf(q.at.x - at.x) < d.step and absf(q.at.y - at.y) < 80.0):
			_add(e, ground, u - one[1])


func _add(e: Enemy, ground: Vector2, up_u: float) -> void:
	_known[e.get_instance_id()] = _foes.size()
	_foes.append(e)
	var o := pin(0)
	var v := view()
	var p := PalisadePlan.stray(d, sweep(), ground - v.position, v.size, _foes.size())
	p.at = ground - o + p.lean
	if wall.size() >= d.most or PalisadePlan.near(d, p.at, _hero() - o) or PalisadePlan.blocked(d, p.at, _solid):
		return
	p.up_u = up_u
	p.side = facing(p.at)
	p.foe = _foes.size() - 1
	p.id = _next
	_next += 1
	PalisadePlan.unlike(d, wall, p)
	wall.append(p)
	_sort()


func _fence(u: float) -> void:
	var o := pin(0)
	for b in [_shade, _dust]:
		b.open()
	_wood.open()
	_soil.open()
	var see := 0.45 if reds.big else 1.0
	var seen: Array[PalisadePlan.Piece] = []
	for p in wall:
		if u < p.up_u - d.crack or u > p.sink_u + d.sink_time + d.dust_life:
			continue
		seen.append(p)
		_puff(p, o + p.at, u - p.up_u, 1.0, p.id)
		_puff(p, o + p.at, u - p.sink_u, 0.7, p.id)
		_spurt(p, o + p.at, u - p.up_u + d.crack * 0.5, p.id)
	_dust.flush(show._cv, d.dust_tex)
	var k := 0
	for i: int in guard.order + [-1]:  # 발 높이 차례: 뒤 토막 → 군사 → 앞 토막. 군사가 선 데서만 나눠 그린다
		while k < seen.size() and (i < 0 or seen[k].at.y + o.y <= guard.foot(i)):
			_piece(seen[k], o + seen[k].at, u, see * reds.squat(seen[k].id, o + seen[k].at, d.wood.size.y))
			k += 1
		_shade.flush(show._cv, d.guard.shadow)
		_shade.open()
		show.stamps += _wood.flush(show._cv)
		_wood.open()
		if i >= 0:
			guard.paint_man(i)
	show.stamps += _soil.flush(show._cv)


## 토막 하나. 다 서서 가만히 있으면 한 번 만든 것을 그대로 다시 잇는다 (영웅이 달려도 땅에 박힌 월드 자리라 같다).
func _piece(p: PalisadePlan.Piece, at: Vector2, u: float, see: float) -> void:
	if not PalisadePlan.still(d, p, u):
		_build(p, at, u, see)
	elif p.kept_see == see:
		_wood.again(p.kept[0])
		_shade.again(p.kept[1])
	else:
		var a := _wood.size()
		var b := _shade.size()
		_build(p, at, u, see)
		p.kept = [_wood.taken(a), _shade.taken(b)]
		p.kept_see = see


## 토막 하나: 땅이 먼저 갈라져 부풀고, 말뚝이 저마다 조금씩 어긋나 제 기운 쪽으로 솟는다. 말뚝 사이의 새끼줄은 이어져 있어 다 서면 팽팽해진다.
func _build(p: PalisadePlan.Piece, at: Vector2, u: float, see: float) -> void:
	var box := d.wood.size * p.size * (d.low_size if p.cell == d.low_cell else 1.0)
	var top := (d.ground - d.wood.foot.y) * box.y  # 땅에 박힌 줄 (밑동에서)
	var tilt := -p.side * deg_to_rad(d.kick) * clampf(1.0 - (u - p.up_u) / d.rise, 0.0, 1.0)
	var col := Color(_tone, see)
	var cuts := d.cuts[p.cell]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var up := 0.0
	for k in cuts.size() + 1:
		var h := PalisadePlan.out_of_ground(d, p, u, PalisadePlan.wait(d, p, k))
		var out := minf(h, 1.0)
		up = maxf(up, out)
		for edge: Vector2 in [cuts[k - 1] + GAP if k > 0 else Vector2.ZERO, cuts[k] - GAP if k < cuts.size() else Vector2.ONE]:
			var low := lerpf(edge.x, edge.y, out)  # 땅에 걸린 자리의 그림 가로: 제 기운 쪽을 따라 미끄러져 나온다
			pts.append(Vector2((edge.x + edge.y - low - d.wood.foot.x) * box.x, -d.ground * box.y * h))
			pts.append(Vector2((edge.y - d.wood.foot.x) * box.x, 0.0))
			uvs.append(Vector2(edge.x, 0.0))
			uvs.append(Vector2(low, d.ground * out))
	if up > 0.01:
		_wood.weave(p.cell, Transform2D(tilt, Vector2(p.side, 1.0), 0.0, at + Vector2(0.0, top)), pts, uvs, col)
	var open := maxf(up, 0.8 * smoothstep(-d.crack, 0.0, u - p.up_u) if u < p.sink_u else 0.0)
	_shade.quad(at + Vector2(0.0, -4.0), box * Vector2(d.shade.x, d.shade.y), 0.0, Color(d.guard.shadow_color, d.shade.z * open * see))
	var wide := lerpf(0.35, 1.0, open)
	_wood.quad(p.cell, Transform2D(0.0, Vector2(p.side * wide, lerpf(0.5, 1.0, open)), 0.0, at), Rect2(-d.wood.foot.x * box.x, (d.mound - d.wood.foot.y) * box.y, box.x, (1.0 - d.mound) * box.y), Color(col, see * smoothstep(0.0, 0.5, open)), Rect2(0.0, d.mound, 1.0, 1.0 - d.mound))


## 솟는 자리와 가라앉는 자리의 흙먼지: 양옆으로 하나씩 낮게 퍼진다.
func _puff(p: PalisadePlan.Piece, at: Vector2, age: float, much: float, i: int) -> void:
	var t := age / d.dust_life
	if t < 0.0 or t >= 1.0:
		return
	for side: float in [-1.0, 1.0]:
		var own := fposmod(i * 0.618 + side * 0.21, 1.0)
		var s := d.dust * p.size * much * (0.45 + 0.6 * sqrt(t)) * (0.8 + 0.4 * own)
		_dust.quad(at + Vector2(side * (24.0 + 46.0 * sqrt(t)), -6.0 - 16.0 * t), s, side * (0.1 + 0.2 * own), Color(d.dust_color, d.dust_color.a * (1.0 - t * t)), side < 0.0)


## 뚫고 나온 자리에서 흙덩이가 위로 튀었다 떨어진다.
func _spurt(p: PalisadePlan.Piece, at: Vector2, age: float, i: int) -> void:
	var t := age / d.soil_life
	if t < 0.0 or t >= 1.0:
		return
	var box: Vector2 = d.soil.size * p.size * (0.7 + 0.5 * fposmod(i * 0.618, 1.0))
	_soil.quad(int(t * d.soil.frames), Transform2D(0.0, Vector2(-1.0 if i % 2 else 1.0, 1.0), 0.0, at), Rect2(-d.soil.foot * box, box), Color(d.soil_color, d.soil_color.a * (1.0 - t * t)))
