class_name VinePlan
extends RefCounted
## 묵포도 넝쿨의 길과 때 (33, VineSceneData): 줄기를 적 떼 쪽으로 당기고, 마디(잎·송이)를 놓고, 송이가 터지는 때를 낸다.
## 그리기와 무관하다 (시험이 바로 읽는다). 자리는 화면 왼쪽 위 기준 px.

const SAMPLES := 28
const ASIDE_TRIES := 12
## 비켜 볼 차례: x = 적 떼로 당기는 몫, y = 1 가까운 쪽 / -1 반대쪽.
const TRIES: Array[Vector2] = [Vector2(1, 1), Vector2(1, -1), Vector2(0.5, 1), Vector2(0.5, -1), Vector2(0, 1), Vector2(0, -1)]

var d: VineSceneData
var size := Vector2(720, 1280)
var arms: Array[SetPieceStroke] = []
var nodes: Array[Dictionary] = []  ## {arm, at, tip(줄기가 닿는 때), t(줄기 위 몫), leaf, bunch, burst, r}
var big := Vector2.ZERO  ## 큰 송이가 달린 자리
var starts := PackedFloat32Array()  ## 줄기마다 돋기 시작하는 때: 갈래는 붙은 줄기가 갈래목까지 자란 뒤 (공중에서 먼저 돋지 않게)
var dry := PackedVector2Array()  ## 줄기마다 걷히는 [시작, 끝]: 끝에서부터. 갈래는 붙은 줄기의 끝이 갈래목을 지나기 전에 다 걷힌다
var _hero := Vector2(-9999, -9999)


func _init(data: VineSceneData) -> void:
	d = data


## 줄기를 다시 짠다. grip = 감긴 뒤 터지기까지.
func aim(base: Array[SetPieceStroke], foes: PackedVector2Array, hero: Vector2, grip: float) -> void:
	_hero = hero
	arms.clear()
	for s in base:
		arms.append(_bent(s, foes, hero))
	_order()
	_place(grip)


## 적 떼 쪽으로 당기고 영웅을 비켜 휜 줄기. 한 번에 안 비켜지면 (떼와 영웅이 겹친 자리) 반대쪽, 덜 당긴 길까지 차례로 재어 가장 나은 것을 쓴다.
func _bent(s: SetPieceStroke, foes: PackedVector2Array, hero: Vector2) -> SetPieceStroke:
	var room := d.hero_room + d.stem_width.x
	var best: SetPieceStroke = null
	var best_score := -INF
	for want: Vector2 in TRIES:
		var way := s.duplicate() as SetPieceStroke
		var pts := s.points.duplicate()
		for i in range(2, pts.size() - 1):  # 앞 두 점은 갈래가 붙는 자리, 끝 점은 화면 밖
			pts[i] = (pts[i] * size + pull(pts[i] * size, foes) * want.x) / size
		way.points = pts
		var px := PackedVector2Array()
		for k in SAMPLES + 1:
			px.append(way.at(float(k) / SAMPLES, size))
		_attach(px)
		var from := px.duplicate()
		_step_aside(px, hero, room, want.y)
		if _attach(px, 20.0):  # 영웅이 갈래목 곁이라 첫머리가 떨어졌다: 다시 붙이고 조금 덜 비킨다
			_step_aside(px, hero, room * 0.85, want.y)
		var moved := 0.0
		for k in px.size():
			moved = maxf(moved, px[k].distance_to(from[k]))
		var loose := _root_gap(px[0])
		var done := _way(s, px)
		var clear := done.curve(size).get_closest_point(hero).distance_to(hero)
		var score := minf(clear, d.hero_room + 4.0) - maxf(moved - room * 2.2, 0.0) * 0.3 - maxf(loose - 25.0, 0.0)
		if score > best_score:
			best_score = score
			best = done
		if score >= d.hero_room + 1.0:
			break
	return best


