class_name GuardStroke
extends Node2D
## 막은 순간 (GuardStrokeData): 맞은 쪽 앞에 휜 붓 획 하나가 가로막고 "막았다" 한 번. 고리 없음.
## 한 번만 그리고(같은 붓 그림 둘 = 그리기 한 묶음) 늘어남·옅어짐은 크기·투명도로만 (매 프레임 다시 그림 없음). 시뮬(GameTime.clock)엔 없음
## — 실제 판의 코드는 그 시계를 넣지 않는다 (시험·도구만, test_guard_mark가 지킴).

const NAME := "GuardStroke"

var _dir := Vector2.UP
## 끄면 그리지 않는다 (필살을 막을 때는 깨지는 큰 획과 글이 따로, PilsalShieldBreak).
static var small := true


## 영웅에게 하나만: 앞 획이 남아 있으면 치우고 새로.
static func block_at(p: Player, dir: Vector2) -> void:
	var fb := Feedback.instance
	if fb == null or fb.fx == null or p == null or not p.is_inside_tree() or GameTime.clock.is_valid():
		return
	if not small:
		return
	var d := GuardStrokeData.get_default()
	add(p, dir)
	fb.fx.add_label(p.global_position + Vector2(0.0, -d.word_up), d.word, d.word_color)


static func add(p: Player, dir: Vector2) -> GuardStroke:
	var old := p.get_node_or_null(NAME)
	if old:
		p.remove_child(old)
		old.queue_free()
	var d := GuardStrokeData.get_default()
	var g := GuardStroke.new()
	g.name = NAME
	g._dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.UP
	g.position = Vector2(0.0, -d.body_up) + g._dir * d.out_px
	g.rotation = g._dir.angle()  # 그림은 오른쪽으로 부푼다 → 맞은 쪽으로
	g.z_index = d.draw_z
	g.scale = Vector2.ONE * d.start_scale
	p.add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, ^"scale", Vector2.ONE, d.draw_time).set_ease(Tween.EASE_OUT)
	tw.tween_interval(d.hold_time)
	tw.tween_property(g, ^"modulate:a", 0.0, d.fade_time)
	tw.tween_callback(g.queue_free)
	return g


func _draw() -> void:
	var d := GuardStrokeData.get_default()
	var s := Vector2(d.thick, d.length)
	InkPaint.stamp(self, InkPaint.CRESCENT, Vector2.ZERO, 0.0, s + Vector2.ONE * d.edge_px * 2.0, d.edge)
	InkPaint.stamp(self, InkPaint.CRESCENT, Vector2.ZERO, 0.0, s, d.ink)
