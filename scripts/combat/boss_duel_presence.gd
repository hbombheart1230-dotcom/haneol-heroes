class_name BossDuelPresence
extends RefCounted
## 맞서는 장수 존재감 (BossDuelData.presence_*, Codex 12-10 "작은 몸이 효과·UI에 묻힘", 메인 승인): 간판 큰 쓸기(받아치기 신호 공격) 예고와
## 무력화 체크 동안 그림만 size_mult → presence_scale로 부드럽게 커졌다가 (presence_in초) 돌아온다 (presence_out초).
## 몸 판정·body_radius·공격 범위는 그대로. 발밑 먹 고리도 그동안 굵게 (먹빛 그대로). 시뮬(GameTime.clock)에선 아무것도 안 함.

## 커짐 정도 0~1 (매 걸음 EnemySprite.pose가 늘리고 줄임).
const K := &"duel_presence_k"


## 커져야 하는 때인가: 맞서는 장수이고 간판 큰 쓸기 예고 중이거나 무력화 체크 중.
static func wants(e: Enemy) -> bool:
	if BossDuelData.of_data(e.data if e else null) == null:
		return false
	var a := e.attack
	return (a != null and a.state == EnemyAttack.State.WINDUP and a.data != null and a.data.counter_cue) or BossBreakCheck.checking(e)


## 한 걸음 진행 (delta초) 뒤 그림 배율 (1 = 그대로). 맞서는 장수가 아니거나 시뮬이면 1.
static func step(e: Enemy, delta: float) -> float:
	var duel := BossDuelData.of_data(e.data if e else null)
	if duel == null or GameTime.clock.is_valid():
		return 1.0
	var k0 := float(e.get_meta(K, 0.0))
	var k := advance(k0, wants(e), delta, duel)
	if k != k0:
		e.set_meta(K, k)
		e.queue_redraw()  # 발밑 고리 굵기
	return scale_for(k, duel.size_mult, duel)  # 평소 크기 기준 몫 (대장 크기 1배로 작아져도 같은 비율로만 커진다)


## 순수 로직: 커짐 정도를 들어갈 때 presence_in초, 나올 때 presence_out초에 걸쳐.
static func advance(k: float, on: bool, delta: float, duel: BossDuelData) -> float:
	if on:
		return minf(k + delta / maxf(duel.presence_in, 0.001), 1.0)
	return maxf(k - delta / maxf(duel.presence_out, 0.001), 0.0)


## 순수 로직: 커짐 정도 k → 그림 배율 (size_mult 기준, 부드러운 곡선).
static func scale_for(k: float, size_mult: float, duel: BossDuelData) -> float:
	return lerpf(1.0, duel.presence_scale / maxf(size_mult, 0.001), smoothstep(0.0, 1.0, k))


## 지금 커짐 정도 (발밑 고리 굵기, BossInk).
static func k_of(e: Enemy) -> float:
	return smoothstep(0.0, 1.0, float(e.get_meta(K, 0.0))) if e else 0.0
