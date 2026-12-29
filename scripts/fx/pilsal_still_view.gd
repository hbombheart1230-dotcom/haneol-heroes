class_name PilsalStillView
extends Node2D
## 갈다합 숨죽이기 그림 (12-22): 사냥꾼의 눈길 = 있는 붓 화살촉 넷. 영웅이 움직이면 바짝 물고, 가만히 있으면 갈수록 멀어져 헤매며 옅어진다 —
## 얼마나 됐는지는 눈길이 얼마나 멀어졌는지로만 보인다 (막대·고리 없음). 대장 곁에 붙어 있어도 보인다 (12-22 영상: 대장→영웅 겨눔 줄은 붙으면 안 보였음).

const INK := Color(0.05, 0.03, 0.03)
const PAPER := Color(0.97, 0.93, 0.84)
const NEAR_R := 74.0
const FAR_R := 230.0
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
	if a.rule.gaze_time > 0.0:  # 지옥: 헤매던 눈길이 한 번 스쳐 지나간다
		PilsalGaze.make(v, e, a.rule)
	return v


## 들켰다: 겨눔이 홱 돌아온다 (그림은 _process가 calm을 따라감) + 짧은 글.
func spotted() -> void:
	if _t - _said < 0.7:
		return
	_said = _t
	var p := MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null
	if p and Feedback.instance and Feedback.instance.fx:
		PilsalWhy.word(Feedback.instance.fx, p.global_position + Vector2(0, -90), "들켰다", Color(0.95, 0.9, 0.82))


func release(cut: bool) -> void:
	_ending = 0.0
	_cut = cut
	if cut and is_instance_valid(boss):  # 사냥감을 놓쳐 휘청: 획이 양쪽으로 튄다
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


## 영웅을 문 겨눔촉 넷: 들키면 바짝·또렷이, 가만히 있을수록 멀어지며 돌고 엉뚱한 쪽을 보고 옅어진다. 한지빛 촉 밑에 먹 테.
func _draw() -> void:
	var p := MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null
	if p == null:
		return
	var at := p.global_position + Vector2(0, -14)
	var fade := 1.0
	var out := 0.0
	if _ending >= 0.0:
		fade = clampf(1.0 - _ending / END_T, 0.0, 1.0)
		out = 160.0 * (1.0 - fade) if _cut else 0.0
	var r := lerpf(NEAR_R, FAR_R, _stray) + out
	for i in 4:
		var wob := sin(_t * (2.1 + i * 0.7) + i * 1.9)
		var ang := PI * 0.25 + i * PI * 0.5 + _stray * (_t * 0.9 + wob * 0.5)
		var pos := at + Vector2(cos(ang), sin(ang) * 0.8) * (r + wob * 26.0 * _stray)
		var look := ang + PI + wob * 1.5 * _stray
		var size := Vector2(74, 60) * lerpf(1.15, 0.8, _stray)
		var a := lerpf(1.0, 0.35, _stray) * fade
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, pos, look, size * 1.3, Color(INK, a * 0.85))
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, pos, look, size, Color(PAPER, a))
