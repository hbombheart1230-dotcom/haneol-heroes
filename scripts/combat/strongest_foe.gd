class_name StrongestFoe
extends RefCounted
## 가장 센 적 하나 (32 몰아치기 공통 규칙): 대장 > 중장 > 정예 > 졸병, 같으면 남은 체력이 많은 쪽. 순수 (시험).


static func of(foes: Array[Enemy]) -> Enemy:
	var best: Enemy = null
	for en in foes:
		if en == null or en.health == null or en.health.is_dead():
			continue
		if best == null or rank(en) > rank(best) or (rank(en) == rank(best) and en.health.current > best.health.current):
			best = en
	return best


static func rank(en: Enemy) -> int:
	if en.data == null:
		return 0
	return 3 if en.data.is_boss else (2 if en.data.boss_feel != null else (1 if en.data.is_elite else 0))
