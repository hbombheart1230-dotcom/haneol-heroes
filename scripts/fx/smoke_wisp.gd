class_name SmokeWisp
extends RefCounted
## 졸병이 쓰러진 자리의 붓 연기 한 가닥 (30, 옛 파란 솜뭉치 다섯 대신 둘): 바닥에서 붓끝이 구불거리며 피어오르고, 꼬리부터 끊겨 흩어진다.
## 그림도 새 노드도 없이 KillFx의 도형 묶음(InkBatch)에 띠로 넣는다 — 그리기 횟수는 그대로. 마디마다 세 점 (옅은 가 · 짙은 심 · 옅은 가).

const N := 9  ## 마디 수


## 길 u(0 바닥 ~ 1 끝)에서 k(산 몫 0~1)일 때의 자리 (바닥에서, 순수). 위로 갈수록 크게 휘고, 늙을수록 더 벌어지며 떠오른다.
static func at(u: float, k: float, height: float, seed: float) -> Vector2:
	var side := 1.0 if fmod(seed, 2.0) < 1.0 else -1.0
	var sway := sin(u * 4.6 + seed - k * 2.2) * (0.05 + 0.17 * u) + side * u * u * 0.22
	return Vector2(sway * (0.8 + 0.5 * k), -u * (0.82 + 0.3 * k)) * height


## 지금 보이는 길 (순수): x = 꼬리, y = 붓끝.
static func span(k: float) -> Vector2:
	var up := 1.0 - (1.0 - clampf(k / 0.42, 0.0, 1.0)) ** 2.0
	return Vector2(smoothstep(0.3, 1.0, k) * 0.86, lerpf(0.3, 1.0, up))


## 그 마디의 반 굵기 (px, 순수): 끝은 뾰족, 가운데 조금 아래가 굵다. 늙으면 풀어져 넓어진다.
static func half(v: float, k: float, width: float) -> float:
	return width * 0.5 * pow(maxf(sin(PI * pow(v, 0.8)), 0.0), 0.7) * (0.8 + 0.7 * k)


static func add(into: InkBatch, foot: Vector2, k: float, height: float, width: float, seed: float, color: Color) -> void:
	var s := span(k)
	if s.y - s.x < 0.03:
		return
	var a := color.a * (1.0 - smoothstep(0.45, 1.0, k))
	var edge := Color(color, 0.0)
	var base := into.points.size()
	for i in N:
		var v := float(i) / (N - 1)
		var u := lerpf(s.x, s.y, v)
		var p := foot + at(u, k, height, seed)
		var way := (at(u + 0.03, k, height, seed) - at(u - 0.03, k, height, seed)).normalized().orthogonal()
		var w := half(v, k, width)
		var core := Color(color, a * (0.72 + 0.28 * sin(u * 17.0 + seed * 3.0)))  # 붓결처럼 짙고 옅게
		into.points.append(p + way * w)
		into.points.append(p + way * w * -0.25)  # 심은 한쪽으로 치우침 (붓을 눕힌 획)
		into.points.append(p - way * w)
		into.colors.append(edge)
		into.colors.append(core)
		into.colors.append(Color(core, core.a * 0.55))
		if i > 0:
			var q := base + (i - 1) * 3
			into.indices.append_array(PackedInt32Array([q, q + 1, q + 4, q, q + 4, q + 3, q + 1, q + 2, q + 5, q + 1, q + 5, q + 4]))
