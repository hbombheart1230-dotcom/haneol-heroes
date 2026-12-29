class_name BossEscortWalk
extends RefCounted
## 대장과 호위가 짝으로 보이게 (33, BossEscort): 빈틈을 기다리는 호위가 대장 곁으로 걸어와 나란히 서고,
## 호위가 칠 때 대장이 그 줄에서 옆으로 비켜 자리를 내준 뒤 거기 서서 본다. 그 순간 둘의 머리 위에 같은 표식 (HeadMark PAIR).
## 치는 때·예고·피해·쉬는 시간은 BossEscort 그대로. 수치는 BossEscortData "짝으로 보이기".

const BESIDE := &"boss_escort_beside"  ## 호위에: [대장 WeakRef, 어느 쪽 (±1), 이때까지]
const YIELD := &"boss_escort_yield"  ## 대장에: [이때까지, 비켜서는 쪽, 떠난 자리]. 회복이 끝나는 대로 걸어 비키고 거기 선다


## 호위가 기다리는 동안 매 틱 (BossEscort._ready): 대장 곁의 어느 쪽에 설지 한 번 정하고 지킨다 (좌우로 오가지 않게).
static func call_over(e: Enemy, boss: Enemy, now: float) -> void:
	var m: Array = e.get_meta(BESIDE, [])
	if m.is_empty() or now > float(m[2]) + 0.5:
		var p := MetaRef.valid(e.target) as Node2D
		if p == null:
			return
		var side := (p.global_position - boss.global_position).cross(e.global_position - boss.global_position)
		m = [weakref(boss), 1.0 if side >= 0.0 else -1.0, now]
	m[2] = now + 0.1
	e.set_meta(BESIDE, m)


## 순수: 대장 곁에 나란히 설 자리 (영웅을 보고 한쪽 옆).
static func spot(boss_at: Vector2, hero: Vector2, side: float, gap: float) -> Vector2:
	var u := (hero - boss_at).normalized()
	return boss_at + (u.orthogonal() * -side if u != Vector2.ZERO else Vector2(side, 0.0)) * gap


## 걸어오는 호위·비켜선 대장의 이번 속도, 아니면 Vector2.INF (EnemySteer.chase).
static func velocity_of(e: Enemy) -> Vector2:
	if e.has_meta(BossFrameStep.STEP):
		return Vector2.INF  # 하던 옆걸음·뒤로 내닫기가 먼저
	if e.has_meta(YIELD):
		if yielding(e):
			var y: Array = e.get_meta(YIELD)
			var dd := BossEscort.data_of(e)
			if dd == null or e.global_position.distance_to(y[2]) >= dd.yield_px:
				return Vector2.ZERO
			var on := e.get_parent() as EnemySpawner
			var next := e.global_position + (y[1] as Vector2) * 20.0
			if on and on.bounded(next).distance_to(next) > 5.0:
				return Vector2.ZERO  # 벽: 제자리걸음을 하지 않는다
			return (y[1] as Vector2) * e.move_speed * dd.yield_speed * e.speed_scale()
		e.remove_meta(YIELD)
	if BossEscortHeir.showing(e):
		return Vector2.ZERO
	if not e.has_meta(BESIDE):
		return Vector2.INF
	var m: Array = e.get_meta(BESIDE)
	var boss := (m[0] as WeakRef).get_ref() as Enemy
	var hero := MetaRef.valid(e.target) as Node2D
	if boss == null or hero == null or EnemyAttack.now_sec() > float(m[2]):
		return Vector2.INF
	var d := BossEscort.data_of(boss)
	var sp := e.get_parent() as EnemySpawner
	if d == null or sp == null:
		return Vector2.INF
	var to := place(sp, boss, e, hero.global_position, float(m[1]), d)
	if to == Vector2.INF:
		to = place(sp, boss, e, hero.global_position, -float(m[1]), d)  # 이쪽에는 설 곳이 없다: 대장의 다른 쪽
		if to == Vector2.INF:
			return Vector2.INF
		m[1] = -float(m[1])
	if to.distance_to(e.global_position) <= d.beside_near:
		return Vector2.ZERO
	return CommanderFormation.walk_dir(e.global_position - hero.global_position, to - hero.global_position,
		e.move_speed * d.beside_speed * e.speed_scale(), CommanderSpacing.data())  # 영웅을 뚫지 않고 둘러 간다


