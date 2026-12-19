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
	if charging:
		var reach := radius * lerpf(md.edge_reach.x, md.edge_reach.y, c)
		var w := lerpf(md.edge_width.x, md.edge_width.y, c)
		var col := Color(md.edge_color, md.edge_color.a * lerpf(0.45, 1.0, c) * alpha)
		var ink := Color(md.aim_ink, md.aim_ink.a * 0.55 * lerpf(0.45, 1.0, c) * alpha)  # 먹 밑획: 밝은 바닥에서도 읽히게
		for s in [-1.0, 1.0]:
			var e := d.rotated(half * s)
			var to := e * maxf(reach, md.aim_start + 1.0)
			InkPaint.along(canvas, InkPaint.STROKE, e * md.aim_start, to, w * 1.5, ink)
			InkPaint.along(canvas, InkPaint.STROKE, e * md.aim_start, to, w, col)
	if flash > 0.0:
		var col2 := Color(md.full_line_color, md.full_line_color.a * flash * alpha)
		var wl := md.full_line_width * lerpf(0.6, 1.0, flash)
		InkPaint.along(canvas, InkPaint.STROKE, d * md.aim_start, d * radius, wl * 1.4, Color(md.aim_ink, md.aim_ink.a * 0.5 * flash * alpha))
		InkPaint.along(canvas, InkPaint.STROKE, d * md.aim_start, d * radius, wl, col2)
