class_name FormSides
extends RefCounted
## 변형 고르기 (32, 메인 12-25 forms_pairs_32.md): 한 기술의 두 줄(넓게·많이)이 다 차면 바로 다음 손에
## 금테 패 두 장 — 왼쪽 쓸어버리기(sweep, 떼) · 오른쪽 몰아치기(focus, 센 적 하나) — 이 반드시 한 번 뜬다 (고르기 몫을 쓰지 않는다, owed).
## 다 찬 것만으로는 아무것도 안 붙는다 (사용자 12-27). 못 고른 쪽은 그 판에서 안 나온다.
## 영웅 자료가 큰 변형 더미(major_pool)에 같은 기술 칸(form_of) 변형 패 둘을 side로 적어 두면 켜진다. 없는 영웅은 예전 저절로 붙는 완성 그대로.
## 순수 계산 (게임·시뮬 같은 길).

const SWEEP := &"sweep"
const FOCUS := &"focus"


## 그 기술 칸의 변형 두 장 [쓸어버리기, 몰아치기] (둘이 다 있어야 켜진다, 아니면 빈 배열).
static func cards(hero: HeroData, slot: StringName) -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = []
	if hero == null or hero.major_pool == null:
		return out
	var sw: UpgradeDef = null
	var fo: UpgradeDef = null
	for u in hero.major_pool.upgrades:
		if u and u.form_of == slot:
			if u.side == SWEEP:
				sw = u
			elif u.side == FOCUS:
				fo = u
	if sw and fo:
		out.append(sw)
		out.append(fo)
	return out


## 이 기술 칸이 변형 고르기로 완성되나.
static func sided(hero: HeroData, slot: StringName) -> bool:
	return not cards(hero, slot).is_empty()


## 이 칸의 변형을 이미 골랐나 (그 판 stacks에 쓸어버리기나 몰아치기가 있다).
static func chosen(hero: HeroData, slot: StringName, stacks: Dictionary) -> bool:
	for u in cards(hero, slot):
		if int(stacks.get(u.id, 0)) > 0:
			return true
	return false


## 변형의 바탕: 두 변형이 함께 딛는 완성 (auto인데 어느 쪽도 아닌 셋째 패, 없으면 null). 변형을 고르는 순간 먼저 얹힌다.
static func base_of(hero: HeroData, slot: StringName) -> UpgradeDef:
	if hero == null or hero.major_pool == null:
		return null
	for u in hero.major_pool.upgrades:
		if u and u.auto and u.side == &"" and u.form_of == slot:
			return u
	return null


## 다 찼는데 변형 손이 아직 한 번도 안 뜬 칸 (없으면 &""): 그 손은 고르기 몫이 없어도 열린다 (RunOffers).
static func owed(b: RunBuild) -> StringName:
	for slot in b.pending_forms:
		if int(b.form_shown.get(slot, 0)) <= 0:
			return slot
	return &""


const SHOWN := 3  ## 변형 두 장이 손에 나오는 최대 횟수 (고를 때까지 두 번 더 = 모두 세 번)


## 손(choices)을 변형 손으로 바꾼다: [쓸어버리기, 몰아치기, 평소 패 하나(원래 손의 첫 평소 패)]. 바꿨으면 그 기술 칸, 아니면 &"".
## 변형을 고르면 닫히고, 평소 패를 고르면 다음 손에 다시 (SHOWN번까지). 변형과 짝패가 겹치면 변형이 먼저.
## 아직 한 번도 안 뜬 칸(owed)이 먼저이고, 그 손은 평소 패가 바닥나 비었어도 변형 두 장으로 열린다.
static func mix(b: RunBuild, choices: Array[UpgradeDef]) -> StringName:
	if b == null:
		return &""
	var first := owed(b)
	if choices.is_empty() and first == &"":
		return &""
	var slots: Array[StringName] = b.pending_forms
	if first != &"":
		slots = [first]
	for slot in slots:
		if int(b.form_shown.get(slot, 0)) >= SHOWN or b.form_taken.has(slot):
			continue
		var two := cards(b.hero, slot)
		if two.is_empty():
			continue
		var normal: UpgradeDef = choices.filter(func(c: UpgradeDef) -> bool: return c.side == &"" and c.pair.is_empty()).front() if choices.any(func(c: UpgradeDef) -> bool: return c.side == &"" and c.pair.is_empty()) else null
		choices.clear()
		choices.append(two[0])
		choices.append(two[1])
		if normal:
			choices.append(normal)
		b.form_shown[slot] = int(b.form_shown.get(slot, 0)) + 1
		return slot
	return &""
