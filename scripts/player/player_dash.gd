class_name PlayerDash
extends RefCounted
## 영웅 대시 (Player에서 나눔, 파일 400줄 규칙): 시작·연속 대시, 한 틱 이동, 대시 프레임의 돌진 타격·밀쳐내기·대시 틱.
## 상태는 Player에 그대로 두고 (테스트·다른 코드가 읽는다) 여기는 그 상태를 진행하는 로직만.


## 방향이 0이면 현재 이동 방향, 그것도 없으면 바라보는 방향으로 대시한다. 반환: 대시가 시작되면 true.
static func request(p: Player, direction: Vector2) -> bool:
	if p.hinder.locked():  # 삼켜짐: 내닫으려 해도 뱃속 (두드림은 누를 때 이미 셌다, TouchController)
		return false
	var late := p.late.can(p)  # 늦은 회피 봐주기: 방금 맞은 한 대를 되돌리며 내닫는다 (그 한 대로 날아가는 중이어도)
	if p.knock.active() and not late and not p.knock.request_tech():  # 날거나 쓰러진 중: 착지 순간이면 낙법 (HeroKnock)
		return false
	if p.bite.hold_dash(direction, p.dash.can_consume()):  # 칼이 박혀 멈춘 중: 풀릴 때 바로 (BladeBite)
		if late:
			p.late.claim()
		return true
	if p.hinder.blast.hold_dash(direction):  # 필살 큰 밀기 중: 풀리는 순간 (HeroBlast)
		if late:
			p.late.claim()
		return true
	var chained := p.is_dashing() or (p.hero != null and p.hero.dash_dir != null and p._since_dash_end < p.hero.dash_dir.chain_gap)
	if p.is_dashing():
		# 연속 대시: 충전이 남아 있으면 지금 대시를 끊고 즉시 새 방향으로 (기다리지 않음, 실기기 피드백).
		if not p.dash.can_consume():
			blocked(p, direction)
			return false
		p._dash_time_left = 0.0
		p._since_dash_end = 0.0
		p._dash_arrived()
		p.dash_ended.emit()
	var dir := direction
	if dir.length_squared() < 0.0001:
		dir = p.move_input if p.move_input.length_squared() > 0.0001 else p.facing
	if not p.dash.try_consume():
		blocked(p, dir)
		return false
	if late:
		p.late.undo(p)
	p._dash_dir = dir.normalized()
	p._dash_time_left = p.dash_duration
	p._dash_dk = 1.0
	p._dash_tk = 1.0
	ThrowHold.clear(p, true)  # 대시가 휘두름을 끊으면 느려짐·던지기 몸 돌림도 끝 (대시 뒤에 남지 않게)
	p._glide_left = 0.0
	p.hinder.blast.stop()  # 큰 밀기 끝 미끄러짐이 내닫기 뒤에 다시 흐르지 않게 (밀리는 중엔 위에서 기억만 하고 돌아감)
	p._since_dash_start = 0.0
	p._dash_start_pos = p.global_position
	p._shoved.clear()
	p.facing = p._dash_dir
	DashDirection.begin(p, p.get_tree().get_nodes_in_group(Enemy.GROUP) if p.is_inside_tree() else [], chained)
	p._dash_dk *= p.hinder.dash_mult()  # 필살 길막기 돌풍 중 시작한 내닫기는 짧게 (백스텝 배 위에)
	if p.dash_runner:
		p.dash_runner.on_start(p.global_position, p._dash_dir)
	p.dash_started.emit(p._dash_dir)
	if late:
		p.late.announce(p)
	HapticPlayer.cue(Feedback.instance, &"dash")  # 지금(설정 0)은 진동 없음
	return true


## 칸이 없어 안 나갔다고만 알린다 (그림·소리 신호, 판정·칸은 그대로). 방향이 0이면 움직이는 쪽, 그것도 없으면 바라보는 쪽.
static func blocked(p: Player, direction: Vector2) -> void:
	var dir := direction
	if dir.length_squared() < 0.0001:
		dir = p.move_input if p.move_input.length_squared() > 0.0001 else p.facing
	p.dash_blocked.emit(dir)


## 내닫기를 그 자리에서 끊는다 (삼켜짐): 끝 미끄러짐·도착 효과 없이, 끝났다고만 알린다.
static func cut(p: Player) -> void:
	if not p.is_dashing():
		return
	p._dash_time_left = 0.0
	p._since_dash_end = 0.0
	p.dash_ended.emit()


