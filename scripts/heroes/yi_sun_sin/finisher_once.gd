class_name FinisherOnce
extends RefCounted
## 순신 해룡참 '한 마무리에 한 번' 문 (검기 폭풍·이어 베기): 노도 메아리(SynergyEcho, 0.3초 뒤 해룡참 다시)가 같은 마무리의 덤을
## 두 번 내지 않게, 문이 열린 뒤 잠깐의 다시 쓰기는 막는다.
## 게임 (결정 시계 없음): 예전 규칙 그대로 — Engine.get_physics_frames() 차이 gap_frames(45). 일시 정지·히트스톱·느린 기계 동작이 예전과 같다.
## 시뮬·시험 (EnemyAttack.clock 있음): 그 시계로 gap_sec(0.75초 = 45틱). 판을 손으로 굴리는 시뮬(BossSim·StageSim·화력 손 틀)은
## 판 내내 엔진 프레임이 안 늘어 예전 문이 판에 한 번만 열렸다 (12-22, docs/design/sim_caveats.md).
## (FightClock.beat_now는 쓰지 않는다: 멈춤이 걸리는 프레임에 새 배율로 나눠 한 번에 최대 0.25초 뛴다 — Codex 12-22.)

## 실수 덧셈 끝자리 여유 (초): 1/60초 45걸음이 0.75를 살짝 밑돌아도 45걸음째에 열리게.
const EPS := 0.001

## 시험·시뮬 셈 (게임 동작엔 안 씀): 키 → [연 수, 막은 수]. 시험은 before_test에서 reset.
static var tally := {}


## owner(영웅)의 key 문: 지난번 연 뒤 간격이 지났으면 열고(시각 적음) 참. 시계가 거꾸로 갔거나 시계 종류가 바뀌었으면 연다.
static func open(owner: Node, key: StringName, gap_sec: float, gap_frames: int) -> bool:
	var sim := EnemyAttack.clock.is_valid()
	var now: float = EnemyAttack.now_sec() if sim else float(Engine.get_physics_frames())
	var gap: float = gap_sec - EPS if sim else float(gap_frames)
	var row: Array = tally.get(key, [0, 0])
	tally[key] = row
	var last: Array = owner.get_meta(key, []) if owner.has_meta(key) else []
	if last.size() == 2 and bool(last[0]) == sim and now >= float(last[1]) and now - float(last[1]) < gap:
		row[1] += 1
		return false
	owner.set_meta(key, [sim, now])
	row[0] += 1
	return true


## 연 수 (시험).
static func opened(key: StringName) -> int:
	return int((tally.get(key, [0, 0]) as Array)[0])


static func reset() -> void:
	tally.clear()
