class_name SundialForms
extends RefCounted
## 해시계의 바늘이 다 돌고 판이 깨진 뒤의 끝마무리 (32): 완성 '남는 그늘'에 더해 고른 변형 하나. 도는 동안은 바늘이 미리 굵어지며 알린다 (Omen).


static func picked(s: SundialSkill) -> bool:
	return s.turn_ratio > 0.0 or s.stab_ratio > 0.0


## 순수: 마지막 바퀴가 끝난 뒤 변형의 마지막 타까지 (초): 그늘이 다 돎 · 바늘이 꽂힘.
static func last_hit(s: SundialSkill) -> float:
	var d := SundialFormData.get_default()
	return d.wait + (d.turn_grow + d.turn_time if s.turn_ratio > 0.0 else d.stab_rise + d.stab_hold + d.stab_fall)


## 마지막 바퀴가 끝나면 finish. 그 사이 구역을 넘거나 쓰러지면 나오지 않는다.
static func start(ctx: SkillContext, s: SundialSkill, center: Vector2, turns: int) -> TickDelay:
	var sweep := s.vfx_impact.piece_sweep if s.vfx_impact else 0.9
	var gen := zone_of(ctx)
	var ang := angle_of(ctx)
	Omen.spawn(ctx, s, center, ang, sweep * turns)
	return TickDelay.after(ctx.world, sweep * turns + SundialFormData.get_default().wait, func() -> void:
		if zone_of(ctx) == gen:
			finish(ctx, s, center, ang))


## 지금 구역의 번호 (EnemySpawner.zone_gen): 옛 구역에서 걸어 둔 것이 새 구역에서 치지 않게 견준다. 구역이 없는 판은 0.
static func zone_of(ctx: SkillContext) -> int:
	return CastLife.zone_of(ctx)


## 바늘이 떠나는 각 (SundialSkill·SundialShade와 같은 셈): 변형은 바늘이 다 돌고 선 그 각에서 이어 간다.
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


## 판이 도는 동안의 알림 (그림만, 메인 12-27): 도는 바늘 위에 같은 바늘이 갈수록 굵고 짙게 겹친다.
## 도는 그늘은 바늘 뒤로 그늘이 점점 넓게 벌어지고, 멎은 바늘은 그림자가 처지며 판에서 떠오른다. 끝난 자리·각·굵기에서 변형이 이어받는다.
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
		if _t >= life + d.wait or not JeongForms.alive(ctx) or SundialForms.zone_of(ctx) != gen:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var sweep := skill.vfx_impact.piece_sweep if skill.vfx_impact else 0.9
		var k := clampf(_t / life, 0.0, 1.0)
		var way := Vector2.from_angle(start_ang + dir_sign * TAU * (fposmod(_t / sweep, 1.0) if _t < life else 0.0))
		var needle := SundialNeedle.new()
		var thick := lerpf(d.omen_thick.x, d.omen_thick.y, k)
		if skill.turn_ratio > 0.0:
			SundialTurnFx.wake(self, skill, way.angle(), dir_sign, d.omen_wake * k, Color(d.wake_color, d.wake_color.a * k))
		else:
			var drop := Vector2(0, d.omen_lift * k)
			needle.add(way * -d.needle_back + drop, way * d.needle_reach + drop, SundialNeedle.SHADOW, thick)
		needle.add(way * -d.needle_back, way * d.needle_reach, Color(1, 1, 1, minf(k * 3.0, 1.0)), thick)
		needle.flush(self)
