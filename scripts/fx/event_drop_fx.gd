class_name EventDropFx
extends Node2D
## 떨어지는 바위와 쓰러지는 대나무 (EventDropData, 33): 예고 끝에 진짜 물건이 와서, 치는 틀에 그 자리에 닿는다. 바위는 닿으며 깨져 조각이 튀고,
## 대나무는 줄 위에 눕는다 (밑동이 먼저, 끝이 뒤처져 휜다). 오는 동안은 몸 위, 닿은 뒤는 바닥. 시뮬에는 없음. 그림만.

const OVER := 7
const REST := 0.05  ## 바위가 깨지기 전 (초)
const FADE := 0.35

var ev: BattleEvent
var d: EventDropData
var struck := false
var _after := 0.0
var _live := false
var _ink := StrokeBatch.new()


static func make(e: BattleEvent) -> EventDropFx:
	if e.data.drop == null or GameTime.clock.is_valid():
		return null
	var n := EventDropFx.new()
	n.ev = e
	n.d = e.data.drop
	n.visible = false
	return n


func begin() -> void:
	_live = true
	struck = false
	_after = 0.0
	visible = true
	z_index = OVER


func strike() -> void:
	struck = true
	z_index = 0
	if d.kind == EventDropData.Kind.ROCK and d.bits and Feedback.instance:
		for s in ev.spots:
			FlowBurstFx.play(Feedback.instance.fx, d.bits, s, Vector2.UP, ev.data.radius)


## 떨어진 몫 (순수): 0 = 아직, 1 = 닿음. 갈수록 빠르다.
static func fell(left: float, time: float, power: float) -> float:
	return pow(clampf(1.0 - left / maxf(time, 0.01), 0.0, 1.0), power)


func life() -> float:
	return REST if d.kind == EventDropData.Kind.ROCK else d.stay + FADE


func _process(delta: float) -> void:
	if not _live:
		return
	if struck:
		_after += delta
	if (struck and _after >= life()) or (not struck and not ev.clock.warning()):  # 다 됐거나 치지 않고 접혔다
		_live = false
		visible = false
		return
	queue_redraw()


func _draw() -> void:
	if not _live:
		return
	var left := 0.0 if struck else ev.data.warn_time * (1.0 - ev.clock.warn_ratio())
	if left >= d.fall_time:
		return
	for s in ev.spots:
		if d.kind == EventDropData.Kind.ROCK:
			_rock(s, fell(left, d.fall_time, 1.7))
		else:
			for i in d.stems:
				_stem(s, i, left)
	_ink.flush(self)


func _rock(s: Vector2, k: float) -> void:
	if d.tex == null:
		return
	var w := ev.data.radius * 2.0 * d.wide_k
	var size := Vector2(w, w * d.tex.get_height() / d.tex.get_width())
	var turn := (1.0 - k) * (1.4 if s.x > ev.spots[0].x else -1.4)
	draw_set_transform(s - Vector2(0, d.high * (1.0 - k) + size.y * 0.15), turn, Vector2.ONE)
	draw_texture_rect(d.tex, Rect2(-size * 0.5, size), false, Color(d.tint, minf(k * 6.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 줄기 i의 마디 자리 (순수): 줄(가운데 s, 각 angle, 길이 length)의 한 끝에 뿌리를 두고 선 채로 줄 위로 넘어간다.
static func stem(s: Vector2, angle: float, length: float, half: float, i: int, count: int, left: float, time: float, after: float) -> PackedVector2Array:
	var way := Vector2.from_angle(angle)
	var off := (float(i) - (count - 1) * 0.5) * half * 1.1 / maxf(count - 1, 1)
	var foot := s - way * length * (0.5 - 0.05 * i) + way.orthogonal() * off
	var tall := length * (0.98 - 0.09 * i)
	var out := PackedVector2Array()
	for j in 8:
		var u := j / 7.0
		var a := fell(left + (0.06 * u + 0.02 * i if left > 0.0 else 0.0), time, 2.6) * PI * 0.5  # 끝이 뒤처져 휜다, 칠 때는 모두 눕는다
		var p := foot + (Vector2(0, -cos(a)) + way * sin(a)) * tall * u
		out.append(p - Vector2(0, 11.0 * u * exp(-after * 9.0) * absf(sin(after * 26.0))))  # 닿고 튄다
	return out


func _stem(s: Vector2, i: int, left: float) -> void:
	var pts := stem(s, ev.angle, ev.data.length, ev.data.half_width, i, d.stems, left, d.fall_time, _after)
	var f := clampf((d.stay + FADE - _after) / FADE, 0.0, 1.0) * clampf((d.fall_time - left) / 0.1, 0.0, 1.0)
	PilsalBambooFall.stem(_ink, pts, d.thick, i, f)
