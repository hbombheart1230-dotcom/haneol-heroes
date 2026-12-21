class_name PilsalTyphoonView
extends Node2D
## 필살 길막기 그림 (구루시마 태풍, 12-22): 지키는 자리(사슬) → 영웅 쪽으로 흐르는 비바람 붓 줄 (원소 본 typhoon_rain 재사용).
## 영웅·사슬을 가리지 않게 줄은 둘을 잇는 선에서 옆으로 lane_min~lane_max 비켜 흐른다. 사슬과 같은 z 1, 맨 앞 자식이라 사슬 아래 · 바닥 예고(범위 z 2) 아래.
## (z 0은 명량 갑판 바닥 그림에 가려 안 보였음 — 12-22 클립 점검)
## 박자: 예고 = 옅게 감김 · 돌풍 = 진하게 빨리 · 틈 = 흩어짐. PilsalHindranceRun.feed가 끊기면 fade초에 걷히고 스스로 풀린다.
## 붓 그림 하나를 여러 번 (같은 그림·같은 재질 → 그리기 호출 1). 난수 없음 (줄 자리는 번호로 정함).

const FADE := 0.25

var _h: PilsalHindranceData
var _phase: int = PilsalHindrance.Phase.NONE
var _dir := Vector2.DOWN
var _guard := Vector2.ZERO
var _hero := Vector2.ZERO
var _age := 0.0
var _since_feed := 0.0
var _a := 0.0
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


## 순수 (시험): 박자별 진하기 목표.
static func target_alpha(phase: int) -> float:
	match phase:
		PilsalHindrance.Phase.GUST:
			return 1.0
		PilsalHindrance.Phase.TELL:
			return 0.45
		PilsalHindrance.Phase.LULL:
			return 0.15
	return 0.0


func _process(delta: float) -> void:
	_age += delta
	_since_feed += delta
	var want := 0.0 if _released or _since_feed > 0.2 else target_alpha(_phase)
	_a = move_toward(_a, want, delta / FADE)
	if want <= 0.0 and _a <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _h == null or _h.streak == null or _a <= 0.0:
		return
	var side := _dir.orthogonal()
	var from := _guard - _dir * 160.0
	var length := (_hero - from).dot(_dir) + 320.0  # 영웅 너머까지 흘러간다
	length = maxf(length, 300.0)
	var speed := _h.flow_px * (1.0 if _phase == PilsalHindrance.Phase.GUST else 0.35)
	var n := maxi(_h.streaks, 1)
	var c := _h.tint
	for i in n:
		var lane := lerpf(_h.lane_min, _h.lane_max, float(i % 3) / 2.0) * (1.0 if i % 2 == 0 else -1.0)
		var along := fposmod(_age * speed + float(i) * length / float(n), length)
		var fade_in := clampf(along / 120.0, 0.0, 1.0) * clampf((length - along) / 120.0, 0.0, 1.0)
		var at := from + _dir * along + side * lane
		c.a = _h.streak_alpha * _a * fade_in
		draw_set_transform(at, _dir.angle(), Vector2.ONE)
		draw_texture_rect(_h.streak, Rect2(-_h.streak_size * 0.5, _h.streak_size), false, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
