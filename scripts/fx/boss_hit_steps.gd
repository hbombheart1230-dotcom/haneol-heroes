class_name BossHitSteps
extends RefCounted
## 돌진 길을 따라 발굽이 디디는 자리 (30, BossHitFx.run). 순수 셈만.


static func rows(wide: float) -> int:
	return clampi(roundi(wide / 110.0), 1, 3)


static func step_radius(data: BossHitData, wide: float) -> float:
	return minf(data.step_r, wide / rows(wide) * 0.55)


## 순수: 디디는 자리와 늦음 [x, y, 초]. 한 번의 튐까지 길고 짧은 두 쪽 모두 띠 안에 든다 (반지름만큼 안으로).
static func steps(data: BossHitData, a: Vector2, b: Vector2, wide: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var long := a.distance_to(b)
	var lanes := rows(wide)
	var r := step_radius(data, wide)
	var n := clampi(roundi(long / maxf(data.step_px, 1.0)), 2, 8 if lanes == 1 else 4)
	var side := (b - a).normalized().orthogonal()
	for l in lanes:
		for i in n:
			var u := lerpf(minf(r / maxf(long, 1.0), 0.4), 1.0 - minf(r / maxf(long, 1.0), 0.4), (i + (0.5 if l % 2 == 1 else 0.0)) / (n - 0.5))
			var off := (wide / lanes) * (l - (lanes - 1) * 0.5) + (maxf(wide * 0.5 - r, 0.0) * 0.5 * (1.0 if i % 2 == 0 else -1.0) if lanes == 1 else 0.0)
			out.append(Vector3(a.lerp(b, u).x + side.x * off, a.lerp(b, u).y + side.y * off, data.run_time * u))
	return out
