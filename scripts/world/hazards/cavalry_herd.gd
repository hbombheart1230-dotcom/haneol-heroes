class_name CavalryHerd
extends Node2D
## 아군 기병 무리를 그린다 (CavalryHerdData, 33): tick(t)에 맞춰 줄(쐐기)이 왼쪽 → 오른쪽으로 화면을 가로지른다.
## 말은 구운 시트 한 줄에서 제 칸을 찍는다 (한 노드·한 텍스처라 그리기가 묶인다). 판정·피해는 모른다 — 자리(front_x)만 내준다.

var d: CavalryHerdData
## 줄이 지나는 높이 가운데(월드 y)와 앞머리 x가 처음(왼쪽 밖)·끝(오른쪽 밖)에 있는 자리.
var lane_y := 0.0
var x_from := 0.0
var x_to := 0.0
var run_time := 3.0
var _t := -1.0
var _horses: Array = []


func setup(data: CavalryHerdData, y: float, from_x: float, to_x: float, seconds: float) -> void:
	d = data
	lane_y = y
	x_from = from_x
	x_to = to_x
	run_time = maxf(seconds, 0.1)
	_horses = make(d)
	z_index = 4
	z_as_relative = false


## 말 목록: {slot, size, speed, phase, bob, bobf, drift, dp}. 같은 자료·씨앗이면 늘 같다 (시험).
static func make(data: CavalryHerdData) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = data.seed_value
	var out: Array = []
	var r := 0
	for row in data.rows:
		for j in row:
			var y := (j - (row - 1) * 0.5) * data.lane_gap + rng.randf_range(-data.jitter.y, data.jitter.y)
			var x := -r * data.row_gap - absf(y) * 0.3 + rng.randf_range(-data.jitter.x, data.jitter.x)
			out.append({"slot": Vector2(x, y), "size": rng.randf_range(data.size_range.x, data.size_range.y),
				"speed": data.gait * (1.0 + rng.randf_range(-data.gait_spread, data.gait_spread)), "phase": rng.randf(),
				"bob": rng.randf() * TAU, "bobf": rng.randf_range(0.9, 1.2), "drift": rng.randf() * TAU})
		r += 1
	return out


## 땅 빠르기 (px/초)로 이 거리(px)를 가는 시간(초): 발이 미끄러지지 않는 값.
static func time_for(data: CavalryHerdData, distance: float) -> float:
	return distance / (data.run_px * data.gait * data.body_scale)


## 앞머리 x (월드): 지금 t초 (0 = 처음).
func front_x(t: float) -> float:
	return lerpf(x_from, x_to, clampf(t / run_time, 0.0, 1.0))


## 말 i가 지금 찍을 칸 번호.
static func frame_of(data: CavalryHerdData, h: Dictionary, t: float) -> int:
	var cyc := fposmod(t * float(h["speed"]) / data.cycle + float(h["phase"]), 1.0)
	return mini(int(cyc * data.frames), data.frames - 1)


## 말 i의 발밑 자리 (월드).
func foot_of(h: Dictionary, t: float) -> Vector2:
	var s: Vector2 = h["slot"]
	var wob := d.drift * sin(t * 1.3 + float(h["drift"]))
	return Vector2(front_x(t) + s.x + wob, lane_y + s.y)


func tick(t: float) -> void:
	_t = t
	queue_redraw()


func _draw() -> void:
	if d == null or d.sheet == null or _t < 0.0:
		return
	var order := range(_horses.size())
	order.sort_custom(func(a: int, b: int) -> bool: return (_horses[a]["slot"] as Vector2).y < (_horses[b]["slot"] as Vector2).y)  # 위쪽 말부터 (아래가 앞에 겹침)
	var half := float(d.frame_px) * 0.5
	for i in order:
		var h: Dictionary = _horses[i]
		var foot := foot_of(h, _t)
		var k := float(h["size"]) * d.body_scale
		var bounce := -d.hop * absf(sin(_t * TAU / d.cycle * float(h["speed"]) * float(h["bobf"]) + float(h["bob"])))
		if d.shadow_tex:
			var sz := d.shadow_size * float(h["size"])
			draw_texture_rect(d.shadow_tex, Rect2(foot - sz * 0.5 + Vector2(0, 8), sz), false, d.shadow_color)
		var src := Rect2(frame_of(d, h, _t) * d.frame_px, 0, d.frame_px, d.frame_px)
		draw_texture_rect_region(d.sheet, Rect2(foot + Vector2(-half * k, -half * k * 1.25 + bounce), Vector2(d.frame_px, d.frame_px) * k), src)
