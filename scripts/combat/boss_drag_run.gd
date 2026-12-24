class_name BossDragRun
extends RefCounted
## 디버프 DRAG 올가미로 끌고 달림 (갈로한 광폭 29): 줄에 걸린 영웅을 달고 대장이 넓은 쪽으로 내달린다. 줄 길이보다 멀어지면 끌려간다.
## 걷기·공격은 되고, 버티며 걸으면 대장도 느려진다. 대장 반대쪽으로 내달으면 줄이 끊기며 대장이 비틀거린다 (다른 쪽 내닫기로는 안 끊김).

const HOLD := 0.06  ## 매 틱 다시 거는 값이 남는 시간

var d: BossDebuffData
var way := Vector2.UP  # 달리는 쪽
var fast := 0.0  # 다 달릴 때 빠르기 (px/초)
var began := 0.0
var until := 0.0
var strain := 0.0  # 줄이 길이보다 늘어난 몫 (0~1): 대장이 느려지고 줄이 떤다
var broken := false
var _stuck := 0
var _at := Vector2.ZERO
var _boss: WeakRef
var _p: Player


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	d = data
	began = EnemyAttack.now_sec()
	_boss = weakref(e)
	_p = p
	_at = e.global_position
	until = began + secs
	fast = BossDebuffData.at(d.pull_px, e.difficulty_mode) / maxf(secs, 0.1)
	var off := e.global_position - p.global_position
	way = _open_way(e, p, off.normalized() if off.length() > 1.0 else Vector2.UP)
	PlayerDash.cut(p)  # 걸리는 순간 내닫던 것은 여기서 끝: 걸린 뒤에 누른 것만 끊기로
	if p.dash.charges < 1:
		p.dash.charges = 1
	p.dash_started.connect(_on_dash)
	EnemySprite.show_pose(e, &"run", secs - BossDebuffData.at(d.overlap, e.difficulty_mode))  # 이어지는 수의 치켜듦을 달리기가 덮지 않게
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossLassoView
	if v:
		v.catch_hero(p)


## 영웅 반대쪽에서 가까우면서 넓은 쪽.
func _open_way(e: Enemy, p: Player, away: Vector2) -> Vector2:
	var s := PilsalPushPlan.space_of(e, p)
	s.boss_r = 0.0
	s.boss = Vector2.INF
	s.inner = Rect2()
	return PilsalPushPlan.best_dir(e.global_position, away, fast * (until - began), s)["dir"]


## 지금 달리는 빠르기: ride_rise초에 걸쳐 붙고, 줄이 늘어난 만큼 느려진다.
func speed() -> float:
	return fast * clampf((EnemyAttack.now_sec() - began) / maxf(d.ride_rise, 0.01), 0.15, 1.0) * lerpf(1.0, d.strain_slow, strain)


## 내닫기 한 번에 한 번만, 떠나는 순간의 자리로 본다 (내닫는 동안 다시 보면 대장을 뚫고 지나가는 순간 반대쪽이 되어 끊겼다, 독립 검토 12-24).
func _on_dash(dir: Vector2) -> void:
	var e := _boss.get_ref() as Enemy
	if e and is_instance_valid(_p) and cuts(dir, _p.global_position - e.global_position):
		broken = true


## 끝났으면 true.
func tick(e: Enemy, p: Player) -> bool:
	var off := p.global_position - e.global_position
	if broken:
		return true
	if EnemyAttack.now_sec() >= until or p.knock.active():
		return true
	var over := off.length() - d.rope_px
	strain = clampf(over / maxf(d.stretch_px, 1.0), 0.0, 1.0)
	var ride := riding(e) != null  # 이어지는 수를 겨누는 동안은 서 있다
	_stuck = _stuck + 1 if ride and (e.global_position - _at).dot(way) < speed() * e.get_physics_process_delta_time() * 0.3 else 0  # 싸움 시계는 그리기 틀마다만 가서 (30fps면 두 틱에 한 번) 물리 틱 길이로
	_at = e.global_position
	if _stuck > 8:  # 벽·바위에 막혔다: 넓은 쪽으로 돌아 달린다
		_stuck = 0
		way = _open_way(e, p, -way)
	var pull := Vector2.ZERO
	if over > 0.0:
		pull = -off.normalized() * ((speed() if ride else 0.0) + over * d.reel_in) * p.cc_taken_scale()
	p.hinder.hold(pull, false, 1.0, HOLD, Vector2(d.drag_tilt, until - began) if over > 0.0 else Vector2.ZERO)
	p.slow_for(HOLD, d.walk_mult)
	return false


## 순수: 이 내닫기가 줄을 끊나 (off = 대장 → 영웅). 대장 쪽만 아니면 되는 넉넉한 반쪽.
func cuts(dash: Vector2, off: Vector2) -> bool:
	return dash.dot(off.normalized()) >= d.break_dot


func clear(e: Enemy, p: Player) -> void:
	if is_instance_valid(_p) and _p.dash_started.is_connected(_on_dash):
		_p.dash_started.disconnect(_on_dash)
	if p:
		p.hinder.hold(Vector2.ZERO, false, 1.0, 0.0)
	if e.has_meta(&"pose") and (e.get_meta(&"pose") as Array)[0] == "run":
		e.remove_meta(&"pose")
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossLassoView
	if v:
		v.let_go(broken)
	if broken:
		BossDebuff.broke_free(e, d.break_reel)


## 끌고 달리는 중이면 그 실행 (이어지는 수의 예고가 시작되면 선다).
static func riding(e: Enemy) -> BossDragRun:
	var r := BossDebuff.of(e) as BossDragRun
	return r if r and e.attack and e.attack.state == EnemyAttack.State.RECOVER else null
