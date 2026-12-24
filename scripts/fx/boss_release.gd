class_name BossRelease
extends RefCounted
## 대장의 원소가 몸에서 빠져나간다 (12-24): 쓰러질 때 크게 (BossFall), 기꺾에 작게 (BreakSlump.opened). 조각·색은 필살 끝(PilsalResult)과 같은 표.
## 그리기 +4 (뒤 기운, 앞 기운, 조각과 꼬리).


static func colour(e: Enemy) -> Color:
	return PilsalResult.palette(e).core


static func play(e: Enemy, size: float) -> void:
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.fx == null or e == null or not e.is_inside_tree() or e.sprite == null:
		return
	var d := BossFallData.get_default()
	var body := FrenzyAuraFx.body_of(e)
	var pal := PilsalResult.palette(e)
	var feet := Vector2(0, e.sprite.position.y + body.y / FrenzyAuraFx.BODY.y * FrenzyAuraFx.FEET)
	var host := e.get_parent()
	for i in 2:  # 몸 뒤의 큰 기운, 몸 앞의 낮은 기운
		var k := size * (1.0 if i == 0 else 0.5)
		var half := body.y * d.wide * 0.5 * (size if i == 0 else size * 0.8)
		var f := FlowTongue.make(host, pal, d.element_time * lerpf(0.7, 1.0, size), 0.1)
		if f == null:
			return
		var at := e.position + feet
		f.lay(at + Vector2(-half, 0), at + Vector2(half, 0), body.y * d.rise * k)
		f.z_index = 0 if i == 0 else 6
		if i == 0:
			host.move_child(f, e.get_index())
	var b := PilsalResult.bits(e, pal, 1.1)
	b.shards = roundi(b.shards * d.bits_mult * size)
	b.shard_px *= 1.35
	b.up *= 1.5
	var out := FlowBurstFx.play(fb.fx, b, e.global_position + feet - Vector2(0, body.y * 0.4), Vector2.UP, body.y * d.bits_reach * size)
	if out:
		out.z_index = 19
	fb.play(&"gugak_jing" if size >= 1.0 else &"gugak_buk", 0.0, 0.7)