## 돋는 차례와 걷히는 차례 (그림만, 판정은 획의 때 그대로).
func _order() -> void:
	starts.clear()
	dry.clear()
	var on: Array[Vector2] = []  # (붙은 줄기 번호, 그 줄기 위 몫)
	var kids := PackedInt32Array()  # 제게서 난 갈래의 깊이
	for i in arms.size():
		var root := arms[i].at(0.0, size)
		var best := INF
		var where := Vector2(-1, 0)
		for j in i:
			var c := arms[j].curve(size)
			var off := c.get_closest_offset(root)
			var far := c.sample_baked(off, true).distance_to(root)
			if far < best:
				best = far
				where = Vector2(j, off / maxf(c.get_baked_length(), 0.001))
		on.append(where)
		kids.append(0)
		starts.append(arms[i].from_u if where.x < 0.0 else maxf(arms[i].from_u, reach_u(int(where.x), where.y)))
	for i in range(arms.size() - 1, 0, -1):
		var p := int(on[i].x)
		kids[p] = maxi(kids[p], kids[i] + 1)
	for i in arms.size():
		var from := d.fade.x + d.dry_step * kids[i]
		var to := d.fade.y - 0.05
		if on[i].x >= 0.0:
			var up := dry[int(on[i].x)]
			to = lerpf(up.x, up.y, 1.0 - on[i].y)
		dry.append(Vector2(from, to))


## 줄기 a의 그려지는 머리가 몫 t에 닿는 때.
func reach_u(a: int, t: float) -> float:
	return lerpf(starts[a], arms[a].to_u, t)


## 줄기 a가 지금 보이는 몫 (0~1, 뿌리에서): 돋을 때 늘고, 걷힐 때 끝에서부터 준다.
func shown(a: int, u: float) -> float:
	return clampf((u - starts[a]) / maxf(arms[a].to_u - starts[a], 0.001), 0.0, 1.0) * (1.0 - clampf((u - dry[a].x) / maxf(dry[a].y - dry[a].x, 0.001), 0.0, 1.0))


## 적에게 뻗는 잔가지: 줄기 몫 t에서 돋아 [돋기 시작, 발에 닿는 때]. 줄기가 거기까지 자란 뒤에만.
func twig(a: int, t: float, touch: float, run: float) -> Vector2:
	var from := maxf(touch - run, reach_u(a, t) + d.twig_wait)
	return Vector2(from, maxf(touch, from + d.twig_least))


## 첫머리가 앞 줄기에서 떨어진 거리 (첫 줄기 = 0).
func _root_gap(root: Vector2) -> float:
	var gap := INF
	for a in arms:
		gap = minf(gap, a.curve(size).get_closest_point(root).distance_to(root))
	return 0.0 if arms.is_empty() else gap


func _way(s: SetPieceStroke, px: PackedVector2Array) -> SetPieceStroke:
	var done := s.duplicate() as SetPieceStroke
	for k in px.size():
		px[k] /= size
	done.points = px
	return done


## 갈래의 첫머리가 앞 줄기(이미 휜)에서 slack보다 떨어졌으면 그 위에 붙인다 (붙였으면 참). px는 그 자리에서 바뀐다.
func _attach(px: PackedVector2Array, slack: float = 0.0) -> bool:
	var best := Vector2(INF, 0)
	for a in arms:
		var c := a.curve(size)
		var q := c.get_closest_point(px[0])
		if q.distance_to(px[0]) < best.distance_to(px[0]):
			best = q
	if best.x == INF or best.distance_to(px[0]) <= slack:
		return false
	var off := best - px[0]
	for k in 9:
		px[k] += off * pow(cos(k / 9.0 * PI * 0.5), 2.0)
	return true


## 영웅 둘레를 한쪽으로 크게 비켜 휜다 (점마다 밀면 양쪽으로 갈려 영웅을 가로지른다). 가장 가까운 자리를 둘레 밖으로 들어 올리기를 되풀이.
func _step_aside(px: PackedVector2Array, hero: Vector2, room: float, turn: float) -> void:
	var step := px[0].distance_to(px[1])
	var out := Vector2.ZERO
	for i in ASIDE_TRIES:
		var c := _way(SetPieceStroke.new(), px.duplicate()).curve(size)
		var on := c.get_closest_offset(hero)
		var v := c.sample_baked(on, true) - hero
		if v.length() >= room - 0.5:
			return
		if out == Vector2.ZERO:
			out = (c.sample_baked(on + 3.0) - c.sample_baked(on - 3.0)).normalized().orthogonal()
			if out.dot(v) * turn < 0.0:
				out = -out
		var up := out.dot(v)
		var lift := sqrt(maxf(room * room - v.length_squared() + up * up, 0.0)) - up
		var mid := on / c.get_baked_length() * (px.size() - 1)
		for k in px.size():
			var x := (k - mid) * step / (room * d.aside)
			if absf(x) < 1.0:
				px[k] += out * lift * 1.03 * pow(cos(x * PI * 0.5), 2.0)


