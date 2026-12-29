class_name EnemyAttackHit
extends RefCounted
## EnemyAttack의 맞힘·회피 판정 (순수 로직, enemy_attack.gd 400줄 넘어 나눔 — 동작 같음).
## 영역 모양: 원(SLAM: 플레이어 위치 / SHOCKWAVE: 자기 위치), 부채꼴(CONE), 직사각형(CHARGE·PULL·THRUST).


## 예고 중 원 밖으로 대시해 나가는 순간 바로 회피 처리.
static func check_escape(a: EnemyAttack, player: Player) -> void:
	if a._evaded or player == null or player.is_dead():
		return
	var inside := covers(a, player.global_position)
	if a._was_inside and not inside and (player.is_dashing() or (player.dashed_within(EnemyAttack.escape_window) and contains(a, player.dash_start_position()))) \
			and not into_block(a, player):
		a._evaded = true
		player.register_evade(a.is_big_hit())
	a._was_inside = inside and (a._was_inside or contains(a, player.global_position))  # 처음부터 틈에 서 있던 것은 피한 것이 아니다


## 타격 판정. 이미 대시로 빠져나갔거나, 대시 무적으로 원 안에서 버텼으면 회피.
static func strike(a: EnemyAttack, player: Player) -> EnemyAttack.Result:
	var forced: Variant = PilsalAnswerMiss.forced(a, player)  # 답 못 한 필살 마지막 칼: 반드시 맞음 (12-17)
	if forced != null:
		return forced
	if player == null or player.is_dead():
		return EnemyAttack.Result.MISSED
	if a._evaded:
		return EnemyAttack.Result.EVADED
	var inside := contains(a, player.global_position)
	if inside:
		player.bite.dash_out()  # 칼이 박힌 멈춤이 쥐고 있던 내닫기
	if inside and player.is_dashing():
		player.register_evade(a.is_big_hit())
		return EnemyAttack.Result.EVADED
	if not inside and player.dashed_within(EnemyAttack.escape_window) and contains(a, player.dash_start_position()) and not into_block(a, player):
		player.register_evade(a.is_big_hit())
		return EnemyAttack.Result.EVADED
	if inside and a.data.damage <= 0 and a.data.push_distance > 0.0:  # 피해 없이 밀기만 (오시와케 징 12-23): 0 피해는 맞음으로 안 쳐서 안 밀렸다
		return EnemyAttack.Result.MISSED if player.is_invulnerable() else EnemyAttack.Result.HIT
	if inside:
		player.late.offer = a if LateDodge.fits(a, HitLog.fresh() as Enemy) else null  # 늦은 회피를 봐주는 공격
		var ok := player.apply_hit(a.damage_for(player))
		player.late.offer = null
		return EnemyAttack.Result.HIT if ok else EnemyAttack.Result.MISSED
	return EnemyAttack.Result.MISSED


## 이 예고와 함께 깔린 다른 예고(빠질 길 막기 BossMark) 안으로 내닫았는지: 그러면 빠져나간 것이 아니다 (회피·회피 무적 없음).
## escape_blocked는 표시를 깐 쪽이 넣는다 (BossMark.spawn), 내닫기가 내려앉을 자리로 본다.
static func into_block(a: EnemyAttack, player: Player) -> bool:
	if not a.escape_blocked.is_valid():
		return false
	var land := player.dash_start_position() + player.get_dash_direction() * PlayerDash.reach_now(player)  # 끝 미끄러짐·뒤로 빠지기 배수까지
	return bool(a.escape_blocked.call(land))


## 순수 로직: 제 둘레 거리 d가 충격파에 드는가. inner > 0이면 속 빈 고리 (inner 안은 안전), 0이면 꽉 찬 원.
static func in_ring(d: float, inner: float, outer: float) -> bool:
	return d <= outer and (inner <= 0.0 or d > inner)


## 예고 전체 안인지 (33): 갈라진 띠(발톱)는 줄 사이 틈도 안으로 친다 — 틈을 스쳐 지나간 것만으로 빠져나간 셈이 되어 다른 줄에 멈춰도 안 맞았다.
static func covers(a: EnemyAttack, pos: Vector2) -> bool:
	var d := a.data
	if d.band_lines <= 1 or d.band_tilt_deg == 0.0 or d.kind != EnemyAttackData.Kind.THRUST:
		return contains(a, pos)
	var way := d.tilt_dir(a.aim_dir)
	var off := pos - a.aim_origin - a.aim_dir * d.band_ahead
	return absf(off.dot(way)) <= d.length * 0.5 and absf(off.dot(way.orthogonal())) <= d.width * 0.5


## 예고 영역 안인지 (모양별).
static func contains(a: EnemyAttack, pos: Vector2) -> bool:
	var data := a.data
	match data.kind:
		EnemyAttackData.Kind.SHOCKWAVE:
			return in_ring(pos.distance_to(a.aim_origin), data.ring_inner, data.radius)
		EnemyAttackData.Kind.CONE:
			var off := pos - a.aim_origin
			var d := off.length()
			if d > data.radius:
				return false
			return d < 1.0 or a.aim_dir.dot(off / d) >= cos(deg_to_rad(data.angle_degrees * 0.5))
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST:
			var off := pos - a.aim_origin
			var along := off.dot(a.aim_dir)
			var side := absf(off.dot(a.aim_dir.orthogonal()))
			if data.kind == EnemyAttackData.Kind.THRUST and data.band_tilt_deg != 0.0:  # 비스듬한 띠 (29)
				var way := data.tilt_dir(a.aim_dir)
				off -= a.aim_dir * data.band_ahead
				return absf(off.dot(way)) <= data.length * 0.5 and data.on_line(off.dot(way.orthogonal()))
			return along >= -data.back_px() and along <= data.length and side <= data.width * 0.5
	# 반지름 0 = 본 공격은 아무도 안 친다 (바닥 표시 BossMark만·부르기): 0 <= 0으로 가만히 선 영웅이 예고 밖에서 맞던 것 (37)
	return data.radius > 0.0 and pos.distance_to(a.target_point) <= data.radius
