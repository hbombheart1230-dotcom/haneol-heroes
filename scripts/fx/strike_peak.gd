class_name StrikePeak
extends RefCounted
## 사임당 부풂 (12-18 메인 '사임당 그리는 방식은 눈에 보이게 다'): 사임당식에서 순신 터짐 그림은 사임당 그림 조각처럼
## 수명 동안 1.0 → brush_grow(1.35)로 부푼다 (VfxDecals._shape의 grow). 칠함 0.24초·칠 차례·젖은 앞머리·마름은
## StrokeReveal이 사임당 값(stroke_reveal.tres paint "yi_sun_sin_brush")으로 한다. 정리판·다른 영웅은 그림 값 그대로.


## 이 그림의 부풂 배율 (사임당식 순신 그림이면 brush_grow, 아니면 base).
## 그 밖의 영웅 열쇠도 칠함 값에 "grow"가 있으면 그 값 (광개토 사임당식 12-20, stroke_reveal.tres paint "gwanggaeto").
static func grow_of(d: SkillVfxData, base: float) -> float:
	if StrokeReveal.hero_of(d) != StrokeReveal.YI_BRUSH:
		return float(StrokeReveal.paint_of(d).get("grow", base))
	return YiFinisherFrame.get_default().brush_grow
