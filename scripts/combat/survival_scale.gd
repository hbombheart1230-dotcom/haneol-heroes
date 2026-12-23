class_name SurvivalScale
extends RefCounted
## 끝없는 싸움 바퀴 배율 사본: 적 체력·공격력(맞닿음·공격·이어치기)·걷는 빠르기만 곱한다 (끝 없음, 이 모드만).
## 공격 준비·겨눔·투사체 빠르기 등 예고 쪽은 그대로. 같은 바퀴·같은 적은 한 사본 (데이터 비교가 맞게).

var _cache := {}  # "바퀴:경로" → 사본


## 단계 1이 이 배율인 곡선 (한도 없음, 적장 사냥도 같이 씀).
static func curve(hp: float, damage: float, speed: float) -> DifficultyCurve:
	var c := DifficultyCurve.new()
	c.hp_mult = PackedFloat32Array([1.0, hp])
	c.damage_mult = PackedFloat32Array([1.0, damage])
	c.speed_mult = PackedFloat32Array([1.0, speed])
	c.max_hp_mult = INF
	c.max_damage_mult = INF
	c.max_speed_mult = INF
	return c


func enemy(e: EnemyData, k: int, rounds: SurvivalRounds) -> EnemyData:
	if e == null or (is_equal_approx(rounds.hp(k), 1.0) and is_equal_approx(rounds.damage(k), 1.0) and is_equal_approx(rounds.speed(k), 1.0)):
		return e
	var key := "%d:%s" % [k, e.resource_path if e.resource_path != "" else str(e.get_instance_id())]
	if not _cache.has(key):
		_cache[key] = curve(rounds.hp(k), rounds.damage(k), rounds.speed(k)).scaled(e, 1)
		if _cache.size() > 64:  # 지난 바퀴 사본은 버린다 (살아 있는 적은 자기 사본을 쥐고 있다)
			for old in _cache.keys().slice(0, 16):
				_cache.erase(old)
	return _cache[key]


func formation(f: FormationData, k: int, rounds: SurvivalRounds) -> FormationData:
	if f == null:
		return f
	var c := f.duplicate() as FormationData
	c.member = enemy(f.member, k, rounds)
	return c
