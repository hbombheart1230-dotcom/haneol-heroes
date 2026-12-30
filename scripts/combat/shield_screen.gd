class_name ShieldScreen
extends RefCounted
## 활병 앞을 막는 방패 벽 (12-30 사용자 "방패줄이 저기 서서 뭐해? 뒤에 원거리를 막아줘야지"): 벽(ShieldBand) 하나가 쏘는 줄(FormationBrain) 하나를 맡는다.
## 맡은 동안 줄은 벽 뒤에 두 줄로 모이고, 벽은 영웅에게서 screen_dist까지만 나아가 활병을 두고 가지 않는다. 줄의 가운데는 벽을 따라간다.
## 쏘는 박자·예고·수·피해는 그대로. 벽이 다 무너지면 활병이 움찔하고 (ShieldBand.scatter) 제 모양으로 돌아간다. 난수 없음.


## 이 줄을 맡을 수 있나: 쏘는 줄·호 (영웅을 둘러싼 원은 아직 아님).
static func fits(d: FormationData) -> bool:
	if ShieldMarch.DATA.screen_dist <= 0.0 or d == null or d.member == null or d.shape == FormationData.Shape.RING:
		return false
	var a := d.member.behaviour.attack if d.member.behaviour and d.member.behaviour.attack else d.member.attack
	return a != null and a.kind == EnemyAttackData.Kind.SHOOT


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
	if now < b.host_at:
		return
	b.host_at = now + ShieldMarch.DATA.look_gap
	if b.host and b.host.is_over():
		b.host = null
	if b.host == null:
		b.host = _find(b)
		if b.host == null:
			return
		_take_side(b, hero, now)
	for o in b.men.duplicate():  # 활병 자리: 졸병은 제 싸움으로
		if is_instance_valid(o) and o.formation != b.host:
			b.leave(o)
	var most := maxi(b.width, 2) * 2
	var more := false
	for m: Enemy in b.host.alive():
		if b.men.size() >= most:
			break  # 다 못 숨으면 나머지는 양옆 제자리
		if not ShieldBand.bound(m) and not m.is_stunned() and not TroopFlinch.flinching(m):
			b.men.append(m)
			b.add(m)
			more = true
	if more:
		ShieldWall._stack(b)


## 아직 벽이 없는 줄 가운데 가장 가까운 것.
static func _find(b: ShieldBand) -> FormationBrain:
	var sp := b.shields[0].get_parent() as EnemySpawner
	var best: FormationBrain = null
	for f: FormationBrain in (sp.formations if sp else []):
		if not f.is_over() and fits(f.data) and of_line(f) == null \
				and (best == null or f.anchor.distance_squared_to(b.at) < best.anchor.distance_squared_to(b.at)):
			best = f
	return best


## 줄이 영웅 건너편이면 벽이 그쪽으로 돌아가 선다 (방패는 영웅을 둘러 온다).
static func _take_side(b: ShieldBand, hero: Vector2, now: float) -> void:
	var side := 1.0 if b.host.anchor.y <= hero.y else -1.0
	if side * b.front.y > 0.0:
		return
	var d: ShieldMarchData = ShieldMarch.DATA
	b.front = Vector2(0.0, side)
	b.at = Vector2(b.host.anchor.x, hero.y - side * maxf(absf(b.host.anchor.y - hero.y) - d.wall_back, d.screen_dist))
	var sp := b.shields[0].get_parent() as EnemySpawner
	if sp:
		b.at = sp.bounded(b.at)
	b.trip = true
	ShieldWall.cell(b)
	ShieldMarch._to(b, ShieldMarch.Phase.GATHER, now)


## 벽 뒤 i번째 자리: 벽 너비만큼 두 줄, 반 칸씩 엇갈려 방패 사이로 보인다. n = 한 줄의 칸 수.
static func spot(at: Vector2, front: Vector2, gap: float, n: int, i: int) -> Vector2:
	var d: ShieldMarchData = ShieldMarch.DATA
	@warning_ignore("integer_division")
	var row := i / n
	return at - front * (d.wall_back + d.wall_row * row) + front.orthogonal() * ((i % n - (n - 1) * 0.5 + (0.25 if row % 2 == 0 else -0.25)) * gap)


## 대형 가운데 (FormationMove): 맡은 벽의 바로 뒤. INF면 제 걸음대로.
static func anchor(f: FormationBrain) -> Vector2:
	var b := of_line(f)
	return b.at - b.front * ShieldMarch.DATA.wall_back if b else Vector2.INF


## 새로 나올 줄이 설 벽 뒤 [가운데, 앞쪽, 사이, 칸 수]: 줄이 없는 벽, 아니면 방금 나온 방패들 (아직 벽이 되기 전). 없으면 빈 배열.
static func behind(sp: EnemySpawner, f: FormationData) -> Array:
	if not fits(f):
		return []
	for b: ShieldBand in ShieldBand.of.values():
		if b.wall and not b.shields.is_empty() and b.shields[0].get_parent() == sp and (b.host == null or b.host.is_over()):
			return [b.at, b.front, b.gap, maxi(b.width, 2)]
	return ShieldRow.waiting(sp)


## 영웅이 from에서 친 평타가 앞의 방패에 막혀 이 활병에게 안 닿나 (무너진 칸은 열려 있다. 기술은 묻지 않는다).
static func covers(e: Enemy, from: Vector2) -> bool:
	var b := ShieldBand.band_of(e)
	if b == null or not b.wall or b.host == null or not b.men.has(e):
		return false
	var near := (from - b.at).dot(b.front)
	var deep := (e.global_position - b.at).dot(b.front)
	if near <= 0.0 or deep >= 0.0:
		return false
	var at := from.lerp(e.global_position, near / (near - deep))
	return b.shields.any(func(s: Enemy) -> bool:
		return is_instance_valid(s) and absf((s.global_position - b.at).dot(b.front)) <= b.gap and absf((s.global_position - at).dot(b.front.orthogonal())) <= b.gap * 0.55)


## 뒤 활병의 살은 제 앞의 방패를 맞히지 않는다 (FriendlyFire).
static func mates(a: Enemy, o: Enemy) -> bool:
	var b := ShieldBand.band_of(a) if a else null
	return b != null and b.host != null and b.shields.has(o)
