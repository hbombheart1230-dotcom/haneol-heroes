class_name BossGuardTether
extends RefCounted
## 막는 상태 원인 보이기 (Codex 12-09·12-10 "막는 원인이 바로 안 읽힘"): 우두머리를 지금 막고 있는 세운 것(군기·불붙은 널판)에서
## 우두머리 몸까지 한지빛 붓 획 한 줄 (InkPaint.STREAK, 우두머리 몸 그림 아래). 막는 동안만, 시뮬(GameTime.clock)에선 안 그림.
## 예전엔 FxLayer 검기 획(붉은 검기 그림 × 색)이라 붉게·어두운 바닥에선 안 보였다.

const COLOR := Color(0.94, 0.9, 0.82, 0.8)  # 한지빛: 어두운 바닥(노량)·밝은 바닥(한산) 모두
const WIDTH := 14.0
const LINES := &"guard_tether_lines"
const SAID := &"guard_label_said"
const WASH := preload("res://assets/vfx/ink_wash_rect.png")


## g = 지금 막고 있는 세운 것들 (BossFrame.guards). 비면 줄을 지운다.
static func tick(e: Enemy, g: Array[Enemy]) -> void:
	if GameTime.clock.is_valid() or e == null:
		return
	if g.is_empty():
		e.remove_meta(SAID)  # 다음에 다시 막히면 다시 알림
		if e.has_meta(LINES):
			e.remove_meta(LINES)
			e.queue_redraw()
		return
	_say(e)
	var pts: Array[Vector2] = []
	for p: Enemy in g:
		if is_instance_valid(p):
			pts.append(p.global_position)
	e.set_meta(LINES, pts)
	e.queue_redraw()


## 우두머리 _draw (EnemyArt.draw, 몸 아래): 줄 긋기.
static func draw(e: Enemy) -> void:
	if not e.has_meta(LINES):
		return
	for at: Vector2 in e.get_meta(LINES):
		var to := e.to_local(at)
		var d := to.length()
		if d < 1.0:
			continue
		e.draw_set_transform(Vector2.ZERO, to.angle(), Vector2.ONE)
		e.draw_texture_rect(InkPaint.STREAK, Rect2(0.0, -WIDTH * 0.5, d, WIDTH), false, COLOR)
		e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 막는 상태가 걸린 순간 한 번: '<원인>: 막힘' 붓글씨 + 뒤 먹 번짐 (BossFrameData.guard_label).
static func _say(e: Enemy) -> void:
	var f := BossFrame.of(e)
	var fb := Feedback.instance
	if f == null or f.guard_label == "" or e.has_meta(SAID) or fb == null or fb.fx == null:
		return
	e.set_meta(SAID, true)
	var at := e.global_position + Vector2(0, -e.body_radius * e.size_mult * 1.2)
	fb.fx.add_fall(WASH, at + Vector2(0, -36), at + Vector2(0, -36), 2.0, 320.0, 0.0, Color(0.01, 0.01, 0.03, 0.85))
	fb.fx.add_label(at, f.guard_label, Color(1, 1, 1), 64, 2.0)
