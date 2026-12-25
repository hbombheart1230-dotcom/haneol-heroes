class_name SmokeWisp
extends RefCounted
## 졸병이 쓰러진 자리의 붓 연기 한 가닥 (30, 옛 파란 솜뭉치 다섯 대신 둘): 바닥에서 붓끝이 굽이쳐 피어오르고, 꼬리부터 끊겨 흩어진다.
## 그림도 새 노드도 없이 KillFx의 도형 묶음(InkBatch)에 띠로 넣는다 — 그리기 횟수는 그대로.
## 마디마다 네 점: 옅은 재 → 짙은 먹 심 → 사라짐 (밝은 바닥에선 먹이, 어두운 바닥에선 재가 보인다).

const N := 13  ## 마디 수
const STEPS := 24
const AGES := 64  ## 나이를 이만큼으로 나눠 만들어 둔다 (한 칸 = 한 틀 남짓)
const UNITS_MAX := 1024
## 두 가닥의 굽이 (둘이 서로 꼬이지 않는 짝) · 바닥에서 옆으로 · 높이 몫 · 굵기 ÷ 높이. 셋째부터(정예)는 다시 처음부터.
const PAIR := [[1.8, -7.0, 1.0, 0.12], [0.4, 8.0, 0.68, 0.138]]
const ASH := Color(0.77, 0.79, 0.81)

static var _ways: Dictionary = {}
static var _units: Dictionary = {}
static var _ladders: Dictionary = {}
static var _tint := Color.TRANSPARENT


## 굽이 bend의 길 (높이 1, 순수): 위로 갈수록 크게 굽이치다 끝에서 말린다.
static func way(bend: float) -> PackedVector2Array:
	var got: Variant = _ways.get(bend)
	if got != null:
		return got
	var out := PackedVector2Array([Vector2.ZERO])
	for i in STEPS:
		var u := (i + 0.5) / STEPS
		var turn := (0.35 + 0.55 * u) * sin(u * 7.5 + bend * 2.1) + 2.3 * pow(maxf((u - 0.7) / 0.3, 0.0), 1.5)
		out.append(out[i] + Vector2(sin(turn), -cos(turn)) / STEPS)
	_ways[bend] = out
	return out


## 길 u(0 바닥 ~ 1 끝), 산 몫 k일 때의 자리 (순수). 늙으면 벌어지며 떠오른다.
static func at(path: PackedVector2Array, u: float, k: float, height: float, side: float) -> Vector2:
	var x := clampf(u, 0.0, 1.0) * STEPS
	var i := mini(int(x), STEPS - 1)
	var p := path[i].lerp(path[i + 1], x - i)
	return Vector2(p.x * side * (0.9 + 0.5 * k), p.y * (0.85 + 0.3 * k)) * height


## 지금 보이는 길 (순수): x = 꼬리, y = 붓끝.
static func span(k: float) -> Vector2:
	var up := 1.0 - (1.0 - clampf(k / 0.45, 0.0, 1.0)) ** 2.0
	return Vector2(smoothstep(0.35, 1.0, k) * 0.9, 0.25 + 0.75 * up)


## 그 마디의 반 굵기 (px, 순수): 두 끝은 뾰족. 늙으면 풀어져 넓어진다.
static func half(v: float, k: float, width: float) -> float:
	return width * 0.5 * pow(maxf(sin(PI * pow(v, 0.75)), 0.0), 0.7) * (0.8 + 0.8 * k)


## 높이 1짜리 한 가닥의 [점, 색] — 굽이·나이 칸마다 한 번만 만들어 두고, 그릴 때는 옮겨 붙이기만 한다 (한꺼번에 서른이 쓰러져도 마디 셈이 없게).
static func unit(step: int, aspect: float, bend: float, color: Color) -> Array:
	if color != _tint:  # 색은 느낌 자료 하나라 늘 같다
		_tint = color
		_units.clear()
	var key := step + 100 * (roundi(aspect * 1000.0) + 1000 * roundi(bend * 100.0))
	var got: Variant = _units.get(key)
	if got != null:
		return got
	var k := float(step) / AGES
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var s := span(k)
	if s.y - s.x >= 0.03:
		var path := way(bend)
		var a := color.a * (1.0 - smoothstep(0.5, 1.0, k))
		for i in N:
			var v := float(i) / (N - 1)
			var u := lerpf(s.x, s.y, v)
			var p := at(path, u, k, 1.0, 1.0)
			var o := (at(path, u + 0.03, k, 1.0, 1.0) - at(path, u - 0.03, k, 1.0, 1.0)).normalized().orthogonal() * half(v, k, aspect)
			pts.append_array([p - o, p - o * 0.45, p + o * 0.15, p + o])
			cols.append_array([Color(ASH, 0.0), Color(ASH, a * 0.55), Color(color, a * (0.7 + 0.3 * sin(u * 15.0 + bend * 9.0))), Color(color, 0.0)])  # 붓결처럼 짙고 옅게
	if _units.size() >= UNITS_MAX:
		_units.clear()
	_units[key] = [pts, cols]
	return _units[key]


## 첫 점 번호 → 한 가닥의 세모 차례 (늘 같은 값이라 한 번만).
static func _ladder(base: int) -> PackedInt32Array:
	var got: Variant = _ladders.get(base)
	if got == null:
		var out := PackedInt32Array()
		for i in N - 1:
			for j in 3:
				var q := base + i * 4 + j
				out.append_array([q, q + 1, q + 5, q, q + 5, q + 4])
		got = out
		if _ladders.size() < UNITS_MAX:
			_ladders[base] = out
	return got


## aspect = 굵기 ÷ 높이, side = ±1 (좌우 뒤집기).
static func add(into: InkBatch, foot: Vector2, k: float, height: float, aspect: float, bend: float, side: float, color: Color) -> void:
	var m := unit(roundi(clampf(k, 0.0, 1.0) * AGES), aspect, bend, color)
	var pts: PackedVector2Array = m[0]
	if pts.is_empty():
		return
	var base := into.points.size()
	into.points.append_array(Transform2D(Vector2(height * side, 0.0), Vector2(0.0, height), foot) * pts)
	into.colors.append_array(m[1])
	into.indices.append_array(_ladder(base))
