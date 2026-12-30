class_name FormationMove
extends RefCounted
## 대형 가운데 옮기기 (FormationBrain에서 나눔, 12-13): 걸어 들어오기(FormationWalkIn)면 영웅 쪽으로,
## 아니면 FormationData.move대로 (ADVANCE·HOP은 stop_range까지, KITE는 거리 띠, HOLD는 화면 안쪽에 들면 섬).
## 화면 밖 가운데는 다가올 때만 빨리 (OffscreenCatchup.anchor_mult, 12-10).


## 대형 가운데 옮기기. 반환: 움직임을 끝낼 만큼 왔는지.
## walk_in이면 단계(멈춤·장전 포함)와 상관없이 영웅 쪽으로 걷는다 (화면 밖에서 줄이 뒤처지지 않게, 순간이동 아님).
static func anchor(b: FormationBrain, delta: float, player: Node2D, walk_in: bool = false) -> bool:
	if player == null or b.cycle.phase == FormationCycle.Phase.FORM or not (b.cycle.is_moving() or walk_in or b.drum.waiting):
		return false
	var wall := ShieldScreen.anchor(b)  # 방패 벽 뒤에 숨은 줄: 벽을 따라간다
	if wall != Vector2.INF:
		b.anchor = b.spawner.bounded(wall)
		var far := player.global_position.distance_to(b.anchor) - b.data.stop_range  # 왔는지는 제 거리로: 쏘는 박자는 벽이 없을 때와 같다
		return far <= b.data.kite_band and (b.data.move != FormationData.Move.KITE or far >= -b.data.kite_band)
	var to := player.global_position - b.anchor
	var dist := to.length()
	var speed := (b.data.member.move_speed if b.data.member else 0.0) * b.data.speed_mult
	var cu := OffscreenCatchup.get_default()
	if cu and cu.enabled and b.spawner and b.spawner.is_inside_tree() and OffscreenCatchup.is_off(b.spawner.get_viewport(), b.anchor, cu.margin):
		b._off_for += delta
	else:
		b._off_for = 0.0
	speed *= OffscreenCatchup.anchor_mult(b.data.member, dist > b.data.stop_range or walk_in, b._off_for)  # 화면 밖 가운데: 다가올 때만 빨리 (12-10, 물러날 땐 그대로)
	if walk_in:
		b.walk.step(b, delta, player, speed)  # 화면 안에 들면 원래 속도 (12-13 ①)
		return false
	match b.data.move:
		FormationData.Move.ADVANCE, FormationData.Move.HOP:
			if dist <= b.data.stop_range:
				return true
			b.anchor = b.spawner.bounded(b.anchor + to / dist * minf(speed * delta, dist - b.data.stop_range))
		FormationData.Move.KITE:  # 거리 띠를 지킨다: 멀면 다가오고 (쏴도 닿게), 가까우면 물러난다
			var gap := dist - b.data.stop_range
			if absf(gap) <= b.data.kite_band:
				return true
			b.anchor = b.spawner.bounded(b.anchor + to / maxf(dist, 1.0) * signf(gap) * minf(speed * delta, absf(gap)))
		FormationData.Move.HOLD:  # 화면 밖에 생긴 제자리 대형: 화면 안쪽까지 걸어 들어온 뒤 선다 (12-10)
			if b._held or not b.spawner.is_inside_tree() or FormationWalkIn.inside(b, b.spawner.get_viewport()) or dist < 1.0:
				b._held = true  # 한 번 섰으면 다시 따라오지 않는다 (둘레 덫은 영웅이 벗어날 수 있게, 독립 검토)
				return true
			b.anchor = b.spawner.bounded(b.anchor + to / dist * minf(speed * delta, dist))
	return false
