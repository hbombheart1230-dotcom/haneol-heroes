class_name RocketFanPlan
extends RefCounted
## 주화 일제 발사의 계획 (33 → 36, 순수 계산 — 시험이 직접 읽는다): 주화마다 어느 통에서 떠나 어디에 언제 닿나.
## 닿는 때 = 판정 부채가 그 자리에 닿는 때, 떠나는 때 = 거기서 날아가는 시간을 뺀 때. 마지막 묶음은 큰 타에 한꺼번에.

class Shot:
	var from: int  ## 통 번호
	var to: Vector2  ## 닿는 자리 (px, 화면 왼쪽 위 기준)
	var land: float  ## 닿는 때 (u)
	var fly: float  ## 날아가는 시간 (초)
	var big: bool
	var own: float  ## 0~1, 저마다 다른 값
	var pin := Vector2.INF  ## 떠날 때 땅에 박은 화면 왼쪽 위 (INF = 아직)
	var skip := false  ## 영웅 곁이라 안 쏜다


## 화면을 고르게 덮는 주화들 (황금비 줄) + 마지막 묶음.
static func shots(d: RocketFanSceneData, sweep: SetPieceSweepData, size: Vector2) -> Array[Shot]:
	var out: Array[Shot] = []
	for i in d.rockets + d.finale:
		var s := Shot.new()
		var at := Vector2(fposmod(i * 0.754878 + 0.37, 1.0), fposmod(i * 0.569840 + 0.21, 1.0))
		s.to = (d.land_from + (d.land_to - d.land_from) * at) * size
		s.own = fposmod(i * 0.618034, 1.0)
		s.big = i % 4 == 0
		var last := i >= d.rockets
		s.land = lerpf(d.finale_land.x, d.finale_land.y, s.own) if last else sweep.land_u(s.to, size)
		s.from = i % d.cases.size() if last else nearest(d, s.to, size)
		s.fly = fly_time(d, s.from, s.to, size)
		out.append(s)
	return out


static func nearest(d: RocketFanSceneData, to: Vector2, size: Vector2) -> int:
	var best := 0
	for c in d.cases.size():
		if absf(d.cases[c].x * size.x - to.x) < absf(d.cases[best].x * size.x - to.x):
			best = c
	return best


static func mouth(d: RocketFanSceneData, c: int, size: Vector2) -> Vector2:
	return d.cases[c] * size + d.mouth


static func fly_time(d: RocketFanSceneData, c: int, to: Vector2, size: Vector2) -> float:
	return clampf(mouth(d, c, size).distance_to(to) / (d.speed * size.x), 0.2, 0.6)


## 길 위의 자리 (f = 간 몫 0~1): 통에서 곧게 솟았다 과녁으로 휜다. 가운데에서 조금 비틀거린다.
static func pos(d: RocketFanSceneData, s: Shot, f: float, size: Vector2) -> Vector2:
	var a := mouth(d, s.from, size)
	var up := Vector2(lerpf(a.x, s.to.x, 0.22) + 20.0, minf(lerpf(a.y, s.to.y, 0.72), a.y - 190.0))
	var p := a.lerp(up, f).lerp(up.lerp(s.to, f), f)
	var side := (s.to - a).orthogonal().normalized()
	return p + side * d.wobble * sin(f * (8.0 + 5.0 * s.own) + s.own * TAU) * 4.0 * f * (1.0 - f)
