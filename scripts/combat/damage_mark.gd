class_name DamageMark
extends RefCounted
## 영웅 기술이 적에게 거는 '받는 피해 늘림' 표 (12-23 세종 해시계 · 짧은 멈춤 / 긴 그림자, 헛패 고침): 표마다 (끝나는 때, 늘림 비율).
## 살아 있는 표의 비율을 더해 SkillContext.hit이 영웅 기술 피해에 곱한다 (평타·적 피해는 그대로). 시계는 EnemyAttack.now_sec (시뮬과 같음).

const META := &"dmg_marks"


## 표 하나 붙이기 (secs초 동안 + bonus 비율, 예 0.1 = +10%). 붙였으면 true.
static func put(en: Enemy, bonus: float, secs: float) -> bool:
	if en == null or not is_instance_valid(en) or bonus <= 0.0 or secs <= 0.0:
		return false
	var now := EnemyAttack.now_sec()
	var list := _live(en, now)
	list.append(Vector2(now + secs, bonus))
	en.set_meta(META, list)
	HeadMark.put(en, HeadMark.Kind.HURT_MORE, secs)  # 머리 위 금 간 금빛 방패 (정예·중장·대장만, 12-24)
	return true


## 지금 살아 있는 표의 늘림 비율 합 (없으면 0).
static func bonus_of(en: Enemy) -> float:
	if en == null or not en.has_meta(META):
		return 0.0
	var sum := 0.0
	for v: Vector2 in _live(en, EnemyAttack.now_sec()):
		sum += v.y
	return sum


## 맞은 숫자를 금빛으로 크게 보일 적인지 (12-23): 받는 피해 늘림 표가 살아 있는 큰 적(정예·중장·대장)만 — 떼에서 금빛 숫자가 넘치지 않게.
static func shows_number(en: Enemy) -> bool:
	return bonus_of(en) > 0.0 and CritterSwat.is_boss_tier(en)


static func adjust(en: Enemy, dmg: int) -> int:
	var b := bonus_of(en)
	return dmg if b <= 0.0 else maxi(roundi(dmg * (1.0 + b)), dmg)


static func _live(en: Enemy, now: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if en.has_meta(META):
		for v: Vector2 in en.get_meta(META):
			if v.x > now:
				out.append(v)
	return out
