class_name LassoPathArt
extends Node2D
## 갈로한 올가미의 달릴 길 (12-23 메인 "1초 안에 빙 돌면 묶인다"): 대장 둘레 땅에 달리는 쪽으로 뾰족한 긴 흙 붓 획 셋(겹마다 하나) + 말발굽 자국.
## 길은 영웅 발밑에서 시작해 바깥으로 나가 둘레로 이어진다 (12-24 사용자 "바깥으로 돌면 되는건가?").
## 고리 하나가 아니라 방향이 읽히는 자국. 옅은 흙빛 → 지나간 곳은 짙은 먹흙. 밝은 기운이 달릴 쪽으로 훑고 간다. 붓 획 한 묶음 (그리기 한 번).

const STROKES := 3  ## 감기는 겹 수와 같다
const WIDE := 46.0
const HAIRS: Array[Vector3] = [Vector3(-0.37, 0.26, 0.16), Vector3(-0.12, 0.34, 0.0), Vector3(0.15, 0.32, 0.07), Vector3(0.39, 0.22, 0.24)]
const PRINT_GAP := 40.0  ## 발자국 사이 (px)
const EVERY := 3  ## 이 틀마다 한 번만 다시 그림
const PALE := Color(1.0, 0.90, 0.68)
const DEEP := Color(0.13, 0.075, 0.04)
const DRAW_ON := 0.35
const QUIET := 0.55  ## 길 전체 진하기 (12-24: 발굽 자국·빛살이 줄보다 눈에 띄지 않게)

var radius := 235.0
var sweep := deg_to_rad(240.0)
var from := 0.0  # 시작 각
var side := 1.0  # 도는 쪽
var hero := Vector2.ZERO  # 영웅 자리 (대장 기준)
var inside := false  # 아직 감기지 않는 안쪽
var share := 0.0
var fade := 1.0
var _t := 0.0
var _n := 0
var _lead := 1.0  # 이끄는 획의 진하기

const LEAD_TURN := 0.62  ## 이끄는 획이 둘레에 닿기까지 도는 각 (라디안)
var _brush := BrushRibbons.new()


func _init() -> void:
	self_modulate.a = QUIET



func _process(delta: float) -> void:
	_t += delta
	_n += 1
	_lead = move_toward(_lead, 1.0 if inside else 0.0, delta / 0.2)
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


## 순수: 이끄는 획의 u(0~1) 자리 — 영웅 발밑 → 바깥으로 나가며 도는 쪽으로 휘어 둘레에 닿는다.
static func lead_spot(from_at: Vector2, r: float, way: float, u: float) -> Vector2:
	return Vector2.from_angle(from_at.angle() + way * LEAD_TURN * pow(u, 1.4)) * lerpf(from_at.length(), r, 1.0 - pow(1.0 - u, 1.8))


func _draw() -> void:
	_brush.clear()
	var shown := 1.0 - pow(1.0 - clampf(_t / DRAW_ON, 0.0, 1.0), 2.0)
	for k in STROKES:
		_stroke((k + 0.03) / STROKES, (k + 0.95) / STROKES, shown)
	if _lead > 0.0 and hero.length() < radius:
		_lead_stroke()
	var prints := floori(sweep * radius / PRINT_GAP)
	for i in prints:
		_print((i + 0.5) / prints, 1.0 if i % 2 == 0 else -1.0, shown)
	_brush.flush(self)


func _shade(u: float, soft: float, hard: float) -> Color:
	if u <= share:
		return Color(DEEP, hard * fade)
	var bright := 1.0 if share <= 0.02 else clampf(maxf(glow(u, _t, share), 0.35), 0.0, 1.0)  # 돌기 시작할 때까지 온 길이 또렷
	return Color(PALE, soft * (0.55 + 0.45 * bright) * fade * _clear(u))


## 이끄는 획이 덮는 앞머리는 둘레 길을 비운다 (한 줄로 이어져 보이게).
func _clear(u: float) -> float:
	return 1.0 - _lead * (1.0 - smoothstep(0.55, 1.0, (u - share) * sweep / LEAD_TURN)) if u > share else 1.0


## 발밑 → 둘레: 굵은 획 하나와 앞을 가리키는 쐐기 둘이 바깥으로 흐른다.
func _lead_stroke() -> void:
	var a := _lead * fade
	var col := PALE.lerp(Color.WHITE, 0.35 + 0.35 * sin(_t * 7.0))
	for pass_i in 2:
		var at := PackedVector2Array()
		var wide := PackedFloat32Array()
		var c := PackedColorArray()
		for i in 16:
			var u := i / 15.0
			at.append(lead_spot(hero, radius, side, u))
			var w := WIDE * 1.15 * (0.3 + 0.7 * smoothstep(0.0, 0.7, u)) * (1.0 - 0.55 * smoothstep(0.8, 1.0, u))
			wide.append(w + (8.0 if pass_i == 0 else 0.0))
			c.append(Color(DEEP, 0.55 * a * smoothstep(0.0, 0.15, u)) if pass_i == 0 else Color(col, 0.92 * a * smoothstep(0.0, 0.15, u)))
		_brush.ribbon(at, wide, c)
	for k in 2:
		var u := fposmod(_t * 1.3 + k * 0.5, 1.0)
		var tip := lead_spot(hero, radius, side, minf(u + 0.10, 1.0))
		var dir := (tip - lead_spot(hero, radius, side, u)).normalized()
		var f := a * sin(PI * u)
		for w: float in [-1.0, 1.0]:
			_brush.ribbon(PackedVector2Array([tip - dir.rotated(w * 0.75) * 46.0, tip]), PackedFloat32Array([12.0, 19.0]), PackedColorArray([Color(DEEP, 0.0), Color(DEEP, 0.95 * f)]))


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
				col.append(Color(DEEP, (0.55 if u <= share else 0.34) * fade * smoothstep(0.0, 0.3, w) * _clear(u)))
			else:
				col.append(_shade(u, 0.9, 0.75))
		_brush.ribbon(at, wide, col, a * 900.0 + h * 130.0)


## 말발굽 자국: 달리는 쪽이 둥글고 뒤가 트인 편자 꼴.
func _print(u: float, foot: float, shown: float) -> void:
	if u > shown:
		return
	var at := spot(u, radius + foot * 30.0)
	var way := (spot(u + 0.01, radius) - spot(u, radius)).angle()
	var c := Color(DEEP, (0.95 if u <= share else 0.62 + 0.33 * glow(u, _t, share)) * fade * _clear(u))
	var shoe := PackedVector2Array()
	for i in 6:
		shoe.append(at + (Vector2.from_angle(lerpf(-2.35, 2.35, i / 5.0)) * Vector2(15.0, 11.0)).rotated(way))
	_brush.ribbon(shoe, PackedFloat32Array([4.0, 6.5, 8.0, 8.0, 6.5, 4.0]), PackedColorArray([c, c, c, c, c, c]), u * 700.0)
