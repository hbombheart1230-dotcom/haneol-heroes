class_name SimHuman
extends RefCounted
## 사람 닮은 봇 (HH_HUMAN=1, 난이도 세션 2026-12-04 — 사용자 "저렇게 쉽지 않은데"): 피하기 봇(SimDodge)이 사람보다 잘하는 곳을 줄인다.
## 값은 EnemyAIData가 아니라 봇 쪽이라 여기 상수로 (게임 데이터가 아님). 끄면 SimDodge는 예전 그대로.
## 1. 화면 밖 예고는 못 본다 (보이는 화면이 있을 때만 — 자동 플레이. 카메라 없는 시뮬은 다 보임).
## 2. 반응 지연: 처음 보인 뒤 REACT_MIN~REACT_MAX초 지나야 알아챈다. 그 전에 예고가 끝나면 못 피한다.
## 3. 붐빔 놓침: 처음 볼 때 보이는 예고가 n개면 놓칠 확률 = miss + CROWD × (n − 1), 최대 MISS_CAP.
## 4. 피할 방향: 24방향 훑기 없이 바깥/옆 한 방향 + ±AIM_ERR_DEG 오차.
## 5. 바닥 예고가 없을 때 (TellShowData 가·다, 메인 12-05): 사람이 보는 몸짓·방향·소리만 — 영역 끝을 모른다.
##    바닥을 '안다' = 예고 내내 바닥이 보임, 또는 다(늦게 뜨는 바닥)에서 뜬 뒤 이 공격의 반응 지연만큼 지남.
##    모르면: 적(쿵은 떨어질 자리)에서 영웅 쪽으로 실제 영역 끝까지의 거리를 공격마다 ±EDGE_ERR 틀리게 짐작해 그 안이면 맞는다고 본다.
##    EDGE_ERR는 짐작값 (사람 실험값 없음).

const REACT_MIN := 0.25
const REACT_MAX := 0.45
const CROWD := 0.08
const MISS_CAP := 0.8
const AIM_ERR_DEG := 20.0
## 알아챈 뒤 이보다 짧게 남았으면 못 피한 것으로 (내닫기에 드는 시간).
const LATE := 0.05
## 바닥 없이 영역 끝을 짐작하는 오차 (공격마다 고정, ±).
const EDGE_ERR := 0.3

static var ON: bool = OS.get_environment("HH_HUMAN") == "1"
## 5번(바닥 없을 때 짐작)을 끄려면 HH_HUMAN_FLOOR=0 (12-05 전 사람 봇과 견줄 때).
static var FLOOR_ON: bool = OS.get_environment("HH_HUMAN_FLOOR") != "0"
## 예고 → 알아채는 순간의 남은 예고 시간 (음수면 끝나기 전에 못 알아챔).
static var _notice := {}
## 예고 → [반응 지연, 영역 끝 짐작 배율].
static var _judge := {}


static func reset() -> void:
	_notice.clear()
	_judge.clear()


static func forget(a: EnemyAttack) -> void:
	_notice.erase(a)
	_judge.erase(a)


## 화면 안에 보이는지 (카메라·보이는 화면이 없으면 true).
static func visible(sim: BossSim, e: Node2D) -> bool:
	if sim.spawner == null or not sim.spawner.is_inside_tree():
		return true
	var half := sim.spawner.view_half()
	var cam := sim.spawner.get_viewport().get_camera_2d()
	if half == Vector2.INF or cam == null:
		return true
	var d := e.global_position - cam.get_screen_center_position()
	return absf(d.x) <= half.x and absf(d.y) <= half.y


## 처음 보였을 때 한 번: 놓칠지 정하고 알아챌 때를 적는다. 반환 = 놓침.
static func first_look(sim: BossSim, a: EnemyAttack, list: Array) -> bool:
	var n := 0
	for o in list:
		var oa: EnemyAttack = o.attack
		if oa and oa.state == EnemyAttack.State.WINDUP and visible(sim, o):
			n += 1
	var delay := randf_range(REACT_MIN, REACT_MAX)
	var left := a.windup_left() - delay
	_notice[a] = left
	_judge[a] = [delay, randf_range(1.0 - EDGE_ERR, 1.0 + EDGE_ERR)]
	var p := minf(sim.miss_rate + CROWD * float(maxi(n - 1, 0)), MISS_CAP) if sim.miss_rate > 0.0 else 0.0
	return randf() < p or left <= LATE


## 피할 때 (남은 예고가 이것 이하가 되면): 봇 REACT와 알아챈 때 중 늦은 쪽.
static func react_at(a: EnemyAttack) -> float:
	return minf(BossSim.REACT, float(_notice.get(a, BossSim.REACT)))


static func aim(dir: Vector2) -> Vector2:
	return dir.rotated(deg_to_rad(randf_range(-AIM_ERR_DEG, AIM_ERR_DEG)))


## 사람이 보기에 이 예고를 맞을지 (SimDodge.sees 대신). 바닥을 알면 실제 영역, 모르면 몸짓으로 짐작한 끝.
static func threat(a: EnemyAttack, p: Vector2) -> bool:
	if a == null or a.state != EnemyAttack.State.WINDUP:
		return false
	if not FLOOR_ON or a.is_shoot() or floor_known(a):
		return SimDodge.sees(a, p)
	var j: Array = _judge.get(a, [REACT_MIN, 1.0])
	var c := a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var off := p - c
	if off.length_squared() < 1.0:
		return true
	return off.length() <= edge(a, c, off.normalized()) * float(j[1])


## 바닥을 아는가: 가(없음)는 남기는 공격만, 다(늦게 뜸)는 뜬 뒤 반응 지연만큼 지났을 때, 그 밖은 늘.
static func floor_known(a: EnemyAttack) -> bool:
	var ts := TellShowData.get_default()
	match ts.mode_for(a.tell_level):
		TellShowData.Mode.NONE:
			return ts.keeps_floor(a.data)
		TellShowData.Mode.LATE:
			var j: Array = _judge.get(a, [REACT_MIN, 1.0])
			return ts.keeps_floor(a.data) or ts.late_window - a.windup_left() >= float(j[0])
	return true


## c에서 u 방향으로 실제 영역 끝까지 거리 (10px 간격, 최대 900).
static func edge(a: EnemyAttack, c: Vector2, u: Vector2) -> float:
	var r := 0.0
	var k := 10.0
	while k <= 900.0:
		if a.contains(c + u * k):
			r = k
		k += 10.0
	return r
