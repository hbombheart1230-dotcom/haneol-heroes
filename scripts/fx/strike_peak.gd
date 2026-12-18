class_name StrikePeak
extends RefCounted
## 맞는 순간 최대 (12-18 메인 가): 사임당식에서 순신 터짐 그림(순신 색 띠 ramp)은 판정 순간 이미 가장 큰 크기로 나와
## 뒤에 커지지 않고, 수명의 hold 몫 동안 진하게 머문 뒤 가장자리부터 갉아져(셰이더 번짐) 마른다 (VfxDecals.burst·_shape).
## 값은 YiFinisherFrame (peak_ramp·peak_hold). 꺼짐(정리판·다른 영웅) = -1.


## 이 그림의 머묾 몫 (0~1), 아니면 -1.
static func hold_of(d: SkillVfxData) -> float:
	if d == null or d.ramp == null:
		return -1.0
	var f := YiFinisherFrame.get_default()
	if f.peak_ramp == null or d.ramp != f.peak_ramp or not f.is_brush():
		return -1.0
	return f.peak_hold
