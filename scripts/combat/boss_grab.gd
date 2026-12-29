class_name BossGrab
extends BossFling
## 디버프 GRAB 붙잡아 던짐 (갈다합 광폭 29): 움켜쥐어 들어 올렸다가 넓은 쪽으로 던진다. 붙잡힌 동안·날아가는 동안 안 다치고,
## 어느 때든 내닫기 한 번이면 빠져나오며 대장이 비틀거린다. 날아가는 것은 배 튕기기(BossFling)와 같은 길.

const OFF_HAND := 60.0  ## 손에서 이만큼(px) 넘게 떨어져 있으면 잡을 때 고른 쪽을 안 믿는다
const PULL_IN := 0.12  ## 손으로 끌려 들어가는 시간

var throw_at := 0.0
var thrown := false
var aim := Vector2.LEFT  # 던질 쪽: 잡는 순간 정해 화살촉이 풀릴 때까지 한쪽만 가리킨다 (33)


func start(e: Enemy, data: BossDebuffData, p: Player, time: float) -> void:
	d = data
	secs = maxf(time - d.grab_time, 0.1)
	throw_at = EnemyAttack.now_sec() + d.grab_time
	_last = EnemyAttack.now_sec()
	PlayerDash.cut(p)
	if p.dash.charges < 1:
		p.dash.charges = 1
	aim = _widest(e, p, hand(e), BossDebuffData.at(d.fling_px, e.difficulty_mode) * p.cc_taken_scale())
	_hold(e, p)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v:
		v.grab(p)


## 던질 쪽: from에서 가장 넓은 쪽 (손이 다닐 자리 밖이면 영웅이 걸려 있을 가장자리에서).
func _widest(e: Enemy, p: Player, from: Vector2, far: float) -> Vector2:
	var s := PilsalPushPlan.space_of(e, p)
	s.boss_r = 0.0
	s.boss = Vector2.INF
	return PilsalPushPlan.best_dir(WalkArea.clamp_point(s.area, from), Vector2(signf(d.grab_hand.x), 0.35).normalized(), far, s)["dir"]


## 손에 매달린 자리 (발밑 기준): 그림의 치켜든 손(BossGrabView.drive, 늘 화면 왼쪽)에 맞춘 값이라 대장 몸을 안 가린다.
func hand(e: Enemy) -> Vector2:
	return e.global_position + d.grab_hand


func _hold(e: Enemy, p: Player) -> void:
	p.hinder.fling((hand(e) - p.global_position) / PULL_IN, HOLD, Vector2(d.fling_tilt * 0.3, d.grab_time * 2.0), d.grab_lift)
	p.hinder.wriggle = d.grab_wriggle
	p.grant_invulnerability(HOLD * 2.0)


func tick(e: Enemy, p: Player) -> bool:
	if p.is_dashing():
		broken = true
		return true
	p.grant_invulnerability(HOLD * 2.0)  # 붙잡힌 동안·날아가는 동안 안 다친다
	if thrown:
		return super(e, p)
	if p.knock.active():
		return true
	if EnemyAttack.now_sec() < throw_at:
		_hold(e, p)
		return false
	thrown = true
	super.start(e, d, p, secs)
	if p.global_position.distance_to(hand(e)) >= OFF_HAND:
		aim = _widest(e, p, p.global_position, px)
	way = aim  # 벽에 걸려 손까지 못 왔으면 그 자리에서 다시
	_push(p)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v:
		v.throw(way)
	return false


func clear(e: Enemy, p: Player) -> void:
	super(e, p)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v:
		v.land(broken)
