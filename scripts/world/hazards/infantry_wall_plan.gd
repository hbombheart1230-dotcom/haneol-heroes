class_name InfantryWallPlan
extends RefCounted
## 신라 보병 벽의 걸음 곡선 (33, 순수 계산 — 시험이 직접 읽는다).


## 머리 진행 0~1: 한 걸음마다 wait_share 몫은 선 채 기다리고 나머지는 가속(ease_pow)해 확 나아간다. 북(도착)은 p = k/steps에서 진행과 같다.
static func stepped(d: InfantryWallSceneData, p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	var s := p * d.steps
	var k := minf(floorf(s), d.steps - 1.0)
	var f := s - k
	var e := 0.0 if f < d.wait_share else pow((f - d.wait_share) / (1.0 - d.wait_share), d.ease_pow)
	return (k + e) / d.steps