## 대장의 side 쪽 곁자리. 대장이 멀리 물러나 있어 곁에서는 안 닿으면, 닿는 거리에서 대장 앞으로 나선 자리 (대장과 영웅 사이, 12-27 영상).
## 거기서도 못 치면 (화면 끝이거나, 벽에 눌려 대장과 겹침) INF: 제 걸음대로 (끼어드는 횟수를 줄이지 않게).
static func place(sp: EnemySpawner, boss: Enemy, e: Enemy, hero: Vector2, side: float, d: BossEscortData) -> Vector2:
	var want := spot(boss.global_position, hero, side, 1.0) - boss.global_position
	var gap := CommanderFormation.gap_of(e, boss)  # 적장끼리 몸을 벌리는 자리(타원) 밖 — 안이면 서로 밀어 떤다
	var far := room(boss, e, d)
	if gap.x > 0.0 and gap.y > 0.0:
		far = maxf(far, 1.03 / maxf((want / gap).length(), 0.001))
	if CommanderSpacing.data().ranks(e.difficulty_mode):  # 대장전은 그려진 그림으로 잰다 (DrawnApart.apart)
		while far < 500.0 and DrawnApart.apart(want * far, DrawnApart.body_of(e), DrawnApart.body_of(boss)) < CommanderSpacing.data().rank_push:
			far += 12.0
	var at := boss.global_position + want * far
	var src := BossEscort.source_of(e, d)
	if src == null:
		return Vector2.INF
	var reach := BossEscort.reach_of(src)
	if at.distance_to(hero) > reach * 0.9:
		var off := boss.global_position - hero
		if CommanderSpacing.data().ranks(e.difficulty_mode) and MetaRef.valid(e.target) is Node2D:  # 대장전: 치러 가는 적장과 같은 자리 셈·같은 여유 (밀려나며 떨지 않게)
			var q := RanksStrike.spot_for(e, MetaRef.valid(e.target) as Node2D, boss, reach * 0.98)
			at = hero + q if q != Vector2.INF else Vector2.INF
		else:
			at = hero + CommanderFormation.beside(off.normalized().rotated(-side * 0.02) * reach * d.front_at, off, gap * 1.03, Vector2.INF, 0.0)
	if at == Vector2.INF or sp.bounded(at).distance_to(at) > d.beside_near or at.distance_to(hero) > reach * 0.95 \
			or FightSense.on_screen(sp, at, d.edge) == 0:
		return Vector2.INF
	return at


## 지금 대장 곁·앞자리로 부름받은 호위인가.
static func beside_now(e: Enemy) -> bool:
	return e.has_meta(BESIDE) and EnemyAttack.now_sec() <= float((e.get_meta(BESIDE) as Array)[2])


## 대장이 호위에게 자리를 내주는 중인가 (BossFrameStep.tick: 그동안 제 옆걸음을 새로 시작하지 않는다).
static func yielding(e: Enemy) -> bool:
	return e.has_meta(YIELD) and EnemyAttack.now_sec() < float((e.get_meta(YIELD) as Array)[0])


## 둘이 나란히 설 때 몸 가운데 사이.
static func room(boss: Enemy, e: Enemy, d: BossEscortData) -> float:
	return boss.body_radius * boss.size_mult + e.body_radius * e.size_mult + d.beside_gap


## 호위가 빈틈을 메우기 시작했다: 대장이 호위와 영웅 사이 줄에서 먼 쪽으로 비켜서고, 둘에게 같은 표식.
static func give_way(boss: Enemy, e: Enemy, hero: Vector2, secs: float, d: BossEscortData) -> void:
	e.remove_meta(BESIDE)
	boss.set_meta(YIELD, [EnemyAttack.now_sec() + secs, off_line(boss.global_position, e.global_position, hero), boss.global_position])
	mark(boss, e, d)


## 순수: from에서 hero로 가는 줄에서 at이 멀어지는 쪽 (단위 벡터).
static func off_line(at: Vector2, from: Vector2, hero: Vector2) -> Vector2:
	var u := (hero - from).normalized()
	if u == Vector2.ZERO:
		u = Vector2.DOWN
	return u.orthogonal() * (-1.0 if u.cross(at - from) >= 0.0 else 1.0)


static func mark(boss: Enemy, e: Enemy, d: BossEscortData) -> void:
	if GameTime.clock.is_valid():  # 시뮬에서는 안 그린다 (FoePairLook과 같음)
		return
	for x: Enemy in [boss, e]:
		HeadMark.put(x, HeadMark.Kind.PAIR, d.mark_time)
