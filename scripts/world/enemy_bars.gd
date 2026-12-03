class_name EnemyBars
extends Node2D
## 적 머리 위 체력 막대 (설정 "적 체력"). 다친 적만, 보스는 빼고 (보스는 HUD 위쪽 막대).
## 적 스크립트를 건드리지 않고 한 노드에서 모두 그린다.

@export var width: float = 64.0

const PAD := 3.0

## 겹(밑칠·바탕·찬 획)마다 그림 한 장이라 모아서 한 번씩: 막대마다 세 번이던 그리기 호출이 통틀어 세 번 (적이 많을 때 끊김).
var _batch := InkBatch.new()


func _ready() -> void:
	z_index = 5


func _process(_delta: float) -> void:
	queue_redraw()


## 그릴 막대들: [위치, 비율, 정예인지].
func bars() -> Array:
	var out: Array = []
	if not GameSettings.enemy_hp_bars or not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
			continue
		if e.data and (e.data.is_boss or e.data.boss_feel or e.data.hide_hp_bar):  # 화면 위 띠가 있다 / 지형처럼 읽히는 것 (목책)
			continue
		var r := float(e.health.current) / maxf(float(e.health.max), 1.0)
		if r >= 1.0:
			continue
		out.append([e.global_position + Vector2(0, -e.body_radius * 3.2), r, e.data != null and e.data.is_elite])
	return out


func _draw() -> void:
	var st := InkUiStyle.default()
	var list := bars()
	if list.is_empty():
		return
	var rects: Array[Rect2] = []
	for b in list:
		var w := width * (1.4 if b[2] else 1.0)
		rects.append(Rect2(b[0] - Vector2(w * 0.5, 0), Vector2(w, st.enemy_bar_height)))
	# InkPaint.bar와 같은 크기·색·차례 (밑칠 → 바탕 → 찬 획)
	if st.bar_under.a > 0.0:
		for r in rects:
			_add(r.grow_individual(PAD * InkPaint.UNDER_GROW, PAD * 1.6, PAD * InkPaint.UNDER_GROW, PAD * 1.6), st.bar_under)
		_batch.flush(self, InkPaint.WASH_RECT)
	for r in rects:
		_add(r.grow_individual(PAD * 2.0, PAD, PAD * 2.0, PAD), st.bar_back)
	_batch.flush(self, InkPaint.BAR_BACK)
	for i in rects.size():
		var ratio := clampf(list[i][1], 0.0, 1.0)
		if ratio > 0.0:
			var r := rects[i]
			_add(Rect2(r.position, Vector2(maxf(r.size.x * ratio, r.size.y * 0.8), r.size.y)), st.elite_fill if list[i][2] else st.enemy_fill)
	_batch.flush(self, InkPaint.BAR_FILL)


func _add(r: Rect2, color: Color) -> void:
	_batch.tex_quad(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([color, color, color, color]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
