class_name SkillRows
extends RefCounted
## 두 줄 셈 (30 시제품, 사용자 12-25 "넓게도 많이도 스킬이 바뀔 텐데 단계는 어떻게 계산해?"): 기술마다 넓게 셋 · 많이 셋. 단계는 없다.
## 모습 값 하나(SkillDef.vfx_level)에 셋을 담아 그림 쪽 코드는 그대로 둔다:
##   크기·굵기 (GrowthStep.k, SkillGrowthData의 크기) = 넓게 장 수 · 획 수 (GrowthStep.n, 입자 수) = 많이 장 수 · 나머지 화려함 (stage_of) = 다 채운 줄 수.
## 패 0장은 0 그대로 = 지금의 0장 모습. 담지 않은 값(다른 영웅)은 예전처럼 읽는다.

const FLAG := 1 << 20
const TOP := 4   ## 어려움·지옥의 완성 모습 칸


## 한 줄의 장 수 (난이도마다 셋이나 넷, SkillGrowthData.row_full_by_mode).
static func full() -> int:
	return SkillGrowthData.get_default().row_full()


static func packed(level: int) -> bool:
	return level >= FLAG


static func pack(flair: int, wide: int, many: int) -> int:
	return FLAG | (many << 16) | (wide << 8) | flair


static func flair_of(level: int) -> int:
	return level & 0xff


static func wide_of(level: int) -> int:
	return (level >> 8) & 0xff


static func many_of(level: int) -> int:
	return (level >> 16) & 0xf


## 완성의 그림도 네 장 끝의 밝기와 겹으로 (끝 칸은 세 겹에 밝기까지 올라 먹이 흰빛·하늘빛으로 떴다, 메인 12-26). 크기 칸은 그대로.
static func calm(level: int) -> int:
	return pack(mini(flair_of(level), 2), wide_of(level), many_of(level)) if packed(level) else level


static func count(sk: SkillDef, row: StringName) -> int:
	return int(sk.get_meta(row, 0)) if sk else 0


static func done(sk: SkillDef) -> bool:
	return count(sk, &"wide") >= full() and count(sk, &"many") >= full()


## 이 기술의 모습 값. 완성이면 셋 다 이 난이도의 끝 칸 (보통 3, 어려움·지옥 4).
static func level_for(wide: int, many: int) -> int:
	if wide + many <= 0:
		return 0
	var n := full()
	if wide >= n and many >= n:
		var end := mini(TOP, SkillGrowthData.get_default().mode_cap())
		return pack(end, maxi(end, n), maxi(end, n))
	return pack(2 if wide >= n or many >= n else 1, mini(wide, n), mini(many, n))


## 패가 건드리는 기술 (두 줄 패만, 아니면 null).
static func skill_of(b: RunBuild, u: UpgradeDef) -> SkillDef:
	return b.target_of(u.mods[0].target) as SkillDef if b and u and u.row != &"" and not u.mods.is_empty() else null


## 한 장 올린다. 둘 다 차는 순간 변형이 있는 칸은 변형 고르기를 기다리고 (저절로 붙는 것 없음, 사용자 12-27 "6번째 자동 변형은 빼자"),
## 변형이 없는 칸이면 저절로 붙을 완성을 돌려준다 (없으면 null).
static func add(b: RunBuild, u: UpgradeDef) -> UpgradeDef:
	var sk := skill_of(b, u)
	if sk == null:
		return null
	var was := done(sk)
	sk.set_meta(u.row, count(sk, u.row) + 1)
	sk.vfx_level = level_for(count(sk, &"wide"), count(sk, &"many"))
	if was or not done(sk):
		return null
	if FormSides.sided(b.hero, u.mods[0].target):
		if not b.form_taken.has(u.mods[0].target):
			b.pending_forms.append(u.mods[0].target)
		return null
	return finish_of(b, u)


## 이 기술의 완성 (큰 변형 하나, UpgradeDef.auto).
static func finish_of(b: RunBuild, u: UpgradeDef) -> UpgradeDef:
	if b == null or b.hero == null or b.hero.major_pool == null or u.mods.is_empty():
		return null
	for m in b.hero.major_pool.upgrades:
		if m and m.auto and m.form_of == u.mods[0].target:
			return m
	return null


