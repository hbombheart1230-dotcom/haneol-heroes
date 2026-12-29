extends SetPiecePainter
## 번지는 불 (33 → 35 → 37, FireSpreadData): 오른쪽에서 뱃머리 셋이 밀고 들어와 (AllyBows) 졸병이 뭉친 자리마다 불화살을 꽂는다. 꽂힌 자리에서 불자리(가운데 큰 불 + 둘레 작은 불)가 터지고, 낮은 불이 앞선 불자리에서 다음 불자리로 기어간다. 큰 타에 한꺼번에 솟았다 작은 불부터 꺼진다.
## 불자리는 쏘기 전까지 제 졸병을 따라가고, 쏜 뒤엔 땅에 박힌다. 배·탄 자국은 몸 아래, 불화살은 위. 불꽃은 AllyBlaze 두 겹 (영웅·적장 둘레는 몸 아래, 나머지는 적 위).

const NEVER := 1.0e9


## 불자리 하나.
class Nest:
	var at := Vector2.ZERO  ## 발 자리 (월드)
	var foe: Variant = null  ## 따라갈 졸병
	var spot := Vector2.INF  ## 졸병이 없으면 화면 몫 자리
	var r := 0.0  ## 가운데 불 반지름
	var ship := 0
	var launch := NEVER  ## 쏘는 때
	var land := NEVER  ## 꽂히는 때 = 불이 붙는 때
	var shot: Array = []  ## 쏜 포 (AllyBows.shots, 비면 아직이거나 옮겨붙은 것)
	var set_down := false  ## 자리가 정해졌나


## 불꽃 하나.
class Flame:
	var id := 0
	var at := Vector2.ZERO  ## 월드
	var lit := 0.0
	var r := 0.0
	var color := Color.WHITE
	var phase := 0.0
	var leave := 0.0
	var pop := 0.35  ## 붙는 순간 넘치게 솟는 몫
	var low := 1.0  ## 영웅·적장 둘레라 낮아진 키(몫)


var d: FireSpreadData
var bows: AllyBows
var nests: Array[Nest] = []
var _low: AllyBlaze
var _high: AllyBlaze
var _flames: Array[Flame] = []  ## 아래쪽 불이 앞에 (y 차례)
var _soot: Array = []  ## 그을음 [가운데(월드), 길이 벡터, 폭, 생기는 때, 그 불자리의 가운데 불]
var _solid: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()
var _was_u := 0.0
var _seen_u := INF


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as FireSpreadData
	bows = AllyBows.new(show, d.bows, reds)
	_low = AllyBlaze.new(show, 0)
	_high = AllyBlaze.new(show, show.z_index)
	for b: AllyBlaze in [_low, _high]:
		b.tongues = int(d.tongues.x)
		b.width = d.tongues.y
		b.tongue_half = d.tongues.z
		b.arc = d.root_arc
		show.add_child(b)
	show.move_child.call_deferred(_low, -1)  # 배 층(Hull)이 붙은 뒤에: 같은 z라 나중이 위 — 탄 자국·배에 덮이지 않게


func begin() -> void:
	super()
	bows.reset(view(), warn())
	nests.clear()
	_flames.clear()
	_soot.clear()
	_rng.seed = 1_598
	_solid = props()
	_was_u = -warn()
	_seen_u = INF
	_choose()


## 불화살을 꽂을 자리: 졸병이 가장 많이 뭉친 데부터, 남으면 획을 따라 빈 바닥에 띄엄띄엄.
func _choose() -> void:
	var v := view()
	var left: Array[Enemy] = _grunts().filter(func(e: Enemy) -> bool: return _free(e.global_position))
	var near: Array[PackedInt32Array] = []  # 졸병마다 곁의 졸병 번호 (한 번만 잰다)
	for e in left:
		var by := PackedInt32Array()
		for j in left.size():
			if left[j].global_position.distance_to(e.global_position) < d.group:
				by.append(j)
		near.append(by)
	var taken := PackedByteArray()
	taken.resize(left.size())
	while nests.size() < d.nests.x:
		var lead := -1
		var most := 0
		for i in left.size():
			var many := 0
			for j in near[i]:
				many += 1 - taken[j]
			if taken[i] == 0 and many > most:
				most = many
				lead = i
		if lead < 0:
			break
		_add(left[lead].global_position, clampf((most - 1) / 3.0, 0.0, 1.0)).foe = left[lead]
		for j in near[lead]:
			taken[j] = 1
	for i in 6:
		for s in sweep().strokes:
			var at := s.at(i / 6.0, v.size)
			if nests.size() < d.nests.x and _free(v.position + at) and v.position.distance_to(_hero() - at) > d.hero_clear \
					and nests.all(func(o: Nest) -> bool: return o.at.distance_to(v.position + at) > d.nest_gap):
				_add(v.position + at, _rng.randf_range(0.0, 0.4)).spot = at / v.size
	_aim(v)


