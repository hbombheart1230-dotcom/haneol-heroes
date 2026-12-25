class_name StrongestFoe
extends RefCounted
## 가장 센 적 하나 (32 몰아치기 공통 규칙): 대장 > 중장 > 정예 > 졸병, 같으면 남은 체력이 많은 쪽. 순수 (시험).
## 졸병뿐이면 가장 빽빽한 자리의 졸병 (둘레 CROWD px 안에 적이 가장 많은 쪽, 같으면 체력).

const CROWD := 90.0


static func of(foes: Array[Enemy]) -> Enemy:
	var live: Array[Enemy] = []
	var top := 0
	for en in foes:
		if en != null and en.health != null and not en.health.is_dead():
			live.append(en)
			top = maxi(top, rank(en))
	var best: Enemy = null
	var most := -1
	for en in live:
		if rank(en) < top:
			continue
		var near := 0 if top > 0 else crowd(en, live)
		if best == null or near > most or (near == most and en.health.current > best.health.current):
			best = en
			most = near
	return best


static func crowd(en: Enemy, foes: Array[Enemy]) -> int:
	var n := 0
	for o in foes:
		n += 1 if o != en and o.global_position.distance_to(en.global_position) <= CROWD else 0
	return n


static func rank(en: Enemy) -> int:
	if en.data == null:
		return 0
	return 3 if en.data.is_boss else (2 if en.data.boss_feel != null else (1 if en.data.is_elite else 0))
