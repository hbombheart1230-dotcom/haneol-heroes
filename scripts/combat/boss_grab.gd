class_name BossGrab
extends BossFling
## 디버프 GRAB 붙잡아 던짐 (갈다합 광폭 29): 움켜쥐어 들어 올렸다가 넓은 쪽으로 던진다. 붙잡힌 동안·날아가는 동안 안 다치고,
## 어느 때든 내닫기 한 번이면 빠져나오며 대장이 비틀거린다. 날아가는 것은 배 튕기기(BossFling)와 같은 길.

const PULL_IN := 0.12  ## 손으로 끌려 들어가는 시간

var throw_at := 0.0
var thrown := false
var _side := 1.0


func start(e: Enemy, data: BossDebuffData, p: Player, time: float) -> void:
	d = data
	secs = maxf(time - d.grab_time, 0.1)
	throw_at = EnemyAttack.now_sec() + d.grab_time
	_last = EnemyAttack.now_sec()
	_side = 1.0 if p.global_position.x >= e.global_position.x else -1.0
	PlayerDash.cut(p)
	if p.dash.charges < 1:
		p.dash.charges = 1
	_hold(e, p)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v:
		v.grab(p)


## 손에 든 자리 (발밑 기준).
func hand(e: Enemy) -> Vector2:
	return e.global_position + Vector2(_side * d.grab_hand.x * EnemySprite.look(e), d.grab_hand.y)


func _hold(e: Enemy, p: Player) -> void:
	p.hinder.fling((hand(e) - p.global_position) / PULL_IN, HOLD, Vector2(d.fling_tilt * 0.5, d.grab_time * 2.0), d.grab_lift)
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
	var s := PilsalPushPlan.space_of(e, p)
	s.boss_r = 0.0
	s.boss = Vector2.INF
	way = PilsalPushPlan.best_dir(p.global_position, Vector2(_side, 0.35).normalized(), px, s)["dir"]
	_push(p)
	EnemySprite.show_pose(e, &"attack", 0.45)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v:
		v.throw(way)
	return false


func clear(e: Enemy, p: Player) -> void:
	super(e, p)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossGrabView
	if v:
		v.land(broken)
