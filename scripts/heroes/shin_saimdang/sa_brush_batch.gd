class_name SaBrushBatch
extends RefCounted
## 사임당 변형 그림의 묶음 (32): 붓 획 띠 여럿이나 그림 조각 여럿을 모아 그리기 한 번으로 낸다. 그림은 모두 있는 붓 그림 (흰 그림에 색을 입힘).

const INK := Color(0.13, 0.06, 0.19)      ## 먹 (짙은 보랏빛)
const VIOLET := Color(0.47, 0.24, 0.66)
const LIGHT := Color(0.86, 0.74, 0.98)
const LINE := preload("res://assets/vfx/brush_line.png")
const STROKE := preload("res://assets/vfx/brush_stroke.png")
const STREAK := preload("res://assets/vfx/ink_streak.png")  ## 갈필 결
const SPLAT := preload("res://assets/vfx/brush_splat.png")
const DRY := preload("res://shaders/ink_stroke.gdshader")
const TEAR := 0.4  ## 마르는 앞머리의 폭 (길의 몫)
const WING := preload("res://assets/vfx/butterfly.png")

var pts := PackedVector2Array()
var uvs := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()
var soak := 0.0  ## 다음 ribbon부터: 떠나는 쪽이 이 몫 안에서 스며들며 짙어진다 (0 = 처음부터 짙게)
var gone := 0.0  ## 다음 ribbon부터: 떠난 쪽부터 끝 쪽으로 마른 몫 (0~1). 점의 진하기만 줄인다 — dry_look 재질이면 그 자리가 붓 자국으로 뜯긴다
var dry := 0.0   ## 다음 ribbon부터: 끝 3분의 1에서 잃는 진하기 (마른 붓)


## 길 way를 따라 그림 한 장을 편 띠. wide = 굵기, from~to = 길의 보이는 몫 (0~1), back = 그림을 뒤집음 (뾰족한 끝이 떠난 곳).
func ribbon(way: PackedVector2Array, wide: float, c: Color, from: float = 0.0, to: float = 1.0, back: bool = false, root: float = 1.0, fat: float = 1.0) -> void:  # root = 떠나는 쪽 굵기 배율 (절반쯤에서 1로), fat > 1 = 뾰족한 끝을 짧게 지나 몸이 길게 (back일 때)
	if way.size() < 2 or to - from < 0.01 or c.a <= 0.01:
		return
	var base := pts.size()
	var n := way.size()
	for i in n:
		var u := float(i) / (n - 1)
		var at := along(way, lerpf(from, to, u))
		var side := (along(way, lerpf(from, to, minf(u + 0.03, 1.0))) - along(way, lerpf(from, to, maxf(u - 0.03, 0.0)))).orthogonal().normalized() * wide * 0.5 * lerpf(root, 1.0, minf(u / 0.55, 1.0))
		var x := pow(1.0 - u, fat) if back else u
		pts.append(at + side)
		pts.append(at - side)
		uvs.append(Vector2(x, 0.0))
		uvs.append(Vector2(x, 1.0))
		var v := c
		if gone > 0.0:
			v.a *= clampf((u - gone * (1.0 + TEAR) + TEAR) / TEAR, 0.0, 1.0)
		if soak > 0.0 or dry > 0.0:
			v.a *= (minf(u / soak, 1.0) if soak > 0.0 else 1.0) * (1.0 - dry * clampf((u - 0.6) / 0.4, 0.0, 1.0))
		cols.append(v)
		cols.append(v)
		if i > 0:
			var j := base + i * 2
			idx.append_array([j - 2, j - 1, j, j - 1, j + 1, j])


## 먹 튐 한 번: 터지며 커지고 옅어진다 (age = 튄 뒤 초). SPLAT으로 flush.
func splat(at: Vector2, size: Vector2, turn: float, age: float, c: Color) -> void:
	if age >= 0.0:
		piece(at, size * lerpf(0.6, 1.0, minf(sqrt(age / 0.09), 1.0)), turn, Color(c, c.a * (1.0 - clampf((age - 0.1) / 0.35, 0.0, 1.0))))


