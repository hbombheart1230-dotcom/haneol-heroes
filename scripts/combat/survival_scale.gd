class_name SurvivalScale
extends RefCounted
## 끝없는 싸움 바퀴 배율 사본: 적 체력·공격력(맞닿음·공격·이어치기)·걷는 빠르기만 곱한다 (끝 없음, 이 모드만).
## 능력치 배율과 같은 길(StatBands)로: 무리 동작의 돌격·일제 사격과 성질 공격까지 닿는다 (12-23, 전엔 바탕 공격만).
## 공격 준비·겨눔·투사체 빠르기 등 예고 쪽은 그대로. 같은 바퀴·같은 적은 한 사본 (데이터 비교가 맞게).

var _cache := {}  # "바퀴:경로" → 사본


func enemy(e: EnemyData, k: int, rounds: SurvivalRounds) -> EnemyData:
	if e == null or (is_equal_approx(rounds.hp(k), 1.0) and is_equal_approx(rounds.damage(k), 1.0) and is_equal_approx(rounds.speed(k), 1.0)):
		return e
	var key := "%d:%s" % [k, e.resource_path if e.resource_path != "" else str(e.get_instance_id())]
	if not _cache.has(key):
		_cache[key] = StatBands.scaled(e, &"", 0, false, {"hp": rounds.hp(k), "damage": rounds.damage(k), "move": rounds.speed(k)})
		if _cache.size() > 64:  # 지난 바퀴 사본은 버린다 (살아 있는 적은 자기 사본을 쥐고 있다)
			for old in _cache.keys().slice(0, 16):
				_cache.erase(old)
	return _cache[key]


## 제 전장 원소를 빌린 사본 (겉모습만, 정예): 같은 자료·같은 원소는 한 사본.
func at_home(e: EnemyData, el: BossElementSet) -> EnemyData:
	if e == null or el == null or e.attack_fx == null or e.attack_fx.element != null or not e.attack_fx.stage_element:
		return e
	var key := "home:%d:%s" % [e.get_instance_id(), el.resource_path]
	if not _cache.has(key):
		var c := e.duplicate() as EnemyData
		c.attack_fx = e.attack_fx.at_home(el)
		_cache[key] = c
	return _cache[key]


func formation(f: FormationData, k: int, rounds: SurvivalRounds) -> FormationData:
	if f == null:
		return f
	var c := f.duplicate() as FormationData
	c.member = enemy(f.member, k, rounds)
	return c
