class_name DeepSealRun
extends GroundHeaveRun
## 정복자 몰아치기 '깊은 옥새' (32): 완성의 바깥으로 솟는 땅 대신, 옥새가 가장 센 적의 발밑에 찍히고 그 자리가 꺼지며 그 적만 한 번 더 맞는다.
## 옥새는 이 한 번뿐 (가운데 도장 대신). 졸병·정예는 박힌 동안 못 움직인다. 중장은 짧게만 (떨쳐낼 수 있고, 이어서 안 묶인다). 대장은 묶이지 않고 무력화가 깎인다 (GroundHeaveRun).

const FAR := 1e6  ## 앞이 닿았나는 안 본다 (HIT로 거른다)
const HIT := 60.0  ## 찍힌 자리에서 이 둘레(px, 몸 끝까지)만 맞고 박힌다: 찍힌 뒤 뛰어 나간 적은 빗나간다
const FREE := &"seal_free"  ## 중장이 다시 묶일 수 있는 때 (EnemyAttack.now_sec)
const AFTER := 0.035  ## 마지막 쾅의 피해와 갈라짐이 끝난 바로 뒤에 찍는다 (두 칸): 쾅에 쓰러질 적에게 안 찍히고, 땅의 기울기가 쾅에 안 지워진다

var skill: ConquerorSkill
var foe: Enemy
var fx: DeepSealFx
var pin: Dictionary
var spot := Vector2.INF  # 찍힌 자리 (적의 발)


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


## 고른 적이 먼저 쓰러졌거나 자리를 떴다: 찍히기 전이면 닿는 데서, 찍힌 뒤면 찍힌 자리에서 다시 고른다. 없으면 아무도 안 박힌다.
func _again() -> void:
	_aim(StrongestFoe.of(_here() if spot.is_finite() else StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(center, skill.radius)), center)))


func _here() -> Array[Enemy]:
	return StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(spot, HIT)), center)


func tick(delta: float) -> bool:
	if not finished and foe != null and not _standing() and is_instance_valid(ctx.player):
		_again()
	if not finished and left - delta <= skill.restamp_delay - AFTER and is_instance_valid(fx) and not fx.landed:
		if foe != null and not StrongestFoe.fair([foe] as Array[Enemy], center).has(foe):
			_again()  # 찍히기 전에 멀리 뛰어 나갔다
		fx.land()  # 마지막 쾅 바로 뒤
		spot = foe.global_position if foe else center
		var ground := GwQuakeGround.find(ctx.fx, center, skill.radius + skill.ring_edge_px) if is_instance_valid(ctx.fx) else null
		if ground:
			ground.lean_to(fx.global_position, skill.restamp_delay + time)
	return super(delta)


func _targets() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if -left >= time and _standing() and _here().has(foe):
		out.append(foe)
	return out


func _reach() -> float:
	return FAR


func _begin() -> void:
	if not spot.is_finite():
		spot = foe.global_position if _standing() else center
	if foe != null and not _here().has(foe):
		_again()
	var hold := _hold()
	if is_instance_valid(fx):
		fx.sink(time, hold)


## 묶고, 묶인 시간(초)을 돌려준다 (0 = 안 묶임).
func _hold() -> float:
	if not _standing() or BossBreak.immune(foe):
		return 0.0
	var hold := time + skill.seal_hold
	if StrongestFoe.rank(foe) != 2:
		foe.stun(hold)
		return hold
	var now := EnemyAttack.now_sec()
	if now < float(foe.get_meta(FREE, -INF)):
		return 0.0
	foe.set_meta(FREE, now + skill.seal_hold_mid + skill.seal_rest)
	foe.stun(skill.seal_hold_mid / maxf(foe.data.stun_scale, 0.1))  # 배율을 지나 seal_hold_mid초
	return skill.seal_hold_mid


func _end() -> void:
	ctx.shake(skill.seal_shake)


func _calm() -> void:
	if is_instance_valid(fx) and not fx.landed:
		fx.queue_free()
