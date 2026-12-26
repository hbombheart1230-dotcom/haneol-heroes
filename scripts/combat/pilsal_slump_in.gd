class_name PilsalSlumpIn
extends RefCounted
## 기꺾인 대장이 영웅 쪽으로 무너져 온다 (사용자 12-23 "기꺾일 때 와키나 시마즈 등등 너무 멀리 있어서 가기 힘든 케이스가 있어 · 이만주랑 소다가
## 기꺾 조건이 발동을 안 하는 것 같네" — 걸리기는 했는데 대장이 화면 구석·밖이라 안 보였다).
## 시간을 늘리지 않고 자리를 옮긴다: 몸 끝이 영웅에게서 slump_gap 안, 몸 전체가 화면 안에 오도록 slump_time초에. 이미 가까우면 제자리.
## 영웅을 지나치지 않고 (영웅 앞에서 멈춤), 걸을 수 있는 곳 안에서만, 오는 동안 몸에 닿아도 안 다치고 (ContactRule), 길의 졸병은 옆으로 밀려난다.
## 보상 장면이 있는 답 (이만주 사냥개 · 소다 불길)은 장면이 시작할 때부터 밀려와 장면 끝에 영웅 앞에서 무너진다 (hold가 go를 장면 길이로 부른다).

const UNTIL := &"pilsal_slump_until"  # 다 오는 시각
const TO := &"pilsal_slump_to"  # 설 자리 (소다 불길이 달려갈 곳)
const CAME := 1.5  # 다 온 뒤 이만큼은 '방금 왔다' (PilsalPayoff가 반대로 밀어내지 않게)


## 순수: 대장이 설 자리 (몸 가운데). 이미 body + gap 안이면 제자리. view(영웅이 그 안일 때만) = 몸 전체가 들어야 할 화면.
static func spot(boss: Vector2, hero: Vector2, body: float, gap: float, poly: PackedVector2Array, view: Rect2 = Rect2()) -> Vector2:
	var off := boss - hero
	var keep := body + gap
	if gap <= 0.0 or off.length() <= keep:
		return boss
	var to := hero + off.normalized() * keep
	if view.has_area() and view.has_point(hero):
		var inner := view.grow_individual(-body, -body * 2.0, -body, 0.0)  # 발 자리 기준: 몸은 위로 선다
		if inner.size.x > 0.0 and inner.size.y > 0.0:
			var c := to.clamp(inner.position, inner.end)
			if c.distance_to(hero) >= body * 0.5 + 40.0:  # 화면에 넣느라 영웅 위에 겹치지는 않게
				to = c
	return WalkArea.clamp_point(poly, to)


## 기꺾이 열렸다 (BossPilsalAnswer.break_now) / 보상 장면이 시작됐다 (hold, secs = 장면 길이): 멀면 무너져 온다. 옮겼으면 true.
static func go(e: Enemy, d: PilsalAnswerData, secs: float = 0.0) -> bool:
	var p := MetaRef.valid(e.target) as Node2D
	if d == null or p == null:
		return false
	if d.slump_gap <= 0.0:  # 제자리에 쓰러지는 대장 (갈로한: 밧줄에 묶인 그 자리) — 카메라만
		SlumpLook.frame(e, e.global_position)
		return false
	var sp := e.get_parent() as EnemySpawner
	var body := e.body_radius * e.size_mult
	var from := e.global_position
	var to := spot(from, p.global_position, body, d.slump_gap, sp.walk_area if sp else PackedVector2Array(), PilsalAnswerSpots.view_rect())
	SlumpLook.frame(e, to)
	if to.distance_to(from) < 1.0:
		return false
	var t := secs if secs > 0.0 else d.slump_time
	e._stop_charge()  # 두 걸음: 한 걸음 → 멈칫 → 나머지 (미끄러짐이 아니라 비틀거림)
	var tw := e.create_tween()
	var legs := steps(from, to, t, d)
	for i in legs.size():
		if legs[i].z <= 0.0:
			continue
		if i == 1:
			tw.tween_interval(legs[i].z)
		else:
			tw.tween_property(e, "global_position", Vector2(legs[i].x, legs[i].y), legs[i].z).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	e._charge_tw = tw
	SlumpStagger.start(e, to - from, t, d)
	e.set_meta(UNTIL, EnemyAttack.now_sec() + t)
	e.set_meta(TO, to)
	clear_path(e, from, to, body, d.slump_shove)
	return true


## 순수: 두 걸음의 (닿을 자리 x·y, 걸리는 초 z) 셋 — 첫 걸음 · 멈칫 (자리 그대로) · 둘째 걸음.
static func steps(from: Vector2, to: Vector2, secs: float, d: PilsalAnswerData) -> Array[Vector3]:
	var mid := from.lerp(to, clampf(d.slump_step_share, 0.0, 1.0))
	var a := secs * clampf(d.slump_step_time, 0.0, 1.0)
	var b := secs * clampf(d.slump_pause, 0.0, 1.0 - d.slump_step_time)
	return [Vector3(mid.x, mid.y, a), Vector3(mid.x, mid.y, b), Vector3(to.x, to.y, maxf(secs - a - b, 0.01))]


## 무너져 오는 길의 졸병을 옆으로 민다 (죽이지 않음). 민 수.
static func clear_path(e: Enemy, from: Vector2, to: Vector2, body: float, impulse: float) -> int:
	var n := 0
	if impulse <= 0.0 or not e.is_inside_tree():
		return n
	var side := (to - from).orthogonal().normalized()
	for x in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := x as Enemy
		if en == null or en == e or en.health == null or en.health.is_dead() or (en.data and en.data.is_boss):
			continue
		var off := en.global_position - Geometry2D.get_closest_point_to_segment(en.global_position, from, to)
		if off.length() > body + en.body_radius * en.size_mult + 20.0:
			continue
		en.shove((off.normalized() if off.length() > 1.0 else side * (1.0 if n % 2 == 0 else -1.0)) * impulse)
		n += 1
	return n


## 무너져 오는 중인가 (ContactRule: 그동안 몸에 닿아도 안 다침).
static func sliding(e: Enemy) -> bool:
	return e.has_meta(UNTIL) and EnemyAttack.now_sec() <= float(e.get_meta(UNTIL)) + 0.05 and e.is_charging()


## 방금 무너져 왔나 (PilsalPayoff: 답 물체 반대쪽으로 밀어내지 않는다).
static func came(e: Enemy) -> bool:
	return e.has_meta(UNTIL) and EnemyAttack.now_sec() - float(e.get_meta(UNTIL)) < CAME


## 설 자리 (가는 중일 때), 아니면 지금 자리.
static func dest(e: Enemy) -> Vector2:
	return e.get_meta(TO) if sliding(e) else e.global_position
