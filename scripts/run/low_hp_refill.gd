class_name LowHpRefill
extends RefCounted
## 영웅 피가 25% 아래로 판마다 처음 떨어지면 (LowHpCue.low_hp_entered, 12-21 사용자 승인) 도움이 한 번 더 찬다: 순수 로직, 화면·노드 없음.
## 함께 싸우기 = 쿨 중이면 바로 한 번 찬다 (이미 찼으면 그대로), 아군 지원 = 이미 썼으면 그 판 한 번 더 (아직이면 그대로).
## 반환 = 이번에 실제로 다시 찬 것. 영웅 수치는 건드리지 않는다. 화면(단추)은 빛남을, 시뮬은 이 규칙만 받는다 (같은 규칙).

## 신호 → 규칙 (두 규칙 중 없는 쪽은 null). 시뮬이 Player 쪽 LowHpCue 하나를 틱해 같은 신호를 받는다.
static func apply(summon: HomeSummonRules, ally: AllyCallRules) -> Dictionary:
	return {"summon": summon != null and summon.refill(), "ally": ally != null and ally.refill()}
