class_name PropOccluders
extends Node2D
## 앞 가림 층 (PropOccluderData): 영웅이 큰 소품 밑동보다 위(뒤)에 서면 그 소품을 영웅 위에 반투명으로 다시 그린다.
## 지도에 그려진 소품은 지도 그림을 가림 틀로 오려(floor_grade 셰이더 use_cut, 지도와 같은 색 보정),
## 흩뿌린 그림 소품은 그 그림 그대로. 바뀔 때(켜짐·꺼짐·흐려지는 중)만 다시 그린다.
## 영웅 하나만 본다 (적은 지금처럼 늘 소품 위). 다시 그리는 곳은 소품 칸과 영웅 둘레 칸(hero_rect)이 겹치는 곳만 —
## 그 자리에 선 적·우두머리는 덮이지 않는다 (12-08 메인: 와키자카 다리가 물결처럼 흐려짐).
## 그 칸도 네모로 자르지 않고 발치에서 둥글게 번져 사라진다 (37: 소품 위에 불이 번지면 네모 칸이 떠 보임).

const TOP_ABOVE := 40.0  ## 소품 그림 윗변에서 이만큼(px) 위까지는 아군이 서지 않는다
const TOP_PART := 0.45  ## 그림 키의 이 몫까지도 (돛·지붕 자리)
const TOP_PAD := 26.0  ## 옆으로 비킬 때 더 떨어지는 px (몸 반폭)

var data: PropOccluderData
var player: Node2D
## 칸마다: 세계 칸(밑동까지), 밑동 y, 그림(지도 소품이면 null → 지도), 지도 원본 칸.
var _boxes: Array[Rect2] = []
var _bases: PackedFloat32Array = PackedFloat32Array()
var _texs: Array[Texture2D] = []
var _alpha: PackedFloat32Array = PackedFloat32Array()
## 영웅 둘레 칸 (가림을 이 안만 다시 그림).
var _hero_rect := Rect2()
var _map: Node2D
var _map_tex: Texture2D
var _map_rect: Rect2
var _map_cut: CutLayer
var _prop_cut: CutLayer


func _ready() -> void:
	_map_cut = CutLayer.new()
	_map_cut.owner_layer = self
	_map_cut.use_parent_material = false
	add_child(_map_cut)
	_prop_cut = CutLayer.new()
	_prop_cut.owner_layer = self
	_prop_cut.props = true
	add_child(_prop_cut)
	set_physics_process(false)


## d가 없거나 칸이 없으면 끈다. map: 지도 층 (그림·칸·색 보정 재질), items: StageProps.scatter 결과 (흩뿌린 소품).
func setup(d: PropOccluderData, map: Node2D, map_tex: Texture2D, map_rect: Rect2, map_mat: Material, items: Array, t: StageTheme, landmarks: Array[ZoneLandmarkData] = []) -> void:
	data = d
	_boxes.clear()
	_bases.clear()
	_texs.clear()
	_map = map
	_map_tex = map_tex
	_map_rect = map_rect
	if d and d.mask and map_tex and map_rect.has_area():
		var m := (map_mat as ShaderMaterial).duplicate() as ShaderMaterial if map_mat is ShaderMaterial else null
		if m:
			m.set_shader_parameter("cut_mask", d.mask)
			m.set_shader_parameter("use_cut", true)
		_map_cut.material = m
		for b in d.boxes:
			_add(Rect2(b.x, b.y, b.z - b.x, b.w - b.y), b.w, null)
	if d and d.include_props and t:
		for it in items:
			if it[1] != 2:
				continue
			var tex: Texture2D = t.prop_textures[it[3]]
			if tex and t.solid_props.has(tex.resource_path.get_file().get_basename()):
				var p: Vector2 = it[0]
				_add(StageProps.picture_rect(p, tex.get_size() * float(it[2])), p.y, tex)
	if d:  # 구역 표지 (ZoneLandmarkData): 영웅이 밑동 뒤에 서면 흩뿌림 큰 소품처럼 반투명으로 다시 그린다
		for l in landmarks:
			if l and l.texture:
				_add(l.rect(), l.position.y, l.texture)
	_alpha = PackedFloat32Array()
	_alpha.resize(_boxes.size())
	z_index = d.z if d else 0
	set_physics_process(not _boxes.is_empty())
	_map_cut.queue_redraw()
	_prop_cut.queue_redraw()


