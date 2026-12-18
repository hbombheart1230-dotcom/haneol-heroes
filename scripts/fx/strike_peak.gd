class_name StrikePeak
extends RefCounted
## 맞는 순간 최대 (12-18 메인 가): 사임당식에서 순신 터짐 그림(순신 색 띠 ramp)은 판정 순간 이미 가장 큰 크기로 나와
## 뒤에 커지지 않고, 수명의 hold 몫 동안 진하게 머문 뒤 가장자리부터 갉아져(셰이더 번짐) 마른다 (VfxDecals.burst·_shape).
## 값은 YiFinisherFrame (peak_ramp·peak_hold). 꺼짐(정리판·다른 영웅) = -1.


static var _beats := {}


## 박자마다 줄어듦 (12-18 메인 '울돌목 뒤 박자 터짐은 0.8배씩, 첫 벰이 가장 크게'): 사임당식에서 beat_shrink_vfx 그림이
## 한 기술 동안(beat_window초) 다시 터질 때마다 박자 수만큼 beat_shrink배 (같은 박자 = beat_gap초 안, 여러 적 같이).
## 여러 장 그림(FlipbookData, beat_shrink_flips)도 같은 규칙 (울돌목 큰 흰 별 거품 터짐).
static func beat_k(d: Resource, now_ms: int) -> float:
	var f := YiFinisherFrame.get_default()
	if d == null or not f.is_brush():
		return 1.0
	if not ((d is SkillVfxData and f.beat_shrink_vfx.has(d)) or (d is FlipbookData and f.beat_shrink_flips.has(d))):
		return 1.0
	var id := d.get_instance_id()
	var b: Array = _beats.get(id, [-1_000_000, -1_000_000, 0])
	if now_ms - int(b[0]) > int(f.beat_window * 1000.0):
		b = [now_ms, now_ms, 0]
	elif now_ms - int(b[1]) > int(f.beat_gap * 1000.0):
		b = [b[0], now_ms, int(b[2]) + 1]
	_beats[id] = b
	return pow(f.beat_shrink, int(b[2]))


## 이 그림의 머묾 몫 (0~1), 아니면 -1.
static func hold_of(d: SkillVfxData) -> float:
	if d == null or d.ramp == null:
		return -1.0
	var f := YiFinisherFrame.get_default()
	if f.peak_ramp == null or d.ramp != f.peak_ramp or not f.is_brush():
		return -1.0
	return f.peak_hold
