class_name GuardStroke
extends Node2D
## 막은 순간 (GuardStrokeData): 맞은 쪽에 카드·초상 옆과 같은 붓 방패가 딱 서고 → 부딪힌 자리에서 금이 가고 → 조각이 벌어지며 사라진다 + "막았다".
## 0.5초 안에 끝난다 (막은 뒤 무적 0.6초보다 짧아 겹치지 않는다). 고리·가루 없음. 그리기: 방패 한 묶음 + 금 한 묶음 + 글.
## 시뮬(GameTime.clock)엔 없음 — 실제 판의 코드는 그 시계를 넣지 않는다 (시험·도구만, test_guard_mark가 지킴).

const NAME := "GuardStroke"
## 방패 그림 (128칸) 안에서 방패가 차지하는 자리.
const ART := Rect2(0.19, 0.0, 0.62, 1.0)
## 금: 부딪힌 자리(그림 0~1)에서 꺾인 곳 → 그림 끝. 이웃한 두 금 사이가 한 조각, 모두 셋 (시계 방향, 사이의 모서리 CORNERS).
## 부딪힌 자리는 방패 무늬 아래 옆: 금이 무늬와 이어져 글자처럼 읽히지 않게.
const HIT := Vector2(0.66, 0.66)
const BENDS: Array[Vector2] = [Vector2(0.8, 0.34), Vector2(0.52, 0.82), Vector2(0.34, 0.62)]
const ENDS: Array[Vector2] = [Vector2(0.72, 0.0), Vector2(0.6, 1.0), Vector2(0.0, 0.74)]
const CORNERS := [[Vector2(1, 0), Vector2(1, 1)], [Vector2(0, 1)], [Vector2(0, 0)]]

## 금 끝이 방패 그림 안에서 멈추는 몫 (꺾인 곳 → 그림 끝, 그 밖은 빈 자리).
const REACH: Array[float] = [0.56, 0.9, 0.64]
## 조각이 도는 쪽.
const TURN: Array[float] = [1.0, -0.6, -1.0]

## 끄면 그리지 않는다 (필살을 막을 때는 깨지는 큰 획과 글이 따로, PilsalShieldBreak).
static var small := true
static var _tris: Array[PackedVector2Array] = []
static var _live: WeakRef

var _dir := Vector2.UP
var _t := 0.0


## 글 한 줄: 한 번만 그리고 크기·투명도로만 움직인다.
class Word extends Node2D:
	func _draw() -> void:
		var d := GuardStrokeData.get_default()
		var text := Loc.t(d.word)
		var at := Vector2(-GuardStroke.word_width(d) * 0.5, 0.0)
		draw_string_outline(UiStyle.TITLE_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, d.word_px, d.word_rim, d.word_rim_color)
		draw_string(UiStyle.TITLE_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, d.word_px, d.word_color)


## 영웅에게 하나만: 앞 방패가 남아 있으면 치우고 새로.
static func block_at(p: Player, dir: Vector2) -> void:
	var fb := Feedback.instance
	if fb == null or fb.fx == null or p == null or not p.is_inside_tree() or GameTime.clock.is_valid():
		return
	if not small:
		clear(p)  # 바로 앞 막기의 방패가 필살 막기의 큰 깨짐 밑에 남지 않게
		return
	add(p, dir)
	if SkillCaster.hit_stop_on_for(p.get_tree(), p):
		GameTime.stop_world(p.get_tree(), GuardStrokeData.get_default().stop, 0.05, 0.0, true, 0.0, &"guard_block")


static func clear(p: Player) -> void:
	var old := p.get_node_or_null(NAME)
	if old:
		p.remove_child(old)
		old.queue_free()


static func add(p: Player, dir: Vector2) -> GuardStroke:
	clear(p)
	var d := GuardStrokeData.get_default()
	var g := GuardStroke.new()
	g.name = NAME
	g._dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.UP
	g.position = seat(g._dir, d)
	g.rotation = g._dir.x * d.tilt
	g.z_index = d.draw_z
	g.add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김
	p.add_child(g)
	_live = weakref(g)
	var w := Word.new()
	w.name = "Word"
	w.z_as_relative = false
	w.z_index = d.word_z
	w.position = (Vector2(0.0, -d.word_up) - g.position).rotated(-g.rotation)
	w.rotation = -g.rotation
	w.scale = Vector2.ONE * d.start_scale
	g.add_child(w)
	var tw := w.create_tween()
	tw.tween_property(w, ^"scale", Vector2.ONE, d.pop).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(d.word_hold - d.pop, 0.0))
	tw.tween_property(w, ^"modulate:a", 0.0, maxf(d.life - d.word_hold, 0.01))
	return g


## 방패 가운데의 자리 (발 기준, 순수): 옆은 넓게, 위·아래는 짧게. 위에서 맞으면 머리 옆으로 비켜 선다 (얼굴도 안 가리고 몸 뒤에 묻히지도 않게).
static func seat(dir: Vector2, d: GuardStrokeData) -> Vector2:
	var x := dir.x * d.out_side
	if dir.y < 0.0:
		x = (-1.0 if dir.x < 0.0 else 1.0) * maxf(absf(x), d.out_side * minf(-dir.y * 2.0, 1.0))
	return Vector2(x, -d.body_up + dir.y * (d.out_up if dir.y < 0.0 else d.out_down))


