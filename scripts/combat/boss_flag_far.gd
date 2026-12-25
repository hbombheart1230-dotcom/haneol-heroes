class_name BossFlagFar
extends RefCounted
## 군기 멀리 여럿 (12-17 사용자 "와키 깃발은 그냥 녹아버려 의미가 없어 멀리 여러개 둬서 골치아프게"): 틀의 flag_far_px가 켜진
## 우두머리가 군기를 꽂으면 (EnemyActions.plant) 영웅 발밑 대신 싸움 자리(영웅) 둘레 flag_far_px에 flag_count개를 고르게 꽂는다
## (12-17 사용자 '안 보임': 전장 가운데 둘레는 넓은 판에서 싸움과 ~1000px 떨어져 아예 안 보였다). 전장 밖이면 가장자리까지만 (safe_point).
## 화면 밖 군기는 가장자리 붓 화살표 + 와키까지 줄 (BossFlagGuide).
## 첫 자리는 우두머리 반대쪽 (꺾으러 가면 우두머리에게서 멀어지게), 나머지는 고르게 돌아가며. 군기 체력 × flag_hp_mult.
## 자리 고르기는 순수 (points) — 시험은 노드 없이.


## 이 우두머리·이 꽂기가 '멀리 여럿'인가 (틀이 켜졌고, 꽂는 것이 깃발 A의 군기).
static func frame_for(e: Enemy, d: EnemyAttackData) -> BossFrameData:
	var f := BossFrame.of(e)
	if f == null or f.flag_far_px <= 0.0 or f.flag == null or d == null or d.spawn_on_strike == null:
		return null
	return f


## 순수: center 둘레 far px에 n개 — 첫째는 boss 반대쪽, 나머지는 TAU/n씩.
static func points(center: Vector2, boss: Vector2, far: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var away := center - boss
	var a0 := away.angle() if away.length_squared() > 1.0 else PI * 0.5
	for i in maxi(n, 1):
		out.append(center + Vector2.from_angle(a0 + TAU * float(i) / float(maxi(n, 1))) * far)
	return out


## 군기 사이·군기와 영웅 사이가 이보다 가깝지 않게 (px). 벽에서 당겨져 둘이 하나처럼 보이던 것 (12-25 사용자 "깃발 수가 들쑥날쑥").
const MIN_GAP := 200.0
## 벽 근처면 이만큼씩 돌려 본다 (도).
const TURN := 15.0


## 순수: 살아 있는 군기 taken에 더해 모두 n개가 되게 꽂을 자리들. safe(자리) → 전장 안으로 당긴 자리.
## 하나도 없으면 고른 세 자리(points)를 벽에 안 눌리는 각도까지 돌려서, 남은 것이 있으면 (또는 구석이면) 가장 빈 쪽부터 하나씩.
static func places(center: Vector2, boss: Vector2, far: float, n: int, taken: PackedVector2Array, safe: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	if taken.is_empty():
		var even := points(center, boss, far, n)
		for t in turns(60.0):
			var at := PackedVector2Array()
			for v in even:
				at.append(safe.call(center + (v - center).rotated(t)))
			if room(at, center) >= MIN_GAP:
				return at
	var first := points(center, boss, far, 1)[0] - center
	while taken.size() + out.size() < n:
		var best := Vector2.ZERO
		var score := -1.0
		for t in turns(180.0):
			var p: Vector2 = safe.call(center + first.rotated(t))
			var s := p.distance_to(center)
			if s >= MIN_GAP:
				s = 100000.0
				for o: Vector2 in taken + out:
					s = minf(s, p.distance_to(o))
			if s > score + 1.0:
				score = s
				best = p
		out.append(best)
	return out


## 순수: 0, +15, -15, +30 … ±most도 (라디안).
static func turns(most: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	var a := TURN
	while a <= most + 0.1:
		out.append(deg_to_rad(a))
		out.append(deg_to_rad(-a))
		a += TURN
	return out


## 순수: 자리들끼리, 또 영웅과 가장 가까운 거리.
static func room(at: PackedVector2Array, center: Vector2) -> float:
	var out := INF
	for i in at.size():
		out = minf(out, at[i].distance_to(center))
		for j in i:
			out = minf(out, at[i].distance_to(at[j]))
	return out


## 필살을 모으기 시작할 때 (PilsalAnswerStart, 군기 답): 미리 꺾여 모자란 만큼 채워 늘 flag_count개로 연다. 우두머리가 꽂는 몸짓을 하고
## 그동안 공격하지 않는다 — 다시 꽂는 것이 보이게. 다 꺾여 하나도 없을 때는 필살 자체가 안 열리니(BossFlag.pilsal_blocked) 여기 오지 않는다.
const REFILL_POSE := 0.7
const REFILL := &"flag_refill"
const POSING := &"flag_refill_pose"  # 이때까지 제자리 (EnemyAttack.now_sec)

static func refill(e: Enemy) -> void:
	var d := BossFlag.plant_attack(e)
	var f := frame_for(e, d)
	if f == null:
		return
	e.attack.used_at[BossPatternPicker.key_of(d)] = e.attack.age  # 답 창 동안 평소 군기 꽂기로 더 늘지 않게 (다시 쓰기 기다림 40초 > 창 12초)
	if BossFlag.live(e).size() >= f.flag_count:
		return
	e.set_meta(REFILL, true)  # 필살 글과 겹치지 않게 '깃발을 꺾어라' 글은 뺀다 (BossFlag.on_plant)
	EnemyActions.plant(e, d)
	e.remove_meta(REFILL)
	EnemySprite.show_pose(e, d.anim, REFILL_POSE)
	e.attack.hold_left = maxf(e.attack.hold_left, REFILL_POSE)
	e.set_meta(POSING, EnemyAttack.now_sec() + REFILL_POSE)
	if Feedback.instance and f.flag:
		Feedback.instance.play(f.flag.prompt_sound, 0.0)


## 채우는 몸짓 동안은 제자리 (Enemy — 외치는 모습으로 미끄러지지 않게).
static func posing(e: Enemy) -> bool:
	return e.has_meta(POSING) and EnemyAttack.now_sec() < float(e.get_meta(POSING))


## 싸움 자리: 영웅 (없으면 예고 자리 → 우두머리).
static func fight_center(e: Enemy) -> Vector2:
	var p := MetaRef.valid(e.target) as Player
	if p:
		return p.global_position
	return e.attack.target_point if e.attack else e.global_position


## 전장 가운데 (걸을 수 있는 곳 사각 → 전장 사각 → 우두머리 자리).
static func center_of(sp: EnemySpawner, e: Enemy) -> Vector2:
	if sp.walk_area.size() >= 3:
		var r := Rect2(sp.walk_area[0], Vector2.ZERO)
		for v in sp.walk_area:
			r = r.expand(v)
		return r.get_center()
	if sp.arena_rect.has_area():
		return sp.arena_rect.get_center()
	return e.global_position


## 꽂힌 군기 체력 × mult (1보다 크면 질기게, 작으면 무르게 — 와키 군기 150 → 90 → 12-24 24, 평타 두세 방). 0 이하·1은 그대로.
static func sturdy(w: Enemy, mult: float) -> void:
	if w == null or w.health == null or mult <= 0.0 or is_equal_approx(mult, 1.0):
		return
	w.health.max = maxi(roundi(w.health.max * mult), 1)
	w.health.current = w.health.max
