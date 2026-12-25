class_name PlumBranch
extends RefCounted
## 매화 넓게의 그림 (PlumBuds): 큰 매화의 가지에서 새 가지가 바깥으로 붓 획처럼 그어져 나가고 그 끝에 꽃이 핀다 (한 그루가 자란다).
## 획 = 붓 선 그림 한 장, 꽃 = 매화 그림의 꽃 (큰 매화와 같은 그림). 모든 가지가 그리기 한 번, 모든 꽃이 한 번. 그림만, 순수 계산.

const STROKE := preload("res://assets/vfx/brush_line.png")
const FLOWER := preload("res://assets/vfx/plum.png")
## 큰 매화 그림(256)에서 가지가 이어 나갈 자리: 있는 줄기의 마디와 잔가지 끝.
const WOOD: Array[Vector2] = [Vector2(32, 162), Vector2(45, 109), Vector2(64, 171), Vector2(98, 197), Vector2(147, 233), Vector2(188, 101), Vector2(130, 6)]
const BIG := Vector3(73, 68, 32)    ## 그림에서 큰 꽃 (가운데, 반지름)
const SMALL := Vector3(144, 101, 18)
const STEPS := 16
const INK := Color(0.17, 0.12, 0.12, 0.95)
const TWIGS: Array[Vector2] = [Vector2(0.55, 1.0), Vector2(0.76, -1.0)]  ## 잔가지 (가지의 몫, 옆)

## 한 번에 그릴 삼각형 모음.
class Mesh:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()


var line := PackedVector2Array()
var twigs: Array[PackedVector2Array] = []
var side := 1.0


## 큰 매화의 지금 모습 (돌린 각, 그림 한 변 px): 무대에 아직 없으면 반경에 맞춘 어림.
static func tree_of(at: Vector2, fallback: float) -> Vector2:
	var f := Feedback.instance
	if f and is_instance_valid(f.decals) and f.decals.pieces:
		var st: Dictionary = f.decals.pieces.set_at(at, FLOWER)
		if not st.is_empty():
			return Vector2(float(st["rot"]), float(st["size"]) * lerpf(1.0, float(st["grow"]), 0.5))
	return Vector2(0.0, fallback)


## 꽃 자리마다 가지 하나: 가장 가까운 마디에서 (한 마디에 하나씩) 휘어 나간다.
static func grow(spots: Array[Vector2], tree: Vector2, reach: float) -> Array[PlumBranch]:
	var out: Array[PlumBranch] = []
	var left := WOOD.duplicate()
	for i in spots.size():
		var end := spots[i]
		var from := Vector2.ZERO
		var pick := -1
		for j in left.size():
			var p := ((left[j] as Vector2) / 256.0 - Vector2.ONE * 0.5).rotated(tree.x) * tree.y
			if pick < 0 or p.distance_squared_to(end) < from.distance_squared_to(end):
				from = p
				pick = j
		if pick >= 0:
			left.remove_at(pick)
		var b := PlumBranch.new()
		b.side = 1.0 if i % 2 == 0 else -1.0
		var way := end - from
		var mid := from + way * 0.5 + way.orthogonal() * 0.2 * b.side
		for s in STEPS:
			var k := float(s) / (STEPS - 1)
			var p := from.lerp(mid, k).lerp(mid.lerp(end, k), k)
			b.line.append(p + way.orthogonal().normalized() * 5.0 * sin(k * 11.0 + i) * sin(PI * k))  # 매화 가지의 꺾임
		for t in TWIGS:
			var s0 := roundi(t.x * (STEPS - 1))
			var dir := (b.line[s0 + 1] - b.line[s0]).normalized().rotated(t.y * b.side * 0.8)
			var tw := PackedVector2Array()
			for s in 6:
				var k := s / 5.0
				tw.append(b.line[s0] + dir.rotated(-t.y * b.side * 0.35 * k) * reach * 0.5 * k)
			b.twigs.append(tw)
		out.append(b)
	return out


## 그어진 몫 k (0~1)까지의 획을 삼각형으로 보탠다.
static func stroke(m: Mesh, pts: PackedVector2Array, k: float, w0: float, w1: float, alpha: float) -> void:
	var n := pts.size() - 1
	var upto := k * n
	if upto <= 0.0:
		return
	var base: int = m.pts.size()
	var count := ceili(upto) + 1
	for s in count:
		var at := minf(float(s), upto)
		var i := mini(int(at), n - 1)
		var p := pts[i].lerp(pts[i + 1], at - i)
		var side_v := (pts[i + 1] - pts[i]).normalized().orthogonal() * lerpf(w0, w1, at / n) * 0.5
		for q: float in [0.0, 1.0]:
			m.pts.append(p + side_v * (q * 2.0 - 1.0))
			m.uvs.append(Vector2(at / n, q))
			m.cols.append(Color(INK, INK.a * alpha))
		if s > 0:
			var b := base + s * 2
			m.idx.append_array([b - 2, b - 1, b, b, b - 1, b + 1])


## 그림의 꽃 하나 (둥글게 오린다)를 at에 지름 size로 보탠다.
static func flower(m: Mesh, cut: Vector3, at: Vector2, size: float, turn: float, tint: Color) -> void:
	if size <= 0.0:
		return
	var base: int = m.pts.size()
	var c := Vector2(cut.x, cut.y)
	m.pts.append(at)
	m.uvs.append(c / 256.0)
	m.cols.append(tint)
	for s in 12:
		var d := Vector2.from_angle(TAU * s / 12.0)
		m.pts.append(at + d.rotated(turn) * size * 0.5)
		m.uvs.append((c + d * cut.z) / 256.0)
		m.cols.append(tint)
		m.idx.append_array([base, base + 1 + s, base + 1 + (s + 1) % 12])


static func put(m: Mesh, on: RID, tex: Texture2D) -> void:
	if not m.idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on, m.idx, m.pts, m.cols, m.uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