## steps장 고르면 완성이 저절로 붙는 패인가 (금테). 변형을 고르는 칸의 마지막 장은 평소 패 그대로 (이름·테두리).
static func completes(b: RunBuild, u: UpgradeDef, steps: int) -> bool:
	var sk := skill_of(b, u)
	if sk == null or done(sk) or FormSides.sided(b.hero, u.mods[0].target):
		return false
	var other := &"many" if u.row == &"wide" else &"wide"
	return count(sk, other) >= full() and count(sk, u.row) + steps >= full()


## 이 영웅이 두 줄 셈인가 (저절로 붙는 큰 변형이 있으면).
static func on(h: HeroData) -> bool:
	return h != null and h.major_pool != null and h.major_pool.upgrades.any(func(m: UpgradeDef) -> bool: return m and (m.auto or m.side != &""))  # 변형 고르기(32)로 완성하는 영웅도 두 줄 셈


## 적힌 패 u를 이 판의 두 줄에 맞춘다 (적장 연전 표처럼 옛 틀로 적힌 것): 큰 변형·꺼 둔 패이거나 줄이 찼으면 그 기술의 다른 줄,
## 그것도 찼으면 아직 자리가 있는 다른 기술의 줄. 어디에도 자리가 없으면 null.
static func place(b: RunBuild, u: UpgradeDef, stacks: Dictionary) -> UpgradeDef:
	var major := b.hero.major_pool != null and b.hero.major_pool.upgrades.has(u)
	if u.row == &"" and not major and (u.weight > 0.0 or u.mods.is_empty() or not u.mods[0].target in [&"tap", &"dash", &"charge", &"counter", &"kit"]):
		return u
	var open := func(c: UpgradeDef) -> bool: return c and c.row != &"" and c.weight > 0.0 and int(stacks.get(c.id, 0)) < full()
	if not major and open.call(u):
		return u
	var slot: StringName = u.form_of if major else u.mods[0].target
	var room: Array = b.hero.upgrade_pool.upgrades.filter(open)
	var same := room.filter(func(c: UpgradeDef) -> bool: return c.mods[0].target == slot)
	return same[0] if not same.is_empty() else (room[0] if not room.is_empty() else null)


## 두 줄을 다 채운 기술이 하나라도 있나 (고른 장 수로만 센다).
static func any_done(pool: UpgradePool, stacks: Dictionary) -> bool:
	var filled := {}
	for c in pool.upgrades:
		if c and c.row != &"" and not c.mods.is_empty():
			var slot: StringName = c.mods[0].target
			filled[slot] = int(filled.get(slot, 0)) + mini(int(stacks.get(c.id, 0)), full())
	return filled.values().any(func(n: int) -> bool: return n >= full() * 2)


## 이 패의 뽑기 배율: 덤을 받는 기술의 두 패면 row_pull, 아니면 1.
static func pull_of(pool: UpgradePool, u: UpgradeDef, stacks: Dictionary) -> float:
	var g := SkillGrowthData.get_default()
	var k := g.row_pull()
	if u.row == &"" or u.mods.is_empty() or is_equal_approx(k, 1.0):
		return 1.0
	return k if u.mods[0].target in pulled(pool, stacks) else 1.0


## 덤을 받는 기술 칸들: 찬 점(두 줄 합)이 row_pull_from 이상이고 아직 안 끝난 것. row_pull_top이면 그 가운데 가장 많이 모은 하나,
## 같으면 먼저 모으기 시작한 쪽 (stacks는 고른 차례대로 쌓인다). 완성되면 빠지므로 바로 다음 기술로 넘어간다.
static func pulled(pool: UpgradePool, stacks: Dictionary) -> Array[StringName]:
	var g := SkillGrowthData.get_default()
	var slot_of := {}
	for c in pool.upgrades:
		if c and c.row != &"" and not c.mods.is_empty():
			slot_of[c.id] = c.mods[0].target
	var filled := {}  # 기술 칸 → 찬 점, 모으기 시작한 차례
	for id in stacks:
		if slot_of.has(id) and int(stacks[id]) > 0:
			filled[slot_of[id]] = int(filled.get(slot_of[id], 0)) + int(stacks[id])
	var out: Array[StringName] = []
	for slot: StringName in filled:
		var n := int(filled[slot])
		if n < g.row_pull_from or n >= full() * 2:
			continue
		if not g.row_pull_top:
			out.append(slot)
		elif out.is_empty() or n > int(filled[out[0]]):
			out = [slot]
	return out