## 그림 조각 하나 (가운데 at, 크기 size, 도는 각 turn).
func piece(at: Vector2, size: Vector2, turn: float, c: Color) -> void:
	if c.a <= 0.01:
		return
	var j := pts.size()
	for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		pts.append(at + ((k - Vector2(0.5, 0.5)) * size).rotated(turn))
		uvs.append(k)
		cols.append(c)
	idx.append_array([j, j + 1, j + 2, j, j + 2, j + 3])


## 옅어지는 대신 붓결을 따라 끊겨 마르는 재질 (있는 붓 획 셰이더: 점의 진하기가 문턱).
static func dry_look() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DRY
	m.set_shader_parameter(&"noise_tex", InkNoise.texture())
	m.set_shader_parameter(&"dissolve", 1.0)
	m.set_shader_parameter(&"soft", 0.01)
	m.set_shader_parameter(&"jitter", 0.0)
	return m


func flush(ci: CanvasItem, tex: Texture2D) -> void:
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 휜 길 a → b: 가운데가 옆으로 bend만큼 (길이의 몫).
static func arc(a: Vector2, b: Vector2, bend: float, n: int = 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid := (a + b) * 0.5 + (b - a).orthogonal() * bend
	for i in n + 1:
		var u := float(i) / n
		out.append(a.lerp(mid, u).lerp(mid.lerp(b, u), u))
	return out


## 길에서 옆으로 off만큼 비켜 나란히 가는 길. 비킨 만큼은 from_k → to_k로 바뀐다 (붓이 모이거나 벌어지는 결).
static func beside(way: PackedVector2Array, off: float, from_k: float = 1.0, to_k: float = 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in way.size():
		var d := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		out.append(way[i] + d.orthogonal() * off * lerpf(from_k, to_k, minf(float(i) / (way.size() - 1) * (2.5 if to_k > from_k else 1.0), 1.0)))
	return out


## 점들을 부드럽게 잇는 휜 길 (Catmull-Rom).
static func curve(p: PackedVector2Array, n: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var a := p[i - 1] if i > 0 else 2.0 * p[0] - p[1]
		var d := p[i + 2] if i + 2 < p.size() else 2.0 * p[-1] - p[-2]
		for j in n:
			out.append(p[i].cubic_interpolate(p[i + 1], a, d, float(j) / n))
	out.append(p[-1])
	return out


static func along(way: PackedVector2Array, u: float) -> Vector2:
	var x := clampf(u, 0.0, 1.0) * (way.size() - 1)
	var i := mini(int(x), way.size() - 2)
	return way[i].lerp(way[i + 1], x - i)


## 그림 노드의 자식 n을 몸 아래 층에 (바닥 위, 적과 영웅 아래). SkillArtLayer와 같은 자리.
static func under(n: Node2D) -> void:
	var f := Feedback.instance
	if f == null or f.feel == null or not SkillArtLayer.under(f):
		return
	n.z_as_relative = false
	n.z_index = f.feel.skill_art_z
	var top := n.get_parent()  # 그림 노드째 FxLayer 바로 뒤로 (같은 층에서는 나무 순서대로 그려진다: 적보다 먼저)
	if f.fx and top and top.get_parent() == f.fx.get_parent():
		top.get_parent().move_child(top, f.fx.get_index() + 1)


## under로 내린 그림 노드 top을 같은 층의 맨 위로 (느린 자리의 웅덩이·먹 가닥 위, 적과 영웅 아래).
static func above_pools(top: Node2D) -> void:
	for s in top.get_parent().get_children():
		if s is EnemySpawner and s.get_index() > top.get_index():
			top.get_parent().move_child(top, s.get_index() - 1)
			return
