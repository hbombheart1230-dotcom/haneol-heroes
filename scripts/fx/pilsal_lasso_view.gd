class_name PilsalLassoView
extends Node2D
## 갈로한 올가미 그림 (12-22): 있는 밧줄 그림(올가미 고리를 편 띠)만 쓴다. 날아가는 고리 → 영웅 허리에 걸림 → 영웅에서 말 다리까지 팽팽한 밧줄 +
## 감긴 만큼 다리를 두르는 밧줄 (앞쪽 반은 몸 위, 뒤쪽 반은 몸 뒤). 막대·고리 표시 없음 (사용자·메인: 밧줄로만 보이게).

const WIDTH := 30.0
const EDGE := 9.0  # 먹 테 (밧줄이 흙빛 땅에 묻히지 않게)
const STEPS := 40
const RISE := 44.0  # 감길수록 위로 쌓임 (px)
const DROP_T := 0.35

var boss: Enemy
var answer: PilsalLassoAnswer
var _front: Node2D
var _t := 0.0
var _ending := -1.0
var _snapped := false


static func make(e: Enemy, a: PilsalLassoAnswer) -> PilsalLassoView:
	if GameTime.clock.is_valid() or e.get_parent() == null or a.rule.rope == null:
		return null
	var v := PilsalLassoView.new()
	v.boss = e
	v.answer = a
	v.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	v._front = Node2D.new()
	v._front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	v._front.z_as_relative = false
	v._front.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	v._front.draw.connect(v._draw_front)
	v.add_child(v._front)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 같은 층에서 몸보다 먼저 = 몸 뒤
	return v


## 끝: 다 감겼으면 조인 채 잠깐, 아니면 바로 풀려 걷힘.
func release(tight: bool) -> void:
	_ending = 0.0
	_snapped = tight


func _process(delta: float) -> void:
	_t += delta
	if _ending >= 0.0:
		_ending += delta
	if _ending > (0.9 if _snapped else DROP_T) or not is_instance_valid(boss):
		queue_free()
		return
	queue_redraw()
	_front.queue_redraw()


func _alpha() -> float:
	if _ending < 0.0:
		return 1.0
	return clampf(1.0 - _ending / (0.9 if _snapped else DROP_T), 0.0, 1.0)


## 말 다리 둘레 납작한 타원 위의 점 (감길수록 조금씩 위로 쌓이고 조여듦).
func _leg(angle: float, u: float) -> Vector2:
	var r := boss.body_radius * EnemySprite.look(boss) * lerpf(1.35, 1.0, u)
	return boss.global_position + Vector2(cos(angle) * r, sin(angle) * r * 0.42 + boss.body_radius * 0.55 - u * RISE)


## 감긴 밧줄 점들: 처음 걸린 쪽 각에서 지금 각까지.
func _wrap_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(ceili(STEPS * answer.share()), 1)
	for i in n + 1:
		var u := float(i) / n
		out.append(_leg(answer.start_angle + answer.turned * u, u * answer.share()))
	return out


func _hero() -> Player:
	return MetaRef.valid(boss.target) as Player if is_instance_valid(boss) else null  # 밧줄이 걷히는 0.9초 안에 대장이 사라질 수 있음


## 뒤쪽 반 (몸 뒤).
func _draw() -> void:
	if is_instance_valid(boss) and answer.latched:
		_arc(self, false)


func _draw_front() -> void:
	if not is_instance_valid(boss):  # 풀린 대장을 먼저 거른다 (대장이 사라진 틀에 한 번 더 그림)
		return
	var p := _hero()
	if p == null:
		return
	var waist := p.global_position + Vector2(0, -8)
	if not answer.latched:  # 날아가는 올가미: 머리 위에서 돌다가 영웅에게
		var since := _t - answer.rule.lasso_at
		var from := boss.global_position + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 1.2)
		var u := clampf(since / answer.rule.lasso_flight, 0.0, 1.0)
		var at := from + Vector2(cos(_t * 16.0) * 40.0, sin(_t * 16.0) * 14.0) if since < 0.0 else from.lerp(waist, ease(u, 0.6)) - Vector2(0, sin(u * PI) * 60.0)
		_rope(_front, from, at)
		_loop(at, lerpf(150.0, 100.0, u), _t * 9.0 * (1.0 - u))
		return
	_arc(_front, true)
	if _ending < 0.0 or not _snapped:
		var pts := _wrap_points()
		_rope(_front, pts[pts.size() - 1], waist)
	_loop(waist, 100.0, 0.0)


func _loop(at: Vector2, px: float, turn: float) -> void:
	if answer.rule.loop == null:
		return
	_front.draw_set_transform(at, turn, Vector2(1.0, 0.55))
	_front.draw_texture_rect(answer.rule.loop, Rect2(-px * 0.5, -px * 0.5, px, px), false, Color(1, 1, 1, _alpha()))
	_front.draw_set_transform(Vector2.ZERO)


## 감긴 밧줄에서 앞쪽(화면 아래) 또는 뒤쪽 반만.
func _arc(on: Node2D, front: bool) -> void:
	var pts := _wrap_points()
	var mid := boss.global_position.y + boss.body_radius * 0.55
	for edge: bool in [true, false]:  # 먹 테를 다 깐 뒤 밧줄 (토막마다 테가 앞 토막을 끊어 보이지 않게)
		var walked := 0.0
		for i in pts.size() - 1:
			var u := float(i) / maxi(pts.size() - 1, 1) * answer.share()
			if ((pts[i].y + pts[i + 1].y) * 0.5 + u * RISE >= mid) == front:
				_strand(on, pts[i], pts[i + 1], walked, edge)
			walked += pts[i].distance_to(pts[i + 1])


## 곧은 밧줄 (먹 테 + 밧줄).
func _rope(on: Node2D, a: Vector2, b: Vector2) -> void:
	_strand(on, a, b, 0.0, true)
	_strand(on, a, b, 0.0, false)


## 밧줄 한 도막: 띠 그림을 길이만큼 이어 붙임 (walked = 앞 도막까지의 길이 → 꼬임이 이어짐). edge = 먹 테만.
func _strand(on: Node2D, a: Vector2, b: Vector2, walked: float, edge: bool) -> void:
	var tex := answer.rule.rope
	var span := a.distance_to(b)
	if span < 0.5:
		return
	var k := WIDTH / tex.get_height()
	on.draw_set_transform(a, (b - a).angle(), Vector2.ONE)
	var src := Rect2(fposmod(walked / k, tex.get_width()), 0, span / k, tex.get_height())
	if edge:
		on.draw_texture_rect_region(tex, Rect2(-2.0, -(WIDTH + EDGE) * 0.5, span + 4.0, WIDTH + EDGE), src, Color(0.03, 0.02, 0.02, _alpha() * 0.9))
	else:
		on.draw_texture_rect_region(tex, Rect2(-1.0, -WIDTH * 0.5, span + 2.0, WIDTH), src, Color(1.15, 1.1, 1.0, _alpha()))
	on.draw_set_transform(Vector2.ZERO)
