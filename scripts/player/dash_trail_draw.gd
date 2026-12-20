class_name DashTrailDraw
extends RefCounted
## 내닫기 흔적 그리기 (DashTrailData.style): 먹 붓 획(사임당) · 물결(순신) · 번개(광개토) · 별가루(세종).
## 모두 FxLayer 기록(add_slash·add_ribbon·add_bolt)이라 따로 노드를 만들지 않는다. 결 조각은 PlayerGroundFx가 뿌린다.

## 물결 한 마디당 점 수.
const WAVE_STEPS := 10


static func draw(ink: FxLayer, t: DashTrailData, from: Vector2, to: Vector2) -> void:
	if ink == null or t == null:
		return
	if t.brush and t.brush_tex and Feedback.instance and Feedback.instance.decals:  # 사임당식 붓획 (DashTrailData.brush)
		var dec := Feedback.instance.decals
		dec.ink_shadow.add_strip(t.brush_tex, from, to, t.width, t.ink_color, t.brush.life(), false, t.brush.draw, true)
		dec.swing(t.brush_tex, from, to, t.width * t.core, t.brush_bright, t.brush, t.brush_vfx)
		return
	ink.add_slash(from, to, t.width, t.life, t.ink_color)  # 밑 먹 (모든 결 공통, 옅게)
	match t.style:
		DashTrailData.Style.WAVE:
			ink.add_ribbon(wave_points(from, to, t.wave_amp, t.wave_len), t.width * t.core, t.life, t.stroke_color)
			ink.add_ribbon(wave_points(from, to, t.wave_amp * 0.6, t.wave_len, 0.5), t.width * t.core * 0.6, t.life * 0.8,
				t.stroke_color)
		DashTrailData.Style.BOLT:
			ink.add_bolt(from, to, t.width * t.core, t.life, t.stroke_color, t.bolt_segments, t.bolt_jitter)
		DashTrailData.Style.STARS:
			ink.add_ribbon(PackedVector2Array([from, to]), t.width * t.core * 0.5, t.life, t.stroke_color)  # 금빛 실 (별은 결 조각)
		_:
			ink.add_slash(from, to, t.width * t.core, t.life * 0.8, t.stroke_color)


## 물결 점 (순수): from→to를 따라 옆으로 사인 물결, 양 끝은 0 (붓처럼 가늘게 들어가고 나온다).
## phase = 물결 몫(0~1)만큼 어긋남.
static func wave_points(from: Vector2, to: Vector2, amp: float, wave_len: float, phase: float = 0.0) -> PackedVector2Array:
	var d := to - from
	var length := d.length()
	var pts := PackedVector2Array()
	if length < 1.0:
		return PackedVector2Array([from, to])
	var side := d.orthogonal() / length
	var waves := length / maxf(wave_len, 1.0)
	var n := maxi(int(ceil(waves * WAVE_STEPS)), 4)
	for i in n + 1:
		var k := float(i) / n
		var off := amp * sin(TAU * (k * waves + phase)) * sin(PI * k)
		pts.append(from + d * k + side * off)
	return pts
