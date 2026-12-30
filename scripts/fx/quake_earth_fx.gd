class_name QuakeEarthFx
extends Node2D
## 뇌진격 '지진' 한 번 (EarthCrackData): 가운데 쾅 자국 + 사방 갈라짐이 draw초 동안 밖으로 그어지고 → 머묾 → 마름(ink_stroke).
## 노드 하나 = 그림 둘 (자국 한 장 + 갈라짐 띠들, 같은 그림이라 한 묶음) → 그리기 호출 2. 적 밑 바닥 층 (SkillArtLayer).

## 솟는 앞이 여기(닿는 끝 몫)를 지날 때 흙먼지 한 번씩 [거리 몫, 너비 px]: 바깥일수록 크다 (12-26: 금마다 돌 서른 남짓이 적을 덮었다).
const HEAVE_DUST := [[0.3, 40.0], [0.42, 44.0], [0.54, 48.0], [0.66, 52.0], [0.78, 56.0], [0.9, 60.0]]
const OUTSIDE := 0.65  ## 자란 금의 원 밖은 벌컥 벌어지는 몫을 이만큼 뺀다
const EVEN := 1.5  ## 자란 금의 방향을 앞뒤 이만큼(마디)에서 본다: 금의 반폭이 마디보다 길어 꺾인 마디에서 띠가 접히며 세로로 잘린 계단이 졌다 (38)
const KICK := 0.2  ## 한 번 더 칠 때 땅이 벌컥 벌어졌다 앉는 시간 (초)
const ROOT := 0.3  ## 땅 가르기의 금이 구덩이 가운데서 제 굵기까지 넓어지는 길의 몫 (원 끝은 0.4 바깥이라 맞는 폭과는 상관없다)

var data: EarthCrackData
var reach := 180.0
var stage := 0
var dust: GroundDust
var _paths: Array = []  # [{pts: PackedVector2Array, w: float, at: float}] at = 그어지기 시작 몫 (곁가지는 늦게)
var _t := 0.0
var _hold := 0.0  # 머묾 (data.hold, stay·heave가 늘린다)
var _heave_at := INF  # 땅이 솟기 시작하는 때 (_t), 다 가는 시간, 나온 흙먼지 수
var _heave_time := 0.0
var _thrown := 0
var _stopped := -1.0  # 그만둔 때 솟는 앞 (자라던 금이 한순간에 줄지 않게)
var _kick_at := INF  # 마지막으로 벌컥 벌어진 때
var _kick_k := 1.0  # 그때 벌어진 만큼
var _many: QuakeMany  # 많은 진동: 타마다 자라는 금 (없으면 처음부터 끝까지 그대로)
var tone := Color.WHITE  # 짝패 무너지는 땅: 금의 흰 테가 그 땅의 흙빛으로 (GwSlabRide)
var lent := false  # 내려친 자국과 금을 들린 땅이 제 금으로 그린다: 여기서는 땅 가르기로 자란 금만
var _shuts := false  # 이어 솟은 땅(완성·변형)은 갉아 지우지 않고 끝에서부터 다물어진다


static func spawn(ctx: SkillContext, d: EarthCrackData, center: Vector2, p_reach: float, level: int, wide: float = 1.0) -> QuakeEarthFx:
	if d == null or d.crack_tex == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := QuakeEarthFx.new()
	fx.data = d
	fx.reach = p_reach
	fx.stage = GrowthStep.stage(level)
	fx._hold = d.hold
	fx._paths = plan(d, fx.stage, p_reach, VfxRng.i(), wide)  # 그림 전용 난수 줄 (전역 줄을 건드리면 시뮬 결정성이 깨짐, test_vfx_rng)
	var f := Feedback.instance
	fx.z_as_relative = false
	fx.z_index = f.feel.skill_art_z if f and f.feel else 0
	ctx.add_to_world(fx, center)
	fx.dust = GroundDust.new()
	fx.add_child(fx.dust)
	StrokeReveal.attach(fx, Vector2.RIGHT, 0.35)  # 마름: 갈래 끝(가는 곳)부터
	GwSlabRide.meet(fx)
	return fx


