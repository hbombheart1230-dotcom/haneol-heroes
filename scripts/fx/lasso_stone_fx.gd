class_name LassoStoneFx
extends Node2D
## 갈로한이 던지는 돌 (33, LassoThrowData): 치켜든 손에 들려 있다가 손을 떠나 돌며 날아가, 붉은 원이 터지는 틀에 그 자리에 닿아 깨진다.
## 시각은 늘 표시(BossMark)의 남은 시간. 있는 바위 그림 한 장, 그리기 하나 (그늘은 있는 먹 점). 그림만.

var boss: Enemy
var mark: BossMark
var d: LassoThrowData
var _legs: LassoLegs
var _from := Vector2.INF
var _turn := 0.0
var _age := 0.0


static func make(e: Enemy, m: BossMark, data: LassoThrowData) -> LassoStoneFx:
	if GameTime.clock.is_valid() or data.tex == null:
		return null
	var n := LassoStoneFx.new()
	n.boss = e
	n.mark = m
	n.d = data
	n._legs = LassoLegs.new(e)
	n.z_as_relative = false
	n.z_index = 18  # 몸 위, 맞음 섬광(20) 아래
	e.get_parent().add_child(n)
	n.global_position = Vector2.ZERO
	m.tree_exiting.connect(n._land)
	return n


## 손을 떠난 몫 (순수): 0 = 아직 손에, 1 = 닿음.
static func flown(left: float, fly: float) -> float:
	return clampf(1.0 - left / maxf(fly, 0.01), 0.0, 1.0)


## 순수: 손 → 자리로 뜬 길 위의 점.
static func arc(from: Vector2, to: Vector2, k: float, high: float) -> Vector2:
	return from.lerp(to, k) - Vector2(0, high * 4.0 * k * (1.0 - k))


func _land() -> void:
	if is_instance_valid(mark) and mark._fire_left <= 0.0 and d.bits and Feedback.instance:  # 걷힌 것이 아니라 떨어졌다
		FlowBurstFx.play(Feedback.instance.fx, d.bits, mark.global_position, Vector2.UP, mark.data.radius)
		Feedback.instance.play(&"mat_blunt", 0.05, 0.7)
		Feedback.instance.add_trauma(0.22)
	mark = null
	queue_free()


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(mark) or not is_instance_valid(boss):
		queue_free()
		return
	if flown(mark.time_left(), d.fly) > 0.0:
		_turn += d.spin * delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(mark) or not is_instance_valid(boss) or not is_finite(mark.time_left()):  # 예고가 끊긴 틀: 손으로 되돌아가 보이지 않게
		return
	var k := flown(mark.time_left(), d.fly)
	if k <= 0.0 or not _from.is_finite():
		_from = _legs.hand()
	var at := arc(_from, mark.global_position, k, d.high)
	var size := Vector2(d.stone_px, d.stone_px * d.tex.get_height() / d.tex.get_width())
	var seen := clampf((mark._fuse - mark.time_left() if mark._fuse > 0.0 else _age) / 0.12, 0.0, 1.0)  # 공격에 딸린 표시는 도화선이 없다
	if k > 0.0:
		var g := _from.lerp(mark.global_position, k)
		g.y = lerpf(boss.global_position.y, mark.global_position.y, k)
		var w := size.x * lerpf(0.5, 1.0, k)
		draw_texture_rect(InkPaint.DOT, Rect2(g - Vector2(w, w * 0.4) * 0.5, Vector2(w, w * 0.4)), false, Color(0.05, 0.04, 0.03, 0.45 * k))
	draw_set_transform(at, _turn, Vector2.ONE)
	draw_texture_rect(d.tex, Rect2(-size * 0.5, size), false, Color(d.tint, seen))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
