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
