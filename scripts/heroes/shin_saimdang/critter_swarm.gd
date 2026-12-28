class_name CritterSwarm
extends Node2D
## 풀벌레 부르기 '무리 날아오름' (사용자 2026-12-05 숏폼 C): 부르는 순간 나비 그림 몇 마리가 원을 그리며 퍼졌다가
## time초 끝에 꽃잎으로 흩어진다. 그림만 (판정·피해 없음) — 실제로 사냥하는 풀벌레는 따로(SummonCritter) 그대로.
## 4타가 자주 나와도 그리기가 쌓이지 않게 한꺼번에 max_alive개까지만 (넘으면 새 무리는 안 띄움).

static var _alive: int = 0

var art: Texture2D
var count: int = 4
var time: float = 0.5
var radius: float = 140.0
var size: float = 70.0
var petal_vfx: SkillVfxData
var _age: float = 0.0
var _seed: float = 0.0


## 띄울 수 있으면 띄운다. 반환: 만든 무리 (상한·조건이 안 되면 null).
static func spawn(parent: Node, at: Vector2, p_art: Texture2D, p_count: int, p_time: float, p_radius: float,
		p_size: float, p_petal: SkillVfxData, max_alive: int) -> CritterSwarm:
	if parent == null or p_art == null or p_count <= 0 or p_time <= 0.0 or (max_alive > 0 and _alive >= max_alive):
		return null
	var s := CritterSwarm.new()
	s.art = p_art
	s.count = p_count
	s.time = p_time
	s.radius = p_radius
	s.size = p_size
	s.petal_vfx = p_petal
	s._seed = VfxRng.f() * TAU
	TickDelay.hold(s, parent)
	parent.add_child(s)
	s.global_position = at
	return s


static func alive() -> int:
	return _alive


## 시험·시뮬: 남은 수를 비운다.
static func reset() -> void:
	_alive = 0


func _enter_tree() -> void:
	_alive += 1


func _exit_tree() -> void:
	_alive = maxi(_alive - 1, 0)


## 마리 i의 자리 (가운데 기준): 퍼지며 반 바퀴 돈다.
func pos_of(i: int, k: float) -> Vector2:
	var ang := _seed + TAU * i / maxf(count, 1) + k * PI
	return Vector2.from_angle(ang) * radius * (1.0 - pow(1.0 - k, 2.0)) * Vector2(1.0, 0.7)


func _process(delta: float) -> void:
	_age += delta
	if _age >= time:
		if petal_vfx:
			for i in count:
				Feedback.vfx_burst(petal_vfx, global_position + pos_of(i, 1.0))
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_age / maxf(time, 0.001), 0.0, 1.0)
	var h := size * art.get_height() / maxf(art.get_width(), 1.0)
	var flap := absf(sin(_age * 24.0))
	for i in count:
		draw_set_transform(pos_of(i, k), 0.0, Vector2(0.55 + 0.45 * flap, 1.0) * lerpf(0.5, 1.0, k))
		draw_texture_rect(art, Rect2(-size * 0.5, -h * 0.5, size, h), false, Color(1, 1, 1, 1.0 - k * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
