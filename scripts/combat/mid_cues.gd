class_name MidCues
extends RefCounted
## 세종·사임당 2·3장 중간 우두머리 계기 (EnemyBehaviourData 세종·사임당 칸, sejong_saimdang_2_3_mid_moves.md). MidAnswers.tick이 부른다.
## 계기마다 시각(cue_at)을 만들고 MidAnswers._cue로 다음 공격을 바꿔 둔다 (예고는 공격 자신이 문을 거쳐 건다).

const CAMP_CENTER := &"hero_camp_center"
const CAMP_SINCE := &"hero_camp_since"
const MISSED_AT := &"mid_missed_at"
const SLOWED := &"mid_was_slowed"
const UNSLOW_AT := &"mid_unslow_at"
const FIN_ARMED := &"mid_finisher_armed"
const FIN_AT := &"mid_finisher_at"
const WALL_SINCE := &"hero_wall_since"
const WALL_DIR := &"mid_wall_dir"


static func tick(e: Enemy, beh: EnemyBehaviourData, p: Player, now: float) -> void:
	if beh.attached_answer:  # 녹슨 낭인: 붙은 고리·벌레
		var at := HeroCues.attached(e)
		if float(at[1]) >= beh.attached_for:
			MidAnswers._cue(e, beh.attached_answer, float(at[0]), now, beh.attached_for + 1.0, beh.attached_gap, &"attached")
	if beh.camp_answer:  # 신호 쇠뇌: 오래 머문 자리
		var since := camp_since(p, beh.camp_radius, now)
		if now - since >= beh.camp_after:
			MidAnswers._cue(e, beh.camp_answer, since, now, 99.0, beh.camp_gap, &"camp")
			if e.attack.data == beh.camp_answer:
				p.set_meta(CAMP_SINCE, now)  # 쏜 뒤 다시 잰다
	if beh.miss_answer:  # 기마: 빗나간 돌진 뒤
		MidAnswers._cue(e, beh.miss_answer, float(e.get_meta(MISSED_AT, -1.0)), now, 1.0, 0.0, &"missed")
	if beh.unslow_answer:  # 털가죽 궁수: 느려짐·멈춤이 풀리는 순간
		var slowed := e._slow_left > 0.0  # 영웅이 건 느려짐만 (맞을 때 멈칫(hit-stop 멈춤)은 빼고 — 독립 검토)
		if bool(e.get_meta(SLOWED, false)) and not slowed:
			e.set_meta(UNSLOW_AT, now)
		e.set_meta(SLOWED, slowed)
		MidAnswers._cue(e, beh.unslow_answer, float(e.get_meta(UNSLOW_AT, -1.0)), now, 1.0, beh.unslow_gap, &"unslow")
	if beh.finisher_answer:  # 갑옷 사마귀: 마무리 고리를 본 뒤 마무리가 나감
		var c := p.get_node_or_null("SkillCaster") as SkillCaster
		var shown := c != null and c.finisher_cue.shown
		if shown and e.global_position.distance_to(p.global_position) <= PlayerReach.now(p) + e.body_radius + beh.finisher_range:
			e.set_meta(FIN_ARMED, now)
		var cast_at := float(p.get_meta(HeroCues.FIN_CAST_AT, -9.0))
		if cast_at >= float(e.get_meta(FIN_ARMED, 99999.0)) - 0.5 and now - cast_at < 0.5:  # 고리를 본 뒤 마무리가 정말 나감
			e.set_meta(FIN_AT, cast_at)
			e.remove_meta(FIN_ARMED)
		MidAnswers._cue(e, beh.finisher_answer, float(e.get_meta(FIN_AT, -1.0)), now, 1.0, beh.finisher_gap, &"finisher")
	if beh.wall_answer:  # 창 개구리: 벽에 등 댐
		var w := wall_cue(p, beh, now)
		if w.size() == 2:
			e.set_meta(WALL_DIR, w[1])
			MidAnswers._cue(e, beh.wall_answer, float(w[0]), now, 99.0, beh.wall_gap, &"wall")
			if e.attack.data == beh.wall_answer:
				p.set_meta(WALL_SINCE, now)  # 뛴 뒤 다시 잰다


## 영웅이 radius 안에 머문 시작 시각 (영웅 메타, 벗어나면 새로 잼).
static func camp_since(p: Player, radius: float, now: float) -> float:
	var c: Vector2 = p.get_meta(CAMP_CENTER, Vector2.INF)
	if c == Vector2.INF or c.distance_to(p.global_position) > radius:
		p.set_meta(CAMP_CENTER, p.global_position)
		p.set_meta(CAMP_SINCE, now)
	return float(p.get_meta(CAMP_SINCE, now))


## [가장자리에 붙은 시작 시각, 영웅→가장 가까운 가장자리 방향] (wall_after초 넘게 wall_px 안일 때만, 아니면 빈 배열).
static func wall_cue(p: Player, beh: EnemyBehaviourData, now: float) -> Array:
	var edge := nearest_edge(p.walk_area, p.global_position)
	if edge == Vector2.INF or edge.distance_to(p.global_position) > beh.wall_px:
		p.remove_meta(WALL_SINCE)
		return []
	if not p.has_meta(WALL_SINCE):
		p.set_meta(WALL_SINCE, now)
	var since := float(p.get_meta(WALL_SINCE))
	if now - since < beh.wall_after:
		return []
	var d := edge - p.global_position
	return [since, d.normalized() if d.length_squared() > 1.0 else Vector2.UP]


## 다각형 가장자리에서 pos에 가장 가까운 점 (다각형이 없으면 INF).
static func nearest_edge(poly: PackedVector2Array, pos: Vector2) -> Vector2:
	if poly.size() < 3:
		return Vector2.INF
	var best := Vector2.INF
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(pos, poly[i], poly[(i + 1) % poly.size()])
		if q.distance_squared_to(pos) < best.distance_squared_to(pos):
			best = q
	return best


## 빗나간 돌진 (EnemyActions.on_attack_result): 빗나감 경직을 줄이고 시각을 적는다.
static func on_charge_missed(e: Enemy) -> void:
	var beh := e.brain.beh if e.brain else null
	if beh == null or beh.miss_answer == null or e.attack.data == beh.miss_answer or e.attack._chain_hit or not MoveTier.reads(e):
		return  # 보통은 빗나감을 안 봄 (박자 되돌아 달리기만, MoveTier)  # 이어치기 다음 돌진은 그대로 (빗나감 빈틈 유지)
	e.set_meta(MISSED_AT, EnemyAttack.now_sec())
	e.attack._timer = minf(e.attack._timer, e.attack.data.charge_time + 0.15)  # 미끄러짐이 끝난 뒤
