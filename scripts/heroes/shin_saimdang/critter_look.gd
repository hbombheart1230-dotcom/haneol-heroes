class_name CritterLook
extends RefCounted
## 풀벌레 하나의 그림 (SummonCritter에서 나눔, 31). 0장은 29와 같다. 벌레 패가 있으면 (vary) 마리마다 크기와 날갯짓 빠르기·때가 조금씩 다르고,
## 꼬리 먹 획(회색 세모 줄로 읽혔다)은 안 그리며, 사임당 몸 위에 앉은 그림은 몸 밖으로 비켜 그린다. 판정은 어느 것도 바꾸지 않는다.

const SIZE_VARY := 0.14             ## 크기가 이만큼 크거나 작다
const BODY := Vector2(0.0, -50.0)   ## 사임당 몸 가운데 (발 기준)
const BODY_R := Vector2(40.0, 66.0) ## 그 몸의 반 너비·반 높이


static func flap(c: SummonCritter) -> float:
	return sin(c.age() * (22.0 + 4.0 * sin(c._wobble * 5.0)) + c._wobble) if c.vary else sin(c.age() * 22.0)


static func pose(c: SummonCritter) -> Vector2:
	var f := absf(flap(c))
	return Vector2(0.55 + 0.45 * f, 1.0) if c.kind == SummonCritter.Kind.BUTTERFLY else Vector2(1.0, 0.85 + 0.15 * f)


static func size(c: SummonCritter) -> float:
	return c.art_size * (1.0 + SIZE_VARY * sin(c._wobble * 3.0)) if c.vary else c.art_size


## 순수: 보이는 자리 at (hero = 영웅 발)가 영웅 몸과 겹치면 몸 가장자리로 민 자리. half = 그림의 반 크기.
static func clear_of(at: Vector2, hero: Vector2, half: float) -> Vector2:
	var out := at - hero - BODY
	var r := BODY_R + Vector2.ONE * half * 0.8
	var k := (out / r).length()
	if k >= 1.0:
		return at
	return hero + BODY + (out / k if k > 0.05 else Vector2(r.x, 0.0))


## 그리는 자리 (벌레 노드 기준).
static func seat(c: SummonCritter) -> Vector2:
	return c._sit + c._push


## 물리 틱마다: 몸을 비킬 만큼을 부드럽게 따라간다 (몸을 가로질러 날 때 한 틀에 반대쪽으로 튀지 않게).
static func step(c: SummonCritter, delta: float) -> void:
	if c.vary and is_instance_valid(c.owner_node):
		var at := c.global_position + c._sit
		c._push = c._push.lerp(clear_of(at, c.owner_node.global_position, size(c) * 0.5) - at, minf(delta * 14.0, 1.0))


static func paint(c: SummonCritter, node: Node2D) -> void:
	if not is_instance_valid(node) or c.art == null:
		return
	node.draw_set_transform(seat(c), 0.0, pose(c))
	node.draw_texture_rect(c.art, _rect(c, 1.0), false, Color(1, 1, 1, _alpha(c)))
	node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _alpha(c: SummonCritter) -> float:
	return clampf((c.lifetime - c.age()) / 0.5, 0.0, 1.0)


static func _rect(c: SummonCritter, k: float) -> Rect2:
	var s := size(c)
	var h := s * c.art.get_height() / maxf(c.art.get_width(), 1.0)
	return Rect2(-s * 0.5, -h * 0.5, s, h * k)


static func draw(c: SummonCritter) -> void:
	var a := _alpha(c)
	var at := seat(c)
	var age := c.age()
	var blot := Feedback.feel_data().splat_art
	if c._trail.size() >= 2 and c._seat.x <= 0.0 and not c.vary:  # 먹 꼬리 (붓 그림 마디, 꼬리 쪽이 옅다). 느림은 그대로 건다
		var pts := PackedVector2Array()
		for q in c._trail:
			pts.append(c.to_local(q))
		pts.append(at)
		InkPaint.path(c, InkPaint.STREAK, pts, c.trail_width, Color(c.trail_color, c.trail_color.a * a))
	if blot and not c.little and age < 0.45:  # 화폭에서 붓이 찍히는 먹 자국
		var bk := age / 0.45
		var bs := 90.0 * (0.6 + 0.6 * bk)
		c.draw_texture_rect(blot, Rect2(-Vector2.ONE * bs * 0.5, Vector2.ONE * bs), false, Color(0.08, 0.07, 0.06, 0.6 * (1.0 - bk)))
	if c.art == null:
		CritterShape.draw(c, a, flap(c))
		return
	if c.reveal_time > 0.0 and age < c.reveal_time:  # 위에서 아래로 그려지는 중: 그려진 만큼만 + 붓 끝 먹 획
		var k := clampf(age / c.reveal_time, 0.0, 1.0)
		c.draw_set_transform(at, 0.0, pose(c))
		if is_instance_valid(c._paint):  # 칠함 노드가 그림을 (먹 윤곽 → 색): 여기는 붓 끝 획만
			k = StrokeReveal.progress(age, c.reveal_time)
		else:
			c.draw_texture_rect_region(c.art, _rect(c, k), Rect2(0.0, 0.0, c.art.get_width(), c.art.get_height() * k), Color(1, 1, 1, a))
		var stroke := Feedback.feel_data().stroke_art
		var full := _rect(c, 1.0)
		if stroke:
			c.draw_texture_rect(stroke, Rect2(full.position.x * 1.2, full.position.y + full.size.y * k - 6.0, full.size.x * 1.2, 12.0), false, Color(0.1, 0.08, 0.12, 0.7))
	else:
		var pa := SummonCritter.part_progress(age, 0, 0.0, 0.3)
		c.draw_set_transform(at, 0.0, pose(c) * lerpf(0.4, 1.0, pa))
		c.draw_texture_rect(c.art, _rect(c, 1.0), false, Color(1, 1, 1, a * pa))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
