class_name PilsalTyphoonView
extends Node2D
## 필살 길막기 그림 (구루시마 태풍, 12-22): 지키는 자리(사슬) → 영웅 쪽으로 흐르는 비바람 붓털 다발 (BossWindView와 같은 WindHairs, 12-25: 곧은 빗줄기 막대 16개가 "파란 칼날"로 읽혀 바꿈).
## 영웅·사슬을 가리지 않게 줄은 둘을 잇는 선에서 옆으로 lane_min~lane_max 비켜 흐른다. 사슬과 같은 z 1, 맨 앞 자식이라 사슬 아래 · 바닥 예고(범위 z 2) 아래.
## (z 0은 명량 갑판 바닥 그림에 가려 안 보였음 — 12-22 클립 점검)
## 박자 (12-22 메인 2차: 녹갈색 가닥은 해초로 읽히고 돌풍·틈 차이가 약함 → 다시):
##   예고 = 몇 다발만 옅게 감김 · 돌풍 = 다발이 늘고 물보라가 바람 쪽으로 확 몰아침 · 틈 = 거의 빔 ('지금 가라').
## 큰 밀기 (12-22): 던지는 동안 바람이 사슬 쪽으로 빨려 모이며 진해짐 (들숨) → 박히는 순간 민 쪽으로 가장 빠르게 몰아침 (날숨).
## PilsalHindranceRun.feed가 끊기면 걷히고 스스로 풀린다.
## 그리기 호출: 다발 전부 1 + 물보라 1. 난수 없음 (줄 자리는 번호로 정함).

const FADE := 0.25
const DROP := 0.12  ## 돌풍 → 틈은 빨리 걷힌다 (틈이 비어 보이게)
const GATHER_IN := 0.5  ## 모이는 바람이 다 진해지는 시간 (갈고리 나는 0.55초 안)

var _h: PilsalHindranceData
var _phase: int = PilsalHindrance.Phase.NONE
var _dir := Vector2.DOWN
var _guard := Vector2.ZERO
var _hero := Vector2.ZERO
var _flow := 0.0  # 흐른 몫 (길의) — 박자가 바뀌거나 영웅이 걸어 길이가 달라져도 자리가 튀지 않게 쌓는다
var _ink := WindHairs.new()
var _since_feed := 0.0
var _a := 0.0
var _g := 0.0  # 돌풍 진하기 (더한 다발·물보라는 돌풍 때만)
var _released := false


static func make(e: Enemy, h: PilsalHindranceData) -> PilsalTyphoonView:
	if h == null or h.look == null or e == null or e.get_parent() == null:
		return null
	var v := PilsalTyphoonView.new()
	v._h = h
	v.z_index = 1
	v.top_level = true
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 같은 z 1인 사슬보다 먼저 그려 사슬 아래
	return v


func feed(phase: int, dir: Vector2, guard: Vector2, hero: Vector2) -> void:
	_phase = phase
	_dir = dir
	_guard = guard
	_hero = hero
	_since_feed = 0.0


func release() -> void:
	_released = true


## 순수 (시험): 박자별 진하기 목표 (h 없으면 기본값).
static func target_alpha(phase: int, h: PilsalHindranceData = null) -> float:
	match phase:
		PilsalHindrance.Phase.GUST, PilsalHindrance.Phase.BLAST:
			return 1.0
		PilsalHindrance.Phase.GATHER:
			return h.gather_alpha if h else 0.8
		PilsalHindrance.Phase.TELL:
			return h.tell_alpha if h else 0.3
		PilsalHindrance.Phase.LULL:
			return h.lull_alpha if h else 0.04
	return 0.0