## 가까운 적 떼가 p를 당기는 거리 (떼가 클수록 세게, 가장 멀리 pull_most).
func pull(p: Vector2, foes: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	var all := 0.0
	for f in foes:
		var w := exp(-(f - p).length_squared() / pow(d.pull_range * size.x, 2.0))
		sum += (f - p) * w
		all += w
	if all < 0.001:
		return Vector2.ZERO
	return (sum / all * minf(all, 1.0)).limit_length(d.pull_most * size.x)


func _place(grip: float) -> void:
	nodes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = d.seed_value
	var n := 0
	for a in arms.size():
		var s := arms[a]
		var full := s.curve(size).get_baked_length()
		var way := 70.0
		while way < full - 20.0:
			var t := way / full
			var tip := lerpf(s.from_u, s.to_u, t)
			var r := PackedFloat32Array()
			for k in 8:
				r.append(rng.randf())
			var gone := lerpf(dry[a].x, dry[a].y, 1.0 - t)  # 줄기의 끝이 이 마디를 지나는 때
			var hang := lerpf(d.bunch.x, d.bunch.y, r[7])
			nodes.append({"arm": a, "at": s.at(t, size), "tip": reach_u(a, t), "t": t, "gone": gone, "r": r,
				"leaf": d.leaf.x + (d.leaf.y - d.leaf.x) * pow(r[2], 1.5),
				"bunch": hang if n % 2 == 1 and room_for(s.at(t, size), hang) else 0.0, "burst": minf(tip + grip, 0.0)})
			way += rng.randf_range(d.gap.x, d.gap.y)
			n += 1
	var best := INF
	for k in SAMPLES + 1:  # 가운데 가까이, 영웅을 덮지 않고 화면 안에
		var p := arms[0].at(float(k) / SAMPLES, size)
		var far := absf(p.x - d.big_at * size.x) + (0.0 if room_for(p, d.big_bunch) else size.x)
		if far < best:
			best = far
			big = p


## p에 매달린 폭 wide의 송이가 영웅 둘레를 비우는가 (송이는 칸의 가운데 3분의 2, 아래로 칸 높이만큼).
func room_for(p: Vector2, wide: float) -> bool:
	var near := _hero.clamp(p - Vector2(wide * 0.32, 0), p + Vector2(wide * 0.32, wide))
	return near.distance_to(_hero) >= d.hero_room


## 잎이 지는 몫 (0 = 달려 있음, 1 = 다 짐). 줄기 끝 쪽부터 차례로, 줄기가 걷히기 전에 떨어진다.
func fallen(node: Dictionary, u: float) -> float:
	var from: float = minf(d.fall_from + 0.28 * (1.0 - node.t) + 0.1 * node.r[0], node.gone)
	return clampf((u - from) / d.fall_time, 0.0, 1.0)


## 먹 튐 하나의 모양: 돌림, 가로세로 배, 크기 배 (자리마다 다르다).
static func splat_shape(key: int) -> Transform2D:
	var turn := fposmod(key * 2.39996, TAU)
	var big_k := 0.65 + 0.75 * fposmod(key * 0.618034, 1.0)
	var flat := 0.6 + 0.5 * fposmod(key * 0.754878, 1.0)
	var flip := 1.0 if key % 2 == 0 else -1.0
	return Transform2D(turn * 0.37, Vector2.ZERO) * Transform2D(Vector2(big_k * flip, 0), Vector2(0, big_k * flat), Vector2.ZERO) * Transform2D(turn, Vector2.ZERO)
