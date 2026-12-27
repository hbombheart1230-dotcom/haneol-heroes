class_name ScratchFx
extends Node2D
## 긁혀 찢긴 붓 자국 (33, ScratchData): 결들을 삼각형 한 묶음으로 = 그리기 한 번. 잎은 마름모 조각. 그림만.

const STEPS := 16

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
		n._leaf(way * 18.0, way)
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


## 결 하나 = 굵기가 줄어드는 띠 (칸마다 흔들리고, 뒤쪽은 끊긴다).
func _build(path: Vector2, wide: float) -> void:
	var side := path.orthogonal().normalized()
	var strands: Array = []  # [색, 옆 자리, 갈래, 굵기, 끊김, 끝 몫]
	for layer in [[data.under, data.under_hairs, 1.25, 0.6], [data.main, data.main_hairs, 1.0, 1.0], [data.top, data.top_hairs, 1.0, 2.2]]:
		for h in int(layer[1]):
			var u := (h + 0.5) / float(layer[1]) * 2.0 - 1.0
			if layer[0] == data.top:
				u = 1.0 + 0.25 * h
			elif layer[0] == data.under:
				u = u * 1.2 + 0.5
			strands.append([layer[0], u, h % maxi(data.tines, 1), data.hair_px * layer[2] * (0.6 + 0.7 * VfxRng.f()), data.gaps * layer[3], 0.82 + 0.18 * VfxRng.f()])
	var rows: Array = []
	for s: Array in strands:
		var verts := PackedVector2Array()
		for k in STEPS + 1:
			var t := float(k) / STEPS * float(s[5])
			var off: float = s[1] * data.head_w * wide * lerpf(1.0, 0.55, t)
			if t > data.split and data.tines > 1:
				off += (s[2] - (data.tines - 1) * 0.5) * data.fork * wide * pow((t - data.split) / (1.0 - data.split), 1.3)
			off += data.bow * wide * sin(PI * t) + (VfxRng.f() - 0.5) * 2.0 * data.jitter
			var half: float = s[3] * 0.5 * (1.35 - 0.3 * minf(t * 5.0, 1.0)) * (1.0 - 0.85 * t * t) * (0.7 + 0.6 * VfxRng.f())
			var c := path * t + side * off
			verts.append(c + side * half)
			verts.append(c - side * half)
		var base := _pts.size()
		_pts.append_array(verts)
		for i in verts.size():
			_cols.append(s[0])
		var keep: Array = []
		for k in STEPS:
			keep.append(k < 5 or VfxRng.f() > float(s[4]))
		rows.append([base, keep])
	for k in STEPS:
		for r: Array in rows:
			if r[1][k]:
				var a: int = r[0] + k * 2
				_idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))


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
		var w: Vector2 = ax.orthogonal() * 0.24
		draw_colored_polygon(PackedVector2Array([at - ax, at - ax * 0.2 + w, at + ax, at - w]), col)
