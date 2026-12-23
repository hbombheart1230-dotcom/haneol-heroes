class_name PilsalSnowView
extends Node2D
## 갈다합 필살 '고함에 무너지는 눈' (12-23 사용자 '기꺾 당위성'): 답 창 내내 화면 위에 큰 눈 더미 한 획이 매달려 쌓이고, 고함마다 금이 간다.
##   풀면 (가만히)  더미가 통째로 갈다합에게 떨어진다 → 그로기.
##   못 풀면        그대로 매달려 있다가 범위가 굳을 때 영웅 쪽 눈사태(PilsalShapeFx.creep)가 이어받는다.
## 같은 눈이 누구에게 떨어지느냐로 읽히게: 획은 눈사태와 같은 자료(PilsalAnswerData.still_snow) 하나. 그림만 — 때는 PilsalStillAnswer가 정한다.

const LONG := 1150.0
const HANG := 0.17  # 매달린 높이 (화면 높이의 몫)
const THIN := 130.0  # 더미의 먹 폭: 처음 → 다 쌓임 → 떨어질 때
const THICK := 210.0
const BURY := 300.0
const CRACKS: Array[float] = [-0.2, 0.17, -0.02]  # 고함마다 금 자리 (더미 길이의 몫)
const CRY := 0.45  # 고함 획이 머무는 시간
const INK := Color(0.03, 0.03, 0.05, 0.95)
const SNOW := Color(0.95, 0.98, 1.0, 0.95)

var boss: Enemy
var answer: PilsalStillAnswer
var _ledge: ElementStrokeFx
var _top: Node2D
var _t := 0.0
var _cracked: Array[float] = []  # 금이 간 때
var _cry := -9.0
var _cry_n := 0
var _shake := 0.0
var _fall := 0.0  # 떨어지는 데 걸리는 시간 (0 = 매달림)
var _fell := 0.0
var _landed := false
var _from := Vector2.ZERO
var _left := -1.0  # 못 풀고 창이 끝난 뒤
var _gone := false


static func make(e: Enemy, a: PilsalStillAnswer) -> PilsalSnowView:
	if GameTime.clock.is_valid() or e.get_parent() == null or a.rule.still_snow == null:
		return null
	var v := PilsalSnowView.new()
	v.boss = e
	v.answer = a
	v.z_as_relative = false
	v.z_index = 6
	e.get_parent().add_child(v)
	var d := a.rule.still_snow.duplicate() as ElementStrokeData
	d.hold = 60.0  # 매달린 동안 마르지 않는다 (_dry가 끝낸다)
	d.under_bodies = false
	v._ledge = ElementStrokeFx.band(v, d, Vector2.ZERO, Vector2.RIGHT, LONG, THIN)
	v._ledge.z_index = 0
	v._ledge.uv = PilsalShapeFx.WALL_UV
	v._top = Node2D.new()
	v._top.draw.connect(v._draw_top)
	v.add_child(v._top)
	v._place()
	return v


## n번째 고함 (1부터): 금 하나 더, 더미가 흔들린다. 갈수록 세게.
func shout(n: int) -> void:
	_cry = _t
	_cry_n = n
	_shake = 5.0 * n
	if n > _cracked.size():
		_cracked.append(_t)
	var fb := Feedback.instance
	if fb:
		fb.play_db(&"v_boss_cry", -8.0 + 4.0 * n, 1.1 - 0.1 * n)  # 갈수록 크고 낮게
		fb.play_db(&"gugak_buk", -4.0 + 2.0 * n, 0.95 - 0.1 * n)
		fb.add_trauma(0.12 * n)


## 다 가만히 있었다: 더미가 secs초 동안 갈다합에게 떨어진다.
func fall(secs: float) -> void:
	_fall = maxf(secs, 0.05)
	_from = position


func release(solved: bool) -> void:
	if not solved:
		_left = 0.0
	elif not _landed:
		_land()


func _land() -> void:
	_landed = true
	_dry(0.45, 0.5)
	if is_instance_valid(boss):
		ElementDustFx.along(self, _ledge.data, _ledge, 4, 1.2)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_kill", 0.0, 0.8)
		fb.play_db(&"e_heavy", 3.0, 0.65)
		fb.add_trauma(0.75)


## wait초 뒤 secs초에 걸쳐 마른다.
func _dry(wait: float, secs: float) -> void:
	_gone = true
	if is_instance_valid(_ledge):
		_ledge.data.hold = maxf(_ledge.age() - _ledge.data.draw_on, 0.0) + wait
		_ledge.data.dry = secs


