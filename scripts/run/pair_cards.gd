class_name PairCards
extends RefCounted
## 짝패 (32, 메인 12-25): 완성한 기술의 짝 기술에 점이 하나라도 있으면 다음 손부터 세 장 가운데 한 장이 짝패 (고를 때까지 두 번 더 = 모두 세 번 나온다).
## 한 손에 하나만. 짝패는 큰 변형 더미(major_pool)에 weight 0으로 두고 UpgradeDef.pair = [부르는 기술 칸, 불리는 기술 칸]로 적는다. 순수 계산.

const SHOWN := 3  ## 한 짝패가 손에 나오는 최대 횟수


## 지금 손에 낼 수 있는 짝패들 (아직 안 골랐고 덜 나왔고 부르는 기술이 완성되고 불리는 기술에 점이 있다).
static func ready(b: RunBuild, stacks: Dictionary) -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = []
	if b == null or b.hero == null or b.hero.major_pool == null:
		return out
	for u in b.hero.major_pool.upgrades:
		if u == null or u.pair.size() != 2 or int(stacks.get(u.id, 0)) > 0 or int(b.pair_shown.get(u.id, 0)) >= SHOWN:
			continue
		var caller := b.target_of(u.pair[0]) as SkillDef
		var called := b.target_of(u.pair[1]) as SkillDef
		if caller and called and SkillRows.done(caller) and SkillRows.count(called, &"wide") + SkillRows.count(called, &"many") > 0:
			out.append(u)
	return out


## 손(choices)의 한 자리를 짝패로 바꾼다 (맨 끝 자리 하나, 이미 짝패면 그대로). 바꿨으면 그 짝패, 아니면 null.
## beside = 한 장뿐인 손이면 바꾸지 않고 곁에 놓는다 (적장 사냥: 짝패가 CardAuto로 창 없이 익혀지지 않게, 12-27).
static func mix(b: RunBuild, stacks: Dictionary, choices: Array[UpgradeDef], rng: RandomNumberGenerator, beside: bool = false) -> UpgradeDef:
	if choices.is_empty() or choices.any(func(c: UpgradeDef) -> bool: return c.pair.size() == 2):
		return null
	var ok := ready(b, stacks)
	if ok.is_empty():
		return null
	var pick: UpgradeDef = ok[rng.randi_range(0, ok.size() - 1)]
	if beside and choices.size() == 1:
		choices.append(pick)
	else:
		choices[choices.size() - 1] = pick
	b.pair_shown[pick.id] = int(b.pair_shown.get(pick.id, 0)) + 1
	return pick
