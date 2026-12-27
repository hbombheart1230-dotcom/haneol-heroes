class_name ChargeEdgeLight
extends RefCounted
## 모으기 '부채 끝 칼빛' (ChargeMarkerData.edge_light, 순신 12-18 사용자 '완전한 원은 순신 안 씀'): 도는 고리 대신
## 모으기 기술 부채(cone_deg·radius)의 양 끝 선을 따라 붓 칼빛이 모일수록 길고 굵게 차오르고,
## 다 모인 순간 겨눈 쪽으로 곧은 칼빛 한 줄이 번쩍 (그림만, 판정 그대로).


## canvas 원점 = 영웅 발밑. dir = 겨눈 쪽, c = 충전 0~1, flash = 다 모임 번쩍 남은 비율 1 → 0 (0이면 없음).
static func draw(canvas: CanvasItem, def: SkillDef, dir: Vector2, c: float, flash: float, md: ChargeMarkerData,
		charging: bool, alpha: float = 1.0) -> void:
	if def == null or md == null or dir.length_squared() < 0.0001:
		return
	var radius := float(def.get("radius")) if def.get("radius") != null else 300.0
	var cone := float(def.get("cone_deg")) if def.get("cone_deg") != null else 120.0
	var half := deg_to_rad(clampf(cone, 1.0, 300.0)) * 0.5
	var d := dir.normalized()
	if charging and md.edge_sides:
		var reach := radius * lerpf(md.edge_reach.x, md.edge_reach.y, c)
		var w := lerpf(md.edge_width.x, md.edge_width.y, c)
		var a := lerpf(0.55, 1.0, c) * alpha  # 초반도 읽히게 (astra 12-19 +20%)
		for s in [-1.0, 1.0]:
			var e := d.rotated(half * s)
			_brush_line(canvas, e * md.aim_start, e * maxf(reach, md.aim_start + 1.0), w, a, md, md.edge_color)
	if flash > 0.0:
		var since := (1.0 - flash) * md.full_flash_time
		if since < md.edge_merge_time and md.edge_sides:  # 다 모인 순간 양 끝 두 획이 가운데 한 줄로 모인다 (astra 12-19 40~60ms)
			var m := 1.0 - since / maxf(md.edge_merge_time, 0.001)
			for s in [-1.0, 1.0]:
				var e := d.rotated(half * m * s)
				_brush_line(canvas, e * md.aim_start, e * radius * md.edge_reach.y, md.edge_width.y, alpha, md, md.edge_color)
			return
		var wl := md.full_line_width * lerpf(0.6, 1.0, flash)
		var to := d * radius
		_brush_line(canvas, d * md.aim_start, to, wl, flash * alpha, md, md.full_line_color)
		InkPaint.stamp(canvas, InkPaint.SPLAT, to, d.angle(), Vector2.ONE * wl * 1.6, Color(md.edge_ink, md.edge_ink.a * flash * alpha * 0.8))


## 붓 칼빛 한 획 (12-19 메인 '평평한 회색 삼각형 → 붓 질감'): 남색 먹 밑획(번진 가장자리) → 흰 칼빛 붓 획(갈라진 털 끝) →
## 가는 붓결 줄(ink_edge 결). 모두 붓 그림 (기본 도형 없음).
static func _brush_line(canvas: CanvasItem, from: Vector2, to: Vector2, w: float, a: float, md: ChargeMarkerData, light: Color) -> void:
	InkPaint.along(canvas, InkPaint.STREAK, from, to, w * 1.9, Color(md.edge_ink, md.edge_ink.a * a))
	InkPaint.along(canvas, InkPaint.STROKE, from, to, w, Color(light, light.a * a))
	var side := (to - from).normalized().orthogonal() * w * 0.12
	InkPaint.along(canvas, InkPaint.EDGE, from + side, to + side, w * 0.35, Color(md.edge_ink, md.edge_ink.a * a * 0.55))
