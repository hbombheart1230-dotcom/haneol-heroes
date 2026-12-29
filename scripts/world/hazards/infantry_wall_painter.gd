extends SetPiecePainter
## 신라 고구려 원군 (33 → 36, InfantryWallSceneData): 창 든 보병 세 무리가 차례로 뛰어들어 적 앞에 멈춰 딛고, 판정 획이 그 졸병에 닿는 때에 창을 내지른다.
## 걸음은 나간 거리를 따르고 디딘 발은 땅에 박혀 있다 (SetPieceGait). 멈춘 군사는 땅에 서서 화면이 움직여도 제자리.
## 몸 아래 층: 그림자·먼지·군사 (붉은 예고와 적을 가리지 않는다). 위 층: 창끝 붓 자국과 맞은 자리의 흙먼지.

const AHEAD := Vector2.UP  ## 달리는 쪽
const NEAR := 160.0  ## 화면 밖 이만큼에서 오는 졸병까지 봐 둔다 (px)
const MISS := 60.0  ## 창끝이 적에게서 이보다 멀면 내지르지 않는다 (px)

var d: InfantryWallSceneData
var men: Array[InfantryWallPlan.Man] = []
var foes: Dictionary = {}  ## 졸병 instance id → [자리(몸 가운데), 쓰러지는 때, 맡은 군사 번호 (-1 = 없음), 화면에 들어왔다]
var _crowd: SetPieceCrowd
var _gait: SetPieceGait
var _order: Array[int] = []
var _clock := INF  # 여기까지 달렸다 (u)
var _seen_u := INF
var _size := Vector2.ZERO
var _solid: Array[Rect2] = []  # 큰 소품 그림 칸 (월드)
var _shook := PackedByteArray()
var _shadows := SetPieceBatch.new()
var _dust := SetPieceBatch.new()
var _splash := SetPieceBatch.new()
var _lines := SetPieceBatch.new()
var _falls: Dictionary = {}  # 군사 번호 → 마지막에 센 디딤 번호
var _marks: Array[Vector4] = []  # 발 디딘 자리 (x, y, 닿은 때, 젖음 0·1)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as InfantryWallSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_gait = SetPieceGait.new(d.crowd.gait, d.crowd.size, d.crowd.foot)


func begin() -> void:
	super()
	foes.clear()
	_falls.clear()
	_marks.clear()
	_size = view().size
	_solid = props()
	men = InfantryWallPlan.men(d, pin(-1), _size)
	_order.assign(range(men.size()))
	_clock = -warn()
	_seen_u = INF
	_shook.resize(d.rests.size())
	_shook.fill(0)


func paint(part: int) -> void:
	var u: float = show.u
	if men.is_empty():
		begin()
	reds.look()
	_march(u)
	if part != AllyShow.Part.FIRE:
		_ground(u)
	if reds.tops(part):
		_blows(u)


