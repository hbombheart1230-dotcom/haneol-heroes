class_name EventArt
extends Node2D
## 전장 사건의 바닥 그림 (EventArtData, 31): 예고 동안 "여기"가 차오르고 → 친 뒤(남는 동안) 온 힘 → 끝나면 꼬리부터 걷힌다.
## 그림의 자리 = 맞는 자리 (눈보라는 같은 타원 식에 둘레 3할이 바람결로 풀림, 소용돌이는 둘레만 들쭉날쭉: 바깥 8px, 안 14px까지, 눈사태는 바깥으로 40px까지 부풀고 안은 14px까지). Arena 바닥 층이라 몸과 적의 예고 아래. 시뮬(GameTime.clock)에는 없음.
## 그리기: 자리마다 바닥 하나 (눈사태는 EventSlide가 하나 더). 난수는 VfxRng.

const WIND := preload("res://shaders/event_wind.gdshader")
const SHADE := preload("res://shaders/event_snowfall.gdshader")
const WHIRL := preload("res://shaders/event_whirl.gdshader")
const POOL := preload("res://shaders/event_pool.gdshader")
const BODIES := 12  ## event_wind의 bodies 수
const OUT := 10.0  ## 들쭉날쭉한 둘레 몫의 여유 px
const SPREAD := 0.1  ## 웅덩이: 맞기 이만큼(초) 전에 먹이 떨어져 번지기 시작해, 맞는 틀에 예고 원이 꽉 차 있다 (36)
const OUT_SNOW := 44.0  ## 눈사태: 둘레가 맞는 자리 밖으로 부푼다 (event_snowfall의 OUT 40)

var ev: BattleEvent
var d: EventArtData
var struck := false
var after := 0.0  ## 끝난 뒤(남는 자리가 다한 뒤) 흐른 초
var _run := 0.0
var _since := 0.0  ## 먹이 떨어진 뒤 흐른 초 (웅덩이가 번지는 때, 맞기 SPREAD초 전부터)
var _live := false
var _slides: Array[EventSlide] = []
var _next_look := 0.0


static func make(e: BattleEvent) -> EventArt:
	if e.data.art == null or GameTime.clock.is_valid():
		return null
	var v := EventArt.new()
	v.ev = e
	v.d = e.data.art
	v.material = v.d.palette.material(v.d.shader())
	v.visible = false
	return v


## 예고가 시작됐다 (BattleEvent.begin_warn: 자리와 방향은 정해졌다).
func begin() -> void:
	_live = true
	struck = false
	after = 0.0
	_since = 0.0
	_run = VfxRng.range_f(0.0, 40.0)
	_next_look = 0.0
	visible = true
	RenderingServer.canvas_item_set_draw_index(ev.get_canvas_item(), -1)  # 다른 장치(들불·불씨 예고) 아래에 (노드 차례는 그대로)
	var m := material as ShaderMaterial
	m.set_shader_parameter("half_px", half())
	m.set_shader_parameter("corner", ev.data.corner)
	m.set_shader_parameter("way", Vector2.from_angle(turn()) if ev.data.shape == BattleEventData.Shape.ELLIPSE else Vector2.DOWN)
	for s in _slides:
		s.queue_free()
	_slides.clear()
	if d.kind == EventArtData.Kind.AVALANCHE and d.slide:
		for at in ev.spots:
			var s := EventSlide.make(d, at, half())
			add_child(s)
			_slides.append(s)
	_show()
	queue_redraw()


func strike() -> void:
	struck = true
	_since = maxf(_since, SPREAD)
	for s in _slides:
		s.strike()


## 그림이 도는 각: 타원만 사건 방향(바람)을 따라 돈다.
func turn() -> float:
	return ev.angle if ev.data.shape == BattleEventData.Shape.ELLIPSE else 0.0


func half() -> Vector2:
	return half_of(ev.data)


## 맞는 넓이의 절반 (순수): 원은 반지름, 영역은 크기의 절반. 줄 사건(LINE)의 그림은 없다.
static func half_of(b: BattleEventData) -> Vector2:
	return Vector2(b.radius, b.radius) if b.shape == BattleEventData.Shape.CIRCLE else b.area_size * 0.5


func _process(delta: float) -> void:
	if not _live:
		return
	var grow := 1.0
	if not struck:
		if not ev.clock.warning():  # 치지 않고 접혔다
			_end()
			return
		grow = ev.clock.warn_ratio()
		for s in _slides:
			s.fall(ev.data.warn_time * (1.0 - grow))
		_since = maxf(SPREAD - ev.clock.warn, 0.0)
	else:
		_since += delta
	if struck and not ev.lingering():
		after += delta
		if after >= life(d):
			_end()
			return
	if d.kind == EventArtData.Kind.WHIRL:
		_run += delta * lerpf(d.spin.x, d.spin.y, grow)
	else:
		_run += delta * lerpf(d.speed.x, d.speed.y, grow)
	if d.kind == EventArtData.Kind.BLIZZARD:
		_look(delta)
	elif d.kind == EventArtData.Kind.AVALANCHE:
		(material as ShaderMaterial).set_shader_parameter("fall", 1.0 if struck else EventSlide.fell(d, ev.data.warn_time * (1.0 - grow)))
	_show(grow)


## 바람 줄기가 옅어질 몸들: 영웅과 자리 안팎의 적 (초당 15번, 한 자리 사건).
func _look(delta: float) -> void:
	_next_look -= delta
	if _next_look > 0.0 or ev.host == null or ev.spots.is_empty():
		return
	_next_look = 1.0 / 15.0
	var at := PackedVector2Array()
	var p := ev.host.player
	if p and is_instance_valid(p):
		at.append(p.global_position - ev.spots[0])
	var h := half() + Vector2(60, 60)
	var way := Vector2.from_angle(turn())
	for e in ev.host.enemies():
		if at.size() >= BODIES:
			break
		var q := (e as Node2D).global_position - ev.spots[0]
		if EventPlan.ellipse(q, h, way) <= 1.0:
			at.append(q)
	while at.size() < BODIES:
		at.append(Vector2(99999, 99999))
	(material as ShaderMaterial).set_shader_parameter("bodies", at)


## 끝난 뒤 다 걷힐 때까지 (순수): 눈사태는 덮여 있다가 걷힌다.
static func life(a: EventArtData) -> float:
	return a.clear_time + (a.stay_time if a.kind == EventArtData.Kind.AVALANCHE else 0.0)


func _show(grow: float = 0.0) -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("run", _run)
	m.set_shader_parameter("grow", grow)
	var pool := d.kind == EventArtData.Kind.POOL
	m.set_shader_parameter("hit", 1.0 if struck or (pool and _since > 0.0) else 0.0)
	if pool:
		m.set_shader_parameter("since", _since)
	var wait := d.stay_time if d.kind == EventArtData.Kind.AVALANCHE else 0.0
	m.set_shader_parameter("gone", clampf((after - wait) / maxf(d.clear_time, 0.01), 0.0, 1.0))


func _end() -> void:
	_live = false
	visible = false
	for s in _slides:
		s.queue_free()
	_slides.clear()


func _draw() -> void:
	var h := half() + Vector2.ONE * (OUT_SNOW if d.kind == EventArtData.Kind.AVALANCHE else OUT)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for at in ev.spots:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pts.append(at + (c * h).rotated(turn()))
			uvs.append((c * h).rotated(turn()))
	if pts.is_empty():
		return
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(Color.WHITE)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), InkBatch.quad_run(pts.size() / 4), pts, cols, uvs)
