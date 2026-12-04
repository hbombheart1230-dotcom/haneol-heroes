class_name HeroCues
extends RefCounted
## 영웅 쪽 계기 (기술 꼴 태그 SkillDef.counter_tags, 광개토 2·3장 중간 셋 — gwanggaeto_2_3_mid_moves.md):
## "big" = 충전·반격처럼 쓰고 나면 긴 빈 칸이 남는 기술 (쓴 시각을 영웅에 적음 → 신라 창 장),
## "gather" = 적을 한 점·한 줄로 끄는 기술 (끌기 판정에 든 적에 시각을 적음 → 요동 돌격 기병). 동료 영웅은 AllyHero 무리.

const BIG_AT := &"hero_big_at"
const PULLED_AT := &"pulled_by_hero_at"


## 기술을 쓰는 순간 (SkillFlow.cast). 영웅 본인만 (동료 영웅의 기술은 적지 않는다).
static func note_cast(who: Variant, d: SkillDef) -> void:  # 형 없음 (note_*): 늦게 불려 풀린 노드가 와도 멈추지 않게
	var p := MetaRef.valid(who) as Player
	if p and d and "big" in d.counter_tags and not p.has_meta(&"ally_hero"):
		p.set_meta(BIG_AT, EnemyAttack.now_sec())


static func big_at(p: Player) -> float:
	return float(p.get_meta(BIG_AT, -1.0)) if p and is_instance_valid(p) else -1.0


## 끌기 판정에 든 적 (실제로 끌렸는지와 상관없이: 무거운 정예는 덜·안 끌려도 '끌려 들어감'으로 본다).
static func note_pull(who: Variant, d: SkillDef) -> void:
	var en := MetaRef.valid(who) as Enemy
	if en and d and "gather" in d.counter_tags:
		en.set_meta(PULLED_AT, EnemyAttack.now_sec())


static func pulled_at(e: Enemy) -> float:
	return float(e.get_meta(PULLED_AT, -1.0))


## 원정 동료 영웅이 판에 있는가.
static func ally_present(tree: SceneTree) -> bool:
	return tree != null and tree.get_node_count_in_group(AllyHero.GROUP) > 0


## 적에 붙는 지속 기술(counter_tags "attach": 세종 정음진 고리·사임당 풀벌레)이 이 적에 붙어 있다 (매 틱 부름).
## 0.3초 넘게 끊기면 새로 붙은 것으로 본다.
const ATTACH_FIRST := &"hero_attach_first"
const ATTACH_LAST := &"hero_attach_last"


static func note_attach(who: Variant, d: SkillDef) -> void:
	var en := MetaRef.valid(who) as Enemy
	if en == null or d == null or not ("attach" in d.counter_tags):
		return
	var now := EnemyAttack.now_sec()
	if now - float(en.get_meta(ATTACH_LAST, -9.0)) > 0.3:
		en.set_meta(ATTACH_FIRST, now)
	en.set_meta(ATTACH_LAST, now)


## [처음 붙은 시각, 붙어 있은 초] (안 붙어 있으면 [-1, 0]).
static func attached(e: Enemy) -> Array:
	var now := EnemyAttack.now_sec()
	if now - float(e.get_meta(ATTACH_LAST, -9.0)) > 0.3:
		return [-1.0, 0.0]
	var first := float(e.get_meta(ATTACH_FIRST, now))
	return [first, now - first]


## 4타 마무리(탭 기술)를 쓴 시각 (SkillFlow.cast). 마무리 고리가 그냥 사라진 것(연타 끊김·내닫기)과 가른다.
const FIN_CAST_AT := &"hero_finisher_cast_at"


static func note_finisher(who: Variant) -> void:
	var p := MetaRef.valid(who) as Player
	if p and not p.has_meta(&"ally_hero"):
		p.set_meta(FIN_CAST_AT, EnemyAttack.now_sec())