## u까지 달린다: 졸병을 나눠 맡고, 군사마다 멈출 자리로.
func _march(u: float) -> void:
	if u == _seen_u:  # 두 층이 같은 프레임에 두 번 부른다
		return
	_seen_u = u
	_share(u)
	var v := view()
	var s := sweep().strokes[0]
	for m in men:
		if u < m.hit - d.back or not m.out:
			m.hit = foes[m.foe][1] if m.foe else s.land_u(m.aim - v.position, v.size) + 0.05 * (m.own - 0.5)
	var hero := _hero()
	while _clock < u - 0.0001:
		var dt := minf(InfantryWallPlan.DT, u - _clock)
		_clock += dt
		for m in men:
			if _clock >= InfantryWallPlan.off_u(d, m):
				m.off = true
			if m.off:
				InfantryWallPlan.run(d, m, m.at + AHEAD * 400.0, _clock, dt, hero)
				if m.left == INF and InfantryWallPlan.crowds(d, m.at, hero, 0.8):  # 나가는 길에 영웅을 스치면 바로 옅어진다
					m.left = _clock
				continue
			if m.stood:
				_give_way(m, hero)
				continue
			var goal := InfantryWallPlan.beside(d, InfantryWallPlan.stand(d, m), hero, _solid)
			if not m.out:
				m.at = InfantryWallPlan.gate(d, m, goal, v)
				if _clock < InfantryWallPlan.leaves(d, m, m.at.y - goal.y):
					continue
				m.out = true
			m.stood = InfantryWallPlan.run(d, m, goal, _clock, dt, hero)
			if m.stood and m.kind != 2 and absf(m.at.x - InfantryWallPlan.stand(d, m).x) >= MISS:  # 영웅을 비키느라 옆으로 밀렸다: 받치기만
				m.waits = true
			if m.kind != 2 and not m.waits and _clock >= m.hit - 0.03 and not m.stood:
				m.stood = m.at.distance_to(InfantryWallPlan.stand(d, m)) < MISS
				if not m.stood:  # 못 닿았다: 헛창질 대신 마저 달려가 받친다
					m.waits = true
			if m.stood:
				_give_way(m, hero)
				if not m.off and PropOccluders.side_step(m.at, _solid) != 0.0:  # 영웅을 비키다 소품 꼭대기에 섰다: 서지 않고 그대로 나간다
					m.off = true
					m.left = _clock
					m.waits = true
		InfantryWallPlan.ease_apart(d, men, dt)
	for g in _shook.size():
		if _shook[g] == 0 and u >= men[g * men.size() / _shook.size()].hit:
			_shook[g] = 1
			if Feedback.instance and d.shake > 0.0:
				Feedback.instance.add_trauma(d.shake, Vector2.UP)


## 영웅이 다가와 겹쳐 보이게 되면 서 있지 않고 먼저 비킨다 (달려 나가며 곧 옅어진다).
func _give_way(m: InfantryWallPlan.Man, hero: Vector2) -> void:
	if InfantryWallPlan.crowds(d, m.at, hero, 0.8):
		m.off = true
		m.left = _clock
		m.waits = m.waits or _clock < m.hit


## 졸병마다 쓰러지는 때를 재고 군사에게 나눈다. 뛰는 동안 졸병이 움직이면 따라 겨누고, 멈춰 디딘 뒤에는 그대로.
## 영웅이 먼저 쓰러뜨렸거나 화면 밖으로 나간 졸병은 잊는다. 화면 밖에서 다가오는 졸병은 자리만 봐 둔다: 들어오자마자 쓰러져도 흙먼지는 난다.
func _share(u: float) -> void:
	if not show.ev is BattleEvent:
		return
	var v := view()
	var fresh := false
	var here := {}
	for pair in SetPieceReact.targets(show.ev):
		var en := MetaRef.valid(pair[0]) as Enemy
		var p := en.global_position - v.position
		var inside := Rect2(Vector2.ZERO, v.size).has_point(p)
		if pair[1] < 1.0 or not Rect2(Vector2.ZERO, v.size).grow(NEAR).has_point(p) or (u >= 0.0 and not inside):
			continue
		var id := en.get_instance_id()
		here[id] = true
		var one: Array = foes.get(id, [])
		if one.is_empty():
			if u >= 0.0:  # 큰 타 뒤에 들어온 졸병은 안 쓰러진다
				continue
			one = [Vector2.ZERO, INF, -1, false]
			foes[id] = one
		elif inside and u > one[1]:
			continue
		one[0] = en.global_position - Vector2(0.0, d.target_high)
		one[1] = maxf(sweep().land_u(p, v.size), u if inside else u + 0.001)
		if inside and not one[3]:
			one[3] = true
			fresh = true
	for id: int in foes.keys():
		if not here.has(id) and u < foes[id][1] - 0.03:
			_drop(id)
	if fresh:
		_deal(u)
	for m in men:
		if m.foe and not m.stood:
			m.aim = (foes[m.foe][0] as Vector2) + m.lean


func _drop(id: int) -> void:
	foes.erase(id)
	for m in men:
		if m.foe == id:
			m.foe = 0
			m.waits = true


