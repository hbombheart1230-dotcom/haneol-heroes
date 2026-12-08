class_name KegDraw
extends RefCounted
## 화약통 그림 (사용자 12-08 "깨진 통 같고 물약 단지랑 구분이 안 된다"): 검게 그을린 원통 나무통 한 장 + 위로 꼰 심지(붓 획) +
## 심지 끝 금빛·주황 불꽃(먹 방울, 깜박임) + 바닥 금빛 위험 고리(붓 고리). 빨강은 쓰지 않는다 (양날 장치 = 금·먹).
## 붙으면 심지가 끝에서 통 쪽으로 타들어 가고 불꽃이 커진다. 그림 종류별로 모아 그린다 (고리 → 통 → 심지 → 불꽃: 그리기 호출을 묶기 위해).


## 통들을 그린다. t = 판 시계(초, 깜박임), lit_k(i) = 붙은 통의 심지 탄 정도 0~1 (안 붙음 = -1).
static func draw(c: CanvasItem, d: PowderKegData, plan: KegPlan, t: float) -> void:
	var live: Array[int] = []
	for i in plan.at.size():
		if plan.alive(i):
			live.append(i)
	if live.is_empty() or d.texture == null:
		return
	var h := d.display_height
	var w := h * d.texture.get_width() / maxf(d.texture.get_height(), 1.0)
	for i in live:  # 금빛 위험 고리 (통 발밑)
		var lit := plan.lit(i)
		var a := d.ring_gold.a * ((0.75 + 0.25 * sin(t * 18.0)) if lit else 1.0)
		InkPaint.stamp(c, InkPaint.BRUSH_RING, plan.at[i], 0.0, Vector2(d.body_radius * 3.0, d.body_radius * 1.5), Color(d.ring_gold, a))
	for i in live:  # 통
		c.draw_texture_rect(d.texture, Rect2(plan.at[i] - Vector2(w * 0.5, h * 0.85), Vector2(w, h)), false)
	for i in live:  # 심지 (붙으면 끝에서부터 타들어 감)
		var pts := fuse_points(d, plan.at[i], h, burn(d, plan, i))
		if pts.size() >= 2:
			InkPaint.path(c, InkPaint.STROKE, pts, d.fuse_width, d.fuse_color)
	for i in live:  # 심지 끝 불꽃
		var lit := plan.lit(i)
		var pts := fuse_points(d, plan.at[i], h, burn(d, plan, i))
		var tip := pts[pts.size() - 1]
		var flick := 0.5 + 0.5 * sin(t * (40.0 if lit else 11.0) + float(i) * 1.7)
		var size := (d.spark_size * (1.8 + 0.6 * flick)) if lit else d.spark_size * (0.8 + 0.4 * flick)
		var col := d.spark_gold.lerp(d.spark_orange, flick)
		InkPaint.stamp(c, InkPaint.DOT, tip, 0.0, Vector2(size, size), col)
		InkPaint.stamp(c, InkPaint.DOT, tip, 0.0, Vector2(size, size) * 0.45, Color(1, 0.97, 0.85, col.a))


## 심지가 탄 정도 0(다 남음)~1(통에 닿음). 안 붙은 통은 0.
static func burn(d: PowderKegData, plan: KegPlan, i: int) -> float:
	if not plan.lit(i):
		return 0.0
	return 1.0 - clampf(plan.fuse[i] / maxf(d.fuse_time, 0.001), 0.0, 1.0)


## 심지 점들: 통 뚜껑 가운데에서 위로 꼰 꼴 (d.fuse_shape, 통 높이 비율). burnt만큼 끝을 잘라 통 쪽으로 줄인다.
static func fuse_points(d: PowderKegData, at: Vector2, h: float, burnt: float) -> PackedVector2Array:
	var top := at + Vector2(0.0, -h * 0.85)
	var full := PackedVector2Array()
	for q in d.fuse_shape:
		full.append(top + q * h)
	var keep := 1.0 - clampf(burnt, 0.0, 1.0)
	var out := PackedVector2Array([full[0]])
	var total := 0.0
	for k in range(1, full.size()):
		total += full[k - 1].distance_to(full[k])
	var left := total * keep
	for k in range(1, full.size()):
		var seg := full[k - 1].distance_to(full[k])
		if left >= seg:
			out.append(full[k])
			left -= seg
		else:
			out.append(full[k - 1].lerp(full[k], left / maxf(seg, 0.001)))
			break
	return out
