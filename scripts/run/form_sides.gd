class_name FormSides
extends RefCounted
## 변형 고르기 (32, 메인 12-25 forms_pairs_32.md): 한 기술의 두 줄(넓게·많이)이 다 차는 순간, 저절로 붙던 완성 대신
## 금테 패 두 장 — 왼쪽 쓸어버리기(sweep, 떼) · 오른쪽 몰아치기(focus, 센 적 하나) — 중 하나를 고른다. 못 고른 쪽은 그 판에서 안 나온다.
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
