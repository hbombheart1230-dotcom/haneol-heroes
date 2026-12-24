class_name FormPick
extends RefCounted
## 형 고르기 (사용자 12-13 '추천' 1): 큰 변형 중 form_of(기술 칸)가 있는 것은 그 칸마다 하나만 가진다.
## 정예 처치 → 아직 형을 고르지 않은 칸 하나를 뽑아 그 칸의 형을 모두 띄운다 (보통 둘). 고르면 같은 칸 다른 형은 닫힘.
## 형이 없는 영웅(form_of 빈 더미)·규칙 끔(UpgradeFormsData.forms_on)이면 예전 UpgradePool.roll 그대로. 순수 계산 (게임·시뮬 같은 길).
## 갈래 잠금 (12-16 메인 1a): 큰 변형도 UpgradeDef.branch(그 기술의 갈래)를 가진다. lock_pool(영웅 일반 패 더미)이 다른 갈래로 잠겼으면
## 그 갈래 큰 변형·형 칸은 뜨지 않는다 (BranchLock.blocks — 일반 패와 같은 규칙).


## 그 칸에서 이미 고른 형 (없으면 null).
static func taken(pool: UpgradePool, slot: StringName, stacks: Dictionary) -> UpgradeDef:
	if pool == null or slot == &"":
		return null
	for u in pool.upgrades:
		if u and u.form_of == slot and int(stacks.get(u.id, 0)) > 0:
			return u
	return null


## 이 큰 변형이 닫혔나 (같은 칸의 다른 형을 이미 골랐다). 규칙을 끄면 닫히지 않는다.
static func closed(pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> bool:
	if u == null or u.form_of == &"" or not UpgradeFormsData.get_default().forms_on or CardFree.on:  # 곁 모드: 한 칸의 형을 다 익힌다
		return false
	var t := taken(pool, u.form_of, stacks)
	return t != null and t != u


## 같은 칸의 다른 형들 (패 화면 "고르면 … 닫힘" 줄).
static func siblings(pool: UpgradePool, u: UpgradeDef) -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = []
	if pool == null or u == null or u.form_of == &"":
		return out
	for o in pool.upgrades:
		if o and o != u and o.form_of == u.form_of:
			out.append(o)
	return out


## 아직 형을 고르지 않은 칸들 (더미 차례). lock_pool이 잠겨 닫힌 갈래의 형은 빼고.
static func open_slots(pool: UpgradePool, stacks: Dictionary, lock_pool: UpgradePool = null) -> Array[StringName]:
	var out: Array[StringName] = []
	if pool == null:
		return out
	for u in pool.upgrades:
		if u and u.weight > 0.0 and u.form_of != &"" and not out.has(u.form_of) and not shut(lock_pool, u, stacks) \
				and (int(stacks.get(u.id, 0)) <= 0 if CardFree.on else taken(pool, u.form_of, stacks) == null):  # 곁 모드: 안 익힌 형이 남은 칸
			out.append(u.form_of)
	return out


## 큰 변형 고르기 하나에 띄울 패. 형 규칙이 켜져 있고 형이 있는 더미면: 남은 칸 하나(무작위)의 형 모두 + 자리가 남으면
## 형이 아닌 큰 변형. 아니면 예전 roll. lock_pool = 영웅 일반 패 더미 (갈래 잠금을 본다, 없으면 잠금 없음).
static func roll(pool: UpgradePool, rng: RandomNumberGenerator, stacks: Dictionary, count: int,
		lock_pool: UpgradePool = null) -> Array[UpgradeDef]:
	if pool == null:
		return [] as Array[UpgradeDef]
	var slots := open_slots(pool, stacks, lock_pool)
	if not UpgradeFormsData.get_default().forms_on or not _has_forms(pool):
		return pool.roll(rng, stacks, count, func(u: UpgradeDef) -> bool: return not shut(lock_pool, u, stacks))
	var out: Array[UpgradeDef] = []
	if not slots.is_empty():
		var slot := busiest(slots, lock_pool, stacks, rng)
		for u in pool.upgrades:
			if u and u.weight > 0.0 and u.form_of == slot and not shut(lock_pool, u, stacks) and (not CardFree.on or int(stacks.get(u.id, 0)) <= 0):
				out.insert(rng.randi_range(0, out.size()), u)  # 형 순서도 굴린다 (늘 예전 형이 왼쪽이지 않게, 첫 장 고르는 시뮬도 둘 다)
	for u in pool.upgrades:  # 형이 아닌 큰 변형 (있으면)
		if out.size() >= count:
			break
		if u and u.weight > 0.0 and u.form_of == &"" and int(stacks.get(u.id, 0)) < u.max_stacks and not shut(lock_pool, u, stacks):
			out.append(u)
	return out


## 패를 가장 많이 모은 기술 칸 (같으면 무작위). 정예 큰 변형은 그 기술의 것 (패 v4, 12-24 C3). lock_pool = 영웅 일반 패 더미.
static func busiest(slots: Array[StringName], lock_pool: UpgradePool, stacks: Dictionary, rng: RandomNumberGenerator) -> StringName:
	var best: Array[StringName] = []
	var top := -1
	for s in slots:
		var n := 0
		if lock_pool:
			for u in lock_pool.upgrades:
				if u and int(stacks.get(u.id, 0)) > 0:
					for m in u.mods:
						if m and m.target == s:
							n += int(stacks.get(u.id, 0))
							break
		if n > top:
			top = n
			best = [s]
		elif n == top:
			best.append(s)
	return best[rng.randi_range(0, best.size() - 1)]


## 이 큰 변형이 다른 갈래로 잠겨 닫혔나 (lock_pool 없으면 늘 아님).
static func shut(lock_pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> bool:
	return lock_pool != null and BranchLock.blocks(lock_pool, u, stacks)


static func _has_forms(pool: UpgradePool) -> bool:
	for u in pool.upgrades:
		if u and u.form_of != &"":
			return true
	return false