func _add(at: Vector2, big: float) -> Nest:
	var n := Nest.new()
	n.at = at
	n.r = lerpf(d.nest_size.x, d.nest_size.y, big) * _rng.randf_range(0.92, 1.1)
	n.ship = nests.size() % d.bows.count()
	nests.append(n)
	return n


## 불이 설 수 있는 바닥인가: 우리 배 위도, 큰 소품 그림 위도 아니다.
func _free(at: Vector2) -> bool:
	return not bows.covers(at) and not _solid.any(func(r: Rect2) -> bool: return r.grow_individual(16.0, 0.0, 16.0, 14.0).has_point(at))


func _hero() -> Vector2:
	var p: Variant = show.ev.host.player if show.ev.host else null
	return (p as Node2D).global_position if is_instance_valid(p) else Vector2.INF


## 화면 안에서 온전히 쓰러질 졸병.
func _grunts() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if show.ev is BattleEvent:
		for pair in SetPieceReact.targets(show.ev):
			if pair[1] >= 1.0 and view().has_point(pair[0].global_position):
				out.append(pair[0])
	return out


## 아직 안 쏜 불자리: 제 졸병(또는 화면 자리)을 따라가며, 그 자리가 쓰러지는 때에 꽂히게 쏘는 때를 맞춘다.
func _aim(v: Rect2) -> void:
	for n in nests:
		if n.set_down:
			continue
		var e := MetaRef.valid(n.foe) as Enemy
		if e and e.health and e.health.is_alive():
			n.at = e.global_position
		elif n.spot != Vector2.INF:
			n.at = v.position + n.spot * v.size
		var flight := remap(n.r, d.nest_size.x, d.nest_size.y, d.arrow_flight.x, d.arrow_flight.y)
		n.launch = maxf(sweep().land_u(n.at - v.position, v.size) - flight, d.bows.late[n.ship] + d.bows.push_time - warn())  # 배가 서기 전에는 쏘지 않는다
		n.land = maxf(sweep().land_u(n.at - v.position, v.size), n.launch + 0.16)
		bows.due[n.ship] = maxf(bows.due[n.ship], n.launch + d.bows.recoil.y)


func _track(u: float) -> void:
	if u == _seen_u or u == INF or u > 0.1:
		return
	_seen_u = u
	var v := view()
	_aim(v)
	for n in nests.duplicate():
		if n.set_down or u < n.launch:
			continue
		if not _free(n.at) or n.spot != Vector2.INF and _before(n) == null and nests.any(func(o: Nest) -> bool: return o.set_down):  # 빈 바닥의 외딴 불은 두지 않는다
			nests.erase(n)
			continue
		n.shot = [n.ship, bows.shots.size(), n.launch, n.at, d.shot_scale]
		bows.shots.append(n.shot)
		bows.bursts.append([n.at, n.land, n.r * d.burst])
		_set_down(n)
	for e in _grunts():  # 불화살이 안 닿은 데서 쓰러지는 졸병: 옆 불이 그 발밑으로 옮겨붙는다
		var at := e.global_position
		if nests.size() >= d.nests.y or sweep().land_u(at - v.position, v.size) > u + 0.04 or not _free(at) \
				or nests.any(func(o: Nest) -> bool: return o.set_down and o.land < u + 0.12 and o.at.distance_to(at) < d.catch_near):
			continue
		var n := _add(at, 0.0)
		n.launch = u
		n.land = u
		_set_down(n)


