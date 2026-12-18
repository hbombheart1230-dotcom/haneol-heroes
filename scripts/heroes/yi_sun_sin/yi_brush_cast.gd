class_name YiBrushCast
extends RefCounted
## 순신 효과 틀 '사임당식' 전체판 (12-18 메인 3번): 파도격·칼바람·울돌목도 해룡참처럼 같은 물결 붓획으로 — 판정 길을 따라
## 그어지는 획 하나 + 마지막 판정에 붓 터짐 하나. 판정·피해는 그대로 (그림만). 켜짐 = YiFinisherFrame 사임당식.


static func on() -> bool:
	return YiFinisherFrame.get_default().is_brush()


## 판정 길 a → b를 따라 그어지는 곧은 획 (판정이 한꺼번에면 brush_draw초).
static func line(ctx: SkillContext, a: Vector2, b: Vector2, level: int, width_k: float = 1.0, draw := -1.0,
		hold := -1.0) -> BrushArcFx:
	var f := YiFinisherFrame.get_default()
	return BrushArcFx.spawn_line(ctx, f.brush, a, b, f.brush_draw if draw < 0.0 else draw, level, f.cut_hold if hold < 0.0 else hold, width_k)


## 잔 칼 한 번: 부채를 가로지르는 가는 호 (번갈아 반대로).
static func cut(ctx: SkillContext, center: Vector2, dir: Vector2, reach: float, deg: float, k: int, level: int) -> BrushArcFx:
	var f := YiFinisherFrame.get_default()
	var fx := BrushArcFx.spawn(ctx, f.brush, center, dir, reach, deg, f.brush_draw, level, f.cut_hold)
	if fx:
		fx.width_k = f.cut_width_k
		if k % 2 == 1:
			fx.side = -fx.side
	return fx


## 마지막 판정의 붓 터짐 (해룡참 사임당식과 같은 그림).
static func apex(ctx: SkillContext, at: Vector2, dir: Vector2, level: int, delay := 0.0) -> void:
	var f := YiFinisherFrame.get_default()
	PaintStampFx.later(ctx, f.brush, at, dir, delay, GrowthStep.k(f.brush.size_by_stage, level))
