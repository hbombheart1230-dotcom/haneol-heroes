class_name ChainLinks
extends Node2D
## 고리 이음 사슬 몸 (12-17 사용자 '가'): 베를레 줄(VerletRope) 위에 납작·옆면 고리를 번갈아 놓아 MultiMesh 한 번에 그린다.
## 그리기 2회 (그림자 + 고리, 둘이 같은 MultiMesh). 날아감 = 출렁이며 펴짐, 박힘 = 팽팽 + 짧은 떨림, 끌림 = 고리마다 늦게 따라옴 (관성),
## 끊김 = 우두머리 쪽 반이 튕겨 감기고 갈고리 쪽 반은 늘어져 떨어짐, 못 끊음 = 우두머리가 놓아 갈고리 쪽으로 늘어짐.
## 상태 신호는 PilsalChainView가 begin_* 로 준다 (사슬 몸만 여기, 흙 튐 같은 덧그림은 fx-flipbook 쪽).

enum Mode { FLY, BITE, SNAP, LEFT }

const SHADER := preload("res://shaders/link_atlas.gdshader")
const HAND_DOWN := 0.12
const LAY_K := 20.0  # 빗나가 놓은 사슬이 띠 가운데로 곧게 눕는 빠르기 (초당)

var d: ChainLinksData
var mode := Mode.FLY
var a := VerletRope.new()  # 우두머리 쪽 (머리 = 뱃전)
var b: VerletRope  # 끊긴 갈고리 쪽
var _t := 0.0
var _aim := Vector2.ZERO
var _full := 0.0
var _mm := MultiMesh.new()
var _centres := PackedVector2Array()
var _hit_at := Vector2.ZERO
var _hit_left := 0.0
var loop_at := Vector2.ZERO  # 줄 끝 고리의 가운데 (밧줄)
var _alpha := 1.0
var _soft: Array[PackedVector2Array] = []  # 이번 틀의 고른 밧줄 (그림자와 줄이 같이 쓴다)
var _rope: RopeStrand  # 밧줄로 그릴 때 (ChainLinksData.strand_px)
var _cast: RopeStrand
var _ground: Node2D
var _shade: Node2D  # 고리의 바닥 그림자
## 빗나간 사슬이 못 나가는 띠 (37): 시작·방향·반폭. 반폭 0 = 안 막음 (늘).
var band_at := Vector2.ZERO
var band_dir := Vector2.RIGHT
var band_half := 0.0
var band_far := 0.0  # 띠의 먼 끝 (39: 날아가던 힘으로 끝을 지나치지 않게). 0 = 안 막음
var _hand := 0.0  # 던진 손이 띠 가운데 줄에서 떨어진 만큼 (놓은 뒤 HAND_DOWN초에 띠로 내려온다)
var _loose := Vector2.ZERO  # 놓은 순간의 손 쪽 끝
var _kinds := PackedByteArray()  # 고리마다 아틀라스 칸 번호 (셰이더 INSTANCE_CUSTOM.x와 같음, v6 = 0 납작·1 옆면)


## ground = 그늘을 바닥 층 (몸들 뒤)으로: 부모가 몸들의 부모에서 맨 앞 자식이어야 한다 (12-24, 그늘이 대장 몸 위에 겹쳐 까만 고리로 보이던 것).
static func make(parent: Node2D, data: ChainLinksData, shadow: Color, drop: Vector2, ground: bool = false) -> ChainLinks:
	var c := ChainLinks.new()
	c.d = data
	c.show_behind_parent = true
	if data.strand_px > 0.0:
		c._as_rope(shadow.a, drop.y, ground)
		parent.add_child(c)
		return c
	c._mm.transform_format = MultiMesh.TRANSFORM_2D
	c._mm.use_colors = true
	c._mm.use_custom_data = true
	c._mm.mesh = _quad()
	c._mm.instance_count = data.max_links
	c._mm.visible_instance_count = 0
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	if data.rim.a > 0.0:
		mat.set_shader_parameter("rim", data.rim)
		mat.set_shader_parameter("rim_w", data.rim_w)
	for i in 2:  # 그림자 먼저 (뒤), 그다음 고리
		var mi := MultiMeshInstance2D.new()
		mi.multimesh = c._mm
		mi.texture = data.atlas
		mi.material = mat
		if i == 0:
			c._shade = mi
			mi.position = drop
			mi.modulate = shadow
			if ground:
				mi.z_as_relative = false
				mi.z_index = 0
		c.add_child(mi)
	parent.add_child(c)
	return c


