extends SetPiecePainter
## 묵포도 넝쿨과 먹비 그리기 (33): 길과 때는 VinePlan, 판정은 VineSweepData. 한 때에 한 번 묶음을 짜고 층마다 내보낸다.
## 줄기·잎·먹 튐·감은 넝쿨 뒤쪽은 몸 아래 층, 감은 넝쿨 앞쪽·송이·튀는 알은 위 층 (영웅·중장·대장 둘레의 송이는 아래).
## 붉은 예고 위에서는 (SetPieceReds) 잎·송이가 작아지고 먹 튐이 옅어진다.

const STEM_STEPS := 44
const COIL_STEPS := 26
const BODY_CLEAR := 110.0
const CELL := {"L": Rect2(0, 0, 0.5, 0.5), "l": Rect2(0.5, 0, 0.5, 0.5), "b": Rect2(0, 0.5, 0.5, 0.5),
	"g": Rect2(0.5, 0.5, 0.25, 0.25), "t": Rect2(0.75, 0.5, 0.25, 0.25)}
const WHOLE := Rect2(0, 0, 1, 1)
const BIG_KEY := 500  # 붉은 예고 번호: 큰 송이 (잎·송이는 마디 번호, 먹 튐은 1000 + 제 번호)
const DIM_KEY := 3000
const MARK_KEY := 1000

var d: VineSceneData
var plan: VinePlan
var _built_at := INF
var _dim := 1.0
var _o := Vector2.ZERO  # 넝쿨이 뿌리박은 화면 왼쪽 위
var _foes: Array[Dictionary] = []  # {id, at, wide, touch, root, run(줄기에서 뻗는 시간), gone(쓰러진 때)}
var _stem := InkStrips.new()
var _leaf := InkStrips.new()
var _splat := InkStrips.new()
var _dot := InkStrips.new()
var _coil := InkStrips.new()
var _low := InkStrips.new()  # 아래 층 송이·알
var _top := InkStrips.new()


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as VineSceneData
	plan = VinePlan.new(d)


func begin() -> void:
	super()
	_built_at = INF
	_foes.clear()
	var w := sweep() as VineSweepData
	var v := view()
	_o = pin(0)
	plan.size = v.size
	var at := PackedVector2Array()
	var list := SetPieceReact.targets(show.ev)
	for pair in list:
		var e := MetaRef.valid(pair[0]) as Enemy
		if v.has_point(e.global_position):
			at.append(e.global_position - _o)
	var hero: Node2D = show.ev.host.player if show.ev.host else null
	plan.aim(w.strokes, at, hero.global_position - Vector2(0, d.hero_mid) - _o if hero else Vector2(-9999, -9999), w.grip)
	w.live = plan.arms.duplicate()
	w.px = v.size
	w.drift = Vector2.ZERO
	for pair in list:
		var e := MetaRef.valid(pair[0]) as Enemy
		var p := e.global_position - _o
		var touch := w.touch_u(p, v.size)
		if touch < INF and v.has_point(e.global_position) and _foes.size() < d.coil_most:
			var root := _root(p)
			_foes.append({"id": e.get_instance_id(), "at": e.global_position, "wide": e.body_radius * e.size_mult, "touch": touch, "root": root,
				"run": maxf(root.distance_to(p) / v.size.x * w.strokes[0].spread, 0.03), "gone": INF})


## 넝쿨에서 p에 가장 먼저 닿는 줄기의 자리.
func _root(p: Vector2) -> Vector2:
	var best := plan.arms[0]
	for s in plan.arms:
		if s.land_u(p, plan.size) < best.land_u(p, plan.size):
			best = s
	var c := best.curve(plan.size)
	return c.sample_baked(c.get_closest_offset(p), true)


func paint(part: int) -> void:
	reds.look()
	_build()
	var cv: CanvasItem = show._cv
	if part != AllyShow.Part.FIRE:
		show.stamps += _stem.flush(cv, d.stem_tex) + _leaf.flush(cv, d.parts_tex) + _splat.flush(cv, d.splat_tex)
		show.stamps += _dot.flush(cv, d.dot_tex) + _low.flush(cv, d.parts_tex)
	if reds.tops(part):
		show.stamps += _coil.flush(cv, d.stem_tex) + _top.flush(cv, d.parts_tex)


func _build() -> void:
	var u: float = show.u
	if _built_at == u:
		return
	_built_at = u
	(sweep() as VineSweepData).drift = _o - view().position
	for ink: InkStrips in [_stem, _leaf, _splat, _dot, _coil, _low, _top]:
		ink.open()
	_dim = reds.squat(DIM_KEY, Vector2(-99999, -99999), 0.0)  # 필살 범위가 떠 있는 동안 줄기·잎도 옅게 (안전한 틈이 비어 보이게)
	for a in plan.arms.size():
		_arm(a, u)
	var bodies := leads()
	for i in plan.nodes.size():
		_node(i, u, bodies)
	_big(u, bodies)
	for k in _foes.size():
		_foe(_foes[k], k, u)


