class_name HeroCues
extends RefCounted
## 영웅 쪽 계기 (기술 꼴 태그 SkillDef.counter_tags, 광개토 2·3장 중간 셋 — gwanggaeto_2_3_mid_moves.md):
## "big" = 충전·반격처럼 쓰고 나면 긴 빈 칸이 남는 기술 (쓴 시각을 영웅에 적음 → 신라 창 장),
## "gather" = 적을 한 점·한 줄로 끄는 기술 (끌기 판정에 든 적에 시각을 적음 → 요동 돌격 기병). 동료 영웅은 AllyHero 무리.

const BIG_AT := &"hero_big_at"
const PULLED_AT := &"pulled_by_hero_at"


## 기술을 쓰는 순간 (SkillFlow.cast). 영웅 본인만 (동료 영웅의 기술은 적지 않는다).
static func note_cast(p: Player, d: SkillDef) -> void:
	if p and d and "big" in d.counter_tags and not p.has_meta(&"ally_hero"):
		p.set_meta(BIG_AT, EnemyAttack.now_sec())


static func big_at(p: Player) -> float:
	return float(p.get_meta(BIG_AT, -1.0)) if p and is_instance_valid(p) else -1.0


## 끌기 판정에 든 적 (실제로 끌렸는지와 상관없이: 무거운 정예는 덜·안 끌려도 '끌려 들어감'으로 본다).
static func note_pull(en: Enemy, d: SkillDef) -> void:
	if en and d and "gather" in d.counter_tags:
		en.set_meta(PULLED_AT, EnemyAttack.now_sec())


static func pulled_at(e: Enemy) -> float:
	return float(e.get_meta(PULLED_AT, -1.0))


## 원정 동료 영웅이 판에 있는가.
static func ally_present(tree: SceneTree) -> bool:
	return tree != null and tree.get_node_count_in_group(AllyHero.GROUP) > 0
