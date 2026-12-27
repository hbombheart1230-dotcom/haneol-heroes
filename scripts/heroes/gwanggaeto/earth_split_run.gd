class_name EarthSplitRun
extends GroundHeaveRun
## 뇌진격 쓸어버리기 '땅 가르기' (32): 완성처럼 땅이 가운데서 이어 솟고, 원 끝에서 멈추지 않는다. 처음 그어진 큰 금 가운데 셋이 앞과 양옆으로 그대로 자라 멀리까지 갈라진다.
## 원 안은 완성과 같다. 원 밖은 자란 금 위의 적만 한 번. 그림은 QuakeEarthFx.rift (새 겹 없음).

const PACE := 0.5  ## 완성의 솟음보다 이만큼 짧은 시간에 원 끝을 지난다 (멀리 가니 빠르게)
const TURNS := [0.0, 12.0, -12.0, 24.0, -24.0]  ## 앞에서 이만큼(도)까지 돌려 보고 적이 가장 많이 걸리는 쪽
const SPLIT := 0.45  ## 다 갈라지는 순간 금이 벌컥 벌어지는 몫 (QuakeEarthFx.kick)
const LINGER := 0.2  ## 다 갈라진 뒤 버티는 시간 (초)

var skill: QuakeSkill
var dir: Vector2
var quake: QuakeEarthFx
var ways := PackedVector2Array()  # 자랄 쪽 (단위)


func _init(p_skill: QuakeSkill, p_ctx: SkillContext, p_center: Vector2, p_dir: Vector2 = Vector2.ZERO, p_quake: QuakeEarthFx = null) -> void:
	skill = p_skill
	dir = p_dir
	quake = p_quake
	_setup(p_ctx, p_center, p_skill.aftershock_delay, p_skill.heave_time * PACE * _reach() / maxf(p_skill.reach(), 1.0), roundi(p_skill.damage * p_skill.aftershock_ratio),
		p_skill.stun_time, p_skill.boss_stun_mult, p_skill.heave_sfx)
	_aim()  # 내리치는 순간에 정한다: 처음 그어지는 금이 벌써 그쪽을 본다
	if quake:
		quake.face(ways)
		quake.heave(left, p_skill.heave_time * PACE)
		quake.stay(left + time + LINGER)


func _reach() -> float:
	return maxf(skill.rift_len, skill.reach())


## 금들이 갈 쪽: 앞 하나와 양옆 (rift_fan도씩 벌어짐). 원 밖의 적이 가장 많이 걸리게 조금 돌린다 (같으면 바로 앞).
func _aim() -> void:
	var face := ctx.player.facing.normalized() if ctx.player.facing.length_squared() > 0.0001 else Vector2.RIGHT
	var most := -1
	for t: float in TURNS:
		var tried := PackedVector2Array()
		for i in skill.rift_lines:
			tried.append(face.rotated(deg_to_rad((i - (skill.rift_lines - 1) * 0.5) * skill.rift_fan + t)))
		var n := BeatHits.alive(StrongestFoe.in_sight(_on(tried))).filter(func(en: Enemy) -> bool: return (en.data == null or en.data.auto_target) and not EnemyLeap.is_hidden(en)).size()  # 화면 밖 적·쓰러진 적·숨은 적·목책 쪽으로는 안 돈다
		if n > most:
			most = n
			ways = tried


## 금 위(원 밖)의 적.
func _on(tried: PackedVector2Array) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for w in tried:
		for en in ctx.enemies_near_segment(center + w * skill.reach(), center + w * _reach(), skill.rift_width * 0.5):
			if not out.has(en):
				out.append(en)
	return out


func _targets() -> Array[Enemy]:
	var out := StrongestFoe.within(skill.targets_at(ctx, center, dir), center)  # 원 안도 340 안의 적만
	for en in _on(ways):
		if not out.has(en):
			out.append(en)
	return out


func _amount(en: Enemy) -> int:
	var tier := StrongestFoe.rank(en)
	return maxi(roundi(amount * (skill.rift_boss if tier == 3 else (skill.rift_crowd * skill.fill_of(en) if tier == 0 else 1.0))), 1)


func _begin() -> void:
	if is_instance_valid(quake):
		quake.rift(ways, _reach())


## 끝까지 갈라진 순간: 세 금이 한 번 벌컥 벌어졌다 앉는다. 금이 스르르 멎기만 해서 치는 맛이 없었다 (33). 그림만.
func _end() -> void:
	if is_instance_valid(quake):
		quake.kick(SPLIT)


func _calm() -> void:
	if is_instance_valid(quake):
		quake.calm()
