class_name PilsalBambooFall
extends Node2D
## 죽림공 기꺾의 까닭 (사용자 12-23): 비스듬한 획 하나가 대숲을 가로질러 그어지고 (주인공), 벤 자리 위의 길고 가는 대나무 줄기 셋이
## 벤 선을 따라 미끄러져 넘어간다 — 하나만 대장 위에 걸치고 둘은 옆 바닥에. 묵죽처럼 붓 획으로만 그린다 (그림 조각 없음).
## 넘어감은 진짜 넘어지는 막대처럼: 밑을 축으로 서 있던 줄기가 바닥 쪽으로 점점 빨리 눕는다 (화면 = 위로 선 길이 + 바닥으로 누운 길이).
## 적 그림보다 뒤에 붙고(생성기 끝 자식) 영웅보다는 먼저 그려져 영웅을 안 가린다.

const LENGTHS: Array[float] = [390.0, 430.0, 350.0]
const TURNS: Array[float] = [0.0, 1.15, -1.25]  # 대장 쪽에서 벌어진 각 (첫 줄기만 대장 쪽)
const GAP := 0.07  # 줄기마다 닿는 때가 조금씩 다름 (대장 것이 마지막)
const FLAT := 0.62  # 바닥으로 누운 길이의 세로 눌림
const STAY := 1.5
const INK := Color(0.05, 0.07, 0.04)
const GREEN := Color(0.42, 0.52, 0.27)
const PAPER := Color(0.97, 0.94, 0.86)

var boss: WeakRef
var base := Vector2.ZERO  # 벤 자리
var art_px := 248.0
var time := 0.65
var aim := Vector2.RIGHT
var _t := 0.0


static func play(e: Enemy, cut: Vector2, px: float, secs: float) -> void:
	if GameTime.clock.is_valid() or e == null or e.get_parent() == null:
		return
	var n := PilsalBambooFall.new()
	n.boss = weakref(e)
	n.base = cut
	n.art_px = px
	n.time = secs
	var to := e.global_position - cut
	n.aim = sideways(to)
	e.get_parent().add_child(n)
	n.global_position = Vector2.ZERO


## 순수: 대장 쪽 방향. 거의 곧은 위·아래면 넘어가는 것이 안 보이니 옆으로 35도쯤 비낀다.
static func sideways(to: Vector2) -> Vector2:
	var d := to.normalized() if to.length_squared() > 1.0 else Vector2.RIGHT
	if absf(d.x) < 0.5:
		d = Vector2(0.55 * (1.0 if d.x >= 0.0 else -1.0), d.y).normalized()
	return d


## 순수: 넘어간 몫 (0 서 있음 → 1 누움). 처음엔 거의 안 움직이다 끝에 확 (넘어지는 막대).
static func tilt(t: float, secs: float) -> float:
	var k := clampf(t / maxf(secs, 0.01), 0.0, 1.0)
	return k * k * k


## 순수: 줄기 끝 자리 (밑에서). 위로 선 길이가 줄며 바닥 쪽으로 눕는다.
static func tip(dir: Vector2, length: float, k: float) -> Vector2:
	var a := k * PI * 0.5
	return Vector2(0, -length * cos(a)) + Vector2(dir.x, dir.y * FLAT) * length * sin(a)


func _process(delta: float) -> void:
	_t += delta
	if _t >= time + STAY:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := clampf((time + STAY - _t) / 0.4, 0.0, 1.0)
	for i in [1, 2, 0]:  # 대장 위 줄기를 맨 나중에
		var secs := time - (0.0 if i == 0 else GAP * i)
		var k := tilt(_t, secs)
		var dir := aim.rotated(TURNS[i])
		var slip := Vector2(1.0, -0.42) * (18.0 + 34.0 * minf(_t / 0.18, 1.0)) * (0.3 if i == 0 else 1.0)  # 벤 선을 따라 미끄러짐
		var foot := base + Vector2((i - 1) * 30.0, 0.0) + slip * (1.0 if dir.x >= 0.0 else -1.0) * Vector2(1.0, 1.0 if dir.x < 0.0 else -1.0)
		foot = foot.lerp(foot + Vector2(0, art_px * 0.3), k)  # 밑도 바닥으로 떨어진다
		var over := clampf((_t - secs) / 0.14, 0.0, 1.0)
		var end := foot + tip(dir, LENGTHS[i], k) + Vector2(0, -sin(over * PI) * 12.0)
		_stem(foot, end, 17.0 if i == 0 else 14.0, i, fade)
	_slash()


## 비스듬한 한 획: 왼쪽 아래에서 오른쪽 위로 확 그어지고, 잠깐 머물다 가늘어지며 마른다.
func _slash() -> void:
	var on := clampf(_t / 0.07, 0.0, 1.0)
	var off := clampf((_t - 0.24) / 0.22, 0.0, 1.0)
	if off >= 1.0:
		return
	var half := Vector2(art_px * 0.98, -art_px * 0.42)
	var a := base - half
	var b := a.lerp(base + half, on)
	var w := 1.0 - off
	InkPaint.along(self, InkPaint.STROKE, a, b, 58.0 * w, Color(INK, 0.9 * w))
	InkPaint.along(self, InkPaint.STROKE, a, b, 26.0 * w, Color(PAPER, w))


## 대나무 한 줄기 (묵죽): 마디마다 끊어 그은 초록 획 + 먹 밑획 + 마디 먹 점, 끝 쪽에 잎 몇 획.
func _stem(from: Vector2, to: Vector2, w: float, seed_i: int, f: float) -> void:
	var len := from.distance_to(to)
	var dir := (to - from) / maxf(len, 1.0)
	var out := dir.orthogonal()
	InkPaint.along(self, InkPaint.STREAK, from + Vector2(5, 9), to + Vector2(5, 9), w * 1.5, Color(0, 0, 0, 0.28 * f))
	var n := 6
	for i in n:
		var a := from + dir * len * (float(i) / n)
		var b := from + dir * len * (float(i + 1) / n - 0.012)
		var thin := w * (1.0 - 0.5 * float(i) / n)
		draw_set_transform(a, dir.angle(), Vector2.ONE)
		var l := a.distance_to(b)
		draw_texture_rect(InkPaint.BAR_FILL, Rect2(0, -thin * 0.72, l, thin * 1.44), false, Color(INK, f))
		draw_texture_rect(InkPaint.BAR_FILL, Rect2(1.5, -thin * 0.46, l - 3.0, thin * 0.86), false, Color(GREEN.lightened(0.06 * (i % 2)), f))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		InkPaint.along(self, InkPaint.STROKE, b - out * thin * 0.95, b + out * thin * 0.95, 5.0, Color(INK, f))
	for i in 5:  # 잎: 끝 쪽 마디에서 뻗는 짧은 획
		var at := from + dir * len * (0.62 + 0.09 * i)
		var side := 1.0 if (i + seed_i) % 2 == 0 else -1.0
		var leaf := dir.rotated(side * (0.55 + 0.12 * i)) * (54.0 - 5.0 * i)
		InkPaint.along(self, InkPaint.STROKE, at, at + leaf, 15.0, Color(INK, 0.9 * f))
		InkPaint.along(self, InkPaint.STROKE, at + leaf * 0.08, at + leaf * 0.92, 8.0, Color(GREEN, f))
