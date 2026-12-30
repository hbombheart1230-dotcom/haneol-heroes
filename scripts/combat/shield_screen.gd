class_name ShieldScreen
extends RefCounted
## 활병 앞을 막는 방패 벽 (12-30 사용자 "방패줄이 저기 서서 뭐해? 뒤에 원거리를 막아줘야지"): 벽(ShieldBand) 하나가 쏘는 줄(FormationBrain) 하나를 맡는다.
## 맡은 동안 줄은 벽 뒤에 두 줄로 모이고, 벽은 영웅에게서 screen_dist까지만 나아가 활병을 두고 가지 않는다. 줄의 가운데는 벽을 따라간다.
## 쏘는 박자·예고·수·피해는 그대로. 벽이 다 무너지면 활병이 움찔하고 (ShieldBand.scatter) 제 모양으로 돌아간다. 난수 없음.


const RUN := &"shield_split"  # 갈라져 달아나는 활병: [쪽, 끝 시각]


## 이 줄을 맡을 수 있나: 쏘는 줄·호, 영웅을 둘러싼 원 (원은 벽 쪽 활병만 뒤로).
static func fits(d: FormationData) -> bool:
	if ShieldMarch.DATA.screen_dist <= 0.0 or d == null or d.member == null:
		return false
	var a := d.member.behaviour.attack if d.member.behaviour and d.member.behaviour.attack else d.member.attack
	return a != null and a.kind == EnemyAttackData.Kind.SHOOT


## 벽이 멈추는 거리: 뒤의 활병이 제 원래 거리에 서게.
static func stop(d: FormationData) -> float:
	return ShieldMarch.DATA.screen_ring if d.shape == FormationData.Shape.RING else ShieldMarch.DATA.screen_dist


## 벽 뒤로 갈 사람 수 (n = 방패 수).
static func planned(d: FormationData, n: int) -> int:
	return mini(ceili(d.count * ShieldMarch.DATA.ring_share) if d.shape == FormationData.Shape.RING else d.count, n * 2)


## 원의 이 자리(가운데에서 본 쪽)가 벽 쪽인가. 원이 아니면 늘 참.
static func on_side(d: FormationData, off: Vector2, front: Vector2) -> bool:
	return d.shape != FormationData.Shape.RING or off.normalized().dot(-front) > ShieldMarch.DATA.ring_side


## 이 줄을 맡은 벽 (없으면 null).
static func of_line(f: FormationBrain) -> ShieldBand:
	if ShieldBand.of.is_empty():
		return null
	for b: ShieldBand in ShieldBand.of.values():
		if b.host == f and b.wall and not b.shields.is_empty():
			return b
	return null


## 벽의 한 틱: 맡은 줄이 끝났으면 놓고, 없으면 찾고, 늦게 나온 활병을 뒤에 세운다 (look_gap초에 한 번).
static func tick(b: ShieldBand, hero: Vector2, now: float) -> void:
	if b.host and b.broken * 2 >= b.most:  # 반이 무너졌다: 뒤가 갈라져 달아난다
		split(b, hero, now)
	if now < b.host_at:
		return
	b.host_at = now + ShieldMarch.DATA.look_gap
	if b.host and b.host.is_over():
		b.host = null
	if b.host == null:
		b.host = _find(b)
		if b.host == null:
			return
		b.most = b.shields.size()
		b.broken = 0
		_take_side(b, hero, now)
	for o in b.men.duplicate():  # 활병 자리: 졸병은 제 싸움으로
		if is_instance_valid(o) and o.formation != b.host:
			b.leave(o)
	var most := planned(b.host.data, maxi(b.width, 2))
	var more := false
	for m: Enemy in b.host.alive():
		if b.men.size() >= most:
			break  # 다 못 숨으면 나머지는 양옆 제자리
		if on_side(b.host.data, b.host.slot_point(m.formation_slot) - b.host.anchor, b.front) and not ShieldBand.bound(m) and not m.is_stunned() and not TroopFlinch.flinching(m):
			b.men.append(m)
			b.add(m)
			more = true
	if more:
		line_up(b)
		ShieldWall._stack(b)


## 뒤 사람을 왼쪽부터 세워 자리를 준다: 서로 엇갈려 지나가다 몸에 걸려 굳지 않게 (자리도 왼쪽부터라 다시 불러도 바뀌지 않는다).
static func line_up(b: ShieldBand) -> void:
	var side := b.front.orthogonal()
	b.men.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.global_position.dot(side) < y.global_position.dot(side))


## 아직 벽이 없는 줄 가운데 가장 가까운 것.
static func _find(b: ShieldBand) -> FormationBrain:
	var sp := b.shields[0].get_parent() as EnemySpawner
	var best: FormationBrain = null
	for f: FormationBrain in (sp.formations if sp else []):
		if not f.is_over() and fits(f.data) and EnemyAttack.now_sec() >= f.wall_rest and of_line(f) == null \
				and (best == null or f.anchor.distance_squared_to(b.at) < best.anchor.distance_squared_to(b.at)):
			best = f
	return best


## 줄이 영웅 건너편이면 벽이 그쪽으로 돌아가 선다 (방패는 영웅을 둘러 온다).
static func _take_side(b: ShieldBand, hero: Vector2, now: float) -> void:
	var side := 1.0 if b.host.anchor.y <= hero.y else -1.0
	if side * b.front.y > 0.0 or b.host.data.shape == FormationData.Shape.RING:
		return
	var d: ShieldMarchData = ShieldMarch.DATA
	b.front = Vector2(0.0, side)
	var beside := d.screen_dist * d.wall_beside  # 줄이 멀리 있어도 벽은 영웅 가까이 선다 (화면 밖에 서서 풀리지 않게). 활병이 그 뒤로 온다
	b.at = hero + Vector2(clampf(b.host.anchor.x - hero.x, -beside, beside), -side * d.screen_dist)
	var sp := b.shields[0].get_parent() as EnemySpawner
	if sp:
		b.at = sp.bounded(b.at)
	b.trip = true
	ShieldWall.cell(b)
	ShieldMarch._to(b, ShieldMarch.Phase.GATHER, now)


