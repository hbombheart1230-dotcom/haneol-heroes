class_name FirstWait
extends RefCounted
## 등장 뒤 첫 공격 대기 (EnemyAttack이 400줄을 넘지 않게 따로 둠, 2026-12-04).


## 기본 0.3~1.5초 무작위, 원거리는 EnemyAIData.ranged_first_wait_*. seed_id가 0 이상이면 그 씨앗으로 (헤드리스 시뮬레이션이 실행마다 같게).
static func of(seed_id: int, ai_data: EnemyAIData = null, shooter: bool = false) -> float:
	var lo := 0.3
	var hi := 1.5
	if shooter and ai_data:  # 원거리는 나오자마자 쏘게 값으로 줄인다 (예고는 그대로 거친다)
		lo = ai_data.ranged_first_wait_min
		hi = maxf(ai_data.ranged_first_wait_max, lo)
	var r := RandomNumberGenerator.new()  # 적 자신의 난수: 전역 줄(randf)을 쓰지 않는다 (게임 로직 난수가 그림·다른 적과 엉키지 않게)
	if seed_id < 0:
		r.randomize()  # 씨앗 없는 적 (보통 게임): 제 난수를 섞어서
	else:
		r.seed = seed_id
	return r.randf_range(lo, hi)
