class_name SundialForms
extends RefCounted
## 해시계의 변형 (32): 완성에 더해 고른 하나. 40: 판이 1초에 끝나므로 변형도 그 안에 든다 — 도는 그늘은 첫 바늘에 붙어 함께 돌고,
## 멎은 바늘은 판이 깨지자마자 꽂히게 미리 떠난다 (그때까지 첫 바늘이 굵어지며 알린다, Omen).


static func picked(s: SundialSkill) -> bool:
	return s.turn_ratio > 0.0 or s.stab_ratio > 0.0


## 도는 그늘은 바로, 멎은 바늘은 stab_lead만큼 미리 떠난다. 그 사이 구역을 넘거나 쓰러지면 나오지 않는다.
static func start(ctx: SkillContext, s: SundialSkill, center: Vector2) -> TickDelay:
	var gen := zone_of(ctx)
	var ang := angle_of(ctx)
	if s.turn_ratio > 0.0:
		finish(ctx, s, center, ang)
		return null
	var v := s.vfx_impact
	var sweep := v.piece_sweep if v else 0.9
	var wait := maxf(sweep - SundialFormData.get_default().stab_lead, 0.0)
	Omen.spawn(ctx, s, center, ang, wait)
	return TickDelay.after(ctx.world, wait, func() -> void:
		if zone_of(ctx) == gen:
			finish(ctx, s, center, ang + (v.piece_dir if v else 1.0) * TAU * wait / sweep))


## 지금 구역의 번호 (EnemySpawner.zone_gen): 옛 구역에서 걸어 둔 것이 새 구역에서 치지 않게 견준다. 구역이 없는 판은 0.
static func zone_of(ctx: SkillContext) -> int:
	return CastLife.zone_of(ctx)


## 바늘이 떠나는 각 (SkillContext.sweep과 같은 셈).
static func angle_of(ctx: SkillContext) -> float:
	var f := ctx.player.facing
	return f.angle() if f.length_squared() > 0.0001 else -PI * 0.5


static func finish(ctx: SkillContext, s: SundialSkill, center: Vector2, ang: float = NAN) -> Node2D:
	if not JeongForms.alive(ctx):
		return null
	ang = angle_of(ctx) if is_nan(ang) else ang
	if s.turn_ratio > 0.0:
		return SundialTurnFx.spawn(ctx, s, center, ang, roundi(s.damage * s.turn_ratio))
	var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(center, StrongestFoe.PICK), center))
	return SundialStabFx.spawn(ctx, s, center, ang, foe, roundi(s.damage * s.stab_ratio)) if foe else null


## 멎은 바늘이 떠나기 전의 알림 (그림만, 메인 12-27): 도는 첫 바늘 위에 같은 바늘이 갈수록 굵고 짙게 겹치고, 그림자가 처지며 판에서 떠오른다.
## 떠나는 자리·각·굵기에서 변형이 이어받는다.
class Omen extends Node2D:
	var ctx: SkillContext
	var skill: SundialSkill
	var d := SundialFormData.get_default()
	var start_ang := 0.0
	var dir_sign := 1.0
	var life := 1.0
	var gen := 0
	var _t := 0.0

	static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, ang: float, p_life: float) -> Omen:
		var fx := Omen.new()
		fx.ctx = p_ctx
		fx.skill = s
		fx.start_ang = ang
		fx.dir_sign = s.vfx_impact.piece_dir if s.vfx_impact else 1.0
		fx.life = maxf(p_life, 0.01)
		fx.gen = SundialForms.zone_of(p_ctx)
		p_ctx.add_to_world(fx, at)
		SjBrushMesh.under(fx)
		return fx

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t >= life or not JeongForms.alive(ctx) or SundialForms.zone_of(ctx) != gen:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var sweep := skill.vfx_impact.piece_sweep if skill.vfx_impact else 0.9
		var k := clampf(_t / life, 0.0, 1.0)
		var way := Vector2.from_angle(start_ang + dir_sign * TAU * (_t / sweep))
		var needle := SundialNeedle.new()
		var thick := lerpf(d.omen_thick.x, d.omen_thick.y, k)
		var drop := Vector2(0, d.omen_lift * k)
		needle.add(way * -d.needle_back + drop, way * d.needle_reach + drop, SundialNeedle.SHADOW, thick)
		needle.add(way * -d.needle_back, way * d.needle_reach, Color(1, 1, 1, minf(k * 3.0, 1.0)), thick)
		needle.flush(self)
