class_name HomeSummonCast
extends RefCounted
## 주인 영웅 기술 한 번 (같이 싸우는 영웅 AllyHero가 부른다): 그 영웅 자리에서, 가장 가까운 우두머리(없으면 적)를 향해
## 주인 영웅의 기술을 다 모은 세기로 쓴다. 고른 영웅이 기술을 쓰는 길(SkillCaster.cast) 그대로 — 시전 동작·성장 단계·
## 칼 박힘·몸 돌림·소리 겹이 같다 (사용자 12-10 '불려 온 영웅이 옛날 판'). 기술도 그 영웅이 쥔 것 그대로 (12-24 '실제 쓰는 영웅 그대로 불러,
## 중간에 건드리지 말고'): 부르기만의 피해 배율·모습 단계·변형·갑옷 규칙이 없다. 컷인은 주인 영웅 카드로 (누가 왔는지).


## 쓴 진행 상태 (끝나지 않았으면 caster가 굴린다, 고른 영웅 기술과 같게). 쓸 수 없으면 null.
## slot: 쓸 기술의 칸 (SkillCaster.Slot, HomeSummonEntry.slot).
static func cast(caster: SkillCaster, home: HeroData, charge: float, slot: int = SkillCaster.Slot.CHARGE) -> SkillRun:
	if caster == null or caster.player == null or caster.player.is_dead():
		return null
	var d := caster.def_of(slot as SkillCaster.Slot)
	if d == null:
		return null
	var tree := caster.get_tree() if caster.is_inside_tree() else null
	SkillCutin.play(tree, d, home, true)
	var dir := aim_dir(caster._context())
	if dir != Vector2.ZERO:
		caster.player.facing = dir  # 몸만 적 쪽으로. 겨눔은 끌지 않고 뗀 고른 영웅과 같다 (끈 것으로 치면 낙뢰·화폭·성좌진의 자리가 달라졌다, 검토 12-24)
	return caster.cast(slot as SkillCaster.Slot, charge)


## 겨눌 쪽: 가장 가까운 우두머리, 없으면 가장 가까운 적. 적이 없으면 ZERO (영웅이 보던 쪽).
static func aim_dir(ctx: SkillContext) -> Vector2:
	var best := target(ctx)
	if best == null or ctx.player.global_position.distance_to(best.global_position) < 1.0:
		return Vector2.ZERO
	return (best.global_position - ctx.player.global_position).normalized()


## 겨눌 적: 우두머리 > 중간 우두머리(boss_feel) > 그 밖의 적, 같은 급이면 가장 가까운 것. 없으면 null.
static func target(ctx: SkillContext) -> Enemy:
	var from := ctx.player.global_position
	var best: Enemy = null
	var best_d := INF
	var best_rank := -1
	for e in ctx.enemies():
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null or en.health == null or en.health.is_dead():
			continue
		var rank := 0 if en.data == null else (2 if en.data.is_boss else (1 if en.data.boss_feel else 0))
		var dist := from.distance_to(en.global_position)
		if rank > best_rank or (rank == best_rank and dist < best_d):
			best = en
			best_d = dist
			best_rank = rank
	return best


## caster 자리에서 겨눌 적.
static func target_of(caster: SkillCaster) -> Enemy:
	if caster == null or caster.player == null:
		return null
	return target(caster._context())
