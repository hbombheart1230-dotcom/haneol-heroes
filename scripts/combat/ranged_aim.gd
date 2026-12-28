class_name RangedAim
extends RefCounted
## 평타 겨누기와 던지는 순간 몸 돌리기 (시험판 6 세종 "물러나며 걸을 때 등 뒤로 쏨", 사용자 2026-11-30 안 1 + 2).
## 값은 BasicAttackData (aim_back_penalty·throw_face_time·throw_move_mult): 0·끔이면 예전 그대로 (가장 가까운 적, 몸은 걷는 쪽).


## 필살 사슬이 이 거리(px) 안이면 먼저 겨눈다 (12-22 재기: 사임당이 사슬 곁에서 대장을 겨눠 3대면 될 것을 9대).
## 240이면 대장을 패던 칼이 멀리 선 답 물체를 겨누고 칠 때마다 내딛어 저절로 곁까지 끌려갔다 (모용희 도장, 패는 손 63%) → 곁(near_px 115)에서만.
const CHAIN_NEAR := 130.0
## 답 물체 meta: 이 거리(px) 안이면 다른 적보다 먼저 겨눈다 (PilsalAnswerData.aim_first_px, 소다 화약통 12-23).
const AIM_FIRST := &"answer_aim_first"


## 겨누는 기준 방향: 걷는 중이면 걷는 쪽, 서 있으면 몸 방향.
static func ref_dir(p: Player) -> Vector2:
	if p == null:
		return Vector2.ZERO
	if p.move_input.length() > 0.1:
		return p.move_input.normalized()
	return p.facing


## 앞쪽 우선 점수: 거리 × (1 + penalty × (1 − cos θ) / 2). penalty 0 또는 기준 방향이 없으면 거리 그대로.
static func score(to: Vector2, ref: Vector2, penalty: float) -> float:
	var d := to.length()
	if penalty <= 0.0 or ref.length_squared() < 0.0001 or d < 0.001:
		return d
	var c := clampf(to.dot(ref) / (d * ref.length()), -1.0, 1.0)
	return d * (1.0 + penalty * (1.0 - c) * 0.5)


## max_range(실제 거리) 안에서 점수가 가장 낮은 적. alive_only면 막 죽어 아직 지워지기 전인 적은 뺀다. view가 있으면 그 안만 (AimView). 없으면 null.
static func pick(nodes: Array, from: Vector2, max_range: float, ref: Vector2, penalty: float, alive_only: bool = false, view := Rect2(),
		chain_near: float = CHAIN_NEAR, first_cap: float = INF) -> Node2D:
	var best: Node2D = null
	var best_s := INF
	var r2 := max_range * max_range
	for n in nodes:
		var node := n as Node2D
		if node == null or not is_instance_valid(node) or (node is Enemy and EnemyLeap.is_hidden(node as Enemy)):  # 땅속·뛴 몸은 겨누지 않음 (Targeting과 같게 — 여기만 빠져 빈 땅을 쳤다, 12-23)
			continue
		if alive_only:
			if node.is_queued_for_deletion():
				continue
			var h := node.get_node_or_null("Health") as Health
			if h and not h.is_alive():
				continue
		var to := node.global_position - from
		if to.length_squared() > r2 or AuraTricks.hides(node, from) or not AimView.allows(view, node.global_position):  # 모래바람에 가린 먼 적·화면 밖 (view)
			continue
		var s := score(to, ref, penalty)
		if to.length_squared() <= chain_near * chain_near and node.has_meta(PilsalChainGauge.LEFT):
			s *= 0.5  # 구루시마 사슬 곁: 옆에 선 대장보다 사슬을 먼저 친다 (멀리서는 그대로)
		if first(to.length(), float(node.get_meta(AIM_FIRST, 0.0)), first_cap):
			s -= 1000000.0  # 곁의 답 물체가 먼저 (그 가운데서는 가까운 것)
		if s <= best_s:  # 같으면 뒤의 것 (Targeting.nearest와 같게: 벌점 0이면 예전과 똑같은 적)
			best_s = s
			best = node
	return best


