class_name CastLife
extends RefCounted
## 늦게 치는 기술의 남은 타가 아직 살아 있나 (32): 영웅이 서 있고 구역이 그대로일 때만. 영웅을 가리지 않는 공통 규칙.


## 영웅이 서 있는 동안만 (쓰러진 뒤에는 나오지도 치지도 않는다).
static func alive(ctx: SkillContext) -> bool:
	return ctx != null and ctx.player != null and is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and not ctx.player.is_dead()


## 지금 구역의 번호 (EnemySpawner.zone_gen): 옛 구역에서 걸어 둔 것이 새 구역에서 치지 않게 견준다. 구역이 없는 판은 0.
static func zone_of(ctx: SkillContext) -> int:
	var sp: Variant = ctx.world.get("spawner") if is_instance_valid(ctx.world) else null
	return (sp as EnemySpawner).zone_gen if is_instance_valid(sp) and sp is EnemySpawner else 0