## 벽 뒤 두 줄의 깊이: 영웅이 이 안에 있으면 활병 사이다.
static func depth() -> float:
	return ShieldMarch.DATA.wall_back * 2.0 + ShieldMarch.DATA.wall_row


## 벽 뒤 i번째 자리: 벽 너비 안에 두 줄 (왼쪽부터 앞뒤로 채운다), 반 칸씩 엇갈려 방패 사이로 보인다. n = 방패 수, count = 뒤에 설 사람 수.
static func spot(at: Vector2, front: Vector2, gap: float, n: int, count: int, i: int) -> Vector2:
	var d: ShieldMarchData = ShieldMarch.DATA
	var rows := maxi(ceili(float(count) / n), 1)
	var cols := ceili(float(count) / rows)
	@warning_ignore("integer_division")
	var col := i / rows
	return at - front * (d.wall_back + d.wall_row * (i % rows)) \
		+ front.orthogonal() * (col - (cols - 1) * 0.5 + (-d.row_shift if i % 2 == 0 else d.row_shift) * float(rows > 1)) * gap


## 벽이 뚫렸다: 활병이 움찔하고 겨눔을 놓친 채 양옆·뒤로 갈라져 달아났다가 제 모양으로 돌아간다. 그동안과 한동안은 다시 숨지 않는다.
static func split(b: ShieldBand, hero: Vector2, now: float) -> void:
	var d: ShieldMarchData = ShieldMarch.DATA
	var f := b.host
	b.host = null
	f.wall_rest = now + d.broken_rest
	var side := b.front.orthogonal()
	var run: Array[Enemy] = []
	for o in b.men.duplicate():
		if is_instance_valid(o) and o.formation == f and not o.health.is_dead():
			run.append(o)
		b.leave(o)
	run.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.global_position.dot(side) < y.global_position.dot(side))
	for i in run.size():
		var o := run[i]
		var out := (-1.0 if i * 2 < run.size() else 1.0) * lerpf(1.0, d.split_inner, 1.0 - absf(i * 2.0 / maxf(run.size() - 1, 1) - 1.0))
		o.set_meta(RUN, [(side * out - b.front * d.split_back).normalized(), now + d.split_time])
		if o.attack:
			o.attack.cancel()
			o.attack.hold(d.split_time)
		if not o.is_stunned():
			TroopFlinch.flinch(o, hero, now, TroopFlinch.data())
	f.break_aim()


## 갈라져 달아나는 걸음 (아니면 INF).
static func run_of(e: Enemy, now: float) -> Vector2:
	if not e.has_meta(RUN):
		return Vector2.INF
	var r: Array = e.get_meta(RUN)
	if now >= float(r[1]):
		e.remove_meta(RUN)
		return Vector2.INF
	return (r[0] as Vector2) * e.move_speed * e.speed_scale() * ShieldMarch.DATA.split_speed


## 대형 가운데 (FormationMove): 맡은 벽의 바로 뒤. INF면 제 걸음대로.
static func anchor(f: FormationBrain) -> Vector2:
	var b := of_line(f)
	return b.at - b.front * ShieldMarch.DATA.wall_back if b and f.data.shape != FormationData.Shape.RING else Vector2.INF


## 새로 나올 줄이 설 벽 뒤 [가운데, 앞쪽, 사이, 칸 수]: 줄이 없는 벽, 아니면 방금 나온 방패들 (아직 벽이 되기 전). 없으면 빈 배열.
static func behind(sp: EnemySpawner, f: FormationData) -> Array:
	if not fits(f):
		return []
	for b: ShieldBand in ShieldBand.of.values():
		if b.wall and not b.shields.is_empty() and b.shields[0].get_parent() == sp and (b.host == null or b.host.is_over()):
			return [b.at, b.front, b.gap, maxi(b.width, 2), planned(f, maxi(b.width, 2))]
	var row := ShieldRow.waiting(sp)
	return row if row.is_empty() else row + [planned(f, row[3])]


## 영웅이 from에서 친 평타가 앞의 방패에 막혀 이 활병에게 안 닿나 (무너진 칸은 열려 있다. 기술은 묻지 않는다).
static func covers(e: Enemy, from: Vector2) -> bool:
	var b := of_line(e.formation) if e.formation else null  # 무리가 아니라 줄로 묻는다 (띄워진 동안은 무리에서 잠깐 빠진다)
	if b == null:
		return false
	var near := (from - b.at).dot(b.front)
	var deep := (e.global_position - b.at).dot(b.front)
	if near <= 0.0 or deep >= 0.0:
		return false
	var at := from.lerp(e.global_position, near / (near - deep))
	return b.shields.any(func(s: Enemy) -> bool:
		return is_instance_valid(s) and absf((s.global_position - b.at).dot(b.front)) <= b.gap and absf((s.global_position - at).dot(b.front.orthogonal())) <= b.gap * ShieldMarch.DATA.cover_part)


## 활 앞의 벽으로 서 있는 방패병인가.
static func fronts(e: Enemy) -> bool:
	var b := ShieldBand.band_of(e)
	return b != null and b.wall and b.host != null and b.shields.has(e)


## 뒤 활병의 살은 제 앞의 방패를 맞히지 않는다 (FriendlyFire).
static func mates(a: Enemy, o: Enemy) -> bool:
	var b := ShieldBand.band_of(a) if a else null
	return b != null and b.host != null and b.shields.has(o)
