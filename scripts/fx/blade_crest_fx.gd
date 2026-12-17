class_name BladeCrestFx
extends Node2D
## 칼끝 붓 띠 위 물보라·빛 (12-17 사용자 '순신 칼끝 붓자국에 흰색 섞어서 파도물결 느낌'): BladeTrailFx 자식.
## 흰 물마루는 띠 셰이더(ink_stroke crest_w) 가장자리 그라디언트가 맡고, 여기는 띠 꼬리에서 빠지는 점마다 바깥으로 튀어
## 부서지는 흰 물보라 조각 + 띠 바깥 가장자리 가는 가산 빛 한 겹. 남색 띠가 주인공, 흰색은 가장자리·거품 몫만.
## 그리기 호출: 물보라 1 + 빛 1. 스위치 gate.fresh가 꺼지면 아무것도 안 그린다 (지금 판).

var trail: BladeTrailFx
var gate: FxLookGate
var spray_tex: Texture2D
## 빛 한 겹 그림·폭(px)·색 (가산).
var glint_tex: Texture2D
var glint_px: float = 0.0
var glint_color := Color(0.55, 0.75, 1.0, 0.6)
var _glint: Node2D
## 물보라 색. 물보라 조각 크기(px)·몇 점마다 하나·바깥으로 튀는 속도(px/s)·수명(초).
var crest_color := Color(1, 1, 1, 0.92)
var spray_px: float = 14.0
var spray_every: int = 2
var spray_speed: float = 70.0
var spray_life: float = 0.34
## 물보라 조각이 쓰는 그림 칸 (UV, 물마루 그림 오른쪽 부서지는 물방울 몫).
var spray_uv := Rect2(0, 0, 1, 1)
## {pos: Vector2, vel: Vector2, t: float, rot: float} (세계 자리)
var _spray: Array[Dictionary] = []
var _dropped: int = 0


func on() -> bool:
	return gate == null or gate.fresh


## 띠 꼬리에서 빠진 점 하나 (BladeTrailFx가 부른다): spray_every개마다 물보라 조각 하나.
func drop(p: Dictionary) -> void:
	if not on() or spray_tex == null:
		return
	_dropped += 1
	if _dropped % maxi(spray_every, 1) != 0:
		return
	var tip: Vector2 = p["tip"]
	var out := (tip - (p["base"] as Vector2)).normalized()
	_spray.append({"pos": tip, "vel": out * spray_speed, "t": trail._clock, "rot": float(_dropped) * 1.7})


func _process(delta: float) -> void:
	for s in _spray:
		s["pos"] = (s["pos"] as Vector2) + (s["vel"] as Vector2) * delta
	while not _spray.is_empty() and trail._clock - float(_spray[0]["t"]) > spray_life:
		_spray.pop_front()
	queue_redraw()


func _ready() -> void:
	_glint = Node2D.new()
	_glint.name = "Glint"
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glint.material = m
	_glint.draw.connect(_draw_glint)
	add_child(_glint)


func _draw() -> void:
	if not on() or trail == null:
		return
	_draw_spray()
	if _glint:
		_glint.queue_redraw()


## 띠 점을 둥글게 (Chaikin 두 번, 새 판만): 몇 안 되는 표본 점이 각진 꺾임으로 보이던 것 (Codex 12-17 '번개처럼').
## 점마다 tip·base·t를 같은 비율로 섞는다. 0 = 새것이 아니라 표본 차례 그대로 (오래된 → 새것).
static func smooth(pts: Array[Dictionary], rounds: int = 2) -> Array[Dictionary]:
	var cur := pts
	for _r in rounds:
		if cur.size() < 3:
			return cur
		var nxt: Array[Dictionary] = [cur[0]]
		for i in cur.size() - 1:
			var a: Dictionary = cur[i]
			var b: Dictionary = cur[i + 1]
			nxt.append(_mix(a, b, 0.25))
			nxt.append(_mix(a, b, 0.75))
		nxt.append(cur[-1])
		cur = nxt
	return cur


static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	return {"tip": (a["tip"] as Vector2).lerp(b["tip"], k), "base": (a["base"] as Vector2).lerp(b["base"], k),
		"t": lerpf(float(a["t"]), float(b["t"]), k)}


## 빛 한 겹 (가산): 띠 바깥 가장자리를 따라 가는 밝은 선 — 물마루 윗선에 빛이 맺힌다 (fx_methods_research '가산 하이라이트 층').
## 흰 물마루 자체는 띠 셰이더 가장자리 그라디언트 (ink_stroke crest_w). glint_px 0 = 없음.
func _draw_glint() -> void:
	var pts_in := smooth(trail._pts)
	var n := pts_in.size()
	if n < 2 or glint_tex == null or glint_px <= 0.0:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var p: Dictionary = pts_in[n - 1 - i]  # 0 = 새것
		var age := clampf((trail._clock - float(p["t"])) / maxf(trail.life, 0.001), 0.0, 1.0)
		var tip: Vector2 = p["tip"]
		var out := (tip - (p["base"] as Vector2)).normalized()
		var w := glint_px * (1.0 - age)
		pts.append(_glint.to_local(tip + out * w * 0.3))
		pts.append(_glint.to_local(tip - out * w * 0.7))
		var u := float(i) / float(n - 1)
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 1.0))
		var c := Color(glint_color, glint_color.a * (1.0 - age) * (1.0 - age))
		cols.append(c)
		cols.append(c)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(_glint.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), glint_tex.get_rid())


func _draw_spray() -> void:
	if _spray.is_empty() or spray_tex == null:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for s in _spray:
		var k := clampf((trail._clock - float(s["t"])) / maxf(spray_life, 0.001), 0.0, 1.0)
		var half := spray_px * (0.6 + 0.6 * k) * 0.5  # 부서지며 퍼진다
		var at := to_local(s["pos"])
		var r := Vector2.from_angle(float(s["rot"])) * half
		var q := r.orthogonal() * _spray_aspect()  # 그림 칸 비율대로 (물방울 몫은 가로로 긺)
		var b := pts.size()
		pts.append_array([at - r - q, at + r - q, at + r + q, at - r + q])
		var a := spray_uv.position
		var e := spray_uv.end
		uvs.append_array([a, Vector2(e.x, a.y), e, Vector2(a.x, e.y)])
		var c := Color(crest_color, crest_color.a * (1.0 - k))
		cols.append_array([c, c, c, c])
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), spray_tex.get_rid())


## 물보라 그림 칸의 세로 / 가로 (픽셀).
func _spray_aspect() -> float:
	var sz := Vector2(spray_tex.get_size()) * spray_uv.size
	return sz.y / maxf(sz.x, 1.0)


## 시험용: 지금 물보라 조각 수.
func spray_count() -> int:
	return _spray.size()
