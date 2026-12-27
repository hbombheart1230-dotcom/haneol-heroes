class_name VinePlan
extends RefCounted
## 묵포도 넝쿨의 길과 때 (33, VineSceneData): 줄기를 적 떼 쪽으로 당기고, 마디(잎·송이)를 놓고, 송이가 터지는 때를 낸다.
## 그리기와 무관하다 (시험이 바로 읽는다). 자리는 화면 왼쪽 위 기준 px.

const SAMPLES := 28

var d: VineSceneData
var size := Vector2(720, 1280)
var arms: Array[SetPieceStroke] = []
var nodes: Array[Dictionary] = []  ## {arm, at, tip(줄기가 닿는 때), t(줄기 위 몫), leaf, bunch, burst, r}
var big := Vector2.ZERO  ## 큰 송이가 달린 자리


func _init(data: VineSceneData) -> void:
	d = data


## 줄기를 다시 짠다. grip = 감긴 뒤 터지기까지.
func aim(base: Array[SetPieceStroke], foes: PackedVector2Array, hero: Vector2, grip: float) -> void:
	arms.clear()
	for s in base:
		arms.append(_bent(s, foes, hero))
	_place(grip)


func _bent(s: SetPieceStroke, foes: PackedVector2Array, hero: Vector2) -> SetPieceStroke:
	var way := s.duplicate() as SetPieceStroke
	var pts := s.points.duplicate()
	for i in range(2, pts.size() - 1):  # 앞 두 점은 갈래가 붙는 자리, 끝 점은 화면 밖
		pts[i] = (pts[i] * size + pull(pts[i] * size, foes)) / size
	way.points = pts
	var out := PackedVector2Array()
	for k in SAMPLES + 1:
		out.append(ButterflyFlock.around(way.at(float(k) / SAMPLES, size), hero, d.hero_room + d.stem_width.x) / size)
	var done := s.duplicate() as SetPieceStroke
	done.points = out
	return done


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
			nodes.append({"arm": a, "at": s.at(t, size), "tip": tip, "t": t, "r": r,
				"leaf": d.leaf.x + (d.leaf.y - d.leaf.x) * pow(r[2], 1.5),
				"bunch": lerpf(d.bunch.x, d.bunch.y, r[7]) if n % 2 == 1 else 0.0, "burst": minf(tip + grip, 0.0)})
			way += rng.randf_range(d.gap.x, d.gap.y)
			n += 1
	big = Vector2(INF, 0)
	for k in SAMPLES + 1:
		var p := arms[0].at(float(k) / SAMPLES, size)
		if absf(p.x - d.big_at * size.x) < absf(big.x - d.big_at * size.x):
			big = p


## 잎이 지는 몫 (0 = 달려 있음, 1 = 다 짐). 줄기 뿌리 쪽부터 차례로.
func fallen(node: Dictionary, u: float) -> float:
	return clampf((u - d.fall_from - 0.28 * node.t - 0.1 * node.r[0]) / d.fall_time, 0.0, 1.0)


## 먹 튐 하나의 모양: 돌림, 가로세로 배, 크기 배 (자리마다 다르다).
static func splat_shape(key: int) -> Transform2D:
	var turn := fposmod(key * 2.39996, TAU)
	var big_k := 0.65 + 0.75 * fposmod(key * 0.618034, 1.0)
	var flat := 0.6 + 0.5 * fposmod(key * 0.754878, 1.0)
	var flip := 1.0 if key % 2 == 0 else -1.0
	return Transform2D(turn * 0.37, Vector2.ZERO) * Transform2D(Vector2(big_k * flip, 0), Vector2(0, big_k * flat), Vector2.ZERO) * Transform2D(turn, Vector2.ZERO)
