class_name DeepSealRun
extends GroundHeaveRun
## 정복자 몰아치기 '깊은 옥새' (32): 완성의 바깥으로 솟는 땅 대신, 옥새가 가장 센 적의 발밑에 찍히고 그 자리가 꺼지며 그 적만 한 번 더 맞는다.
## 옥새는 이 한 번뿐 (가운데 도장 대신). 졸병·정예는 박힌 동안 못 움직인다. 대장·중장은 묶이지 않고 무력화가 깎인다 (GroundHeaveRun).

const FAR := 1e6

var skill: ConquerorSkill
var foe: Enemy
var fx: DeepSealFx


func _init(p_skill: ConquerorSkill, p_ctx: SkillContext, p_center: Vector2, p_foe: Enemy, first: int) -> void:
	skill = p_skill
	foe = p_foe
	hits = first
	announce_hits = first
	_setup(p_ctx, p_center, skill.beat_interval * maxi(skill.beats - 1, 0) + skill.restamp_delay, skill.seal_time,
		roundi(skill.damage * skill.seal_ratio), skill.stun_time, skill.boss_stun_mult, skill.heave_sfx)
	fx = DeepSealFx.spawn(ctx, foe, center, skill.seal_size)


func tick(delta: float) -> bool:
	if not finished and left - delta <= skill.restamp_delay and is_instance_valid(fx) and not fx.landed:
		fx.land()  # 마지막 쾅과 같은 때
		var ground := GwQuakeGround.find(ctx.fx, center, skill.radius + skill.ring_edge_px) if is_instance_valid(ctx.fx) else null
		if ground:
			ground.lean_to(fx.global_position, skill.restamp_delay + time)
	return super(delta)


func _targets() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if -left >= time and is_instance_valid(foe):
		out.append(foe)
	return out


func _reach() -> float:
	return FAR


func _begin() -> void:
	if is_instance_valid(fx):
		fx.sink(time)
	if is_instance_valid(foe) and not foe.health.is_dead() and not BossBreak.immune(foe):
		foe.stun(time + skill.seal_hold)


func _end() -> void:
	ctx.shake(skill.seal_shake)


func _calm() -> void:
	if is_instance_valid(fx) and not fx.landed:
		fx.queue_free()
