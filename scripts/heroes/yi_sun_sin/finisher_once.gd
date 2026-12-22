class_name FinisherOnce
extends RefCounted
## 순신 해룡참 '한 마무리에 한 번' 문 (검기 폭풍·이어 베기): 노도 메아리(SynergyEcho, 0.3초 뒤 해룡참 다시)가 같은 마무리의 덤을
## 두 번 내지 않게, 문이 열린 뒤 gap초 안의 다시 쓰기는 막는다.
## 시계 = SceneBeat.now(): 게임은 FightClock.beat_now (일시 정지·백그라운드엔 안 흐르고, 히트스톱·슬로모션에는 안 느려짐 —
## 예전 물리 프레임 수 45와 같은 걸음), 시뮬·시험은 결정 시계 EnemyAttack.clock.
## 예전엔 Engine.get_physics_frames() 차이였다: 판을 손으로 굴리는 시뮬(BossSim·StageSim·화력 손 틀)은 판 내내 엔진 프레임이
## 안 늘어 문이 판에 한 번만 열렸다 (12-22 실제 판 견주기에서 찾음, docs/design/sim_caveats.md).

## 실수 덧셈 끝자리 여유 (초): 1/60초 45걸음이 0.75를 살짝 밑돌아도 45걸음째에 열리게 (예전 프레임 문과 같은 걸음).
const EPS := 0.001

## 시험·시뮬 셈 (게임 동작엔 안 씀): 키 → [연 수, 막은 수].
static var tally := {}


## owner(영웅)의 key 문: 지난번 연 뒤 gap초가 지났으면 열고(시각 적음) 참.
static func open(owner: Node, key: StringName, gap: float) -> bool:
	var now := SceneBeat.now()
	var row: Array = tally.get(key, [0, 0])
	tally[key] = row
	if owner.has_meta(key) and now - float(owner.get_meta(key)) < gap - EPS:
		row[1] += 1
		return false
	owner.set_meta(key, now)
	row[0] += 1
	return true


## 연 수 (시험).
static func opened(key: StringName) -> int:
	return int((tally.get(key, [0, 0]) as Array)[0])


static func reset() -> void:
	tally.clear()