## 자라는 줄기 하나: 끝으로 갈수록 가늘고, 마르면 뿌리부터 걷힌다.
func _arm(a: int, u: float) -> void:
	var s := plan.arms[a]
	var full := s.curve(plan.size).get_baked_length()
	var head := s.ratio(u) * full
	var dry := clampf((u - d.fade.x - 0.06 * a) / (d.fade.y - d.fade.x - 0.12), 0.0, 1.0)
	if head < 8.0 or dry >= 1.0:
		return
	var c := s.curve(plan.size)
	for k in STEM_STEPS + 1:
		var q := float(k) / STEM_STEPS
		var way := q * head
		var on := c.sample_baked_with_rotation(way, true)
		var side := on.x.normalized().orthogonal()
		var w := lerpf(d.stem_width.x, d.stem_width.y, way / full) * (1.0 + 0.22 * sin(way / 17.0 + a) + 0.16 * sin(way / 41.0)) * clampf((head - way) / 90.0, 0.12, 1.0)
		var p := _o + on.origin + side * (sin(way / 33.0 + a * 2.0) * 5.0 + sin(way / 88.0) * 7.0)
		var alpha := clampf((way - dry * 1.15 * full) / 80.0 + 1.0, 0.0, 1.0) if dry > 0.0 else 1.0
		_stem.edge(p + side * w * 0.5, p - side * w * 0.5, lerpf(0.08, 0.98, q), Color(d.ink_color, d.ink_color.a * alpha * _dim), k > 0)


## 마디 하나: 늦게 펴지는 잎(끝에 떨어짐)·덩굴손·송이.
func _node(i: int, u: float, bodies: Array[Rect2]) -> void:
	var n := plan.nodes[i]
	var t: float = u - n.tip
	if t < 0.0:
		return
	var r: PackedFloat32Array = n.r
	var at: Vector2 = _o + n.at
	var fall := plan.fallen(n, u)
	var short := reds.squat(i, at + Vector2(0, n.bunch), n.bunch)  # 송이는 아래로 매달린다: 발 = 맨 아래
	var x := clampf((t - 0.06 - 0.1 * r[1]) / 0.28, 0.0, 1.0)
	var open := 1.0 - pow(1.0 - x, 2.0) * (1.0 - 1.6 * x)  # 살짝 넘쳤다 제 크기로
	if open > 0.0 and fall < 1.0:
		var side := 1.0 if i % 2 == 1 else -1.0
		var wide: bool = r[3] < 0.5
		var turn := (2.0 if side > 0.0 else -0.9) + (r[4] - 0.5) * 1.2 + 0.09 * sin(u * (4.0 + 2.0 * r[5]) + i) + side * fall * (1.4 + 1.6 * r[6])
		var down := Vector2(sin(fall * 5.0 + i) * 42.0 * fall, d.fall_drop * (0.7 + 0.6 * r[1]) * pow(fall, 1.5))
		var flat := maxf(open, 0.15) * (1.0 - 0.65 * absf(sin(fall * 4.5)))
		var alpha := (1.0 - pow(fall, 2.5)) * _dim
		_box(_leaf, "L" if wide else "l", at + down, turn, n.leaf * short * open * (1.0 - 0.25 * fall), Vector2(0.73, 0.36) if wide else Vector2(0.36, 0.34), flat, alpha)
		if i % 5 == 3:
			_box(_leaf, "t", at + down, r[6] * 6.0, 70.0 * open, Vector2(0.0, 0.1), 1.0, alpha)
	if n.bunch <= 0.0:
		return
	if u < n.burst:
		_bunch(i, at, n.bunch * short, clampf((t - 0.03) / 0.25, 0.0, 1.0), n.burst - u, u * (5.0 + 3.0 * r[5]) + i, bodies)
	else:
		_burst(at + Vector2(0, n.bunch * 0.55), u - n.burst, i, 1.0, d.grains, bodies)


func _big(u: float, bodies: Array[Rect2]) -> void:
	var at := _o + plan.big
	if u < 0.0:
		_bunch(BIG_KEY, at, d.big_bunch * reds.squat(BIG_KEY, at + Vector2(0, d.big_bunch), d.big_bunch), clampf((u - d.big_from) / 0.35, 0.0, 1.0), -u, u * 6.0, bodies)
	else:
		_burst(at + Vector2(0, d.big_bunch * 0.55), u, 77, 1.7, d.grains * 3, bodies)


## 매달린 송이: 흔들리다 터지기 0.1초 앞부터 부풀며 떤다.
func _bunch(key: int, at: Vector2, full: float, x: float, left: float, sway: float, bodies: Array[Rect2]) -> void:
	if x <= 0.0:
		return
	var ready := clampf(1.0 - left / 0.1, 0.0, 1.0)
	var ink := _low if reds.is_low(key) or near_lead(at + Vector2(0, full), bodies, BODY_CLEAR + full * 0.3, full) else _top
	_box(ink, "b", at, 0.2 * sin(sway) * x + ready * 0.1 * sin(show.u * 90.0), full * (1.0 - pow(1.0 - x, 3.0)) * (1.0 + 0.12 * ready), Vector2(0.5, 0.02), 1.0, 1.0)


