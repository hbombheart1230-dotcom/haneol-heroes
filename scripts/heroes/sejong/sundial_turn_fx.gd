class_name SundialTurnFx
extends Node2D
## 해시계 쓸어버리기 '도는 그늘' (32, 메인 12-26): 판이 깨진 자리에서 완성의 그 바늘(SundialNeedle)이 길게 뻗어 한 바퀴 쓴다.
## 지나는 순간 닿은 적마다 한 번 맞고, 졸병은 제자리에서 젖혀지며 느려진다. 바닥 층 (몸을 덮지 않음), 끝에 고리가 남지 않는다. 그리기 하나.

var ctx: SkillContext
var damage := 0
var d: SundialFormData
var start_ang := 0.0
var dir_sign := 1.0
var hits := 0
var _t := 0.0
var _done := {}
var _from := 0.0  # 지난 틱까지 돈 각


static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, p_damage: int) -> SundialTurnFx:
	var fx := SundialTurnFx.new()
	fx.ctx = p_ctx
	fx.damage = p_damage
	fx.d = SundialFormData.get_default()
	fx.dir_sign = s.vfx_impact.piece_dir if s.vfx_impact else 1.0
	fx.start_ang = p_ctx.player.facing.angle() if p_ctx.player.facing.length_squared() > 0.0001 else -PI * 0.5
	p_ctx.add_to_world(fx, at)
	SjBrushMesh.under(fx)
	return fx


## 순수: age초에 바늘 그늘이 돈 각 (0~TAU). 천천히 떼어 빠르게 돌고 끝에서 멎는다.
func turned(age: float) -> float:
	var k := clampf((age - d.turn_grow) / d.turn_time, 0.0, 1.0)
	return TAU * k * k * (3.0 - 2.0 * k)


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	if _t >= d.turn_grow and _t - delta < d.turn_grow + d.turn_time:  # 다 돌면 그만 친다 (스러지는 그늘은 치지 않음)
		_cut(turned(_t))
	queue_redraw()
	if _t >= d.turn_grow + d.turn_time + d.turn_fade:
		queue_free()


## 그늘이 지금 지나는 각의 적 (적마다 한 번): 지난 틱부터 돈 만큼 + 바늘의 두께(turn_band)만큼 뒤까지. 이미 지나간 자리로 들어온 적은 안 맞는다.
func _cut(gone: float) -> void:
	var fresh := 0
	for en in ctx.enemies_in_radius(global_position, d.turn_reach):
		var id := en.get_instance_id()
		if _done.has(id) or not en.health.is_alive():
			continue
		var off := en.global_position - global_position
		if off.length() > d.turn_reach:  # 다른 변형과 같은 자: 몸 가운데까지
			continue
		var at := SweepRun.delay_of(global_position, en.global_position, start_ang, dir_sign, TAU)
		var under := off.length() <= en.body_radius * en.size_mult  # 바늘 뿌리를 밟고 선 적은 각과 상관없이
		if not under and ((at > gone and gone < TAU) or at < _from - d.turn_band):
			continue
		_done[id] = true
		if CritterSwat.is_boss_tier(en) or not JeongForms.strike(ctx, en, damage, false):  # 떼의 몫: 대장·중장은 지나간다
			continue
		hits += 1
		fresh += 1
		if en.health.is_alive():
			en.slow(d.turn_slow, d.turn_slow_time)
			if en.reaction:
				en.reaction.swell(d.turn_flinch, off.orthogonal() * -dir_sign)
	_from = gone
	if fresh > 0:
		ctx.shake(d.turn_shake)


func _draw() -> void:
	var a := clampf(1.0 - (_t - d.turn_grow - d.turn_time) / d.turn_fade, 0.0, 1.0)
	var grow := 1.0 - pow(1.0 - clampf(_t / d.turn_grow, 0.0, 1.0), 3.0)
	var needle := SundialNeedle.new()
	var now := turned(_t)
	for i in range(d.turn_trails, -1, -1):  # 뒤에 끌리는 잔상 → 바늘 (완성의 바늘과 같은 셈)
		var back := now - d.turn_gap * i
		if i == 0 or back >= 0.0:
			needle.add(Vector2.ZERO, Vector2.from_angle(start_ang + dir_sign * maxf(back, 0.0)) * d.turn_reach * grow,
				Color(1, 1, 1, a * (1.0 - float(i) / (d.turn_trails + 1)) * (1.0 if i == 0 else 0.45)))
	needle.flush(self)