func _add(box: Rect2, base: float, tex: Texture2D) -> void:
	_boxes.append(box)
	_bases.append(base)
	_texs.append(tex)


## 큰 소품마다 그림 칸 (아래 = 바닥에 닿는 밑동): 아군 장면이 소품 그림을 비켜 설 때 읽는다.
func pictures() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in _boxes.size():
		out.append(Rect2(_boxes[i].position, Vector2(_boxes[i].size.x, _bases[i] - _boxes[i].position.y)))
	return out


## 발 자리 at이 소품 그림(pictures의 칸) 꼭대기 둘레인가: 거기 서면 돛대나 지붕 위에 올라선 것처럼 보인다.
static func on_top(at: Vector2, r: Rect2) -> bool:
	return at.x > r.position.x + r.size.x * 0.08 - TOP_PAD and at.x < r.end.x - r.size.x * 0.08 + TOP_PAD \
		and at.y > r.position.y - TOP_ABOVE and at.y < r.position.y + r.size.y * TOP_PART


## at에 설 군사가 소품 꼭대기를 비켜 옆으로 옮길 px (0 = 그대로). x는 lo~hi 안에서만, 갈 곳이 없으면 INF.
static func side_step(at: Vector2, props: Array[Rect2], lo: float = -INF, hi: float = INF) -> float:
	var busy := props.filter(func(r: Rect2) -> bool: return at.y > r.position.y - TOP_ABOVE and at.y < r.position.y + r.size.y * TOP_PART)
	if not busy.any(func(r: Rect2) -> bool: return on_top(at, r)):
		return 0.0
	var best := INF
	for r: Rect2 in busy:
		for x: float in [r.position.x + r.size.x * 0.08 - TOP_PAD - 1.0, r.end.x - r.size.x * 0.08 + TOP_PAD + 1.0]:
			if x >= lo and x <= hi and absf(x - at.x) < absf(best) and not busy.any(func(q: Rect2) -> bool: return on_top(Vector2(x, at.y), q)):
				best = x - at.x
	return best


## 순수 계산 (시험용): 발 위치 foot이 칸 box(밑동 base) 뒤에서 그 그림에 걸치나.
static func behind(foot: Vector2, box: Rect2, base: float, d: PropOccluderData) -> bool:
	return foot.y < base and foot.y > box.position.y - d.hero_height * 0.5 \
		and foot.x > box.position.x - d.side_pad and foot.x < box.end.x + d.side_pad


## 순수 계산 (시험용): 발 위치 foot인 영웅의 발치 칸. 가림은 소품 칸과 이 칸이 겹치는 곳만 다시 그린다.
static func hero_rect(foot: Vector2, d: PropOccluderData) -> Rect2:
	var top := foot.y - d.cover_height
	return Rect2(foot.x - d.hero_half_width, top, d.hero_half_width * 2.0, foot.y + d.foot_pad - top)


## 순수 계산 (시험용): 영웅 칸 안 자리 q(가운데 0, 네 변 ±1)의 짙기 0~1. 가운데가 1, 변에 닿기 전에 0 (둘레는 붓 자국처럼 고르지 않게).
static func blot(q: Vector2) -> float:
	var a := q.angle()
	return smoothstep(1.0, 0.35, q.length() * (1.13 + 0.07 * sin(a * 3.0 + 0.8) + 0.05 * sin(a * 5.0 + 2.1)))


