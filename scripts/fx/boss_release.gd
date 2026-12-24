class_name BossRelease
extends RefCounted
## 대장의 원소가 몸에서 빠져나간다 (12-24): 쓰러질 때 크게 (BossFall), 기꺾에 작게 (BreakSlump.opened). 조각·색은 필살 끝(PilsalResult)과 같은 표.
## 기운 = 광폭 기운 그대로 (몸 윤곽에서 피어오름, FrenzyAuraFx.release). 그리기 +4.


static func colour(e: Enemy) -> Color:
	return PilsalResult.palette(e).core


static func play(e: Enemy, size: float, wide: float = 1.0) -> void:
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.fx == null or e == null or not e.is_inside_tree() or e.sprite == null:
		return
	var d := BossFallData.get_default()
	var body := FrenzyAuraFx.body_of(e) / maxf(wide, 0.1)
	var pal := PilsalResult.palette(e)
	var el := BossFrenzyAura.element_of(e)
	if el and el.aura:
		FrenzyAuraFx.release(e, el.aura, d.element_time * lerpf(0.7, 1.0, size), lerpf(0.9, d.tall, size), wide)
	var b := PilsalResult.bits(e, pal, 1.1)
	b.shards = roundi(b.shards * d.bits_mult * size)
	b.up *= 1.4
	b.trail_time = 0.04
	var out := FlowBurstFx.play(fb.fx, b, e.global_position + Vector2(0, e.sprite.position.y), Vector2.UP, body.y * d.bits_reach * size)
	if out:
		out.z_index = 19
	fb.play(&"gugak_jing" if size >= 1.0 else &"gugak_buk", 0.0, 0.7)