## 대시 중 한 틱의 속도. 마지막 틱은 남은 시간만큼만 가고 대시를 끝낸다 (도착 효과는 이동 뒤 _physics_process에서).
static func step(p: Player, delta: float) -> Vector2:
	var step_t := minf(delta, p._dash_time_left)
	p._dash_time_left -= delta
	var speed := p.dash_distance * p._dash_dk / (p.dash_duration * p._dash_tk)  # 백스텝은 짧고 빠르게
	var v := p._dash_dir * speed * (step_t / delta if delta > 0.0 else 0.0)
	if p._dash_time_left <= 0.0:
		p._dash_time_left = 0.0
		p._since_dash_end = 0.0
		if p.dash_glide_time > 0.0:
			p._glide_vel = p._dash_dir * speed * p.dash_glide_ratio
			p._glide_left = p.dash_glide_time
		# 대시 직후엔 가속을 다시 기다리지 않는다 (대시 → 걷기 끊김 없이).
		p._walk_vel = p.move_input * p.move_speed * p.press_walk_mult  # 단추를 누른 채면 반 걸음 그대로 (12-10 C안 검토)
		p._arrive_pending = true
		p.dash_ended.emit()
	return v


## 대시 프레임 (마지막 걸음 포함): 대시 틱·밀쳐내기·돌진 타격. struck_before = 이 프레임 전 맞힌 수.
## 마지막 걸음에서 처음 맞혔으면 끝날 때(dash_ended) 못 붙인 대가를 지금 (외부 감사 84b0930).
static func frame(p: Player, delta: float, struck_before: int) -> void:
	if p.dash_runner:
		p.dash_runner.tick(delta, p.global_position)
	var list: Array = p.get_tree().get_nodes_in_group(Enemy.GROUP)
	if p.hero and p.hero.dash_shove > 0.0:
		shove(p, list)
	if p.dash_strikes:
		DashDirection.tick(p, list, delta)
		if not p.is_dashing() and struck_before == 0 and not p.dash_struck.is_empty():
			DashDirection.end(p)


## 대시 돌격: 경로 옆 적을 대시 방향의 옆으로 밀쳐 낸다. 밀친 적 수.
static func shove(p: Player, list: Array) -> int:
	var n := 0
	for e in list:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or p._shoved.has(en.get_instance_id()):
			continue
		var off := en.global_position - p.global_position
		if off.length() > p.hero.dash_shove_radius + en.body_radius:
			continue
		p._shoved[en.get_instance_id()] = true
		var side := p._dash_dir.orthogonal()
		if off.dot(side) < 0.0:
			side = -side
		en.apply_knockback((side * 0.8 + p._dash_dir * 0.4).normalized() * p.hero.dash_shove)
		n += 1
	return n


## 내닫기 한 번이 실제로 가는 거리 (끝 미끄러짐 포함 — step의 속도 × 시간 + 미끄러짐 삼각형):
## D·dk + 미끄러짐(틱 단위, reach_with) (dk·tk = 뒤로 빠지기 거리·시간 배수, 아니면 1). dir 쪽으로 to_enemy 적에게서 내닫을 때
## 그것이 뒤로 빠지기(DashDirection.classify BACK, 영웅 dash_dir.backstep_enabled)면 그 배수. 빠질 길 막기가 내려앉을 자리를 볼 때.
static func reach(p: Player, dir: Vector2 = Vector2.ZERO, to_enemy: Vector2 = Vector2.ZERO) -> float:
	var dd: DashDirData = p.hero.dash_dir if p.hero else null
	if dd and dd.backstep_enabled and DashDirection.classify(dd, dir, to_enemy) == DashDirection.Kind.BACK:
		return reach_with(p, dd.backstep_dist_mult, dd.backstep_time_mult)
	return reach_with(p, 1.0, 1.0)


## 이미 시작한 내닫기의 거리 (그 내닫기의 배수 _dash_dk·_dash_tk).
static func reach_now(p: Player) -> float:
	return reach_with(p, p._dash_dk, p._dash_tk)


## 실제와 같은 물리 틱 단위로 (Codex 재검 3): 내닫기 몸통은 D·dk 그대로, 끝 미끄러짐은 틱마다
## 속도 × (남은 미끄러짐 / G) × dt를 더한다 (Player.compute_velocity와 같은 식 — 첫 틱은 줄기 전 속도 그대로).
static func reach_with(p: Player, dk: float, tk: float) -> float:
	var body := p.dash_distance * dk
	if p.dash_glide_time <= 0.0 or p.dash_glide_ratio <= 0.0:
		return body
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var speed := body / maxf(p.dash_duration * tk, 0.001) * p.dash_glide_ratio
	var left := p.dash_glide_time
	var glide := 0.0
	while left > 0.0:
		glide += speed * (left / p.dash_glide_time) * dt
		left = maxf(left - dt, 0.0)
	return body + glide