## 낮은 불이 기어올 앞선 불자리 (가장 가까운 것, 너무 멀면 null).
func _before(n: Nest) -> Nest:
	var from: Nest = null
	for o in nests:
		if o != n and o.set_down and o.land <= n.land and o.at.distance_to(n.at) < (from.at.distance_to(n.at) if from else d.creep_far):
			from = o
	return from


## 자리가 정해진 불자리에 불꽃을 놓는다: 가운데 하나, 둘레에 크고 작은 것, 앞선 불자리에서 기어오는 낮은 불, 바닥의 그을음.
func _set_down(n: Nest) -> void:
	n.set_down = true
	var from := _before(n)
	var core := _flame(n.at, n.land, n.r)
	core.pop = d.pop if n.shot else 0.35
	var around := 6 if n.r > (d.nest_size.x + d.nest_size.y) * 0.5 else 4
	for i in around:
		var off := Vector2((1.0 if i % 2 else -1.0) * _rng.randf_range(0.5, 1.4), _rng.randf_range(-0.62, 0.6)) * n.r
		_flame(n.at + off, n.land + 0.02 + off.length() * 0.0015, n.r * _rng.randf_range(d.side_size.x, d.side_size.y))
	for i in 3:
		var way := Vector2.from_angle(_rng.randf_range(-0.5, 0.5) + i * PI * 0.72) * Vector2(1.0, 0.55)
		_soot.append([n.at + way * n.r * 0.45, way * d.char_size.x * n.r * _rng.randf_range(0.75, 1.2), d.char_size.y * n.r * _rng.randf_range(0.7, 1.2), n.land, core])
	if from:
		var steps := mini(int(from.at.distance_to(n.at) / d.creep_step), 6)
		var side := (n.at - from.at).orthogonal().normalized()
		var bend := _rng.randf_range(-26.0, 26.0)
		for i in range(1, steps):
			var t := (i + _rng.randf_range(-0.25, 0.25)) / steps
			_flame(from.at.lerp(n.at, t) + side * (bend * sin(t * PI) + _rng.randf_range(-9.0, 9.0)), lerpf(maxf(from.land + 0.04, n.launch), n.land + 0.08, t), _rng.randf_range(d.creep_size.x, d.creep_size.y))
	_flames.sort_custom(func(p: Flame, q: Flame) -> bool: return p.at.y < q.at.y)


func _flame(at: Vector2, lit: float, r: float) -> Flame:
	var f := Flame.new()
	f.id = 1000 + _flames.size()  # 닿은 자리(AllyBows.hits)의 번호와 겹치지 않게
	f.at = at
	f.lit = lit
	f.r = r if _free(at) and not bows.covers(at + Vector2(r * 0.6, 0.0)) and not bows.covers(at - Vector2(r * 0.6, 0.0)) else 0.0  # 뱃전에 걸쳐 타지 않게
	if _solid.any(func(s: Rect2) -> bool: return s.intersects(Rect2(at.x - r, at.y - r * 2.6, r * 2.0, r * 2.6))):
		f.r = minf(f.r, d.by_prop)
	f.color = d.flame_colors[f.id % d.flame_colors.size()]
	f.phase = _rng.randf() * TAU * 5.0
	f.leave = lerpf(d.flame_leave.x, d.flame_leave.y, clampf(r / d.nest_size.y, 0.0, 1.0)) + _rng.randf_range(0.0, 0.1)
	_flames.append(f)
	return f


func paint(part: int) -> void:
	bows.follow(view())
	reds.look()
	if part != AllyShow.Part.FIRE:
		_track(show.u)
		_char()
		bows.ships()
		bows.ground()
		bows.smokes()
		bows.guns(true)
		bows.hits()
		_burn()
	if part != AllyShow.Part.HULL:
		bows.guns(false)
	if reds.tops(part):
		_shots()