## 새 졸병이 보였다: 뛰는 군사는 제 적을 지키고, 아직 안 뛰어든 군사에게 남은 졸병을 아래부터 다시 나눈다. 못 닿을 졸병은 흙먼지에 맡긴다.
func _deal(u: float) -> void:
	var taken := PackedVector2Array()
	var idle: Array[InfantryWallPlan.Man] = []
	var ids: Array = foes.keys().filter(func(id: int) -> bool: return foes[id][3])
	for m in men:
		if m.out:
			ids.erase(m.foe)
			taken.append(InfantryWallPlan.beside(d, InfantryWallPlan.stand(d, m), _hero(), _solid))
		elif m.kind != 2:
			m.foe = 0
			idle.append(m)
	for id: int in ids:
		foes[id][2] = -1
	ids.sort_custom(func(a: int, b: int) -> bool: return foes[a][0].y > foes[b][0].y)
	var who := InfantryWallPlan.share(d, idle, ids.size())
	var line := PackedFloat32Array()  # 무리마다 가장 아래 적
	line.resize(d.rests.size())
	line.fill(-INF)
	for i in idle.size():
		var m := idle[i]
		if who[i] < 0:
			continue
		var one: Array = foes[ids[who[i]]]
		InfantryWallPlan.place(d, m, one[0], taken, _hero(), _solid)
		if not InfantryWallPlan.in_time(d, m, one[1], u, view()):
			continue
		m.foe = ids[who[i]]
		m.waits = false
		m.lean = m.aim - one[0]
		one[2] = men.find(m)
		taken.append(InfantryWallPlan.beside(d, InfantryWallPlan.stand(d, m), _hero(), _solid))
		line[m.group] = maxf(line[m.group], one[0].y)
	var low := -INF
	for one: Array in foes.values():
		low = maxf(low, one[0].y)
	for m in men:
		if m.out or m.foe:
			continue
		m.waits = true
		InfantryWallPlan.back_up(d, m, line[m.group] if line[m.group] > -INF else low, taken, view(), _hero(), _solid)
		taken.append(InfantryWallPlan.beside(d, InfantryWallPlan.stand(d, m), _hero(), _solid))


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()


## 지금 바닥 그림의 경로 (물 자리 찾기).
func _floor() -> String:
	var arena := show.ev.host.get_parent() as Arena if show.ev.host else null
	return arena.map.texture.resource_path if arena and arena.map and arena.map.texture else ""


func _ground(u: float) -> void:
	var ground := _floor()
	var v := view().grow_individual(180.0, 40.0, 180.0, 380.0)
	_crowd.open()
	_shadows.open()
	_order.sort_custom(func(a: int, b: int) -> bool: return men[a].at.y < men[b].at.y)
	for i in _order:
		var m := men[i]
		var see := InfantryWallPlan.seen(d, m, u) * (0.45 if reds.big else 1.0)
		if not m.out or see <= 0.0:
			continue
		var runs := m.off or not m.stood
		if runs:
			_gait.at(turns_of(i, m.at, AHEAD, _gait.g.stride * m.size, m.own), m.kind, AHEAD)
		if not v.has_point(m.at):
			continue
		var dim := 1.0 - d.shade * m.own
		var col := Color(dim, dim, dim, see)
		if runs:
			_runner(i, m, u, ground, col)
		else:
			_stand(i, m, u, ground, col)
	_shadows.flush(show._cv, d.shadow)
	_paint_marks(u, false)
	show.stamps += _crowd.flush(show._cv)
	_paint_marks(u, true)


func _runner(i: int, m: InfantryWallPlan.Man, u: float, ground: String, col: Color) -> void:
	var sc := m.size
	var under := _gait.under * sc
	var hold := hold_foot(i, _gait.steps, m.at + under) if _gait.grounded else loosen_foot(i, _gait.part)
	under += hold
	var wet := InfantryWallPlan.wet(d, ground, m.at + under)
	_step(i, m.at + under, u, wet)
	if not wet:
		var near := 1.0 - 0.2 * _gait.lift
		_shadows.quad(m.at + under, d.shadow_size * sc * near, 0.0, Color(d.shadow_color, d.shadow_color.a * near * col.a))
	var part := _dip(wet, sc)
	_body(m.kind * d.crowd.cells.x + _gait.cell, m.at + _gait.bob * sc, sc, false, col, part, _gait.low(_gait.slip * sc + hold - Vector2(0.0, d.shadow_gap * _gait.lift * sc), part.size.y), wet)