func _process(delta: float) -> void:
	_t += delta
	_shake = move_toward(_shake, 0.0, delta * 30.0)
	if not is_instance_valid(_ledge) or not is_instance_valid(boss):
		queue_free()
		return
	if _fall > 0.0 and not _landed:  # 싸움 시계로: 타격 멈춤이 끼어도 닿는 순간과 기꺾이 같은 때
		_fell = _fall - maxf(answer.fall_at - EnemyAttack.now_sec(), 0.0)
	if _left >= 0.0:
		_left += delta
		if not _gone and (boss.has_meta(PilsalShapeFx.CREEP) or not PilsalRange.active(boss) or _left > 9.0):  # 영웅 쪽 눈사태가 이어받았다 · 필살이 접혔다
			_dry(0.0, 0.25)
	_place()
	_top.queue_redraw()


func _place() -> void:
	var piled := clampf(_t / maxf(answer.rule.time, 0.1), 0.0, 1.0) * 0.4 + 0.2 * _cracked.size()
	var ink := lerpf(THIN, THICK, clampf(piled, 0.0, 1.0))
	if _fall > 0.0:
		var k := clampf(_fell / _fall, 0.0, 1.0)
		position = _from.lerp(boss.global_position + Vector2(0, -30), k * k)  # 떨어질수록 빠르게
		ink = lerpf(ink, BURY, k)
	elif not _gone:
		var r := CameraView.rect(get_viewport())
		if r.size.y <= 0.0:
			r = Rect2(boss.global_position - Vector2(360, 640), Vector2(720, 1280))
		position = Vector2(r.get_center().x, r.position.y + r.size.y * HANG) + Vector2(sin(_t * 71.0), cos(_t * 57.0)) * _shake
	if is_instance_valid(_ledge):
		_ledge.width = ink / PilsalShapeFx.INK_K
		_ledge.position = Vector2(LONG * 0.5, _ledge.width * (0.5 - PilsalShapeFx.INK_MID))


## 더미 위의 금 (고함마다 하나, 위에서 아래로 그어짐)과 입에서 눈으로 솟는 고함 획.
func _draw_top() -> void:
	if not _gone:
		for i in mini(_cracked.size(), CRACKS.size()):
			var k := clampf((_t - _cracked[i]) / 0.12, 0.0, 1.0)
			var at := Vector2(CRACKS[i] * LONG, -THICK * 0.45)
			for j in 4:
				if k * 4.0 <= float(j):
					break
				var to := at + Vector2((26.0 if (i + j) % 2 == 0 else -30.0), THICK * 0.3) * clampf(k * 4.0 - j, 0.0, 1.0)
				InkPaint.along(_top, InkPaint.STROKE, at, to, 26.0 - 4.0 * j, INK, 0.1)
				InkPaint.along(_top, InkPaint.STROKE, at + Vector2(5, 0), to + Vector2(5, 0), 7.0, SNOW, 0.1)
				if j == 1 or j == 2:  # 가지: 얼음 금은 갈라지며 번진다
					var side := 1.0 if (i + j) % 2 == 0 else -1.0
					var tip := to + Vector2(side * (46.0 + 14.0 * j), 26.0 - 16.0 * (j - 1)) * clampf(k * 4.0 - j, 0.0, 1.0)
					InkPaint.along(_top, InkPaint.STROKE, to, tip, 13.0, INK, 0.1)
					InkPaint.along(_top, InkPaint.STROKE, to + Vector2(3, 0), tip + Vector2(3, 0), 4.0, SNOW, 0.1)
					InkPaint.along(_top, InkPaint.STROKE, to.lerp(tip, 0.55), to.lerp(tip, 0.55) + Vector2(side * 12.0, 30.0) * clampf(k * 4.0 - j, 0.0, 1.0), 8.0, INK, 0.1)
				at = to
	var age := _t - _cry
	if age < CRY and _fall <= 0.0:
		var mouth := boss.global_position + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 1.5) - position
		var a := 1.0 - age / CRY
		var far := 70.0 + 55.0 * _cry_n
		for i in 5:
			var way := Vector2.UP.rotated(deg_to_rad(-44.0 + 22.0 * i))
			var gone := 30.0 + far * (1.0 - a * a)
			InkPaint.along(_top, InkPaint.STROKE, mouth + way * gone, mouth + way * (gone + far * 0.8), 10.0 + 6.0 * _cry_n, Color(INK, INK.a * a))
			InkPaint.along(_top, InkPaint.STROKE, mouth + way * gone, mouth + way * (gone + far * 0.7), 4.0 + 2.5 * _cry_n, Color(SNOW, SNOW.a * a))
