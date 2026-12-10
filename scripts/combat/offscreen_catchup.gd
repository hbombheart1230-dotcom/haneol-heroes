class_name OffscreenCatchup
extends RefCounted
## 화면 밖 적 따라붙기 (OffscreenCatchupData, 사용자 12-10): EnemySteer.chase·FormationBrain이 묻는다.
## 밖에 나간 시각은 적 meta에 (EnemyAttack.now_sec: 시뮬은 고정 틱 시간). 난수를 쓰지 않는다.
## 빼는 것: 데이터가 막은 적(EnemyData.offscreen_exempt: 의도된 화면 밖 동작), 세운 것(move_speed 0: 명량 고정 우두머리 등),
## 숨은 매복·솟는 중·도약 숨음·무적 틈·휩쓸기 중. 따라붙는 내닫기(BossChaseDash)·대형 자리는 각자 길.

const DATA_PATH := "res://data/combat/offscreen_catchup.tres"
const SINCE := &"offscreen_since"

static var _data: OffscreenCatchupData


static func get_default() -> OffscreenCatchupData:
	if _data == null:
		_data = load(DATA_PATH) as OffscreenCatchupData
	return _data


## 시험·시뮬이 바꾼 값을 되돌린다.
static func reset() -> void:
	_data = null


## p가 판정 화면(흔들림 뺌) 밖인지 (가장자리 + margin). 카메라가 없으면 false.
static func is_off(vp: Viewport, p: Vector2, margin: float) -> bool:
	var r := CameraView.rect(vp)
	if r.size == Vector2.ZERO:
		return false
	return not r.grow(margin).has_point(p)


## 이 적이 따라붙기 대상인지 (밖인지와 상관없이).
static func eligible(e: Enemy) -> bool:
	if e == null or e.data == null or e.data.offscreen_exempt or e.data.move_speed <= 0.0 or not e.data.auto_target:
		return false
	if e.health == null or e.health.is_dead() or e.phase_invuln > 0.0:
		return false
	if SpawnEntry.rising(e) or EnemyLeap.is_hidden(e):
		return false
	if e.brain and e.brain.sweep_left > 0.0:  # 휩쓸기(무리 사건)는 일부러 화면을 가로질러 나간다
		return false
	return not (e.brain and e.brain.style() == EnemyBehaviourData.Style.AMBUSH and not e.brain.revealed)


## 이 적의 배율 (단단함·원거리 중 큰 쪽).
static func mult_for(e: Enemy, d: OffscreenCatchupData) -> float:
	var k := d.mult_normal
	if is_ranged(e):
		k = maxf(k, d.mult_ranged)
	if e.data.is_elite or e.data.is_boss or e.data.boss_feel != null or e.data.super_armor:
		k = maxf(k, d.mult_hard)
	return k


static func is_ranged(e: Enemy) -> bool:
	if e.data.preferred_range > 0.0:
		return true
	var a: EnemyAttackData = e.attack.data if e.attack and e.attack.data else e.data.attack
	return a != null and a.kind == EnemyAttackData.Kind.SHOOT


## 이번 틱 이동 배율 (1 = 평소). 밖에 delay초 넘게 있으면 mult_for. 화면 안이면 시각을 지운다.
static func mult(e: Enemy) -> float:
	var d := get_default()
	if d == null or not d.enabled or not e.is_inside_tree():
		return 1.0
	if not eligible(e) or not is_off(e.get_viewport(), e.global_position, d.margin):
		if e.has_meta(SINCE):
			e.remove_meta(SINCE)
		return 1.0
	var now := EnemyAttack.now_sec()
	if not e.has_meta(SINCE):
		e.set_meta(SINCE, now)
		return 1.0
	return mult_for(e, d) if now - float(e.get_meta(SINCE)) >= d.delay else 1.0


## 거리 유지형이 화면 안 가장자리(edge_keep 안쪽)에 있어 물러나면 화면 밖으로 나갈 때: 물러나지 않고 선다.
static func hold_edge(e: Enemy, away: Vector2) -> bool:
	var d := get_default()
	if d == null or not d.enabled or not e.is_inside_tree() or away == Vector2.ZERO:
		return false
	var r := CameraView.rect(e.get_viewport())
	if r.size == Vector2.ZERO:
		return false
	return not r.grow(-d.edge_keep).has_point(e.global_position + away.normalized() * d.edge_keep)