func _process(delta: float) -> void:
	_since_feed += delta
	var off := _released or _since_feed > 0.2
	var want := 0.0 if off else target_alpha(_phase, _h)
	var gather := _phase == PilsalHindrance.Phase.GATHER
	_a = move_toward(_a, want, delta / ((GATHER_IN if gather else FADE) if want > _a else DROP))
	var gw := 1.0 if not off and (_phase == PilsalHindrance.Phase.GUST or _phase == PilsalHindrance.Phase.BLAST) else 0.0
	_g = move_toward(_g, gw, delta / (0.05 if _phase == PilsalHindrance.Phase.BLAST else 0.1 if gw > _g else DROP))
	if off and _a <= 0.0 and _g <= 0.0:  # 만든 틀에 첫 feed가 아직 없다고 지우지 않는다 (60fps에서 바람이 통째로 안 보이던 것, 12-25)
		queue_free()
		return
	_flow += delta * _h.flow_px / _length() * (1.8 if _phase == PilsalHindrance.Phase.BLAST else 1.0 if gw > 0.0 or gather else 0.35)
	queue_redraw()


## 사슬 뒤에서 영웅 너머까지.
func _length() -> float:
	return maxf((_hero - _guard).dot(_dir) + 480.0, 300.0)


func _draw() -> void:
	if _a <= 0.0:
		return
	var from := _guard - _dir * 160.0
	var length := _length()
	var way := _dir
	var narrow := 1.0
	if _phase == PilsalHindrance.Phase.GATHER:  # 영웅 너머에서 사슬 자리로 거꾸로, 갈수록 좁게 (모임)
		from += _dir * length
		length -= 160.0
		way = -_dir
		narrow = 0.2
	var d := _h.look
	_ink.clear()
	for i in d.streams:
		var strength := _a if i < _h.calm_streams else _a * _g  # 나머지는 돌풍 때만
		if strength > 0.0:
			_stream(i, from, way, length, narrow, strength)
	_ink.flush(self)
	if _g > 0.0 and d.spray:
		_spray(from, way, length)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 순수 (시험): 길의 u, 다발 i의 자리. 사슬 → 영웅 줄에서 옆으로 lane_min~lane_max 비켜 (가운데 비움) 활처럼 휜다 — 휨은 늘 바깥쪽이라 가운데를 안 덮는다.
static func at(h: PilsalHindranceData, from: Vector2, way: Vector2, length: float, u: float, i: int, narrow: float) -> Vector2:
	var side := way.orthogonal() * (1.0 if i % 2 == 0 else -1.0)
	var lane := lerpf(h.lane_min, h.lane_max, fposmod(float(i) * WindHairs.PHI, 1.0))
	var bow := h.look.bend * (0.5 + 0.5 * sin(u * TAU * 1.2 + float(i) * 2.4))
	return from + way * length * u + side * (lane + bow) * lerpf(1.0, narrow, smoothstep(0.0, 1.0, u))


func _stream(i: int, from: Vector2, way: Vector2, length: float, narrow: float, strength: float) -> void:
	var d := _h.look
	var head := WindHairs.head(_flow, i, d.length)
	var mid := PackedVector2Array()
	var fade := PackedFloat32Array()
	for k in WindHairs.POINTS:
		var u := head - d.length * (1.0 - float(k) / float(WindHairs.POINTS - 1))
		mid.append(at(_h, from, way, length, clampf(u, 0.0, 1.0), i, narrow))
		fade.append(strength * WindHairs.ends(u))
	_ink.bundle(d, mid, fade, way.orthogonal(), d.tint_b if i % 3 == 2 else d.tint_a, i)


## 돌풍 때만: 길게 늘어진 물보라 (왼쪽이 머리인 그림)가 같은 휜 길을 탄다.
func _spray(from: Vector2, way: Vector2, length: float) -> void:
	var d := _h.look
	for i in d.sprays:
		var u := fposmod(_flow + float(i) / float(d.sprays), 1.0)
		var p := at(_h, from, way, length, u, i, 1.0)
		var q := at(_h, from, way, length, minf(u + 0.03, 1.0), i, 1.0)
		draw_set_transform(p, (q - p).angle() + PI, Vector2.ONE)
		draw_texture_rect(d.spray, Rect2(-d.spray_size * 0.5, d.spray_size), false, Color(1, 1, 1, _h.spray_alpha * _g * WindHairs.ends(u)))
