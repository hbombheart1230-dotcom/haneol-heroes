class_name PilsalSlumpIn
extends RefCounted
## 기꺾인 대장이 영웅 쪽으로 무너져 온다 (사용자 12-23 "기꺾일 때 와키나 시마즈 등등 너무 멀리 있어서 가기 힘든 케이스가 있어").
## 답 물체가 대장에게서 먼 답(화약통 · 나팔수 · 군기 · 돌진 반격)은 풀린 순간 영웅이 멀리 있어, 그로기의 앞부분을 걸어가는 데 썼고
## 대장이 화면 밖이면 무너진 것조차 안 보였다. 시간을 늘리지 않고 자리를 옮긴다: 몸 끝이 영웅에게서 slump_gap 안에 오도록 slump_time초에.
## 이미 가까우면 제자리. 영웅을 지나치지 않고 (영웅 앞에서 멈춤), 걸을 수 있는 곳 안에서만, 미끄러지는 동안 몸에 닿아도 안 다친다 (ContactRule).

const MOVED := &"pilsal_slump_moved"  # 이번 기꺾에 옮겼다 (PilsalPayoff가 반대로 밀어내지 않게 · 닿는 피해 없음)


## 순수: 대장이 설 자리 (몸 가운데). 이미 body + gap 안이면 제자리.
static func spot(boss: Vector2, hero: Vector2, body: float, gap: float, poly: PackedVector2Array) -> Vector2:
	var off := boss - hero
	var keep := body + gap
	if gap <= 0.0 or off.length() <= keep:
		return boss
	return WalkArea.clamp_point(poly, hero + off.normalized() * keep)


## 기꺾이 열렸다 (BossPilsalAnswer.break_now, 그로기 뒤): 멀면 끌려오듯 무너져 온다. 옮겼으면 true.
static func go(e: Enemy, d: PilsalAnswerData) -> bool:
	e.remove_meta(MOVED)
	var p := MetaRef.valid(e.target) as Node2D
	if d == null or p == null or d.slump_gap <= 0.0:
		return false
	var sp := e.get_parent() as EnemySpawner
	var to := spot(e.global_position, p.global_position, e.body_radius * e.size_mult, d.slump_gap, sp.walk_area if sp else PackedVector2Array())
	if to.distance_to(e.global_position) < 1.0:
		return false
	e._charge_to(to, d.slump_time)
	e.set_meta(MOVED, true)
	return true


## 무너져 오는 중인가 (ContactRule: 그동안 몸에 닿아도 안 다침).
static func sliding(e: Enemy) -> bool:
	return e.has_meta(MOVED) and e.is_charging()