## 멈춰 선 군사: 딛는 순간 발밑 먼지, 자세가 바뀔 때도 발은 그 자리.
func _stand(i: int, m: InfantryWallPlan.Man, u: float, ground: String, col: Color) -> void:
	var wet := InfantryWallPlan.wet(d, ground, m.at)
	var pose := InfantryWallPlan.pose(d, m, u)
	if _falls.get(i, -1) != 1000 + pose:
		if pose == InfantryWallPlan.Pose.THRUST or _falls.get(i, -1) < 1000:
			_marks.append(Vector4(m.at.x, m.at.y, u, 1.0 if wet else 0.0))
		_falls[i] = 1000 + pose
	if not wet:
		_shadows.quad(m.at, d.stand_shadow * m.size, 0.0, Color(d.shadow_color, d.shadow_color.a * col.a))
	var cell := maxi(pose, InfantryWallPlan.Pose.BACK) if m.kind != 2 else pose  # 창 든 군사는 겨눔과 당김이 한 그림
	_body(d.fight_first + m.kind * 4 + cell, m.at, m.size, m.flip, col, _dip(wet, m.size), Vector2.ZERO, wet, 1.0 - d.crouch * InfantryWallPlan.coil(d, m, u))


## 물에서는 발목까지 잠긴다: 그림의 발 아래쪽을 자른다.
func _dip(wet: bool, sc: float) -> Rect2:
	return Rect2(0, 0, 1, d.crowd.foot.y - d.wade / (d.crowd.size.y * sc) if wet else 1.0)


func _body(cell: int, at: Vector2, sc: float, flip: bool, col: Color, part: Rect2, low: Vector2, wet: bool, tall: float = 1.0) -> void:
	var cs := d.crowd.size * sc
	var box := Rect2(-d.crowd.foot * cs, cs * Vector2(1.0, part.size.y))
	_crowd.quad(cell, Transform2D(0.0, Vector2(-1.0 if flip else 1.0, tall), 0.0, at + Vector2(0.0, d.wade if wet else 0.0)), box, col, part, low)


## 창끝이 지나간 붓 자국과 맞은 자리에서 앞으로 튀는 흙먼지 (맡은 군사가 없는 졸병은 흙먼지만).
func _blows(u: float) -> void:
	_lines.open()
	_dust.open()
	var n := 0
	for one: Array in foes.values():
		n += 1
		var by: InfantryWallPlan.Man = men[one[2]] if one[2] >= 0 else null
		_blow(one[0], u - one[1], n, 1.0, tilt(one[2]), by != null and by.stood and not by.waits)
	for i in men.size():
		var m := men[i]
		if m.stood and m.kind != 2 and m.foe == 0 and not m.waits:
			_blow(m.aim, u - m.hit, i, 0.55, tilt(i))
	_dust.flush(show._cv, d.dust_tex)
	_lines.flush(show._cv, d.streak_tex)  # 획은 먼지 위에


## 창이 나간 쪽 (라디안): 군사의 발에서 창끝으로. 맡은 군사가 없으면 똑바로 위.
func tilt(i: int) -> float:
	return InfantryWallPlan.tip(d, men[i]).angle() if i >= 0 else -PI * 0.5


