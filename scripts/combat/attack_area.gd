class_name AttackArea
extends RefCounted
## 공격 넓이 배율 (EnemyData.attack_area → EnemyAttack.area_mult): 몸을 줄인 대장 (적장 사냥, FoeHuntBody)의 공격을 같은 비로.
## 공격 목록을 받을 때마다 (EnemyAttack.set_patterns: 처음·단계 넘김·광폭·뽑기) 사본으로 바꾼다. 같은 원본은 늘 같은 사본이라
## "이 공격이 목록에 있나"를 보는 곳들이 그대로 돈다. 배율 1이면 아무것도 안 한다. 바닥 표식·장판·장막도 같은 비로 (fit).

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
			cache[d] = fit(d, a.area_mult, cache)
		out[i] = cache[d]
	return out


## 공격 하나를 k배로: 닿는 넓이 (GiantForm.scaled) + 바닥 표식·장판·장막도 같은 비로 (메인 12-24). 이어 치기도 따라간다.
## made: 원본 → 사본 (같은 장판 자료는 같은 사본 — 장판 수 한도가 자료로 센다).
static func fit(src: EnemyAttackData, k: float, made: Dictionary) -> EnemyAttackData:
	var out := GiantForm.scaled(src, k, 0.0)
	var at := out
	var from := src
	while at and at != from:  # 이어 치기가 제 자신이면 scaled가 원본을 둔다
		at.curtain_radius = from.curtain_radius * k
		at.patch = _patch(from.patch, k, made)
		if from.marks:
			var m := from.marks.duplicate() as BossMarkData
			m.spread = from.marks.spread * k
			m.radius = from.marks.radius * k
			m.band_width = from.marks.band_width * k
			m.patch = _patch(from.marks.patch, k, made)
			at.marks = m
		at = at.follow_up
		from = from.follow_up
	return out


static func _patch(p: GroundPatchData, k: float, made: Dictionary) -> GroundPatchData:
	if p == null:
		return null
	if not made.has(p):
		var c := p.duplicate() as GroundPatchData
		c.radius = p.radius * k
		made[p] = c
	return made[p]
