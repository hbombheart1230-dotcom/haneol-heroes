class_name BranchRule
extends SynergyEffect
## 갈래 고유 규칙 (사용자 12-14 '다'): 갈래마다 '싸우는 법'을 바꾸는 규칙 하나 (예: 순신 물결 = 물살, 칼 = 칼자국).
## 짝 효과 틀(SynergyEffect)을 그대로 쓴다 — 켜지면 BranchRules가 그 갈래의 BranchDef.rule(SynergyDef)을 SynergyState.active에 넣어
## SkillContext.hit → adjust, 탄 명중 → on_projectile_hit로 불린다. 이 규칙의 기술(skills)에 맞은 적에게만, 고른 영웅만 (같이 싸우는 영웅 X).
## 세기는 켜진 뒤 그 갈래 일반 패가 rule_at보다 더 있는 장 수(level)로만 오른다 (범위·개수·시간, 판 밖 성장 없음).

## 이 규칙이 붙는 기술 (SkillDef.id, 예: 물결 = pado·haeil).
@export var skills: Array[StringName] = []
## 패가 규칙을 키운다 (사용자 12-14 '추천'): 그 갈래 패를 가졌으면 규칙 값 하나가 바뀐다. 값은 v()로 읽는다.
@export var twists: Array[RuleTwist] = []


## 규칙 값 prop (가진 패의 꼬임을 차례로 적용). 꼬임이 없는 값도 v()로 읽어도 된다.
func v(prop: StringName) -> Variant:
	var x: Variant = get(prop)
	for t in twists:
		if t and t.mod and t.mod.property == prop and BranchRules.holds(self, t.card):
			x = t.mod.apply_to(x)
	return x


## 패 card가 이 규칙을 바꾸는 꼬임 (없으면 null) — 패 화면 한 줄.
func twist_of(card: StringName) -> RuleTwist:
	for t in twists:
		if t and t.card == card:
			return t
	return null


## 지금 단계 (0부터, BranchRules.refresh가 센다).
func level() -> int:
	return BranchRules.level_of(self)


## 이 명중이 이 규칙 몫인지: 규칙 기술이고 고른 영웅의 명중.
func mine(ctx: SkillContext) -> bool:
	return UpgradeFormsData.get_default().rules_on and ctx != null and ctx.skill != null and skills.has(ctx.skill.id) and ctx.player != null \
		and not ctx.player.has_meta(&"ally_hero")


## 지휘관 (정예·중장·대장 느낌): 밀리지 않고 칼자국 터짐이 약하다.
static func commander(en: Enemy) -> bool:
	if en == null or en.data == null:
		return false
	return en.data.is_elite or en.data.super_armor or en.data.boss_feel != null \
		or (en.reaction != null and en.reaction.tier != HitReaction.Tier.TRASH)


static func boss(en: Enemy) -> bool:
	return en != null and en.data != null and en.data.is_boss
