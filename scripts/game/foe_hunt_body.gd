class_name FoeHuntBody
extends RefCounted
## 적장 사냥의 대장 차림 (사용자 12-24 "큰 대장들은 줄이고 필살 답은 없애고 싸움만", "태생이 거인형은 없어"): 대장 자료의 사본에
## 값만 켜고 끈다 — 필살 (큰 박자) 끔, 세운 것의 막기 끔, 거인 변신 끔, 고정 거대형 (물살·뱃전·박힌 동안만 맞음) 끔 + 걷기, 큰 몸은 사람 대장보다 조금 크게.
## 본편의 자료는 안 건드린다. StageApply.boss_kit이 기술 뽑기·난이도판 뒤에 부른다.


static func fit(src: EnemyData, d: FoeHuntData) -> EnemyData:
	if src == null or d == null or not src.is_boss or src.boss_feel == null:
		return src
	var out := src.duplicate() as EnemyData
	var feel := src.boss_feel.duplicate() as BossFeelData
	out.boss_feel = feel
	if not d.pilsal:
		feel.big_beat = null
	if feel.frame:
		feel.frame = feel.frame.duplicate() as BossFrameData
		feel.frame.armor = maxf(feel.frame.armor, d.armor)
		if not d.guard:
			feel.frame.guard_mult = 1.0
	feel.giant_form = null
	if feel.fixed_giant:
		feel.fixed_giant = null
		if d.walk_speed.has(src.id):
			var v: Vector2 = d.walk_speed[src.id]
			out.move_speed = v.x
			feel.chase_speed = v.y
			if feel.chase_dash == null and d.walk_dash != "" and ResourceLoader.exists(d.walk_dash):
				feel.chase_dash = load(d.walk_dash) as ChaseDashData
	var k := ratio(src, d)
	if k < 1.0:
		out.art_scale = src.art_scale * k
		out.body_radius = maxf(src.body_radius * k, minf(src.body_radius, d.small_body))
		out.look_size = d.small_look
		out.attack_area = src.attack_area * k
	return out


## 줄이는 비 (1 = 그대로).
static func ratio(src: EnemyData, d: FoeHuntData) -> float:
	return d.small_look / src.look_size if src.look_size >= d.small_over and d.small_look > 0.0 else 1.0
