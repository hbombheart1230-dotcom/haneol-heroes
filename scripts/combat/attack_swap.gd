class_name AttackSwap
extends RefCounted
## 싸움 중 다음 공격을 바꿔 끼우는 모든 길의 문 (같은 공격 연속 금지 하나의 규칙, 메인 12-08 18.5):
## 버릇 읽기(BossReads)·광폭 밀고 당기기(BossFrenzyShove)·중간 우두머리 답 공격(MidAnswers)·잔매(GrowthCounters GUARD_BREAK).
## EnemyAttack 안의 고르기(BossPatternPicker)는 이미 같은 규칙. 예외는 데이터의 이어치기(follow_up)와 받아치기 자세의 반격(counter, 자세에 매인 수)뿐 — 바꿔 끼우기는 이어치기가 아니다.
## 규칙은 공격을 '고르는' 적(공격 목록이 둘 이상)에만: 공격이 하나뿐인 졸병은 늘 같은 공격이라 여기서 막을 것이 없다.
## 시험 test_attack_swap이 scripts/ 안에서 EnemyAttack.data를 이 문 밖에서 바꾸는 줄이 없는지 훑는다.


## 바꿔 끼울 d가 바로 전 공격과 같은 종류라 막히는가 (고르는 적만).
static func blocked(a: EnemyAttack, d: EnemyAttackData) -> bool:
	return a != null and a.patterns.size() > 1 and BossPatternPicker.repeats(d, a.last_kind)


## 되돌릴 d가 막히는가: 중장은 바로 앞 공격의 첫 타만 아니면 된다 (고르기 pick_fresh가 종류는 같아도 다른 공격을 골랐을 수 있다).
static func _blocked_back(a: EnemyAttack, d: EnemyAttackData) -> bool:
	if a.has_meta(BossPatternPicker.FRESH_HEAD) and a.has_meta(BossPatternPicker.HEAD):
		return a.patterns.size() > 1 and a.get_meta(BossPatternPicker.HEAD) == d
	return blocked(a, d)


## d로 바꾼다. 막히면 그대로 두고 false.
static func to(a: EnemyAttack, d: EnemyAttackData) -> bool:
	if a == null or d == null or blocked(a, d) or (a.has_meta(BossBigBeat.LOCK) and a.get_meta(BossBigBeat.LOCK) != d):  # 큰 박자를 끼운 동안은 덮지 않는다
		return false
	a.data = d
	DrawnMoveDue.forced(a, d)
	return true


## 받아치기 자세 → 반격 (HitCounter): 자세에 매인 수라 이어치기(follow_up)처럼 같은 공격 연속 문 밖 (검토 12-13).
## 큰 박자를 끼운 동안은 안 함.
static func counter(a: EnemyAttack, d: EnemyAttackData) -> bool:
	if a == null or d == null or a.has_meta(BossBigBeat.LOCK):
		return false
	a.data = d
	return true


## 협공 (FoePairs, 12-24): 짝의 차례에 매인 수라 이어치기처럼 같은 공격 연속 문 밖. 큰 박자를 끼운 동안은 안 함.
static func pair(a: EnemyAttack, d: EnemyAttackData) -> bool:
	if a == null or d == null or a.has_meta(BossBigBeat.LOCK):
		return false
	a.data = d
	return true


## 대장 평타 차례 (CommanderBasic, 12-22): 기술 사이 칼질을 끼우거나 그만두고 기술로 되돌린다. 칼질은 바로 전 기술의 종류를 이어받아
## (last_kind 되돌림) 같은 공격 연속 문 밖. 큰 박자를 끼운 동안은 안 함.
static func basic(a: EnemyAttack, d: EnemyAttackData) -> bool:
	if a == null or d == null or a.has_meta(BossBigBeat.LOCK):
		return false
	a.data = d
	return true


## 오래 안 나온 뽑힌 기술 (DrawnMoveDue, 33): 바탕 공격과 종류가 같아 밀려나던 것이라 같은 공격 연속 문 밖. 시작 문이 닫혀 있으면 골라 둔 것 그대로 두고 false.
static func due(a: EnemyAttack, d: EnemyAttackData, open: Callable) -> bool:
	if a == null or d == null or a.has_meta(BossBigBeat.LOCK):
		return false
	var was := a.data
	a.data = d
	if open.call():
		return true
	a.data = was
	return false


## 앞세웠는데 예고가 거절됐다 (첫 띠·아군 장면·사격 칸, EnemyAttackPhase.begin): 골라 둔 것으로 되돌린다.
static func undue(a: EnemyAttack, was: EnemyAttackData) -> void:
	if was != null and not a.has_meta(BossBigBeat.LOCK) and not a._chained:
		a.data = was


## 바꿔 끼웠던(못 나간) 답 공격을 원래 d로 되돌린다. d는 보통 고르기가 이미 바로 전 종류를 피해 고른 것이라 그대로 되지만,
## 혹시 같은 종류면 고르기로 다른 것을 (되돌리기는 거절할 수 없다 — 거절하면 답 공격이 남아 나감). 안전 그물.
static func restore(a: EnemyAttack, d: EnemyAttackData) -> void:
	if a == null or d == null or a.has_meta(BossBigBeat.LOCK):  # 큰 박자를 끼운 동안은 되돌리지 않는다
		return
	if _blocked_back(a, d):
		a.data = a.pick_next(INF)
	else:
		a.data = d


## 큰 박자 공격 d를 다시 끼우고 잠근다 (같은 박자 안 건너뛰기: 필살 잡기가 붙잡으면 마지막 칼 앞 칸으로, BossPilsalDodge). lock이 거짓이면 잠그지 않음.
static func relock(a: EnemyAttack, d: EnemyAttackData, lock: bool = true) -> void:
	if a == null or d == null:
		return
	a.data = d
	if lock:
		a.set_meta(BossBigBeat.LOCK, d)
