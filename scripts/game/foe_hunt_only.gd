class_name FoeHuntOnly
extends RefCounted
## 적장 사냥에는 적장만 (사용자 12-24 "적장들만 나오는 거야, 잡몹 빼고"): 정예·중장·대장과 그들이 세우는 물건만 나온다.
## 졸병이 나오는 길 (물결·대형·부르기·기꺾과 광폭 때 무리·기술에 딸린 졸병·첫머리 졸병)은 모두 EnemySpawner.spawn_at과
## 예고(SpawnWaves.warn)를 지나므로 거기서 한 번에 막고, 외침·빈 박자가 남는 자리(부르기만 하는 기술, 주기 부르기)는 그 앞에서 뺀다.
## 보통 판은 그대로 (FoeHunt.on()일 때만).


## 순수: 졸병인가 — 정예·중장·대장이 아니고 스스로 걷는 적. 군기·방패·울타리·필살의 물건(사슬·도장·통)은 걷지 않으니 졸병이 아니다.
static func grunt(d: EnemyData) -> bool:
	return d != null and TierLookData.tier(d) == 0 and d.move_speed > 0.0


## 이 적은 지금 판에 못 나온다.
static func blocked(d: EnemyData) -> bool:
	return FoeHunt.on() and grunt(d)


## 부를 목록에서 졸병을 뺀 것 (사냥이 아니면 그대로).
static func kept(list: Array) -> Array:
	if not FoeHunt.on():
		return list
	return list.filter(func(d: Variant) -> bool: return not (d is EnemyData and grunt(d)))


## 순수: 졸병을 부르기만 하는 기술인가 (피해 없음) — 사냥에서는 뽑지 않아, 그 자리에 직접 공격이 온다.
static func call_only(a: EnemyAttackData) -> bool:
	return a != null and a.damage <= 0 and grunt(a.spawn_on_strike)


static func skips(a: EnemyAttackData) -> bool:
	return FoeHunt.on() and call_only(a)
