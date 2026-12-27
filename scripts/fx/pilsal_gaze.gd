class_name PilsalGaze
extends Node2D
## 갈다합 지옥 (33, 메인 12-28): 답 창이 열리자마자 사냥꾼의 눈빛이 영웅을 한 번 훑고 지나간다 — 놀라 움직이면 들킨다. 그림과 소리만, 셈은 없다.
## 눈에서 뻗는 한지빛 마른 붓 줄기 하나 + 눈의 번득임 둘 (그리기 둘). 붉은색은 예고의 것이라 안 쓴다.

const PAPER := Color(0.97, 0.94, 0.84)
const SWEEP := 0.75  ## 영웅 양쪽으로 훑는 각 (라디안)
const PAST := 190.0  ## 영웅 너머까지
const HAIRS: Array[Vector3] = [Vector3(-0.42, 0.16, 0.04), Vector3(0.02, 0.3, 0.0), Vector3(0.4, 0.12, 0.14)]  ## 가로 자리 · 굵기 몫 · 늦게 시작

var boss: Enemy
var rule: PilsalAnswerData
var _t := 0.0
var _heard := false
var _met := false
var _brush := BrushRibbons.new()


static func make(host: Node2D, e: Enemy, d: PilsalAnswerData) -> void:
	var n := PilsalGaze.new()
	n.boss = e
	n.rule = d
	host.add_child(n)


## 순수: t초에 훑는 몫 (0 → 1, 영웅은 0.5). 밖이면 -1.
static func at(t: float, d: PilsalAnswerData) -> float:
	var k := (t - d.gaze_at) / maxf(d.gaze_time, 0.01)
	return k if k >= 0.0 and k <= 1.0 else -1.0


func _process(delta: float) -> void:
	_t += delta
	if _t > rule.gaze_at + rule.gaze_time or not is_instance_valid(boss):
		queue_free()
		return
	var k := at(_t, rule)
	if k >= 0.0 and not _heard:
		_heard = true
		_say(&"e_windup", 1.4)
	if k >= 0.5 and not _met:
		_met = true
		_say(&"heartbeat", 1.0)
	queue_redraw()


static func _say(id: StringName, pitch: float) -> void:
	if Feedback.instance:
		Feedback.instance.play(id, 0.0, pitch)


func _draw() -> void:
	var k := at(_t, rule)
	var p := MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null
	if k < 0.0 or p == null:
		return
	var eye := boss.global_position + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 1.5)
	var to := p.global_position + Vector2(0, -14) - eye
	var a := sin(k * PI)
	var dir := to.normalized().rotated((k - 0.5) * 2.0 * SWEEP)
	var side := dir.orthogonal()
	var far := maxf(to.length(), 180.0) + PAST
	_brush.clear()
	for h in HAIRS:
		var at_p := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in 10:
			var u := lerpf(h.z, 1.0, i / 9.0)
			var thick := lerpf(10.0, 72.0, u)
			at_p.append(eye + dir * far * u + side * h.x * thick)
			wide.append(thick * h.y)
			col.append(Color(PAPER, a * 0.75 * (1.0 - u * u)))
		_brush.ribbon(at_p, wide, col, h.z * 300.0)
	_brush.flush(self)
	for s: float in [-1.0, 1.0]:
		InkPaint.stamp(self, InkPaint.STROKE, eye + Vector2(11.0 * s, 0), 0.2 * s, Vector2(30.0, 9.0) * (0.7 + 0.5 * a), Color(PAPER, a))