## 터짐: 바닥의 먹 튐 하나 + 튀어 올랐다 떨어져 저마다 먹점이 되는 알.
func _burst(at: Vector2, t: float, key: int, k: float, count: int, bodies: Array[Rect2]) -> void:
	_mark(at, t, key, k)
	if t >= 0.76:  # 알이 다 먹점이 되어 사라졌다
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = key * 7919 + d.seed_value
	for j in count:
		var v := Vector2(rng.randf_range(-330, 330), rng.randf_range(-420, -60)) * pow(k, 0.6)
		var land := rng.randf_range(0.28, 0.46)
		var wide := rng.randf_range(20, 34) * pow(k, 0.3)
		var now := minf(t, land)
		var p := at + v * now + Vector2(0, 900.0 * now * now)
		if t < land:
			_box(_low if near_lead(p, bodies, BODY_CLEAR) else _top, "g", p, j * 1.3, wide, Vector2(0.5, 0.5), 1.0, 1.0)
		elif t < land + 0.3:
			var f := 1.0 - (t - land) / 0.3
			var xf := Transform2D(j * 2.4, p) * Transform2D(Vector2(1, 0), Vector2(0, 0.55 + 0.1 * (j % 5)), Vector2.ZERO)
			var w := wide * (1.5 - 0.35 * f)
			_dot.box(xf, Rect2(-w * 0.5, -w * 0.5, w, w), WHOLE, Color(d.splat_color, d.splat_color.a * f))


func _mark(at: Vector2, t: float, key: int, k: float) -> void:
	var e := 1.0 - t / d.burst_life
	if e <= 0.0:
		return
	var w := lerpf(d.burst_size.x, d.burst_size.y, 1.0 - e * e) * k
	_splat.box(Transform2D(0.0, at) * VinePlan.splat_shape(key), Rect2(-w * 0.5, -w * 0.5, w, w), WHOLE, Color(d.splat_color, d.splat_color.a * pow(minf(e * 1.6, 1.0), 1.5) * reds.squat(MARK_KEY + key, at, 0.0)))


## 적 하나: 줄기에서 뻗은 가는 넝쿨이 발을 두 바퀴 감고, 쓰러지면 그 자리에 먹이 튄다 (중장은 큰 타 뒤 풀린다).
func _foe(f: Dictionary, k: int, u: float) -> void:
	var e := instance_from_id(f.id) as Enemy
	var alive := e != null and e.health != null and e.health.is_alive()
	if alive:
		f.at = e.global_position
	elif f.gone == INF:
		f.gone = u
	if f.gone < INF:
		_mark(f.at, u - f.gone, 100 + k, 0.7)
		return
	var x := clampf((u - f.touch + f.run) / f.run, 0.0, 1.0)
	var a := 1.0 - smoothstep(0.05, 0.3, u)
	if x <= 0.0 or a <= 0.0:
		return
	var col := Color(d.ink_color, d.ink_color.a * a)
	var from: Vector2 = _o + f.root
	var to: Vector2 = f.at
	var bow := (to - from).orthogonal() * (0.18 if k % 2 == 0 else -0.18)
	var last := from
	for j in 11:  # 줄기에서 발까지
		var q := j / 10.0 * x
		var p := from.lerp(to, q) + bow * sin(q * PI)
		var side := ((p - last).normalized() if j > 0 else (to - from).normalized()).orthogonal() * lerpf(6.0, 3.5, q)
		_stem.edge(p + side, p - side, lerpf(0.1, 0.9, j / 10.0), col, j > 0)
		last = p
	var wrap := clampf((u - f.touch) / d.coil_time, 0.0, 1.0)
	if wrap <= 0.0:
		return
	var wide: float = f.wide * d.coil_wide
	var was_front := false
	var was := to
	for j in COIL_STEPS + 1:
		var q := float(j) / COIL_STEPS * wrap
		var ang := q * TAU * 2.0 + k
		var p := to + Vector2(cos(ang) * wide * (1.0 - 0.2 * q), sin(ang) * wide * 0.36 - q * f.wide * d.coil_tall)
		var front := sin(ang) > 0.0
		var ink := _coil if front else _stem
		var half := Vector2(0, lerpf(5.5, 3.0, q))
		var part := lerpf(0.1, 0.9, float(j) / COIL_STEPS)
		if j > 0 and front != was_front:  # 앞뒤가 바뀌는 자리: 앞 점에서 이어 시작해 틈이 없게
			ink.edge(was - half, was + half, part, col, false)
		ink.edge(p - half, p + half, part, col, j > 0)
		was_front = front
		was = p


## 조각 그림 한 칸: size = 칸의 가로(px), piv = 칸 안의 달린 자리.
func _box(ink: InkStrips, cell: String, at: Vector2, ang: float, size: float, piv: Vector2, flat: float, alpha: float) -> void:
	var xf := Transform2D(ang, at) * Transform2D(Vector2(flat, 0), Vector2(0, 1), Vector2.ZERO)
	ink.box(xf, Rect2(-piv * size, Vector2(size, size)), CELL[cell], Color(1, 1, 1, alpha))
