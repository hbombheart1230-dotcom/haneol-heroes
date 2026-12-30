class_name EarthSplitRun
extends GroundHeaveRun
## 뇌진격 쓸어버리기 '땅 가르기' (32): 완성처럼 땅이 가운데서 이어 솟고, 원 끝에서 멈추지 않는다. 처음 그어진 큰 금 가운데 다섯이 앞과 양옆, 뒤쪽 비스듬히 그대로 자라 멀리까지 갈라진다.
## 원 안은 완성과 같다. 원 밖은 자란 금 위의 적만 한 번. 그림은 QuakeEarthFx.rift (새 겹 없음).

const PACE := 0.5  ## 완성의 솟음보다 이만큼 짧은 시간에 원 끝을 지난다 (멀리 가니 빠르게)
const TURNS := [0.0, 12.0, -12.0, 24.0, -24.0]  ## 앞에서 이만큼(도)까지 돌려 보고 적이 가장 많이 걸리는 쪽
const SPLIT := 0.8   ## 다 갈라지는 순간 금이 벌컥 벌어지는 몫 (QuakeEarthFx.kick)
## 자란 금이 잔잔할 때 보이는 굵기 (금 밑굵기의 배), 길의 몫 0.4부터 0.1마다. 그림이 닿으면 맞는다: 원 바로 밖은 굵고 갈수록 가늘다
## (메인 12-28). 시험이 그림과 견준다 (test_the_split_stays_near_the_hit_width).
const SHAPE: Array[float] = [1.2, 1.2, 1.2, 0.85, 0.45, 0.1, 0.1]
const LINGER := 0.2  ## 다 갈라진 뒤 버티는 시간 (초)

var skill: QuakeSkill
var dir: Vector2
var quake: QuakeEarthFx
var ways := PackedVector2Array()  # 자랄 쪽 (단위). 앞의 rift_lines개가 앞과 양옆, 그 뒤가 rift_back
var fars := PackedFloat32Array()  # 그 줄들이 닿는 끝 (px)
var slims := PackedFloat32Array()  # 그 줄들의 굵기 (앞줄 = 1)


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


## 금들이 갈 쪽: 앞 하나와 양옆 (rift_fan도씩 벌어짐), 뒤쪽 둘은 앞줄을 따라 돈다 (어디로 돌지는 앞의 셋만 센다: 뒤 적 때문에 앞줄이 옆으로 새지 않게). 원 밖의 적이 가장 많이 걸리게 조금 돌린다 (같으면 바로 앞).
func _aim() -> void:
	var face := ctx.player.facing.normalized() if ctx.player.facing.length_squared() > 0.0001 else Vector2.RIGHT
	var most := -1
	for t: float in TURNS:
		var tried := PackedVector2Array()
		for i in skill.rift_lines:
			tried.append(face.rotated(deg_to_rad((i - (skill.rift_lines - 1) * 0.5) * skill.rift_fan + t)))
		var n := BeatHits.alive(StrongestFoe.in_sight(_on(tried))).filter(func(en: Enemy) -> bool: return (en.data == null or en.data.auto_target) and not EnemyLeap.is_hidden(en) \
				and en.global_position.distance_to(center) - SkillContext.edge_of(en) > skill.reach()).size()  # 화면 밖 적·쓰러진 적·숨은 적·목책 쪽으로는 안 돈다. 원에 닿는 적은 어차피 맞으니 안 센다
		if n > most:
			most = n
			ways = tried
	var front := ways[skill.rift_lines / 2]
	for i in skill.rift_lines:
		fars.append(_reach())
		slims.append(1.0)
	for b in skill.rift_back:
		ways.append(front.rotated(deg_to_rad(b.x)))
		fars.append(maxf(skill.rift_len * b.y, skill.reach()))
		slims.append(b.z)


## 금 위(원 밖)의 적.
func _on(tried: PackedVector2Array) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in tried.size():
		var far := fars[i] if i < fars.size() else _reach()
		var slim := slims[i] if i < slims.size() else 1.0
		var from := center + tried[i] * skill.reach()
		var to := center + tried[i] * far
		for en in ctx.enemies_near_segment(from, to, hit_width(skill.reach()) * 0.5):
			var p := Geometry2D.get_closest_point_to_segment(en.global_position, from, to)
			if not out.has(en) and p.distance_to(en.global_position) <= hit_width(p.distance_to(center), far, slim) * 0.5 + SkillContext.edge_of(en):
				out.append(en)
	return out


## 가운데에서 r(px)만큼 떨어진 금(far까지 가는, 0이면 앞줄. slim = 앞줄 굵기의 몫)이 맞는 폭: 보이는 금의 굵기를 따라 줄어들되 rift_width보다 가늘지 않다. 순수.
func hit_width(r: float, far: float = 0.0, slim: float = 1.0) -> float:
	far = far if far > 0.0 else _reach()
	var d := skill.earth
	if d == null:
		return skill.rift_width
	var edge := skill.radius + skill.ring_edge_px
	var start := d.slam_k * 0.5 * edge * d.start_k
	var tip := edge * d.len_by_stage[-1]  # 처음 그어진 금의 끝. 여기까지 마디 joints개, 그 뒤로 more개 (QuakeEarthFx.rift)
	var more := QuakeEarthFx.more_joints(d, edge, tip, far)
	var f := (d.joints * inverse_lerp(start, tip, r) if r < tip else d.joints + more * inverse_lerp(tip, maxf(far, tip + 1.0), r)) / (d.joints + more)
	var at := clampf((f - 0.4) * 10.0, 0.0, SHAPE.size() - 1.001)
	return maxf(slim * d.width_px * skill.wide_k() * lerpf(SHAPE[int(at)], SHAPE[int(at) + 1], at - floorf(at)), skill.rift_width)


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
		quake.rift(ways, fars, slims)


## 끝까지 갈라진 순간: 금들이 한 번 벌컥 벌어졌다 앉는다. 금이 스르르 멎기만 해서 치는 맛이 없었다 (33). 그림만.
func _end() -> void:
	if is_instance_valid(quake):
		quake.kick(SPLIT)


func _calm() -> void:
	if is_instance_valid(quake):
		quake.calm()