## 순수 계산 (시험용): 소품 칸 box의 끝에서 soft px에 걸쳐 옅어지는 값 0~1. out이면 칸 밖으로 풀어진다 (지도 소품: 붙은 칸 사이가 비지 않게).
static func edge(p: Vector2, box: Rect2, soft: float, out: bool) -> float:
	var inside := minf(minf(p.x - box.position.x, box.end.x - p.x), minf(p.y - box.position.y, box.end.y - p.y))
	return clampf((inside + (soft if out else 0.0)) / maxf(soft, 0.01), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		var main := get_parent().get_parent() if get_parent() else null
		var p: Variant = main.get("player") if main and "player" in main else null  # 풀린 것을 as로 바꾸지 않게 (test_freed_cast)
		player = p if is_instance_valid(p) and p is Node2D else null
		if player == null:
			return
	var foot := player.global_position
	var step := delta / maxf(data.fade_time, 0.001)
	var map_dirty := false
	var prop_dirty := false
	var hr := hero_rect(foot, data)
	if hr != _hero_rect:  # 영웅이 움직이면 켜진 칸은 다시 그린다 (잘라 그리는 곳이 따라감)
		_hero_rect = hr
		for i in _boxes.size():
			if _alpha[i] > 0.0:
				if _texs[i] == null:
					map_dirty = true
				else:
					prop_dirty = true
	for i in _boxes.size():
		var want := data.alpha if behind(foot, _boxes[i], _bases[i], data) else 0.0
		var a := move_toward(_alpha[i], want, step * data.alpha)
		if a != _alpha[i]:
			_alpha[i] = a
			if _texs[i] == null:
				map_dirty = true
			else:
				prop_dirty = true
	if map_dirty:
		_map_cut.queue_redraw()
	if prop_dirty:
		_prop_cut.queue_redraw()


## 켜진(조금이라도 보이는) 칸 수 — 시험·그리기 비용 확인용.
func shown_count() -> int:
	var n := 0
	for a in _alpha:
		if a > 0.0:
			n += 1
	return n


## 영웅 발치에서만 번지듯 다시 그리는 층: 성긴 그물 한 장, 점마다 짙기 (셰이더는 지도 것 그대로).
class CutLayer extends Node2D:
	const GRID := 10  # 한 변의 칸 수 (칸 하나 10px쯤)
	static var _at := PackedVector2Array()  # 영웅 칸 안 자리 0~1
	static var _ink := PackedFloat32Array()  # 그 자리의 blot
	static var _tris := PackedInt32Array()
	var owner_layer: PropOccluders
	var props := false

	func _draw() -> void:
		var o := owner_layer
		var on: Array[int] = []
		for i in o._boxes.size():
			if o._alpha[i] > 0.0 and (o._texs[i] != null) == props and o._boxes[i].grow(0.0 if props else o.data.edge_soft).intersects(o._hero_rect):
				on.append(i)
		if on.is_empty():
			return
		if props:
			for i in on:
				_soft(o._texs[i], o._boxes[i], [i])
		else:
			_soft(o._map_tex, o._map_rect, on)  # 겹친 지도 칸도 한 번에 (그리기 하나, 두 번 짙어지지 않게)

	func _soft(tex: Texture2D, whole: Rect2, on: Array[int]) -> void:
		if _tris.is_empty():
			_mesh()
		var o := owner_layer
		var hero := o._hero_rect
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		for k in _at.size():
			var p := hero.position + hero.size * _at[k]
			var a := 0.0
			if _ink[k] > 0.0:
				for i in on:
					a = maxf(a, o._alpha[i] * PropOccluders.edge(p, o._boxes[i], o.data.edge_soft, not props))
			pts.append(p)
			uvs.append((p - whole.position) / whole.size)
			cols.append(Color(1, 1, 1, a * _ink[k]))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

	static func _mesh() -> void:
		for y in GRID + 1:
			for x in GRID + 1:
				var q := Vector2(x, y) / GRID
				_at.append(q)
				_ink.append(PropOccluders.blot(q * 2.0 - Vector2.ONE))
				if x < GRID and y < GRID:
					var k := y * (GRID + 1) + x
					_tris.append_array([k, k + 1, k + GRID + 1, k + 1, k + GRID + 2, k + GRID + 1])
