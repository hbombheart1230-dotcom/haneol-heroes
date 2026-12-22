class_name PilsalStillView
extends Node2D
## 갈다합 숨죽이기 그림 (12-22): 활 겨눔 한 줄을 있는 먹 붓으로. 영웅이 움직이면 곧게 영웅을 물고(진하게), 가만히 있으면 갈수록 옆으로 헤매며 옅어진다 —
## 얼마나 됐는지는 이 겨눔이 얼마나 빗나갔는지로만 보인다 (막대·고리 없음). 끊어지면 활시위 획이 튄다.

const WIDTH := 26.0
const ON_HERO := Color(0.08, 0.05, 0.05, 0.92)
const LOST := Color(0.35, 0.35, 0.36, 0.35)
const STRAY_DEG := 62.0
const END_T := 0.5

var boss: Enemy
var answer: PilsalStillAnswer
var _t := 0.0
var _stray := 0.0  # 지금 빗나간 몫 (부드럽게)
var _ending := -1.0
var _cut := false
var _said := -9.0


static func make(e: Enemy, a: PilsalStillAnswer) -> PilsalStillView:
	if GameTime.clock.is_valid() or e.get_parent() == null:
		return null
	var v := PilsalStillView.new()
	v.boss = e
	v.answer = a
	v.z_as_relative = false
	v.z_index = 7
	e.get_parent().add_child(v)
	return v


## 들켰다: 겨눔이 홱 돌아온다 (그림은 _process가 calm을 따라감) + 짧은 글.
func spotted() -> void:
	if _t - _said < 0.7:
		return
	_said = _t
	var p := MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null
	if p and Feedback.instance and Feedback.instance.fx:
		Feedback.instance.fx.add_label(p.global_position + Vector2(0, -90), "들켰다", Color(0.95, 0.9, 0.82))


func release(cut: bool) -> void:
	_ending = 0.0
	_cut = cut
	if cut and is_instance_valid(boss):  # 활시위가 끊어져 양쪽으로 튄다
		var c := _bow()
		for s: float in [-1.0, 1.0]:
			Feedback.vfx_stroke(c, c + Vector2(90.0 * s, -70.0), 14.0, 0.3, Color(0.96, 0.93, 0.86))
			Feedback.vfx_stroke(c, c + Vector2(60.0 * s, 80.0), 10.0, 0.3, Color(0.1, 0.08, 0.08))
		if Feedback.instance:
			Feedback.instance.play(&"e_bow", 0.0, 0.6)
			Feedback.instance.add_trauma(0.4)


func _bow() -> Vector2:
	return boss.global_position + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 0.6)


func _process(delta: float) -> void:
	_t += delta
	if _ending >= 0.0:
		_ending += delta
	if _ending > END_T or not is_instance_valid(boss):
		queue_free()
		return
	var want := answer.share()
	_stray = move_toward(_stray, want, delta * (9.0 if want < _stray else 1.2))  # 들키면 홱, 놓칠 땐 천천히
	queue_redraw()


func _draw() -> void:
	var p := MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null
	if p == null or (_ending >= 0.0 and _cut):
		return
	var from := _bow()
	var to := p.global_position - from
	var swing := sin(_t * 3.1) * deg_to_rad(STRAY_DEG) * _stray
	var dir := to.normalized().rotated(swing)
	var c := ON_HERO.lerp(LOST, _stray)
	if _ending >= 0.0:
		c.a *= clampf(1.0 - _ending / END_T, 0.0, 1.0)
	var end := from + dir * (to.length() - 34.0)
	Ink.stroke(self, from + dir * 40.0, end, WIDTH, c)
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, end, dir.angle(), Vector2(70, 58), c)
