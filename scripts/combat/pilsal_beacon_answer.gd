class_name PilsalBeaconAnswer
extends RefCounted
## 필살 답 BEACON (오시와케 '봉화', 12-23): 활 부대 총대장이 신호 불화살을 쏘는 동안 곁에 꺼진 봉화가 하나 선다. 불화살이 가까이 왔을 때
## 봉화 쪽으로 내달으면 그 바람에 불화살이 끌려가 봉화에 불이 붙고, 신라 군사의 화살이 오시와케에게 쏟아진다.
## 예전 답(대장에게 되받아치기)은 대장 쪽으로 자주 내닫는 손이 43~57% 저절로 풀었다 → 내닫는 '쪽'이 답이 된다.
## 쏘기는 있는 길 (BossPilsalAnswer._shoot_due: SHOTS_LEFT·NEXT_SHOT), 풀림 표시도 REFLECTED 그대로.

const META := &"pilsal_beacon"
const FLY := 1100.0  # 끌려간 불화살 빠르기 (px/s)
const BLOCK := 60.0  # 대장 몸 둘레 이만큼을 지나는 쪽은 막힌 것

var rule: PilsalAnswerData
var spot := Vector2.INF
var from := Vector2.ZERO  # 불화살을 낚은 자리
var caught_at := -1.0
var lit_at := INF
var grabs := 0
var _dash_seen := INF  # 마지막으로 본 내닫기 뒤 흐른 시간 (새 내닫기를 가림)
var _view: PilsalBeaconView


static func of(e: Enemy) -> PilsalBeaconAnswer:
	return e.get_meta(META) as PilsalBeaconAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var p := MetaRef.valid(e.target) as Player
	var a := PilsalBeaconAnswer.new()
	a.rule = d
	e.set_meta(META, a)
	e.set_meta(BossPilsalAnswer.SHOTS_LEFT, d.count)
	e.set_meta(BossPilsalAnswer.NEXT_SHOT, EnemyAttack.now_sec() + d.shot_first)
	e.remove_meta(BossPilsalAnswer.REFLECTED)
	if p == null:
		return
	var s := PilsalPushPlan.space_of(e, p)
	var side := (p.global_position - e.global_position).orthogonal().normalized()
	if side == Vector2.ZERO:
		side = Vector2.RIGHT
	var view := BossPilsalAnswer.view_rect()
	if view.has_area() and absf(view.end.x - p.global_position.x) > absf(p.global_position.x - view.position.x):  # 넓은 쪽으로
		side = side if side.x > 0.0 else -side
	else:
		side = side if side.x < 0.0 else -side
	a.spot = PilsalFarSpot.pick(p.global_position, side, d.beacon_px, d.min_boss_px, view, s, p.global_position)
	if not a.spot.is_finite():
		a.spot = p.global_position + side * d.beacon_px
	a._view = PilsalBeaconView.make(e, a)


## 순수: hero에서 dir로 내달은 것이 봉화 쪽인가 (±deg 안, 대장이 사이를 막지 않음).
static func toward(hero: Vector2, dir: Vector2, spot_at: Vector2, deg: float, boss: Vector2, boss_r: float) -> bool:
	var to := spot_at - hero
	if dir.length_squared() < 0.0001 or to.length_squared() < 1.0 or absf(dir.angle_to(to)) > deg_to_rad(deg):
		return false
	return Geometry2D.get_closest_point_to_segment(boss, hero, spot_at).distance_to(boss) > boss_r + BLOCK


func done() -> bool:
	return EnemyAttack.now_sec() >= lit_at


func caught() -> bool:
	return caught_at >= 0.0


func tick(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return
	if caught():
		if done() and not e.has_meta(BossPilsalAnswer.REFLECTED):
			e.set_meta(BossPilsalAnswer.REFLECTED, true)
			PilsalPayoff.note(e, spot)
			if is_instance_valid(_view):
				_view.light()
		return
	var fresh := p._since_dash_start < _dash_seen  # 이번에 새로 시작한 내닫기
	_dash_seen = p._since_dash_start
	if not fresh or p._since_dash_start > 0.1:
		return
	var arrow := _nearest_shot(e, p.global_position)
	if arrow == null:
		return
	if not toward(p.global_position, p._dash_dir, spot, rule.aim_deg, e.global_position, e.body_radius * e.size_mult):
		return
	grabs += 1
	from = arrow.global_position
	caught_at = EnemyAttack.now_sec()
	lit_at = caught_at + from.distance_to(spot) / FLY
	if e.has_meta(BossPilsalAnswer.UNTIL):  # 창 끝에 맞게 끌었으면 불이 붙을 때까지 창을 기다린다 (12-23 검토)
		e.set_meta(BossPilsalAnswer.UNTIL, maxf(float(e.get_meta(BossPilsalAnswer.UNTIL)), lit_at + 0.1))
		BossPilsalAnswer.hold_back(e, lit_at - EnemyAttack.now_sec() + 0.1)  # 날아가는 동안 필살 첫 칸 예고도 안 뜨게
	arrow.target = null  # 지워지기 전 같은 틀에 제 충돌이 한 번 더 돌아 보통 되받기까지 나가던 것 (대장 추가 피해, 23.1)
	arrow.set_physics_process(false)
	arrow.queue_free()
	p.register_evade(false, true)
	if Feedback.instance:
		Feedback.instance.play(&"slash", 0.0, 1.1)
		Feedback.instance.add_trauma(0.25, (spot - from).normalized())


## 가까이 온 신호 불화살 (grab_px 안), 없으면 null.
func _nearest_shot(e: Enemy, at: Vector2) -> EnemyArrow:
	var best: EnemyArrow = null
	var bd := rule.grab_px
	var sp := e.get_parent()
	for c in (sp.get_children() if sp else []):
		if c is EnemyArrow and c.has_meta(BossPilsalAnswer.SHOT) and not c.is_queued_for_deletion():
			var d: float = (c as EnemyArrow).global_position.distance_to(at)
			if d <= bd:
				bd = d
				best = c
	return best


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a and is_instance_valid(a._view):
		a._view.release()
	e.remove_meta(META)