func _blow(at: Vector2, age: float, n: int, much: float, ang: float, spear: bool = true) -> void:
	if age < -0.03:
		return
	var way := Vector2.from_angle(ang)
	var own := fposmod(n * 0.618034, 1.0)
	var t := (age + 0.03) / d.streak.z
	if spear and t < 1.0:
		var far := d.streak.x * (0.72 + 0.56 * own) * (0.7 + 0.3 * much) * (0.8 + 0.2 * sqrt(t))
		var wide := d.streak.y * (1.0 - 0.5 * t)
		var a := (1.0 - t * t) * much
		_stroke(at, way, far * 1.06, wide * 1.7, a, 0.3, (own - 0.5) * 0.1, d.streak_edge)
		_stroke(at, way, far, wide, a, 0.3, (own - 0.5) * 0.1, d.streak_color)
	t = age / d.fleck.z
	if t >= 0.0 and t < 1.0:  # 짧은 흰 튐: 맞은 자리에서 앞쪽으로 흩어진다
		for k in 4:
			var out := way.rotated((k - 1.5) * 0.62 + 0.5 * (own - 0.5))
			var long := d.fleck.x * (0.6 + 0.4 * fposmod(own + k * 0.37, 1.0))
			_stroke(at + out * long * (0.35 + 0.9 * sqrt(t)), out, long * (1.0 - 0.5 * t), d.fleck.y, (1.0 - t * t) * much, 0.45, 0.0, d.streak_color)
	t = age / d.hit_dust.y
	if t >= 0.0 and t < 1.0:
		for k in 3:
			var a := ang + (k - 1) * 0.6 + 0.2 * sin(n * 2.4 + k)
			var size := Vector2(1.0, 0.42) * d.hit_dust.x * much * (0.45 + 0.55 * sqrt(t)) * (1.0 - 0.18 * ((n + k) % 3))
			_dust.quad(at + Vector2.from_angle(a) * size.x * 0.45, size, a, Color(d.dust_tint, (1.0 - t * t) * 0.9 * much))


## 가는 붓 획 하나: 닿은 자리 at(길이의 peak 몫)에서 가장 굵고 진하며, 양끝은 가늘고 옅게 마른다. bend = 살짝 휜 몫.
func _stroke(at: Vector2, way: Vector2, far: float, wide: float, a: float, peak: float, bend: float, tint: Color) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var f := k / 6.0
		pts.append(at + way * far * (f - peak) + way.orthogonal() * far * bend * (f - peak) * (f - peak))
	_lines.brush(pts, wide, a, peak, tint)


## 발이 새로 닿았으면 그 자리를 적어 둔다 (땅의 먼지는 두 디딤에 한 번).
func _step(i: int, at: Vector2, u: float, wet: bool) -> void:
	if not _gait.grounded:
		return
	var n := _gait.steps
	if _falls.get(i, n) != n and (wet or _gait.cell < d.crowd.cells.x / 2):
		_marks.append(Vector4(at.x, at.y, u, 1.0 if wet else 0.0))
	_falls[i] = n


## 발자국마다: 땅이면 뒤(아래)로 끌리는 마른 붓 먼지 (몸 아래), 물이면 솟는 물보라 (몸 위).
func _paint_marks(u: float, wet: bool) -> void:
	var b := _splash if wet else _dust
	var life := d.splash_life if wet else d.dust_life
	b.open()
	for k in range(_marks.size() - 1, -1, -1):
		var m := _marks[k]
		var ph := (u - m.z) / life
		if ph >= 1.0 and u - m.z > maxf(d.splash_life, d.dust_life):
			_marks.remove_at(k)
			continue
		if ph >= 1.0 or ph < 0.0 or (m.w > 0.5) != wet:
			continue
		var fade := 1.0 - ph * ph
		if wet:
			var sz := d.splash_size * (0.65 + 0.45 * sqrt(ph))
			b.quad(Vector2(m.x, m.y - sz * 0.22), Vector2(sz, sz), 0.0, Color(d.splash_tint, d.splash_tint.a * fade), int(m.x) % 2 == 0)
			continue
		var side := 1.0 if int(m.x) % 2 else -1.0  # 자리에서 정해 두어 틀마다 바뀌지 않게
		var size := d.dust_size * (0.55 + 0.6 * sqrt(ph))
		var ang := PI * 0.5 - side * (0.75 + 0.25 * fposmod(m.x * 0.37, 1.0))  # 뒤로(아래로) 비스듬히 튄다
		b.quad(Vector2(m.x, m.y) + Vector2.from_angle(ang) * size.x * 0.4, size, ang, Color(d.dust_tint, d.dust_tint.a * fade))
	b.flush(show._cv, d.splash_tex if wet else d.dust_tex)