## 갈래 길 (순수, 시험용): 단계의 갈래 수만큼 사방으로 고르지 않게, 마디마다 꺾이고 일부는 곁가지.
static func plan(d: EarthCrackData, p_stage: int, p_reach: float, seed: int, wide: float = 1.0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := d.branches_by_stage[clampi(p_stage, 0, d.branches_by_stage.size() - 1)] + roundi((wide - 1.0) * 10.0)  # 넓은 진동: 장마다 한 갈래 더
	var len_k := d.len_by_stage[clampi(p_stage, 0, d.len_by_stage.size() - 1)]
	var out: Array = []
	var a0 := rng.randf() * TAU
	for i in n:
		var a := a0 + TAU * (i + rng.randf_range(-d.spread_jitter, d.spread_jitter)) / n
		var start := d.slam_k * 0.5 * p_reach * d.start_k
		var length := p_reach * len_k * (1.0 + rng.randf_range(-d.len_jitter, d.len_jitter)) - start
		var pts := _jag(rng, Vector2.from_angle(a) * start, a, length, d.joints, d.bend_deg)
		out.append({"pts": pts, "w": d.width_px * wide, "at": 0.0})
		if rng.randf() < d.fork_share and pts.size() > 3:
			var j := rng.randi_range(1, pts.size() - 3)
			var fa := a + deg_to_rad(rng.randf_range(28.0, 50.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
			out.append({"pts": _jag(rng, pts[j], fa, length * d.fork_len, maxi(d.joints / 2, 2), d.bend_deg),
				"w": d.width_px * d.fork_width * wide, "at": float(j) / (pts.size() - 1)})
	return out


static func _jag(rng: RandomNumberGenerator, from: Vector2, a: float, length: float, n: int, bend: float) -> PackedVector2Array:
	var pts := PackedVector2Array([from])
	var p := from
	for k in n:
		var aa := a + deg_to_rad(rng.randf_range(-bend, bend))
		p += Vector2.from_angle(aa) * length / n
		pts.append(p)
	return pts


func life() -> float:
	return data.draw + _hold + data.dry


## until초까지는 마르지 않는다.
func stay(until: float) -> void:
	_hold = maxf(_hold, _t + until - data.draw)


## 많은 진동 (37): 금이 짧게 갈라졌다가 beats번의 타마다 자란다. 타마다 strike.
func many(beats: int) -> void:
	_many = QuakeMany.new(beats)
	_paths.append_array(_many.forks(_paths, data, reach, VfxRng.i()))


## 많은 진동의 타 b (1부터).
func strike(b: int) -> void:
	kick(_many.hit(b, _t) if _many else 1.0)


## delay초 뒤부터 time초 동안 금을 따라 땅이 가운데서 끝까지 이어 솟는다 (금은 그동안 남는다).
func heave(delay: float, time: float) -> void:
	_heave_at = _t + delay
	_heave_time = maxf(time, 0.001)
	_shuts = true
	stay(delay + time)


## 땅 가르기 (32): 큰 금들을 ways 쪽으로 돌려 놓는다 (그어지기 전에. 나중에 꺾이지 않고 곧게 자라게).
func face(ways: PackedVector2Array) -> void:
	var left := range(_paths.size()).filter(func(i: int) -> bool: return float(_paths[i]["at"]) <= 0.0)
	for w in ways:
		if left.is_empty():
			return
		var best: int = left[0]
		for i: int in left:
			if absf(_tip(_paths[i]).angle_to(w)) < absf(_tip(_paths[best]).angle_to(w)):
				best = i
		left.erase(best)
		var turn := Transform2D(_tip(_paths[best]).angle_to(w), Vector2.ZERO)
		_paths[best]["pts"] = turn * (_paths[best]["pts"] as PackedVector2Array)
		_paths[best]["thin_root"] = true
		if best + 1 < _paths.size() and float(_paths[best + 1]["at"]) > 0.0:  # 그 금의 곁가지도 같이
			_paths[best + 1]["pts"] = turn * (_paths[best + 1]["pts"] as PackedVector2Array)


## 땅 가르기: ways 쪽에 가장 가까운 큰 금들이 원 끝에서 저마다의 끝(fars)까지 저마다의 굵기(slims, 없으면 1)로 그대로 자란다 (새 획을 얹지 않고 그 금의 길을 늘인다).
func rift(ways: PackedVector2Array, fars: PackedFloat32Array, slims := PackedFloat32Array()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = VfxRng.i()
	var left := _paths.filter(func(p: Dictionary) -> bool: return float(p["at"]) <= 0.0)
	for j in ways.size():
		if left.is_empty():
			return
		var w := ways[j]
		var far := fars[j]
		var best: Dictionary = left[0]
		for p: Dictionary in left:
			if absf(_tip(p).angle_to(w)) < absf(_tip(best).angle_to(w)):
				best = p
		left.erase(best)
		var pts: PackedVector2Array = best["pts"].duplicate()
		var tip := _tip(best)
		var n := more_joints(data, reach, tip.length(), far)
		best["from"] = pts.size() - 1
		best["tip"] = tip.length()
		best["far"] = far
		best["slim"] = slims[j] if j < slims.size() else 1.0
		for i in range(1, n + 1):
			var k := float(i) / n
			var way := tip.lerp(w * far, k)  # 제 끝에서 갈 쪽으로 천천히 돌아선다
			pts.append(way + way.normalized().orthogonal() * (rng.randf_range(-9.0, 9.0) if i < n else 0.0))
		best["pts"] = pts


## 금이 끝 tip에서 far까지 자랄 때 더하는 마디 수. 벌써 그만큼 길면 (넓게를 다 모은 어려움) 굵어지기만 한다.
static func more_joints(d: EarthCrackData, p_reach: float, tip: float, far: float) -> int:
	return maxi(roundi((far - tip) / (p_reach / d.joints)), 3) if far - tip > 12.0 else 0


static func _tip(p: Dictionary) -> Vector2:
	var pts: PackedVector2Array = p["pts"]
	return pts[pts.size() - 1]


## 자라는 금이 자란 몫 (0~1): 솟는 앞이 금 끝(늦어도 far의 0.6배)을 지나 far까지 가는 동안. 처음부터 길던 금도 차츰 굵어진다.
func _share(p: Dictionary) -> float:
	var from := minf(float(p["tip"]), float(p["far"]) * 0.6)
	return clampf(((_stopped if _stopped >= 0.0 else front()) * reach * 1.1 - from) / maxf(float(p["far"]) - from, 1.0), 0.0, 1.0)


## 지금 몇 마디까지 갔나.
func _grown(p: Dictionary) -> float:
	var from := minf(float(p["tip"]), float(p["far"]) * 0.6)
	var late := clampf((lerpf(from, float(p["far"]), _share(p)) - float(p["tip"])) / maxf(float(p["far"]) - float(p["tip"]), 1.0), 0.0, 1.0)
	return lerpf(float(p["from"]), _segs(p), late)


static func _segs(p: Dictionary) -> int:
	return (p["pts"] as PackedVector2Array).size() - 1


## 금이 다물어진 몫 (0~1): 끝에서부터 짧아지고 가늘어진다. 갉아 지우는 무늬는 굵은 금에서 얼룩말 줄로, 가는 금에서 알갱이로 보였다 (메인 12-28). 0장은 그대로 마른다.
func shut() -> float:
	return clampf((_t - data.draw - _hold) / maxf(data.dry, 0.001), 0.0, 1.0) if _shuts else 0.0


## 솟음을 그만둔다 (구역 넘기). 자라던 금은 거기서 멈춘 채 마른다.
func calm() -> void:
	_stopped = maxf(front(), 0.0)
	_heave_at = INF


## 한 번 더 내리쳤다: 갈라진 땅이 통째로 벌컥 벌어졌다 앉는다 (KICK초). 새 금은 안 생긴다. k = 벌어지는 만큼 (벌써 굵은 금은 적게).
func kick(k: float = 1.0) -> void:
	_kick_at = _t
	_kick_k = k


## 벌컥 벌어진 몫 (0~1, 많은 진동의 끝 타는 QuakeMany.LAST까지): 치는 순간 가장 크고 바로 앉는다.
func jolt() -> float:
	var k := (_t - _kick_at) / KICK if _t >= _kick_at else 1.0
	return _kick_k * pow(1.0 - k, 2.0) if k < 1.0 else 0.0


## 금 가의 흙먼지 한 번 (GroundDust): i번째 금에서 닿는 끝의 k배 거리, 너비 r px.
func pop(i: int, k: float, r: float) -> void:
	var mains := _paths.filter(func(p: Dictionary) -> bool: return float(p["at"]) <= 0.0)
	var long := mains.filter(func(p: Dictionary) -> bool: return p.has("from"))  # 땅 가르기: 물러난 금 자리에서는 안 난다
	if not long.is_empty():
		mains = long
	if mains.is_empty():
		return
	var pts: PackedVector2Array = mains[i % mains.size()]["pts"]
	var at := pts[pts.size() - 1]  # 짧은 금이면 그 끝에서
	for j in pts.size() - 1:
		if pts[j].length() <= reach * k and pts[j + 1].length() > reach * k:
			at = pts[j].lerp(pts[j + 1], inverse_lerp(pts[j].length(), pts[j + 1].length(), reach * k))
			break
	var out := at.normalized()
	dust.pop(at + out.orthogonal() * r * (0.45 if i % 2 == 0 else -0.45), out, r)


## 큰 금들의 바깥 끝 (세계 좌표, 곁가지 빼고): 몰아치기의 금이 여기서 이어 돌아온다 (RisingRockFx).
func tips() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in _paths:
		if float(p["at"]) <= 0.0:
			var pts: PackedVector2Array = p["pts"]
			out.append(global_position + pts[pts.size() - 1])
	return out


## 지금 솟는 앞이 가운데에서 얼마나 나갔나 (닿는 끝 = 1, 아직이면 0보다 작다).
func front() -> float:
	return (_t - _heave_at) / _heave_time if _t >= _heave_at else -1.0


func _process(delta: float) -> void:
	_t += delta
	while dust and not lent and _thrown < HEAVE_DUST.size() and front() >= HEAVE_DUST[_thrown][0]:
		pop(_thrown * 2 + _thrown / 3, HEAVE_DUST[_thrown][0], HEAVE_DUST[_thrown][1])  # 잇달아 다른 쪽에서
		_thrown += 1
	StrokeReveal.dry(self, 0.0 if _shuts else _t - data.draw - _hold, data.dry)
	if shut() > 0.0 and material is ShaderMaterial:  # 옅어지는 동안 밑동부터 알갱이가 되살아나지 않게
		(material as ShaderMaterial).set_shader_parameter("tail_dry", 0.0)
	if _many:
		_many.light(material as ShaderMaterial, _t, jolt())
	if _t >= life():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var g := clampf(_t / data.draw, 0.0, 1.0)  # 그어진 몫 (밖으로)
	var shut_k := shut()
	var long := 1.0 - 0.8 * shut_k
	var slim := 1.0 - 0.75 * shut_k
	var tint := Color(data.tint * tone, data.tint.a * (1.0 - smoothstep(0.6, 1.0, shut_k)))
	if data.slam_tex and not lent:
		var pop := lerpf(data.slam_pop, 1.0, clampf(_t / 0.06, 0.0, 1.0))
		var s := reach * data.slam_k * pop * (1.0 + (QuakeMany.LAST_SLAM * _many.grown(_t) if _many else 0.0)) * (1.0 + 0.22 * maxf(burst(front()), jolt()))  # 솟기 시작하며 가운데가 한 번 확 부푼다
		draw_texture_rect(data.slam_tex, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(data.tint * tone, data.tint.a * (1.0 - shut_k)))
	var run := 0.0  # 땅 가르기의 앞줄이 자란 몫 (뒤의 짧은 줄은 먼저 다 자라니 빼고)
	for p in _paths:
		if p.has("from") and float(p["slim"]) >= 1.0:
			run = maxf(run, _share(p))
	var s := BrushStrip.new()  # 갈래 띠 모두 한 묶음 (같은 그림·재질, 그리는 차례 그대로 → 그리기 호출 갈래 수 → 1, 12-20)
	for p in _paths:
		var k := clampf((g - float(p["at"])) / maxf(1.0 - float(p["at"]), 0.001), 0.0, 1.0)
		if k > 0.0 and (not lent or p.has("from")):
			if p.has("from"):
				var shown := _grown(p) * long
				var own := _share(p)
				_strip(s, p["pts"], float(p["w"]) * slim * lerpf(1.0, float(p["slim"]), own), shown, shown, own, tint, p.has("thin_root"))  # 자랄수록 굵어진다
			else:
				var thin := 1.0 - 0.6 * run
				var back := thin * long  # 땅 가르기면 나머지 금은 짧게 물러난다
				var root := float(p["at"])
				if _many:  # 많은 진동: 타마다 길고 굵게, 곁가지는 제 타에 갈라진다
					back *= _many.length(_t)
					slim = (1.0 - 0.75 * shut_k) * _many.fat(_t)
					k = minf(k, _many.sprout(int(p.get("beat", 0)), _t))
				var part := back if root <= 0.0 else clampf((back - root) / maxf(1.0 - root, 0.001), 0.0, 1.0)  # 곁가지는 큰 금이 제 뿌리까지 물러나기 전에 사라진다
				if _many and root > 0.0:
					part = (1.0 - shut_k) if back > root else 0.0
				if part > 0.01 and k > 0.0:
					_strip(s, p["pts"], float(p["w"]) * thin * slim * (1.0 if root <= 0.0 or shut_k <= 0.0 else minf(part * 3.0, 1.0)), k * part * _segs(p), part * _segs(p), 0.0, tint, p.has("thin_root"))
	s.flush(self, data.crack_tex)


## 꺾인 길을 따라 갈라짐 그림 띠 (UV x = 밑동 0 → whole마디에서 1), shown마디까지만. wide = 가운데가 굵어진 몫 (밑동은 그대로라 잘린 면이 안 보인다). s에 새 띠로 보탠다.
func _strip(s: BrushStrip, pts: PackedVector2Array, w: float, shown: float, whole: float, wide: float, tint: Color, thin_root: bool = false) -> void:
	var segs := pts.size() - 1
	s.cut()
	for i in segs + 1:
		var f := minf(float(i), shown)
		var at := _at(pts, f)
		var span := lerpf(0.05, EVEN, 0.0 if lent else wide)
		var tan := (_at(pts, minf(f + span, segs)) - _at(pts, maxf(f - span, 0.0))).normalized()
		if wide > 0.0 and not lent and i > 0 and f < segs:
			at = at.lerp((_at(pts, f - 0.66) + _at(pts, minf(f + 0.66, segs)) + at) / 3.0, wide * minf(segs - f, 1.0))  # 끝점은 제자리
		var up := _lift(at.length() / reach, wide)
		at.y -= up * 13.0
		var n := Vector2(-tan.y, tan.x) * w * 0.5 * girth(f / whole, wide, up)
		if i == 0:  # 땅 가르기의 밑동: 구덩이 안으로 들어가며 뾰족하게 모인다 (구덩이 끝에서 곧은 줄로 잘려 보였다, 33)
			at *= 1.0 - 0.45 * wide
			n *= 1.0 - 0.85 * wide
			at *= 0.3 if lent or thin_root else 1.0
		var u := grain(f / whole, wide)
		if thin_root and not lent and f < whole * ROOT:  # 땅 가르기: 줄이 다섯이면 밑동의 잘린 면이 네모난 조각처럼 보였다 (38). 결이 들쭉날쭉한 몸 그림을 되짚어 붙이고 폭은 가운데서부터 넓어진다
			n *= lerpf(0.25, 1.0, f / whole / ROOT)
			u = grain(2.0 * ROOT - f / whole, wide)
		if lent:  # 짝패는 가운데 자국이 없으니 밑동이 드러난다: 밑동에도 먼 끝의 그림을 뒤집어 붙여 실금으로 시작한다 (밑동 그림은 잘린 면이라 곧은 쐐기로 보였다)
			n *= lerpf(0.5, 1.0, smoothstep(0.0, 3.0, f))
			u = lerpf(1.0, grain(0.4, wide), f / whole / 0.4) if f < whole * 0.4 else u
		s.pair(at - n, at + n, u, tint, tint)
		if float(i) >= shown:
			break


## 가운데에서 r(닿는 끝 = 1)만큼 떨어진 금이 지금 들린 몫. 자란 금(땅 가르기)은 원 안에서는 고르게 벌컥 벌어지고, 원 밖에서는 적게 벌어진다:
## 거기서는 금 위의 적만 맞으니 맞는 폭보다 한참 넓어 보이면 안 된다 (메인 12-28: 15%까지, test_the_split_stays_near_the_hit_width).
func _lift(r: float, wide: float) -> float:
	return maxf(swell(r, front()), jolt() * (1.0 - 0.6 * (1.0 - wide) * r) * (1.0 - OUTSIDE * wide * smoothstep(0.7, 0.9, r)))


## 길의 s 자리에서 금이 굵어진 배. 먼 끝은 가늘게 빠진다 (반듯한 열십자로 보이지 않게).
static func girth(s: float, wide: float, up: float) -> float:
	return (1.0 + 1.9 * up) * (1.0 + 1.2 * wide * smoothstep(0.0, 0.35, s)) * (1.0 - 0.6 * wide * smoothstep(0.5, 1.0, s))


## 길의 s 자리에 붙일 갈라짐 그림의 자리 (0 밑동 → 1 끝). 다 자란 금(wide 1)은 굵은 데가 멀리까지 가고 끝에서만 뾰족해진다:
## 그대로 늘이면 원 밖이 실처럼 가늘어 맞는 폭과 어긋났다 (메인 12-26).
static func grain(s: float, wide: float) -> float:
	return lerpf(s, s * 0.5 / 0.8 if s < 0.8 else lerpf(0.5, 1.0, (s - 0.8) / 0.2), wide)


## 솟기 시작한 순간 가운데가 부푼 몫 (앞이 닿는 끝의 0.4배까지 가는 동안).
static func burst(at: float) -> float:
	return sin(PI * at / 0.4) if at > 0.0 and at < 0.4 else 0.0


## 가운데에서 r만큼 떨어진 금이 얼마나 부풀었나 (앞이 지나는 자리가 가장 크고, 지나간 자리는 벌어진 채).
static func swell(r: float, at: float) -> float:
	if at < 0.0:
		return 0.0
	var d := (r - at * 1.15) / 0.16
	return exp(-d * d) * 0.85 + (0.25 if d < 0.0 else 0.0) * clampf(-d, 0.0, 1.0)


static func _at(pts: PackedVector2Array, f: float) -> Vector2:
	var i := clampi(int(floor(f)), 0, pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - i)
