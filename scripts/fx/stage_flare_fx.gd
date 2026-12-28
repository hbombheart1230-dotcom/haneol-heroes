class_name StageFlareFx
extends Node2D
## 떨어진 자리에서 위로 솟는 불길 (StageFlareData, 33): 발밑 불(GhostFire)의 붓 혀 그림과 셰이더를 그대로, 가닥마다 솟는 때·키·꺼지는 때가 다르다.
## 확 솟았다가 뿌리부터 떨어져 오르며 가늘어진다 — 둥근 고리가 안 나온다. 모두 그리기 한 번, 몸 아래, 시뮬에는 없음. 그림만.

const ATLAS := preload("res://assets/vfx/enemy/foot_fire/foot_fire_atlas.png")
const SHADER := preload("res://shaders/foot_fire.gdshader")
const HEAD := 0.05  ## 맞는 틀에 이미 솟아 있게 (초)
const SEG := 5

var d: StageFlareData
var _r := 100.0
var _age := HEAD
var _all: Array = []  # 가닥 [뿌리(몫), 키, 반폭, 눕기, 솟는 때, 다 꺼지는 때, 색, 제비, 뒤집기, 자리 px, 그림 시작]


## spots = 함께 터지는 자리들 (전장 좌표): 몇 곳이든 불길 한 번·조각 한 번으로 그린다.
static func play(look: StageFlareData, spots: PackedVector2Array, radius: float) -> StageFlareFx:
	var f := Feedback.instance
	if look == null or spots.is_empty() or radius <= 1.0 or GameTime.clock.is_valid() or f == null or f.fx == null or not f.fx.is_inside_tree():
		return null
	var host: Node = f.fx.get_parent().get_node_or_null(^"EnemySpawner") if f.fx.get_parent() else null
	if host == null:
		host = f.fx
	var near := PackedVector2Array()
	for s in spots:
		near.append(s - spots[0])
	var n := make(look, radius, near)
	host.add_child(n)
	n.global_position = spots[0]
	BossHitFx.below_bodies(host, n)
	if look.bits:
		FlowBurstFx.play(f.fx, look.bits, spots[0], Vector2.UP, radius, near)
	return n


static func make(look: StageFlareData, radius: float, spots: PackedVector2Array = [Vector2.ZERO]) -> StageFlareFx:
	var n := StageFlareFx.new()
	n.d = look
	n._r = radius
	var m := ShaderMaterial.new()
	m.shader = SHADER
	n.material = m
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for l in look.layers:
		var some: Array = []
		for k in l.count * spots.size():
			var i := k % l.count
			var u := ((i + VfxRng.range_f(0.15, 0.85)) / l.count) * 2.0 - 1.0
			var root := Vector2(u * l.spread, VfxRng.range_f(-0.22, 0.2) * (1.0 - 0.5 * absf(u)))
			some.append([root, l.tall * (1.0 - 0.45 * absf(u)) * VfxRng.range_f(0.65, 1.0), l.wide * VfxRng.range_f(0.75, 1.1),
				u * l.lean + VfxRng.range_f(-0.12, 0.12), l.late + absf(u) * 0.04 + VfxRng.range_f(0.0, 0.03), l.late + VfxRng.range_f(l.leave.x, l.leave.y),
				l.colors[i % l.colors.size()], VfxRng.f() * TAU, i % 2 == 1, spots[k / l.count], l.root_cut])
			if l.loose != Vector4.ZERO:
				scatter(some[-1], l)
		some.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y * radius + a[9].y < b[0].y * radius + b[9].y)
		n._all.append_array(some)
	return n


## 가닥을 더 흩는다 (FlareTonguesData.loose): 옆 자리의 가닥과 줄 서지 않게.
static func scatter(f: Array, l: FlareTonguesData) -> void:
	f[0] += Vector2(VfxRng.range_f(-l.loose.x, l.loose.x), VfxRng.range_f(-l.loose.y, l.loose.y))
	var k := 1.0 + VfxRng.range_f(-l.loose.z, l.loose.z)
	f[1] *= k
	f[2] *= lerpf(k, 1.0, 0.4)
	var late := VfxRng.f()
	var wait := l.loose.w * late * late  # 많은 가닥은 맞는 틀에 바로, 몇은 늦게
	f[4] += wait
	f[5] += wait


## 가닥 하나의 등뼈 (순수, 반지름 1): [뿌리 → 끝 자리들, 남은 굵기 몫]. 아직이면 빈 배열.
static func spine(f: Array, age: float) -> Array:
	var a: float = age - f[4]
	if a <= 0.0 or age >= f[5]:
		return []
	var up := (1.0 - exp(-a * 24.0)) * (1.0 + 0.25 * exp(-a * 7.0))
	var die := smoothstep(0.35, 1.0, a / (f[5] - f[4]))
	var out := PackedVector2Array()
	for j in SEG + 1:
		var s := lerpf(die * 0.85, 1.0 + die * 0.12, float(j) / SEG)  # 뿌리부터 떨어져 오른다
		out.append(f[0] + Vector2(f[3] * f[1] * s * s + sin(s * 4.5 - age * 15.0 + f[7]) * 0.07 * s, -f[1] * up * s))
	return [out, minf(a * 30.0, 1.0) * (1.0 - die)]


func _process(delta: float) -> void:
	_age += delta
	if _age >= d.life():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for f: Array in _all:
		var bone := spine(f, _age)
		if bone.is_empty():
			continue
		var at := bone[0] as PackedVector2Array
		var from := pts.size()
		for j in at.size():
			var side := (at[mini(j + 1, SEG)] - at[maxi(j - 1, 0)]).normalized().orthogonal() * float(f[2]) * float(bone[1]) * (1.0 - 0.25 * j / SEG)
			pts.append_array([(at[j] - side) * _r + f[9], (at[j] + side) * _r + f[9]])
			var x := lerpf(float(f[10]), 0.8, float(j) / SEG)
			uvs.append_array([Vector2(x, 0.5 if f[8] else 0.0), Vector2(x, 0.0 if f[8] else 0.5)])
			cols.append_array([f[6], f[6]])
			if j < SEG:
				var o := from + j * 2
				idx.append_array([o, o + 1, o + 3, o, o + 3, o + 2])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), ATLAS.get_rid())
