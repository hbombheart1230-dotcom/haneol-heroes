class_name AttackArea
extends RefCounted
## 공격 넓이 배율 (EnemyData.attack_area → EnemyAttack.area_mult): 몸을 줄인 대장 (적장 사냥, FoeHuntBody)의 공격을 같은 비로.
## 공격 목록을 받을 때마다 (EnemyAttack.set_patterns: 처음·단계 넘김·광폭·뽑기) 사본으로 바꾼다. 같은 원본은 늘 같은 사본이라
## "이 공격이 목록에 있나"를 보는 곳들이 그대로 돈다. 배율 1이면 아무것도 안 한다.

const CACHE := &"attack_area_cache"


static func sized(a: EnemyAttack, list: Array) -> Array:
	if a == null or is_equal_approx(a.area_mult, 1.0):
		return list
	var cache: Dictionary = a.get_meta(CACHE, {})
	a.set_meta(CACHE, cache)
	var out := list.duplicate()  # 같은 형의 배열로
	for i in out.size():
		var d: EnemyAttackData = out[i]
		if d == null or cache.values().has(d):  # 이미 줄인 사본
			continue
		if not cache.has(d):
			cache[d] = GiantForm.scaled(d, a.area_mult, 0.0)
		out[i] = cache[d]
	return out
