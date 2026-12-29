class_name KegDraw
extends RefCounted
## 화약통 그림 (사용자 12-08 "깨진 통 같고 물약 단지랑 구분이 안 된다"): 검게 그을린 나무통 한 장 + 위로 꼰 심지(붓 획) +
## 심지 끝 금빛·주황 불꽃(먹 방울, 깜박임) + 불꽃에서 오르는 연기 한 줄. 빨강은 쓰지 않는다 (양날 = 금·먹).
## 붙으면 심지가 끝에서 통 쪽으로 타들어 가고 불꽃이 커진다. 그림 종류별로 모아 그린다 (그림자 → 통 → 밝은 쇠테 → 심지 → 연기 → 불꽃).
## 입체감 (사용자 12-29 "아직도 입체감이 없어"): 곧은 금빛 띠가 둥근 통을 납작하게 덮던 것을 뺐다. 쇠테는 통 그림 속의 휜 것이고, 붙으면 같은
## 쇠테만 밝힌 그림을 겹친다. 그림자·통·밝은 쇠테는 한 시트라 그리기 호출 하나로 묶인다 (tools/art/pack_powder_keg.py).
## (바닥 금빛 고리는 황토 바닥에서 안 보여 뺐다 — 12-08 촬영.)


## 통들을 그린다. t = 판 시계(초, 깜박임), lit_k(i) = 붙은 통의 심지 탄 정도 0~1 (안 붙음 = -1).
static func draw(c: CanvasItem, d: PowderKegData, plan: KegPlan, t: float) -> void:
	var live: Array[int] = []
	for i in plan.at.size():
		if plan.alive(i):
			live.append(i)
	if live.is_empty() or d.texture == null:
		return
	var h := d.display_height
	for i in live:  # 바닥 그림자: 닿는 자리는 짙고, 빛 반대쪽(오른쪽 아래)으로 짧게 눕는다
		if d.shadow:
			c.draw_texture_rect(d.shadow, PropShadow.rect_of(body_rect(d, plan.at[i])), false)
	for i in live:  # 통
		c.draw_texture_rect(d.texture, body_rect(d, plan.at[i]), false)
	for i in live:  # 붙은 통의 쇠테 (그림 속 휜 쇠테 그대로 밝아져 깜박인다)
		if d.hoops_lit and plan.lit(i):
			c.draw_texture_rect(d.hoops_lit, body_rect(d, plan.at[i]), false, Color(1, 1, 1, 0.7 + 0.3 * sin(t * 30.0)))
	for i in live:  # 심지 (붙으면 끝에서부터 타들어 감)
		var pts := fuse_points(d, plan.at[i], h, burn(d, plan, i))
		if pts.size() >= 2:
			InkPaint.path(c, InkPaint.STROKE, pts, d.fuse_width * h / 88.0, d.fuse_color)
	for i in live:  # 연기 한 줄 (불꽃에서 위로, 천천히 흔들림)
		var pts := fuse_points(d, plan.at[i], h, burn(d, plan, i))
		var sway := Vector2(sin(t * 2.3 + float(i)) * 0.35, -1.0).normalized()
		var lit_s := plan.lit(i)
		InkPaint.tail(c, pts[pts.size() - 1], sway, d.smoke_length * (1.4 if lit_s else 0.8), d.smoke_width,
			Color(d.smoke_color, d.smoke_color.a * (2.0 if lit_s else 1.0)))
	for i in live:  # 심지 끝 불꽃
		var lit := plan.lit(i)
		var pts := fuse_points(d, plan.at[i], h, burn(d, plan, i))
		var tip := pts[pts.size() - 1]
		var flick := 0.5 + 0.5 * sin(t * (40.0 if lit else 11.0) + float(i) * 1.7)
		var size := (d.spark_size * (1.8 + 0.6 * flick)) if lit else d.spark_size * d.spark_idle * (0.8 + 0.4 * flick)
		var col := d.spark_gold.lerp(d.spark_orange, flick)
		if not lit:
			col.a *= d.spark_idle_alpha
		InkPaint.stamp(c, InkPaint.DOT, tip, 0.0, Vector2(size, size), col)
		InkPaint.stamp(c, InkPaint.DOT, tip, 0.0, Vector2(size, size) * 0.45, Color(1, 0.97, 0.85, col.a))


## 통 그림이 놓이는 네모 (at = 통 밑동 가운데 조금 위, 높이 = display_height).
static func body_rect(d: PowderKegData, at: Vector2) -> Rect2:
	var h := d.display_height
	var w := h * d.texture.get_width() / maxf(d.texture.get_height(), 1.0)
	return Rect2(at - Vector2(w * 0.5, h * 0.85), Vector2(w, h))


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
