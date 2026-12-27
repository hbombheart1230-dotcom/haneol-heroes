class_name PlayerMove
extends RefCounted
## 영웅 걷기 한 틱 (Player에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 목표 속도로 가속·감속(영웅별 무게감),
## 휘두름 느려짐·반동·끌림·내닫기 끝 미끄러짐. 상태(_walk_vel·_recoil_*·_glide_*·_swing_*)는 Player에 그대로.


## 이번 프레임 걷기 속도.
static func walk(p: Player, delta: float) -> Vector2:
	if p.hinder.walk_blocked():  # 필살 길막기 돌풍: 걷기 0 (밀림은 step에서)
		p._walk_vel = Vector2.ZERO
		return p._walk_vel
	var want := Vector2.ZERO if p.walk_locked else p.move_input * p.move_speed * p.press_walk_mult
	var speeding_up := want.length() >= p._walk_vel.length() - 0.01
	var t := p.move_accel_time if speeding_up else p.move_decel_time
	if p.hinder.slipping():  # 젖은 바닥: 서거나 돌아서려 해도 걷던 쪽으로 밀려 나간다 (12-23)
		t = maxf(t, p.hinder.slip_time)
	if t <= 0.0:
		p._walk_vel = want
	else:
		p._walk_vel = p._walk_vel.move_toward(want, p.move_speed / t * delta)
	return p._walk_vel


## walk()에 이미 든 누름 반 걸음(press_walk_mult) 위에 더 곱할 느려짐: 휘두름·진흙·기운 느려짐(_swing_mult)과 겹치지 않게
## 둘 중 더 느린 하나만 (Codex 19.1.1: 진흙 0.45 × 누름 0.5 = 0.225로 겹침).
static func slow_factor(p: Player) -> float:
	if p._swing_left <= 0.0:
		return 1.0
	var press := maxf(p.press_walk_mult, 0.001)
	return minf(p._swing_mult, press) / press


## 내닫기가 아닐 때의 속도: 걷기(묶이면 멈춤) × 휘두름 느려짐 + 반동 + 끌림 + 내닫기 끝 미끄러짐.
static func step(p: Player, delta: float) -> Vector2:
	p._since_dash_end += delta
	if p.hinder.blast.pushing():  # 필살 큰 밀기: 밀리는 동안 이것만 (걷기·반동·끌림 없음)
		p._walk_vel = Vector2.ZERO
		p._recoil_left = 0.0
		p._glide_left = 0.0
		p.cc_guard.stop_pull()
		return p.hinder.blast.step(delta)
	var held: Variant = p.hinder.blast.take_dash()
	if held != null and p.request_dash(held):  # 밀리는 동안 누른 내닫기
		return Vector2.ZERO
	var v_move := (Vector2.ZERO if p.cc_guard.rooted() else walk(p, delta)) * slow_factor(p)  # 묶이면 걷기만 멈춤
	p._swing_left = maxf(p._swing_left - delta, 0.0)
	if p._recoil_hurt and (p.cc_guard.pulling() or p.cc_guard.rooted()):
		p._recoil_left = 0.0  # 맞는 순간 작은 밀림은 뒤따라 걸린 끌림·밀침·묶임에 양보 (피해 뒤에 걸리므로 여기서 본다, 독립 검토)
	if p._recoil_left > 0.0:
		v_move += p._recoil_vel * (minf(delta, p._recoil_left) / delta if delta > 0.0 else 0.0)
		p._recoil_left = maxf(p._recoil_left - delta, 0.0)
	v_move += p.cc_guard.pull_step(delta)  # 혀 끌기·밀치기
	v_move += FixedGiant.drift(p)  # 고정 거대형 조류 (내닫기 중엔 안 밂)
	v_move += p.hinder.drift()  # 필살 길막기 바람 (내닫기 중엔 안 밂)
	v_move += p.hinder.blast.step(delta)  # 큰 밀기 끝 미끄러짐
	if p._glide_left > 0.0:
		v_move += p._glide_vel * (p._glide_left / p.dash_glide_time)
		p._glide_left = maxf(p._glide_left - delta, 0.0)
	return v_move


## 이번 틱 속도 (Player.compute_velocity와 같음, player.gd에서 나눔): 시계들을 흘리고, 삼켜짐·날아감·걷기·내닫기 가운데 하나를 고른다.
static func compute(p: Player, delta: float) -> Vector2:
	p.dash.update(delta)
	p.bite.tick(delta)
	p.cc_guard.tick(delta)
	p.hinder.tick(delta)
	p._since_dash_start += delta
	p.since_strike += delta
	p._skill_invuln = maxf(p._skill_invuln - delta, 0.0)
	p.stand_invuln = maxf(p.stand_invuln - delta, 0.0)
	p._face_hold = maxf(p._face_hold - delta, 0.0)
	p.look_hold = maxf(p.look_hold - delta, 0.0)
	p.brace.tick(delta)
	p.rally.tick(p.hero.rally if p.hero else null, delta)
	if p.hinder.locked():  # 삼켜짐: 손을 못 쓰고 입 쪽으로만 (12-23)
		return p.hinder.carry
	if p.knock.active() or p.knock.invulnerable():
		var kv := p.knock.step(delta)  # 날기·쓰러짐 동안은 걷기·내닫기 없음 (일어난 뒤 무적만 흐름)
		if p.knock.active():
			return kv
	if not p.is_dashing():
		return step(p, delta)  # 걷기·느려짐·반동·끌림·미끄러짐
	p.cc_guard.free_root()  # 내닫기로 묶기가 풀린다
	p.cc_guard.break_push()  # 큰 한 방 밀림도 내닫기로 끊긴다 (영웅 제어 B1)
	if p._recoil_hurt:
		p._recoil_left = 0.0  # 맞는 순간 작은 밀림도 (내닫기 뒤에 남은 밀림이 다시 흐르지 않게)
	return PlayerDash.step(p, delta)


## 움직임을 멈춘다 (Player.halt): 속도·내닫기 끝 미끄러짐·되튐을 지운다.
static func halt(p: Player) -> void:
	p.velocity = Vector2.ZERO
	p._glide_left = 0.0
	p._recoil_left = 0.0
	p.cc_guard.stop_pull()
	p.knock.stop()
	p.hinder.blast.stop()
	ThrowHold.clear(p)  # 구역 넘기: 던질 때 돌린 몸·느려짐도 새 구역으로 가져가지 않는다
	p._walk_vel = Vector2.ZERO  # 걷던 속도도: 몸무게 그림(MoveBody)·걸음 먼지가 새 자리로 이어지지 않게
	var view := p.get_node_or_null("PlayerView") as PlayerView
	if view:
		PlayerPose.body_of(view).reset()
