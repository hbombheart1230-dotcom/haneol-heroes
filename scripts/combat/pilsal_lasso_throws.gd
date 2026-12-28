class_name PilsalLassoThrows
extends RefCounted
## 올가미를 건 갈로한이 제자리에서 던지는 돌 (33, LassoThrowData). 영웅이 도는 길의 앞쪽 바닥에 붉은 원 하나 → tell초 뒤 떨어진다.
## 멈칫하거나 내달으면 비킨다 (되돌아갈 것 없음). 맞아도 감긴 것은 그대로고 밀려나지 않는다. 답이 끝나면 떠 있던 돌도 걷힌다. 난수 없음.

var d: LassoThrowData
var rule: PilsalAnswerData
var left := 0
var gap := 0.5
var next_at := INF
var mark: BossMark
var up := false  # 예고가 떠 있나
var _swing_at := INF
var _yank_at := INF


## 올가미가 걸린 때부터.
static func start(e: Enemy, r: PilsalAnswerData, now: float) -> PilsalLassoThrows:
	var data := r.lasso_throw
	if data == null or data.mark == null:
		return null
	var t := PilsalLassoThrows.new()
	t.d = data
	t.rule = r
	t.left = data.count_at(e.difficulty_mode)
	t.gap = data.gap_at(e.difficulty_mode)
	t.next_at = now + data.first
	t._yank_at = now + 0.08
	return t


func tick(e: Enemy, p: Player, view: PilsalLassoView, now: float) -> void:
	if up:
		_watch(p, now)
	elif left > 0 and now >= next_at and not e.is_stunned():
		_throw(e, p, now)
	if now >= _swing_at:
		_swing_at = INF
		BossHeldPose.hold(e, d.pose, d.pose_up, d.pose_out, d.swing, d.swing + 0.2)
	if now >= _yank_at:
		_yank_at = INF
		if not e.is_stunned():
			BossHeldPose.hold(e, d.yank_pose, d.yank_from, d.yank_to, d.yank_time, d.yank_time + d.yank_hold)
			if is_instance_valid(view):
				view.yank()


## 떠 있는 돌: 떨어졌으면 다음 차례를 잡는다.
func _watch(p: Player, now: float) -> void:
	if is_instance_valid(mark) and not mark.struck:
		return
	if is_instance_valid(mark) and mark.hit:
		p.apply_recoil(Vector2.ZERO)  # 맞은 밀림이 감던 각을 되돌리지 않게
	mark = null
	up = false
	next_at = now + gap
	if left > 0 and gap >= d.yank_time + d.yank_hold - 0.06:
		_yank_at = now + 0.05


func _throw(e: Enemy, p: Player, now: float) -> void:
	left -= 1
	var at := spot(PilsalPushPlan.space_of(e, p), e.global_position, p.global_position, p.velocity.limit_length(p.move_speed), rule, d)
	mark = BossMark.drop(e, d.mark, at, d.tell, d.damage)
	up = true
	BossHeldPose.hold(e, d.pose, d.pose_from, d.pose_up, (d.tell - d.fly) * 0.8, d.tell)
	_swing_at = now + d.tell - d.fly
	LassoStoneFx.make(e, mark, d)


## 순수: 떨어질 자리 = 영웅이 지금 빠르기로 둘레를 tell초 돌았을 때 있을 곳. 서 있거나 붙어 있으면 영웅 발밑.
## 앞이 전장 밖이나 소품이면 설 수 있는 데까지 당긴다.
static func spot(s: PilsalPushPlan.Space, center: Vector2, hero: Vector2, going: Vector2, rule: PilsalAnswerData, t: LassoThrowData) -> Vector2:
	var off := hero - center
	var r := off.length()
	if r < rule.wrap_min_px:
		return hero
	var along := off.orthogonal() / r  # 각이 주는 쪽
	var run := clampf(going.dot(-along) * t.tell * t.lead, -t.lead_max, t.lead_max)
	var out := maxf(r, rule.wrap_min_px + t.out_px) / r  # 안쪽으로 붙어 돌면 바깥 길 위로 (대장 몸에 겹치지 않게)
	for i in 6:
		var k := 1.0 - i / 6.0
		var at := center + off.rotated(run * k / r) * lerpf(1.0, out, k * clampf(absf(run) / 120.0, 0.0, 1.0))
		if PilsalLassoAnswer._free(s, at):
			return at
	return hero


func clear(e: Enemy) -> void:
	if is_instance_valid(mark) and not mark.struck:
		mark.struck = true
		mark.queue_free()
	mark = null
	up = false
	left = 0
	BossHeldPose.drop(e)
