class_name LassoPathArt
extends Node2D
## 갈로한 올가미의 달릴 길 (12-23 메인 "1초 안에 빙 돌면 묶인다"): 대장 둘레 땅에 달리는 쪽으로 뾰족한 긴 흙 붓 획 셋(겹마다 하나) + 말발굽 자국.
## 고리 하나가 아니라 방향이 읽히는 자국. 옅은 흙빛 → 지나간 곳은 짙은 먹흙. 밝은 기운이 달릴 쪽으로 훑고 간다. 붓 획 한 묶음 (그리기 한 번).

const STROKES := 3  ## 감기는 겹 수와 같다
const WIDE := 46.0
const HAIRS: Array[Vector3] = [Vector3(-0.37, 0.26, 0.16), Vector3(-0.12, 0.34, 0.0), Vector3(0.15, 0.32, 0.07), Vector3(0.39, 0.22, 0.24)]
const PRINT_GAP := 44.0  ## 발자국 사이 (px)
const EVERY := 3  ## 이 틀마다 한 번만 다시 그림
const PALE := Color(1.0, 0.90, 0.68)
const DEEP := Color(0.13, 0.075, 0.04)
const DRAW_ON := 0.35

var radius := 235.0
var sweep := deg_to_rad(240.0)
var from := 0.0  # 시작 각
var side := 1.0  # 도는 쪽
var share := 0.0
var fade := 1.0
var _t := 0.0
var _n := 0
var _brush := BrushRibbons.new()


func _process(delta: float) -> void:
	_t += delta
	_n += 1
	if _n % EVERY == 0:
		queue_redraw()


## 반대로 돌기 시작했다: 그쪽으로 다시 그어진다.
func turn_to(way: float) -> void:
	if way != side:
		side = way
		_t = 0.0


## 길의 u(0~1) 자리.
func spot(u: float, r: float) -> Vector2:
	return Vector2.from_angle(from + side * sweep * u) * r


## 순수: u 자리의 밝기 — 훑고 가는 기운 + 발 앞.
static func glow(u: float, t: float, share_now: float) -> float:
	var run := share_now + fposmod(t * 0.85, 1.25) * (1.0 - share_now)
	return clampf(maxf(1.0 - absf(u - run) / 0.13, 1.0 - absf(u - share_now - 0.08) / 0.16), 0.0, 1.0)


func _draw() -> void:
	_brush.clear()
	var shown := 1.0 - pow(1.0 - clampf(_t / DRAW_ON, 0.0, 1.0), 2.0)
	for k in STROKES:
		_stroke((k + 0.03) / STROKES, (k + 0.95) / STROKES, shown)
	var prints := floori(sweep * radius / PRINT_GAP)
	for i in prints:
		_print((i + 0.5) / prints, 1.0 if i % 2 == 0 else -1.0, shown)
	_brush.flush(self)


func _shade(u: float, soft: float, hard: float) -> Color:
	if u <= share:
		return Color(DEEP, hard * fade)
	return Color(PALE, soft * (0.55 + 0.45 * clampf(maxf(glow(u, _t, share), 1.0 - (_t - 0.9) / 0.6), 0.0, 1.0)) * fade)  # 처음 1초는 온 길이 또렷


## 한 겹(1/3) = 긴 붓 획 하나: 갈라진 털 네 가닥이 꼬리에서 모여 부풀고, 앞은 달리는 쪽으로 뾰족하게 맺힌다. 먹흙 밑획 위에 흙빛.
func _stroke(a: float, b: float, shown: float) -> void:
	for h in HAIRS.size() + 1:
		var under := h == 0
		var hair := Vector3(0.0, 1.0, 0.0) if under else HAIRS[h - 1]  # 가로 자리 · 굵기 몫 · 늦게 시작하는 몫
		var at := PackedVector2Array()
		var wide := PackedFloat32Array()
		var col := PackedColorArray()
		for i in 18:
			var w := lerpf(hair.z, 1.0, i / 17.0)
			var u := lerpf(a, b, w)
			if u > shown:
				break
			var thick := WIDE * (0.10 + 0.90 * smoothstep(0.0, 0.80, w)) * (1.0 - clampf((w - 0.80) / 0.20, 0.0, 1.0))
			at.append(spot(u, radius + hair.x * thick + 4.0 * sin(u * 23.0)))
			wide.append(maxf(thick * hair.y, 0.6) + (7.0 if under else 0.0))
			if under:
				col.append(Color(DEEP, (0.55 if u <= share else 0.34) * fade * smoothstep(0.0, 0.3, w)))
			else:
				col.append(_shade(u, 0.9, 0.75))
		_brush.ribbon(at, wide, col, a * 900.0 + h * 130.0)


## 말발굽 자국: 달리는 쪽이 둥글고 뒤가 트인 편자 꼴.
func _print(u: float, foot: float, shown: float) -> void:
	if u > shown:
		return
	var at := spot(u, radius + foot * 30.0)
	var way := (spot(u + 0.01, radius) - spot(u, radius)).angle()
	var c := Color(DEEP, (0.95 if u <= share else 0.62 + 0.33 * glow(u, _t, share)) * fade)
	var shoe := PackedVector2Array()
	for i in 6:
		shoe.append(at + (Vector2.from_angle(lerpf(-2.35, 2.35, i / 5.0)) * Vector2(15.0, 11.0)).rotated(way))
	_brush.ribbon(shoe, PackedFloat32Array([4.0, 6.5, 8.0, 8.0, 6.5, 4.0]), PackedColorArray([c, c, c, c, c, c]), u * 700.0)