## 불꽃마다 지금 크기: 붙으면 넘치게 솟았다 자리 잡고, 큰 타에 한 번 더 솟고, 작은 불부터 사그라든다.
func flame_now(f: Flame, u: float) -> float:
	var age := u - f.lit
	if age < 0.0 or u > f.leave + 0.1:
		return 0.0
	var up := smoothstep(0.0, d.catch_time, age) * (1.0 + f.pop * maxf(1.0 - absf(age - d.catch_time) / d.catch_time, 0.0))
	if u >= 0.0:
		up *= 1.0 + d.surge.x * clampf(f.r / d.nest_size.y, 0.25, 1.0) * maxf(1.0 - u / d.surge.y, 0.0)
	return up * (1.0 - smoothstep(f.leave - 0.25, f.leave + 0.1, u))


func _burn() -> void:
	var u: float = show.u
	_low.list.clear()
	_high.list.clear()
	if u == INF:
		return
	var bodies := leads()
	var step := clampf(u - _was_u, 0.0, 0.1) / 0.1
	_was_u = u
	reds.look()
	for f in _flames:
		var k := flame_now(f, u)
		if k * f.r <= 0.5:
			continue
		var by := near_lead(f.at, bodies, d.hero_clear, f.r * 2.0)
		var on_ship := u < d.bows.leave.x and bows.covers(f.at)  # 영웅이 달려 화면이 움직이면 우리 배에 닿은 불은 사그라든다
		f.low = move_toward(f.low, 0.0 if on_ship else (d.by_lead if by else 1.0), step)
		var red := reds.squat(f.id, f.at, f.r * 2.0)
		var under := by or reds.is_low(f.id)
		(_low if under else _high).list.append([f.at, f.r * (minf(k, 1.0) if under else k) * minf(f.low, red), f.color, f.phase])
	for n in nests:  # 화살촉에 붙은 불
		var p := _flown(n)
		if p > 0.0 and p < 1.0:
			(_low if reds.big else _high).list.append([_tip(n, p), d.tip_fire, d.flame_colors[0], n.land * 9.0])
	show.stamps += _low.list.size() + _high.list.size()


## 바닥: 꽂힌 자리에서 갈라져 나간 그을음 조각과, 타는 동안 거기 비친 불빛 (한 번에 그린다).
func _char() -> void:
	var u: float = show.u
	var fade_out := 1.0 - smoothstep(d.flame_leave.x, d.flame_leave.y, u)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for bit: Array in _soot:
		var fresh := clampf((u - bit[3]) / 0.12, 0.0, 1.0)
		if fresh <= 0.0 or fade_out <= 0.0:
			continue
		var heat := minf(flame_now(bit[4], u), 1.3) * (bit[4] as Flame).low
		for way: Array in [[1.0, Color(d.char_color, d.char_color.a * fade_out)], [1.35, Color(d.glow_color, d.glow_color.a * heat)]]:
			var along: Vector2 = bit[1] * fresh * way[0]
			var side: Vector2 = along.orthogonal().normalized() * bit[2] * way[0]
			for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				pts.append(bit[0] + along * q.x + side * q.y)
				uvs.append(q + Vector2(0.5, 0.5))
				cols.append(way[1])
	if pts.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), SetPieceBatch.quad_idx(0, pts.size() / 4), pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), d.char_tex.get_rid())
	show.stamps += 1


## 불화살이 난 몫 (0 = 쏨, 1 = 꽂힘, 안 쐈으면 -1).
func _flown(n: Nest) -> float:
	return -1.0 if n.shot.is_empty() else (show.u - n.launch) / (n.land - n.launch)


## 불화살 촉이 나는 몫 p에 있는 자리.
func _tip(n: Nest, p: float) -> Vector2:
	return AllyShowPlan.arc_point(bows.muzzle(n.shot, n.launch), n.at, p, d.arrow_arc)


func _shots() -> void:
	var a: AllyShowData = show.data
	for n in nests:
		var p := _flown(n)
		if p <= 0.0 or p >= 1.0:
			continue
		var dir := AllyShowPlan.arc_dir(bows.muzzle(n.shot, n.launch), n.at, p, d.arrow_arc)
		show._stamp(a.shot_region, _tip(n, p) - dir * d.arrow_size.x * 0.5, dir.angle(), d.arrow_size, a.shot_color, false)  # 촉이 닿게
