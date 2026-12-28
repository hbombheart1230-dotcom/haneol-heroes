class_name RisingRockRun
extends GroundHeaveRun
## 뇌진격 몰아치기 '솟는 바위' (32): 갈라진 금이 바깥에서 가장 센 적에게 모여들고, 그 밑에서 큰 바위 하나가 한 번 솟는다.
## 피해는 그 적에게 한 번. 완성(AftershockRun)의 땅이 이어 솟는 그림은 그대로 두고 (고른 것은 완성에 더해진다, 메인 12-27) 그 피해만 바위 하나로 모은다. 그림은 RisingRockFx.

const FAR := 1e6  ## 앞이 닿았나는 안 본다 (HIT로 거른다)
const HIT := 60.0  ## 바위가 솟는 자리에서 이 둘레(px, 몸 끝까지)만 맞는다: 모이는 사이 뛰어 나간 적은 빗나간다

var skill: QuakeSkill
var dir: Vector2
var quake: QuakeEarthFx
var foe: Enemy
var chosen := false  # 고른 적이 있다 (바로 지워진 적은 null과 같게 비교되니 따로 적는다)
var spot := Vector2.ZERO  # 솟을 자리 (고른 순간의 발밑)
var fx: RisingRockFx


func _init(p_skill: QuakeSkill, p_ctx: SkillContext, p_center: Vector2, p_dir: Vector2 = Vector2.ZERO, p_quake: QuakeEarthFx = null) -> void:
	skill = p_skill
	dir = p_dir
	quake = p_quake
	_setup(p_ctx, p_center, p_skill.aftershock_delay, p_skill.gather_time, roundi(p_skill.damage * p_skill.rock_ratio),
		p_skill.stun_time, p_skill.boss_stun_mult, p_skill.heave_sfx)
	if quake:
		quake.heave(left, p_skill.heave_time)


## 모여드는 동안은 아무도 안 맞고, 다 모인 순간 솟는 자리의 적 하나만 맞는다 (고른 적이 거기 있으면 그 적).
func _targets() -> Array[Enemy]:
	var out: Array[Enemy] = []
	if chosen and not _standing():
		_aim(_pick())
		if is_instance_valid(fx):
			if foe:
				fx.aim(foe)
			else:
				fx.calm()  # 다 쓰러졌다: 빈자리에 솟지 않는다
				fx = null
	if -left >= time and foe != null:
		var here := StrongestFoe.within(BeatHits.alive(ctx.enemies_in_radius(spot, HIT)), center)
		var hit := foe if here.has(foe) else StrongestFoe.of(here)  # 자리는 이미 정해졌다: 바위에 닿은 적이면 화면 밖이라도
		if hit:
			out.append(hit)
	return out


func _aim(p_foe: Enemy) -> void:
	foe = p_foe
	chosen = foe != null
	if foe:
		spot = foe.global_position


func _standing() -> bool:
	return is_instance_valid(foe) and not foe.is_queued_for_deletion() and foe.health.is_alive()


func _pick() -> Enemy:
	return StrongestFoe.of(StrongestFoe.fair(BeatHits.alive(skill.targets_at(ctx, center, dir)), center))


func _reach() -> float:
	return FAR


func _begin() -> void:
	_aim(_pick())
	if foe == null:
		return  # 첫 내리찍기에 다 쓰러졌다: 모일 곳이 없으니 솟지 않는다
	fx = RisingRockFx.spawn(ctx, skill.earth, foe, center, skill.reach() + skill.ring_edge_px, quake.tips() if is_instance_valid(quake) else PackedVector2Array(), time)
	if fx and is_instance_valid(quake) and quake.get_parent() == fx.get_parent() and fx.get_index() < quake.get_index():
		fx.get_parent().move_child(fx, quake.get_index())  # 갈라진 땅 위로 솟는다 (구덩이 그림 밑에 묻혀 있었다)


func _calm() -> void:
	if is_instance_valid(quake):
		quake.calm()
	if is_instance_valid(fx):
		fx.calm()