static func word_width(d: GuardStrokeData) -> float:
	return UiStyle.TITLE_FONT.get_string_size(Loc.t(d.word), HORIZONTAL_ALIGNMENT_LEFT, -1, d.word_px).x


## 글이 지금 차지하는 화면 자리 (없으면 빈 자리). 그 자리에 든 적 이름표는 쉰다 (EnemyBars).
static func word_box() -> Rect2:
	var g := _live.get_ref() as GuardStroke if _live else null
	if g == null or not g.is_inside_tree() or g.is_queued_for_deletion():
		return Rect2()
	var d := GuardStrokeData.get_default()
	var w := word_width(d) + d.word_rim * 2.0
	var feet := (g.get_parent() as Node2D).global_position
	return g.get_viewport().get_canvas_transform() * Rect2(feet + Vector2(-w * 0.5, -d.word_up - d.word_px), Vector2(w, d.word_px * 1.25))


## 조각마다 세모 묶음 (그림 0~1 자리). 한 번만 나눈다.
static func pieces() -> Array[PackedVector2Array]:
	if _tris.is_empty():
		for i in ENDS.size():
			var j := (i + 1) % ENDS.size()
			var poly := PackedVector2Array([HIT, BENDS[i], ENDS[i]])
			poly.append_array(PackedVector2Array(CORNERS[i] as Array))
			poly.append_array([ENDS[j], BENDS[j]])
			var out := PackedVector2Array()
			for k in Geometry2D.triangulate_polygon(poly):
				out.append(poly[k])
			_tris.append(out)
	return _tris


func _process(delta: float) -> void:
	_t += delta
	if _t >= GuardStrokeData.get_default().life:
		queue_free()
		return
	queue_redraw()


## 그림 0~1 자리 → 방패 위의 자리(px).
static func _at(uv: Vector2, size: Vector2) -> Vector2:
	return (uv - Vector2(0.5, 0.5)) * size


func _draw() -> void:
	var d := GuardStrokeData.get_default()
	if d.icon == null:
		return
	var pop := clampf(_t / d.pop, 0.0, 1.0)
	var size := Vector2(d.height * ART.size.x / ART.size.y, d.height) * lerpf(d.start_scale, 1.0, pop)
	var g := clampf((_t - d.break_at) / (d.life - d.break_at), 0.0, 1.0)
	var go := 1.0 - (1.0 - g) * (1.0 - g)
	var a := 1.0 - g * g * g
	var push := Vector2(-_dir.x, 0.0) * d.recoil * pop * clampf(1.0 - (_t - d.pop) / 0.12, 0.0, 1.0)  # 받은 순간 몸 쪽으로 밀렸다 제자리
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for rim: float in [d.rim_px, 0.0]:  # 가는 먹 테 (같은 그림을 조금 크게 먹색으로, 적 머리 위 막힘 방패와 갈리게) → 방패. 한 묶음
		var col := Color(d.crack_ink, a * a) if rim > 0.0 else Color(1, 1, 1, a)
		for i in ENDS.size():
			var mid := _at(middle(i), size)
			for uv in pieces()[i]:
				pts.append((_at(uv, size + Vector2.ONE * rim * 2.0) - mid).rotated(TURN[i] * d.turn * go) + mid + push + drift(i, go, d))
				uvs.append(ART.position + uv * ART.size)
				cols.append(col)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(pts.size())), pts, cols, uvs,
		PackedInt32Array(), PackedFloat32Array(), d.icon.get_rid())
	var k := clampf((_t - d.crack_from) / (d.crack_to - d.crack_from), 0.0, 1.0)
	if k <= 0.0 or go >= 1.0:
		return
	var ink := Color(d.crack_ink, d.crack_ink.a * (1.0 - go))  # 벌어지면 틈이 금을 대신한다
	for i in ENDS.size():
		var off := push + (drift(i, go, d) + drift((i + ENDS.size() - 1) % ENDS.size(), go, d)) * 0.5
		var h := _at(HIT, size) + off
		var m := _at(BENDS[i], size) + off
		InkPaint.along(self, InkPaint.EDGE, h, h.lerp(m, minf(k * 2.0, 1.0)), d.crack_px, ink, 0.12)
		if k > 0.5:
			var e := _at(BENDS[i].lerp(ENDS[i], REACH[i]), size) + off
			InkPaint.along(self, InkPaint.EDGE, m, m.lerp(e, k * 2.0 - 1.0), d.crack_px * 0.8, ink, 0.12)


## 조각 i가 벌어진 만큼 (순수): 부딪힌 자리에서 바깥으로 조금, 아래로 내려앉는다.
static func drift(i: int, go: float, d: GuardStrokeData) -> Vector2:
	return (middle(i) - HIT).normalized() * d.spread * go + Vector2(0.0, d.sink * go * go)


## 조각 i의 가운데쯤 (그림 0~1 자리).
static func middle(i: int) -> Vector2:
	var sum := HIT + ENDS[i] + ENDS[(i + 1) % ENDS.size()]
	for c: Vector2 in CORNERS[i]:
		sum += c
	return sum / (3.0 + (CORNERS[i] as Array).size())