## 데우기 (FxWarmupLayer): 여러 고리를 한 번에 그리는 길(MultiMesh)이라 네모로는 안 데워진다.
static func warm(parent: Node2D) -> void:
	var c := make(parent, load("res://data/fx/noryang_snare_links.tres") as ChainLinksData, Color.BLACK, Vector2.ZERO)
	c.begin_fly(Vector2.ZERO, Vector2(80, 0))
	c.tick(0.016, Vector2.ZERO, Vector2(80, 0), 1.0)


static func _quad() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## 고리 대신 꼰 줄: 그리기 2회 (바닥 그림자 + 줄).
func _as_rope(dark: float, high: float, ground: bool) -> void:
	material = RopeStrand.material()
	_rope = RopeStrand.new()
	_cast = RopeStrand.new()
	_ground = Node2D.new()
	_ground.material = material
	_ground.show_behind_parent = true
	if ground:
		_ground.z_as_relative = false
	add_child(_ground)
	_ground.draw.connect(func() -> void:
		_cast.clear()
		for at in _soft:
			var floors := PackedFloat32Array()
			for p in at:
				floors.append(p.y + high)
			_cast.cast(at, floors, d.strand_px, dark * _alpha)
		_cast.flush(_ground))


## 지금 그릴 줄 (끊겼으면 둘).
func ropes() -> Array[VerletRope]:
	return [a, b] if b else [a]


