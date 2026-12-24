class_name AttackTrack
extends RefCounted
## 따라 겨눔 (AttackTrackData, EnemyAttackData.track): 예고 동안 띠·자리가 영웅을 따라가다 끝 lock초에 굳는다.
## EnemyAttackPhase가 예고 시작(start)과 예고 틱(tick)에 부르고, 내딛는 걸음은 EnemySteer.busy가 읽는다. track이 비면 아무것도 안 한다.

## 굳은 때 (EnemyAttack.age). 없으면 아직.
const LOCKED := &"track_locked"
## 굳는 순간 번쩍이는 초.
const FLASH := 0.07


## 예고 시작: 첫 자리 (앞발은 옆으로 비킨 자리, 걸어 들어가기는 끔 — step_speed가 대신).
static func start(a: EnemyAttack, self_pos: Vector2, player: Player) -> void:
	a.remove_meta(LOCKED)
	var t := a.data.track
	if t == null or player == null:
		return
	a.walkup_px = 0.0
	a.aim_origin = self_pos
	if a.data.kind == EnemyAttackData.Kind.SLAM:
		a.target_point = spot(t, self_pos, player.global_position)


## 예고 틱 (남은 시간을 줄이기 전). 영웅이 내닫는 중이거나 이미 빠져나갔으면 그 자리에 둔다.
static func tick(a: EnemyAttack, delta: float, self_pos: Vector2, player: Player) -> void:
	var t := a.data.track
	if t == null or a.has_meta(LOCKED) or player == null or player.is_dead():
		return
	if a._timer <= t.lock or a._holding:
		a.set_meta(LOCKED, a.age)
		return
	if a._evaded or player.is_dashing():
		return
	var hero := player.global_position
	if a.data.kind == EnemyAttackData.Kind.SLAM:
		a.target_point = a.target_point.move_toward(spot(t, self_pos, hero), t.slide_speed * delta)
	else:
		a.target_point = hero
	a.aim_origin = self_pos
	var to := hero - self_pos
	if to.length_squared() > 1.0:
		var lim := deg_to_rad(t.turn_deg) * delta
		a.aim_dir = a.aim_dir.rotated(clampf(a.aim_dir.angle_to(to), -lim, lim))
	a._was_inside = a.contains(hero)  # 자리가 옮겨 간 것은 영웅이 빠져나간 것이 아니다


## 떨어질 자리 (순수): 영웅 쪽 reach_px까지, 옆으로 side_px.
static func spot(t: AttackTrackData, from: Vector2, hero: Vector2) -> Vector2:
	var to := hero - from
	var dir := to.normalized() if to.length_squared() > 1.0 else Vector2.DOWN
	var far := minf(to.length(), t.reach_px) if t.reach_px > 0.0 else to.length()
	return from + dir * far + dir.orthogonal() * t.side_px


## 예고 동안 내딛는 속도 (굳기 전까지만).
static func step_velocity(e: Enemy) -> Vector2:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or a.data.track == null or a.data.track.step_speed <= 0.0 or a.has_meta(LOCKED):
		return Vector2.ZERO
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return Vector2.ZERO
	var to := p.global_position - e.global_position
	return to.normalized() * a.data.track.step_speed if to.length() > a.data.track.step_keep else Vector2.ZERO


## 막 굳어 번쩍이는 중 (EnemyArt).
static func flashing(a: EnemyAttack) -> bool:
	return a.has_meta(LOCKED) and a.age - float(a.get_meta(LOCKED)) < FLASH


## 버틴 영웅이 맞았다: 밀리지는 않고 멈칫 + 소리 (HeroKnockRun). 멈춤 끈 쪽(시뮬·도우미)은 안 멈춘다.
static func brace_jolt(d: EnemyAttackData, p: Player) -> void:
	if d == null or d.track == null or d.track.brace_jolt <= 0.0 or d.hero_knock == HeroKnockData.Knock.AUTO:
		return
	var tree := p.get_tree() if p.is_inside_tree() else null
	if tree and SkillCaster.hit_stop_on_for(tree, p):
		GameTime.stop_world(tree, d.track.brace_jolt, HeroKnockData.get_default().stop_scale, 0.0, true, 0.0, &"hero_brace")
	if Feedback.instance:
		Feedback.instance.play(&"thud")
