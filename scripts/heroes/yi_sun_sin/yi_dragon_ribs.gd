class_name YiDragonRibs
extends Object
## 해룡참 많이 (30, 사용자 12-25 "마릿수를 늘리던지"): 한 번 휘두를 때 작은 용이 한 장에 한 마리씩 더, 부챗살처럼 나란히 앞으로 뻗는다.
## 큰 용 하나가 부채를 휘감는 것은 그대로. 둘째부터 작고 옅게 (HaeryongSkill.beat_look), 세기는 절반 (beat_ratio), 멈칫·흔들림은 첫 칼만.

## 용 그림 굵기 (큰 용 대비 beat_look에 더 곱하는 배율), 부챗살이 벌어지는 몫 (부채 폭 대비), 뻗는 시간(초).
const THIN := 0.7
const SPREAD := 0.8
const TIME := 0.18


## 더해진 용 s.beats - 1마리. 반환: 띄운 수 (시험).
static func play(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> int:
	var n := s.beats - 1
	if n <= 0:
		return 0
	var half := deg_to_rad(s.fan_deg()) * 0.5 * SPREAD
	var at := angles(n, half)
	for i in n:
		var look := s.beat_look_of(i + 1)
		var fx := InkDragonFx.spawn(ctx, YiFinisherFrame.get_default().clean_dragon, center, dir.rotated(at[i]),
			(s.fan_reach() + s.ring_edge_px) * lerpf(1.0, look, 0.35), s.fan_deg(), s.vfx_level)
		if fx:
			fx.data = fx.data.duplicate() as InkDragonData
			fx.data.sweep_time = TIME
			fx.ray = true
			fx.side = 1.0 if fx.dir.x >= 0.0 else -1.0
			fx.size_k *= look * THIN
			fx.modulate.a = lerpf(0.5, 1.0, look)
		s.rib_hit(ctx, center, dir, s.beat_interval * (i + 1) * 0.5)
	return n


## 부챗살 각도: 고르게 벌리고, 큰 것이 가운데 가까이 오게 (겨눈 쪽 기준 rad).
static func angles(n: int, half: float) -> Array[float]:
	var out: Array[float] = []
	for i in n:
		out.append(lerpf(-half, half, (i + 0.5) / float(n)))
	out.sort_custom(func(a: float, b: float) -> bool: return absf(a) < absf(b) - 0.001 or (absf(absf(a) - absf(b)) <= 0.001 and a < b))
	return out
