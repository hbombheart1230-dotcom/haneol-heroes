class_name PilsalTyphoonView
extends Node2D
## 필살 길막기 그림 (구루시마 태풍, 12-22): 지키는 자리(사슬) → 영웅 쪽으로 흐르는 비바람 붓 줄 (원소 본 typhoon_rain 재사용).
## 영웅·사슬을 가리지 않게 줄은 둘을 잇는 선에서 옆으로 lane_min~lane_max 비켜 흐른다. 사슬과 같은 z 1, 맨 앞 자식이라 사슬 아래 · 바닥 예고(범위 z 2) 아래.
## (z 0은 명량 갑판 바닥 그림에 가려 안 보였음 — 12-22 클립 점검)
## 박자 (12-22 메인 2차: 녹갈색 가닥은 해초로 읽히고 돌풍·틈 차이가 약함 → 다시):
##   예고 = 먹 바람 획만 옅게 감김 · 돌풍 = 짙은 청회 먹 획 + 굵은 빗줄기 + 흰 물보라가 바람 쪽으로 확 몰아침 · 틈 = 거의 빔 ('지금 가라').
## 큰 밀기 (12-22): 던지는 동안 바람이 사슬 쪽으로 빨려 모이며 진해짐 (들숨) → 박히는 순간 민 쪽으로 가장 빠르게 몰아침 (날숨).
## PilsalHindranceRun.feed가 끊기면 걷히고 스스로 풀린다.
## 그림 셋을 그림마다 몰아 그림 (그림당 그리기 호출 1, 모두 3). 난수 없음 (줄 자리는 번호로 정함).

const FADE := 0.25
const DROP := 0.12  ## 돌풍 → 틈은 빨리 걷힌다 (틈이 비어 보이게)
const PHI := 0.618034
const GATHER_IN := 0.5  ## 모이는 바람이 다 진해지는 시간 (갈고리 나는 0.55초 안)

var _h: PilsalHindranceData
var _phase: int = PilsalHindrance.Phase.NONE
var _dir := Vector2.DOWN
var _guard := Vector2.ZERO
var _hero := Vector2.ZERO
var _age := 0.0
var _since_feed := 0.0
var _a := 0.0
var _g := 0.0  # 돌풍 진하기 (비·물보라는 돌풍 때만)
var _released := false


static func make(e: Enemy, h: PilsalHindranceData) -> PilsalTyphoonView:
	if h == null or h.streak == null or e == null or e.get_parent() == null:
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
	_age += delta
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
	queue_redraw()


func _draw() -> void:
	if _h == null or _h.streak == null or _a <= 0.0:
		return
	var from := _guard - _dir * 160.0
	var length := maxf((_hero - from).dot(_dir) + 320.0, 300.0)  # 영웅 너머까지 흘러간다
	if _phase == PilsalHindrance.Phase.GATHER:  # 영웅 너머에서 사슬 자리로 거꾸로, 갈수록 좁게 (모임)
		_dir = -_dir
		_layer(_h.streak, _h.streaks, _h.streak_size, _h.tint, _h.streak_alpha * _a, _h.flow_px * (0.6 + _a), _h.lane_max, from - _dir * length, length - 160.0, 0.0, 0.2)
		_dir = -_dir
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var k := 1.8 if _phase == PilsalHindrance.Phase.BLAST else 1.0 if _phase == PilsalHindrance.Phase.GUST else 0.3
	_layer(_h.streak, _h.streaks, _h.streak_size, _h.tint, _h.streak_alpha * _a, _h.flow_px * k, _h.lane_max, from, length, 0.0)
	if _g > 0.0:
		_layer(_h.rain, _h.rains, _h.rain_size, _h.rain_tint, _h.rain_alpha * _g, _h.rain_flow, _h.rain_lane_max, from, length, 0.37)
		_layer(_h.spray, _h.sprays, _h.spray_size, Color.WHITE, _h.spray_alpha * _g, _h.spray_flow, _h.lane_max, from, length, 0.71)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 그림 하나를 n번: 사슬 → 영웅 줄에서 옆으로 lane_min~lane_max 비켜 흐름 (가운데 비움). ofs로 층마다 줄 자리를 엇갈림.
func _layer(tex: Texture2D, n: int, size: Vector2, tint: Color, alpha: float, speed: float, lane_max: float, from: Vector2, length: float, ofs: float, narrow: float = 1.0) -> void:
	if tex == null or n <= 0 or alpha <= 0.0:
		return
	var side := _dir.orthogonal()
	var c := tint
	for i in n:
		var u := fposmod(float(i) * PHI + ofs, 1.0)
		var lane := lerpf(_h.lane_min, lane_max, u) * (1.0 if i % 2 == 0 else -1.0)
		var along := fposmod(_age * speed * (0.85 + 0.3 * u) + float(i) * length / float(n), length)
		var fade_in := clampf(along / 120.0, 0.0, 1.0) * clampf((length - along) / 120.0, 0.0, 1.0)
		c.a = alpha * fade_in
		lane *= lerpf(1.0, narrow, along / length)
		draw_set_transform(from + _dir * along + side * lane, _dir.angle(), Vector2.ONE)
		draw_texture_rect(tex, Rect2(-size * 0.5, size), false, c)