## 밧줄은 손 앞에 남은 줄이 각지게 꺾이지 않게 이웃 점과 고른다 (순수, 양 끝은 그대로).
static func eased(at: PackedVector2Array) -> PackedVector2Array:
	var was := at.duplicate()
	var out := at.duplicate()
	for k in 8:  # 두 줄을 번갈아 쓴다 (양 끝은 둘 다 그대로)
		for i in range(1, out.size() - 1):
			out[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
		var keep := was
		was = out
		out = keep
	return was


func _draw() -> void:
	if _rope == null or _soft.is_empty():
		return
	var tint := Color(d.strand, d.strand.a * _alpha)
	_rope.clear()
	for at in _soft:
		_rope.line(at, d.strand_px, tint)
	if d.loop != Vector2.ZERO and mode != Mode.SNAP:
		var ring := PackedVector2Array()
		for i in 25:
			ring.append(loop_at + Vector2.from_angle(TAU * i / 24.0) * d.loop)
		_rope.line(ring, d.strand_px * 0.9, tint)
	_rope.flush(self)


func _setup(r: VerletRope) -> void:
	r.gravity = Vector2(0, d.gravity)
	r.damping = d.damping
	r.iterations = d.iterations


## 던짐: 뱃전에 뭉친 줄이 출렁이며 갈고리를 따라 펴진다.
func begin_fly(from: Vector2, aim: Vector2) -> void:
	mode = Mode.FLY
	_aim = aim
	_setup(a)
	a.reset(from, from.lerp(aim, 0.08), d.points)
	a.pin_tail = true
	var perp := (aim - from).orthogonal().normalized()
	for i in d.points:
		a.push(i, perp * sin(TAU * float(i) / (d.points - 1)) * d.throw_wave)


func begin_bite(aim: Vector2) -> void:
	mode = Mode.BITE
	_aim = aim
	_t = 0.0


## 끊김: 우두머리 쪽은 끝이 풀려 튕겨 감기고, 갈고리 쪽은 새 줄로 (끝이 풀려 늘어짐).
func begin_snap(from: Vector2, cut: Vector2) -> void:
	mode = Mode.SNAP
	_t = 0.0
	_full = from.distance_to(cut)
	a.reset(from, cut, d.points)
	a.pin_tail = false
	a.push(d.points - 1, (from - cut).normalized() * d.recoil)
	b = VerletRope.new()
	_setup(b)
	b.reset(_aim, cut, maxi(4, d.points / 2))
	b.pin_tail = false


## 못 끊고 끝: 우두머리가 놓아 갈고리 쪽으로 늘어진다.
func begin_left() -> void:
	mode = Mode.LEFT
	_t = 0.0
	a.pin_head = false
	a.pin_tail = true
	if not a.points.is_empty():
		_loose = a.points[0]


## 칠 자리가 맞음: 둘레 고리를 흔들고 가까운 줄 점을 옆으로 민다 (관성으로 출렁).
func hit(at: Vector2) -> void:
	_hit_at = at
	_hit_left = d.hit_t
	var n := a.points.size()
	if n < 3:
		return
	var perp := (a.points[n - 1] - a.points[0]).orthogonal().normalized()
	for i in range(1, n - 1):
		if a.points[i].distance_to(at) < d.hit_radius * 1.5:
			a.push(i, perp * d.hit_push * (1.0 if i % 2 == 0 else -1.0))


func tick(delta: float, from: Vector2, tip: Vector2, alpha: float) -> void:
	_t += delta
	_hit_left = maxf(_hit_left - delta, 0.0)
	var straight := from.distance_to(tip)
	match mode:
		Mode.FLY:
			a.set_length(straight * (d.slack_fly if band_half <= 0.0 else 1.0))
		Mode.BITE:
			a.set_length(straight * (0.99 if _t < d.bite_taut_t else d.slack_bite))
		Mode.SNAP:
			a.set_length(_full * lerpf(1.0, d.reel_to, clampf(_t / 0.35, 0.0, 1.0)))
	if mode == Mode.LEFT and band_half > 0.0:  # 띠에 놓인 사슬은 튕기지 않고 그 자리에 눕는다 (줄로 두면 갈고리를 지나 띠 끝 밖으로 날아갔다)
		a.points = laid(a.points, foot(_loose), foot(_aim), 1.0 - exp(-LAY_K * delta))
	else:
		a.step(delta, from, tip if mode != Mode.LEFT else _aim)
	if b:
		b.step(delta, _aim, _aim)
	if band_half > 0.0:
		var up := _hand * (1.0 - clampf(_t / HAND_DOWN, 0.0, 1.0)) if mode == Mode.LEFT else _hand
		a.points = kept(a.points, band_at, band_dir, band_half - d.link_px * 0.3, up)
		for i in (a.points.size() if band_far > 0.0 else 0):
			a.points[i] -= band_dir * maxf((a.points[i] - band_at).dot(band_dir) - band_far, 0.0)
	if _rope:
		_alpha = alpha
		_soft.clear()
		for r in ropes():
			_soft.append(eased(r.points))
		queue_redraw()
		_ground.queue_redraw()
		return
	_fill(alpha)


## 빗나간 사슬은 예고 띠 안에만 (맞지 않은 영웅 위를 지나가 맞은 것처럼 보이던 것, 37). 그림자는 고리 바로 밑으로.
func keep_in(at: Vector2, dir: Vector2, half: float, hand: Vector2, far: float = 0.0) -> void:
	band_at = at
	band_dir = dir.normalized()
	band_half = half
	band_far = far
	_hand = absf((hand - at).dot(band_dir.orthogonal()))
	a.gravity = Vector2.ZERO  # 땅에 놓인 사슬: 처져서 옆으로 접히지 않게
	if _shade:
		_shade.position = Vector2(0, d.shadow_drop * 0.5)


## 줄의 점을 띠 안으로 (순수): 띠 옆으로 벗어난 몫만 줄인다. 손에서 나온 첫 마디들은 손 높이에서 띠로 고르게 내려온다.
static func kept(pts: PackedVector2Array, at: Vector2, dir: Vector2, half: float, hand: float = 0.0) -> PackedVector2Array:
	var out := pts.duplicate()
	var side := dir.orthogonal()
	var room := maxf(half, 0.0)
	for i in pts.size():
		var off := (pts[i] - at).dot(side)
		var lim := maxf(room, hand * (1.0 - float(i) / maxf(pts.size() * 0.25, 1.0)))
		out[i] += side * (clampf(off, -lim, lim) - off)
	return out


## 자리를 띠의 가운데 줄에 내린 점.
func foot(p: Vector2) -> Vector2:
	return band_at + band_dir * (p - band_at).dot(band_dir)


## 줄의 점을 from → to 곧은 줄의 고른 자리로 k만큼 (순수).
static func laid(pts: PackedVector2Array, from: Vector2, to: Vector2, k: float) -> PackedVector2Array:
	var out := pts.duplicate()
	for i in pts.size():
		out[i] = pts[i].lerp(from.lerp(to, float(i) / maxf(pts.size() - 1, 1.0)), k)
	return out


func _shake(i: int, n: int) -> Vector2:
	if mode != Mode.BITE or _t > d.bite_shake_t or n < 3:
		return Vector2.ZERO
	var dir := (a.points[n - 1] - a.points[0]).orthogonal().normalized()
	var k := 1.0 - _t / d.bite_shake_t
	return dir * d.bite_shake * k * sin(PI * float(i) / (n - 1)) * sin(_t * TAU * d.bite_shake_hz)


func _fill(alpha: float) -> void:
	_centres.clear()
	_kinds.clear()
	var n := 0
	for r: VerletRope in ([a, b] if b else [a]):
		n = _place(r, n, alpha)
	_mm.visible_instance_count = n


## 줄을 따라 고리를 pitch 간격으로 (짝수 = 납작, 홀수 = 옆면).
func _place(r: VerletRope, n: int, alpha: float) -> int:
	var pts := r.points.duplicate()
	for i in pts.size():
		pts[i] += _shake(i, pts.size())
	var step := d.link_px * d.pitch
	var s := step * 0.5
	var walked := 0.0
	var k := 0
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		while s <= walked + seg and n < d.max_links:
			var t := (s - walked) / maxf(seg, 0.001)
			var at := pts[i].lerp(pts[i + 1], t)
			var ang := (pts[i + 1] - pts[i]).angle() - PI * 0.5 + deg_to_rad(d.jitter_deg) * _noise(k, 1)
			var size := d.link_px * (1.0 + d.jitter_size * _noise(k, 2))
			if _hit_left > 0.0 and at.distance_to(_hit_at) < d.hit_radius:
				ang += deg_to_rad(d.hit_deg) * (_hit_left / d.hit_t) * sin(_hit_left * 60.0 + k)
			_mm.set_instance_transform_2d(n, Transform2D(ang, Vector2.ONE * size, 0.0, at))
			var cell := k % 2  # 짝수 = 납작, 홀수 = 옆면
			_mm.set_instance_custom_data(n, Color(float(cell), 0, 0, 0))
			_mm.set_instance_color(n, Color(1, 1, 1, alpha))
			_centres.append(at)
			_kinds.append(cell)
			n += 1
			k += 1
			s += step
		walked += seg
	return n


## 고리 번호별 고정 값 -1~1 (매 틀 같음: 떨리지 않는 손그림 차이).
static func _noise(k: int, salt: int) -> float:
	return fposmod(sin(float(k) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0


## 이번 틀 고리 가운데 (부모 좌표 = 세계, PilsalChainView는 원점에 있다). 우두머리 쪽부터.
func centres() -> PackedVector2Array:
	return _centres


func kinds() -> PackedByteArray:
	return _kinds
