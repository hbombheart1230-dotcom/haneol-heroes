class_name PilsalHornView
extends Node2D
## 나팔 소리 줄기 (12-22 이만주): 산 나팔수마다 짧은 먹 획 셋이 대장 쪽으로 흘러간다 — '저 둘이 대장을 돕고 있다'가 보이게.
## 나팔수는 가까이서 친 것만 맞는다: 멀리서 맞으면 "가까이서!" 글 (0.8초에 한 번).

const INK := Color(0.07, 0.1, 0.14, 0.85)
const EVERY := 1.1

var horn: Enemy
var boss: Enemy
var _t := 0.0
var _said := -INF


static func make(w: Enemy, e: Enemy) -> PilsalHornView:
	if GameTime.clock.is_valid() or w == null or w.get_parent() == null:
		return null
	var v := PilsalHornView.new()
	v.horn = w
	v.boss = e
	w.add_child(v)
	v.z_as_relative = false
	v.z_index = 16
	return v


## 멀리서 맞음 (PilsalTargetRules).
func too_far() -> void:
	if _t - _said < 0.8 or Feedback.instance == null or Feedback.instance.fx == null:
		return
	_said = _t
	Feedback.instance.fx.add_label(horn.global_position + Vector2(0, -150), "가까이서!", Color(0.96, 0.92, 0.82), 40)


func _process(delta: float) -> void:
	var was := int(_t / EVERY)
	_t += delta
	if int(_t / EVERY) != was or _t == delta:
		EnemySprite.show_pose(horn, &"attack", EVERY * 0.8)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(boss) or not is_instance_valid(horn) or horn.health.is_dead():
		return
	var a := Vector2(0, -90)
	var b := boss.global_position + Vector2(0, -80) - global_position
	var dir := (b - a).normalized()
	var len := a.distance_to(b)
	for i in 3:
		var k := fposmod(_t * 0.7 + i / 3.0, 1.0)
		var at := a.lerp(b, k)
		var bow := dir.orthogonal() * sin(k * TAU * 1.5) * 14.0
		var fade := sin(k * PI)
		InkPaint.along(self, InkPaint.STROKE, at + bow - dir * minf(len * 0.1, 55.0), at + bow + dir * minf(len * 0.1, 55.0), 30.0, Color(INK, INK.a * fade))
