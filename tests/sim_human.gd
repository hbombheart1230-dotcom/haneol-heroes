class_name SimHuman
extends RefCounted
## 사람 닮은 봇 (HH_HUMAN=1, 난이도 세션 2026-12-04 — 사용자 "저렇게 쉽지 않은데"): 피하기 봇(SimDodge)이 사람보다 잘하는 곳을 줄인다.
## 값은 EnemyAIData가 아니라 봇 쪽이라 여기 상수로 (게임 데이터가 아님). 끄면 SimDodge는 예전 그대로.
## 1. 화면 밖 예고는 못 본다 (보이는 화면이 있을 때만 — 자동 플레이. 카메라 없는 시뮬은 다 보임).
## 2. 반응 지연: 처음 보인 뒤 REACT_MIN~REACT_MAX초 지나야 알아챈다. 그 전에 예고가 끝나면 못 피한다.
## 3. 붐빔 놓침: 처음 볼 때 보이는 예고가 n개면 놓칠 확률 = miss + CROWD × (n − 1), 최대 MISS_CAP.
## 4. 피할 방향: 24방향 훑기 없이 바깥/옆 한 방향 + ±AIM_ERR_DEG 오차.

const REACT_MIN := 0.25
const REACT_MAX := 0.45
const CROWD := 0.08
const MISS_CAP := 0.8
const AIM_ERR_DEG := 20.0
## 알아챈 뒤 이보다 짧게 남았으면 못 피한 것으로 (내닫기에 드는 시간).
const LATE := 0.05

static var ON: bool = OS.get_environment("HH_HUMAN") == "1"
## 예고 → 알아채는 순간의 남은 예고 시간 (음수면 끝나기 전에 못 알아챔).
static var _notice := {}


static func reset() -> void:
	_notice.clear()


static func forget(a: EnemyAttack) -> void:
	_notice.erase(a)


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
	var left := a.windup_left() - randf_range(REACT_MIN, REACT_MAX)
	_notice[a] = left
	var p := minf(sim.miss_rate + CROWD * float(maxi(n - 1, 0)), MISS_CAP) if sim.miss_rate > 0.0 else 0.0
	return randf() < p or left <= LATE


## 피할 때 (남은 예고가 이것 이하가 되면): 봇 REACT와 알아챈 때 중 늦은 쪽.
static func react_at(a: EnemyAttack) -> float:
	return minf(BossSim.REACT, float(_notice.get(a, BossSim.REACT)))


static func aim(dir: Vector2) -> Vector2:
	return dir.rotated(deg_to_rad(randf_range(-AIM_ERR_DEG, AIM_ERR_DEG)))
