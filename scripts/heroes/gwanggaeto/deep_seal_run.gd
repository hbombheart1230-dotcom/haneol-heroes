class_name DeepSealRun
extends GroundHeaveRun
## 정복자 몰아치기 '깊은 옥새' (32): 완성의 바깥으로 솟는 땅 대신, 옥새가 가장 센 적의 발밑에 찍히고 그 자리가 꺼지며 그 적만 한 번 더 맞는다.
## 옥새는 이 한 번뿐 (가운데 도장 대신). 졸병·정예·중장은 박힌 동안 못 움직인다. 대장은 묶이지 않고 무력화가 깎인다 (GroundHeaveRun).

const FAR := 1e6
const AFTER := 0.035  ## 마지막 쾅의 피해와 갈라짐이 끝난 바로 뒤에 찍는다 (두 칸): 쾅에 쓰러질 적에게 안 찍히고, 땅의 기울기가 쾅에 안 지워진다

var skill: ConquerorSkill
var foe: Enemy
var fx: DeepSealFx
var pin: Dictionary


func _init(p_skill: ConquerorSkill, p_ctx: SkillContext, p_center: Vector2, p_foe: Enemy, first: int, p_pin: Dictionary = {}) -> void:
	skill = p_skill
	pin = p_pin
	foe = p_foe
	hits = first
	announce_hits = first
	_setup(p_ctx, p_center, skill.beat_interval * maxi(skill.beats - 1, 0) + skill.restamp_delay, skill.seal_time,
		roundi(skill.damage * skill.seal_ratio), skill.stun_time, skill.boss_stun_mult, skill.heave_sfx)
	fx = DeepSealFx.spawn(ctx, foe, center, skill.seal_size)
	_aim(foe)


func _aim(p_foe: Enemy) -> void:
	foe = p_foe
	pin["id"] = foe.get_instance_id() if foe else 0
	if is_instance_valid(fx):
		fx.aim(foe)


func _standing() -> bool:
	return is_instance_valid(foe) and not foe.is_queued_for_deletion() and foe.health.is_alive()


## 고른 적이 먼저 쓰러졌다: 찍히기 전이면 닿는 데서, 찍힌 뒤면 옥새 위에서 다시 고른다. 없으면 아무도 안 박힌다.
func _again() -> void:
	var landed := is_instance_valid(fx) and fx.landed
	_aim(StrongestFoe.of(BeatHits.alive(ctx.enemies_in_radius(fx.global_position if landed else center, skill.seal_size * 0.5 if landed else skill.radius))))


func tick(delta: float) -> bool:
	if not finished and foe != null and not _standing() and is_instance_valid(ctx.player):
		_again()
	if not finished and left - delta <= skill.restamp_delay - AFTER and is_instance_valid(fx) and not fx.landed:
		fx.land()  # 마지막 쾅과 같은 때
		var ground := GwQuakeGround.find(ctx.fx, center, skill.radius + skill.ring_edge_px) if is_instance_valid(ctx.fx) else null
		if ground:
			ground.lean_to(fx.global_position, skill.restamp_delay + time)
	return super(delta)


func _targets() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if -left >= time and _standing():
		out.append(foe)
	return out


func _reach() -> float:
	return FAR


func _begin() -> void:
	if is_instance_valid(fx):
		fx.sink(time)
	if _standing() and not BossBreak.immune(foe):
		foe.stun(time + skill.seal_hold)


func _end() -> void:
	ctx.shake(skill.seal_shake)


func _calm() -> void:
	if is_instance_valid(fx) and not fx.landed:
		fx.queue_free()