## 순수: 답 물체를 먼저 겨누나 — 그 물체의 거리(px, 0 = 없음) 안이고, 칼만 쓰는 영웅은 칼이 닿는 곳(cap) 안일 때만.
## 붙잡은 적(AimKeep)보다도 먼저다: AimKeep.choose는 nearest_rule이 답 물체를 고르면 그것을 그대로 친다.
static func first(dist: float, px: float, cap: float) -> bool:
	return px > 0.0 and dist <= minf(px, cap)


## 평타 대상: 붙잡은 적(AimKeep)이 있는 영웅이면 그 규칙, 아니면 nearest_rule.
static func target(a: AutoAttack, nodes: Array, far_range: float = 0.0) -> Node2D:
	return a.keep.choose(a, nodes, far_range) if AimKeep.mode(a.stats()) != AimKeep.Mode.OFF else nearest_rule(a, nodes, far_range)


## 예전 규칙: 사거리 안 앞쪽 우선, 없으면 far_range 안 (손 탭, manual_aim_far — 0이면 사거리 안만).
static func nearest_rule(a: AutoAttack, nodes: Array, far_range: float = 0.0) -> Node2D:
	var d := a.stats()
	var from := a.player.global_position
	var ref := ref_dir(a.player)
	var view := AimView.rect(a.player, d.aim_on_screen_margin)
	# 원거리 없는 영웅은 칼 닿는 곳 안의 사슬만 먼저 (밖의 사슬을 고르면 auto_attack이 아무것도 안 친다 — 근접 판정과 같은 식 dist <= melee_range)
	# 23: 사임당처럼 칼이 먼 영웅도 곁(CHAIN_NEAR) 안에서만 — 먼 답 물체를 겨누면 칠 때마다 내딛어 저절로 끌려간다
	var near := CHAIN_NEAR if d.use_ranged else minf(d.melee_range, CHAIN_NEAR)
	var cap := INF if d.use_ranged else d.melee_range  # 칼이 안 닿는 답 물체를 고르면 아무것도 안 친다
	var n := pick(nodes, from, d.ranged_range, ref, d.aim_back_penalty, false, view, near, cap)
	if n == null and far_range > d.ranged_range:
		n = pick(nodes, from, far_range, ref, 0.0, false, view, near, cap)  # 사거리 안에 없으면 화면 안 가장 가까운 적 (사용자 12-23)
	return n


## 던지는 순간 (손을 떠날 때 다시 겨눈 쪽으로도): 몸을 탄 쪽으로, 그동안 조금 느리게.
static func on_throw(p: Player, dir: Vector2, d: BasicAttackData) -> void:
	if p == null or d == null or d.throw_face_time <= 0.0 or p.is_dashing():  # 대시 중 발사는 몸도 느려짐도 대시 뒤로 남기지 않는다
		return
	ThrowHold.face(p, dir, d.throw_face_time)
	if d.throw_move_mult < 1.0 and not p.slowed_below(d.throw_move_mult):  # 더 센 느려짐(묶는 화살)이 걸려 있으면 그대로
		p.slow_for(d.throw_face_time, d.throw_move_mult, true)


## 손을 떠나는 순간 한 걸음 물러서기 (BasicAttackData.throw_backstep, 0 = 끔). to_target = 영웅 → 겨눈 적.
## 내닫기 중·묶인 동안은 없음. 반환: 물러섰는지 (시험).
static func backstep(p: Player, to_target: Vector2, d: BasicAttackData) -> bool:
	if p == null or d == null or d.throw_backstep <= 0.0 or p.is_dashing() or (p.cc_guard and p.cc_guard.rooted()):
		return false
	var dist := to_target.length()
	if dist < 1.0 or dist > d.throw_backstep_range:
		return false
	p.apply_recoil(-to_target / dist * d.throw_backstep)
	return true
