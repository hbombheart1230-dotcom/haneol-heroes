class_name RisingRockRun
extends GroundHeaveRun
## 뇌진격 몰아치기 '치솟는 바위' (32): 갈라진 금이 바깥에서 가장 센 적에게 모여들고, 그 밑에서 큰 바위 하나가 한 번 솟는다.
## 피해는 그 적에게 한 번. 완성(AftershockRun)의 바깥으로 이어 솟는 땅 대신이다 (둘이 함께 나오지 않는다). 그림은 RisingRockFx.

const FAR := 1e6  ## 솟는 순간에는 거리를 보지 않는다 (맞을 적은 이미 골랐다). 고른 적이 그 전에 쓰러지면 다시 고른다

var skill: QuakeSkill
var dir: Vector2
var quake: QuakeEarthFx
var foe: Enemy
var fx: RisingRockFx


func _init(p_skill: QuakeSkill, p_ctx: SkillContext, p_center: Vector2, p_dir: Vector2 = Vector2.ZERO, p_quake: QuakeEarthFx = null) -> void:
	skill = p_skill
	dir = p_dir
	quake = p_quake
	_setup(p_ctx, p_center, p_skill.aftershock_delay, p_skill.gather_time, roundi(p_skill.damage * p_skill.rock_ratio),
		p_skill.stun_time, p_skill.boss_stun_mult, p_skill.heave_sfx)
	if quake:
		quake.stay(left)


## 모여드는 동안은 아무도 안 맞고, 다 모인 순간 고른 적만 맞는다.
func _targets() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if is_instance_valid(fx) and not _standing():
		foe = _pick()
		if foe:
			fx.aim(foe)
		else:
			fx.calm()  # 다 쓰러졌다: 빈자리에 솟지 않는다
			fx = null
	if -left >= time and _standing():
		out.append(foe)
	return out


func _standing() -> bool:
	return is_instance_valid(foe) and not foe.is_queued_for_deletion() and foe.health.is_alive()


func _pick() -> Enemy:
	return StrongestFoe.of(BeatHits.alive(skill.targets_at(ctx, center, dir)))


func _reach() -> float:
	return FAR


func _begin() -> void:
	foe = _pick()
	if foe == null:
		return  # 첫 내리찍기에 다 쓰러졌다: 모일 곳이 없으니 솟지 않는다
	fx = RisingRockFx.spawn(ctx, skill.earth, foe, center, skill.reach() + skill.ring_edge_px, quake.tips() if is_instance_valid(quake) else PackedVector2Array(), time)


func _calm() -> void:
	if is_instance_valid(fx):
		fx.calm()
