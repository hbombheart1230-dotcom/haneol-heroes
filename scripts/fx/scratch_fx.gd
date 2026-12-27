class_name ScratchFx
extends Node2D
## 긁혀 찢긴 붓 자국 (33, ScratchData): 결들을 삼각형 한 묶음으로 = 그리기 한 번. 잎은 마름모 조각. 그림만.

const STEPS := 14

var data: ScratchData
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()  # 길 차례 (앞 → 끝) — 앞에서부터 잘라 그으면 긋는 모습
var _leaves: Array = []  # [시작, 속도, 돌기, 크기]
var _t := 0.0


## from → to를 따라 (wide = 띠 폭). parent 아래, 몸들 밑에.
static func play(parent: Node, d: ScratchData, from: Vector2, to: Vector2, wide: float) -> ScratchFx:
	if parent == null or d == null or from.distance_to(to) <= 1.0:
		return null
	var n := ScratchFx._make(parent, d, from)
	n._build(to - from, wide)
	var way := (to - from).normalized()
	if d.spindle:
		n.z_as_relative = false
		n.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
		for i in d.leaves * 2:
			var tip := (to - from) * (0.08 if i % 2 == 0 else 0.92)
			n._leaf(tip, (way * (-1.0 if i % 2 == 0 else 1.0)).rotated((VfxRng.f() - 0.5) * 2.0))
		return n
	for i in d.leaves:
		var s := VfxRng.f()
		n._leaf((to - from) * (0.25 + 0.75 * s), way.rotated((VfxRng.f() - 0.5) * 2.6))
	return n


## 한 자리에서 잎만 사방으로.
static func burst(parent: Node, d: ScratchData, at: Vector2) -> ScratchFx:
	if parent == null or d == null or d.leaves <= 0:
		return null
	var n := ScratchFx._make(parent, d, at)
	for i in d.leaves:
		var way := Vector2.from_angle(TAU * (i + VfxRng.f() * 0.6) / d.leaves)
		n._leaf(way * 46.0, way)
	return n


static func _make(parent: Node, d: ScratchData, at: Vector2) -> ScratchFx:
	var n := ScratchFx.new()
	n.data = d
	parent.add_child(n)
	n.global_position = at
	BossHitFx.below_bodies(parent, n)
	return n


func _leaf(at: Vector2, way: Vector2) -> void:
	_leaves.append([at, way * data.leaf_fly * (0.4 + 0.8 * VfxRng.f()), (VfxRng.f() - 0.5) * 9.0, data.leaf_px * (0.6 + 0.7 * VfxRng.f())])


## 몸 = 앞머리부터 갈라지는 데까지 나란한 마른 결 몇 가닥 (사이가 벌어지고 뒤는 끊긴다), 끝 = 갈래마다 길이가 다른 뾰족한 결. 가장자리는 양쪽이 따로 톱니.
func _build(path: Vector2, wide: float) -> void:
	var rows: Array = []  # [꼭짓점 시작, 칸마다 그림/끊김]
	var half := data.head_w * wide
	for layer in [[data.under, data.under_hairs, 1.0, 0.4], [data.main, data.main_hairs, 0.0, 1.0]]:
		var n := int(layer[1])
		for h in n if data.spindle else 0:  # 한 획: 결이 양끝에서 모인다
			var u := (h + 0.5) / float(n) * 2.0 - 1.0
			var w := half / n * data.press
			rows.append(_ribbon(path, wide, layer[0], 0.0, 1.0, u * (half - w), 0.0, w, w, 0.0))
		if data.spindle:
			continue
		for h in n:  # 몸
			var u := (h + 0.5) / float(n) * 2.0 - 1.0
			var shift: float = u * half + float(layer[2]) * half * 0.9
			var from := VfxRng.f() * 0.09
			var to := data.split + 0.04 + VfxRng.f() * 0.12
			rows.append(_ribbon(path, wide, layer[0], from, to, shift, 0.0, half / n * data.press * layer[3], half / n * 0.7 * layer[3], data.gaps if h % 2 == 1 else 0.0))
		if n <= 0:
			continue
		for g in data.tines:  # 갈래
			var side := g - (data.tines - 1) * 0.5
			var shift: float = side * half * 0.8 + float(layer[2]) * half * 0.9
			var to := 0.78 + VfxRng.f() * 0.22
			rows.append(_ribbon(path, wide, layer[0], data.split - 0.06, to, shift, side * data.fork * wide, half * 0.36 * float(layer[3]), 0.0, 0.0))
	for h in data.top_hairs:  # 바깥 가장자리의 끊긴 선
		rows.append(_ribbon(path, wide, data.top, 0.08 + 0.05 * h, data.split + 0.2 - 0.06 * h, half * (1.15 + 0.3 * h), 0.0, data.hair_px * 0.5, 0.5, 0.42))
	for k in STEPS:
		for r: Array in rows:
			if r[1][k]:
				var a: int = r[0] + k * 2
				_idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))


## t0~t1 구간의 결 하나: 옆 자리 shift에서 spread만큼 벌어지고, 반폭 w0 → w1.
func _ribbon(path: Vector2, wide: float, color: Color, t0: float, t1: float, shift: float, spread: float, w0: float, w1: float, gaps: float) -> Array:
	var side := path.orthogonal().normalized()
	var base := _pts.size()
	var keep: Array = []
	for k in STEPS + 1:
		var u := float(k) / STEPS
		var t := lerpf(t0, t1, u)
		var off := shift + spread * pow(u, 1.3) + data.bow * wide * sin(PI * t) + (VfxRng.f() - 0.5) * data.jitter
		var w := lerpf(w0, w1, u)
		if data.spindle:
			var thin := maxf(pow(sin(PI * u), 0.7), 0.08)
			off = (off - data.bow * wide * sin(PI * t)) * thin + data.bow * wide * sin(PI * t)
			w *= thin
		var c := path * t + side * off
		_pts.append(c + side * w * (1.0 + (VfxRng.f() - 0.5) * 2.0 * data.ragged))
		_pts.append(c - side * w * (1.0 + (VfxRng.f() - 0.5) * 2.0 * data.ragged))
		_cols.append(color)
		_cols.append(color)
		if k < STEPS:
			keep.append(k < 3 or VfxRng.f() > gaps)
	return [base, keep]


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life():
		queue_free()
		return
	modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - clampf((_t - data.draw - data.hold) / maxf(data.dry, 0.01), 0.0, 1.0)
	var n := int(_idx.size() * clampf(_t / maxf(data.draw, 0.001), 0.15, 1.0) / 3.0) * 3
	if n > 0 and fade > 0.0:
		var cols := _cols.duplicate()
		for i in cols.size():
			cols[i].a *= fade
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx.slice(0, n), _pts, cols)
	var k := clampf(_t / maxf(data.leaf_life, 0.01), 0.0, 1.0)
	if k >= 1.0:
		return
	var go := (1.0 - (1.0 - k) * (1.0 - k)) * data.leaf_life
	var col := data.leaf
	col.a *= 1.0 - k * k
	for l: Array in _leaves:
		var at: Vector2 = l[0] + l[1] * go + Vector2(0.0, 60.0 * k * k)
		var ax: Vector2 = Vector2.from_angle((l[1] as Vector2).angle() + l[2] * go) * l[3] * 0.5
		var w: Vector2 = ax.orthogonal() * 0.34
		draw_colored_polygon(PackedVector2Array([at - ax, at - ax * 0.2 + w, at + ax, at - w]), col)
