class_name HeroFlinch
extends RefCounted
## 영웅 맞는 반응 상태 (HeroFlinchData): 맞은 순간 react가 밀림·소리·먹 방울을 내고, 자세(젖힘·기울기·찌그러짐)와
## 한지색 번쩍 진하기는 시간에 따라 줄어든다. 그림만 바꾸고 판정·입력은 그대로 (PlayerPose·HeroHitFlash가 읽는다).

var data: HeroFlinchData
var tier: HeroFlinchTier
## 밀리는 쪽 (맞은 곳의 반대, 단위 벡터).
var dir: Vector2 = Vector2.ZERO
var t: float = INF
## 밀림: 영웅 공격 반동(Player.apply_recoil)과 따로 더하는 칸 (휘두를 때 반동이 밀림을 지우지 않게). PlayerMove.step이 더한다.
var knock_vel: Vector2 = Vector2.ZERO
var knock_left: float = 0.0


func _init(d: HeroFlinchData = null) -> void:
	data = d if d else HeroFlinchData.get_default()


## 맞았다: 단계를 고르고 처음부터. 반환: 고른 단계 (꺼져 있으면 null).
func start(amount: int, max_hp: int, push: Vector2) -> HeroFlinchTier:
	if data == null or not data.enabled:
		return null
	tier = data.tier_for(amount, max_hp)
	if tier == null:
		return null
	dir = push.normalized() if push != Vector2.ZERO else Vector2.DOWN
	t = 0.0
	return tier


## 이번 틱 밀림 속도 (PlayerMove.step, 걷기에 더함).
func knock_step(delta: float) -> Vector2:
	if knock_left <= 0.0 or delta <= 0.0:
		return Vector2.ZERO
	var v := knock_vel * (minf(delta, knock_left) / delta)
	knock_left = maxf(knock_left - delta, 0.0)
	return v


## 밀림을 지운다: 적 제어(끌기·밀치기·묶기)가 걸렸을 때 (EnemyActions.control)·멈출 때 (Player.halt).
func stop_knock() -> void:
	knock_left = 0.0
	knock_vel = Vector2.ZERO


func tick(delta: float) -> void:
	if t < INF:
		t += delta


func is_big() -> bool:
	return tier != null and data != null and tier == data.big


## 자세 세기 1 → 0 (빨리 젖혔다 천천히 돌아옴).
func pose_k() -> float:
	if tier == null or tier.pose_time <= 0.0 or t >= tier.pose_time:
		return 0.0
	var k := 1.0 - t / tier.pose_time
	return k * k


func offset() -> Vector2:
	return dir * tier.lean_px * pose_k() if tier else Vector2.ZERO


## 밀리는 쪽으로 기울기 (라디안): 오른쪽으로 밀리면 시계 방향. 위아래로만 밀리면 반만.
func tilt() -> float:
	if tier == null:
		return 0.0
	var s := signf(dir.x) if absf(dir.x) > 0.2 else 0.5
	return deg_to_rad(tier.tilt_deg) * s * pose_k()


func squash() -> Vector2:
	return Vector2.ONE.lerp(tier.squash, pose_k()) if tier else Vector2.ONE


## 한지색 번쩍 진하기 (0~1).
func flash_k() -> float:
	if tier == null or tier.flash_time <= 0.0 or t >= tier.flash_time:
		return 0.0
	return 1.0 - 0.5 * t / tier.flash_time


## 밀리는 쪽: from(맞은 곳)이 있으면 그 반대, 없으면 source_radius 안 가장 가까운 적의 반대, 그것도 없으면 바라보는 반대.
static func push_dir(at: Vector2, from: Vector2, enemies: Array, facing: Vector2, radius: float) -> Vector2:
	if from.is_finite() and from.distance_squared_to(at) > 1.0:
		return (at - from).normalized()
	var best := radius * radius
	var near := Vector2.INF
	for e in enemies:
		var n := e as Node2D
		if n == null:
			continue
		var d2 := n.global_position.distance_squared_to(at)
		if d2 < best and d2 > 1.0:
			best = d2
			near = n.global_position
	if near.is_finite():
		return (at - near).normalized()
	return -facing.normalized() if facing != Vector2.ZERO else Vector2.DOWN


## 맞은 순간 (PlayerHurt.take): 자세 시작 + 밀림 (끌리는 중·내닫는 중에는 빼고, 이 맞음이 건 제어가 있으면 control이 지운다) + 타격음 + 큰 한 방 먹 방울.
static func react(p: Player, amount: int, from: Vector2) -> void:
	var f := p.flinch
	var known := from.is_finite() and from.distance_squared_to(p.global_position) > 1.0  # 내려찍기 한가운데면 모름
	var enemies: Array = p.get_tree().get_nodes_in_group(Enemy.GROUP) if p.is_inside_tree() and not known else []
	var tr := f.start(amount, p.health.max if p.health else 0, push_dir(p.global_position, from, enemies, p.facing, f.data.source_radius))
	if tr == null:
		return
	if tr.knock_px > 0.0 and not p.cc_guard.pulling() and not p.is_dashing() and not p.is_dead():
		f.knock_left = maxf(tr.knock_time, 0.001)
		f.knock_vel = f.dir * tr.knock_px / f.knock_left
	var fb := Feedback.instance
	if fb == null:
		return
	if tr.sfx != &"":
		fb.play(tr.sfx, 0.0, tr.sfx_pitch)
	if tr.sfx_extra != &"":
		fb.play(tr.sfx_extra, 0.0)
	if tr.drops > 0 and fb.kill_fx:
		fb.kill_fx.drops(p.global_position, f.dir, tr.drops)
