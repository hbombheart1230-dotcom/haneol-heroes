class_name CritterBiteFx
extends RefCounted
## 풀벌레가 문 자리의 그림 (31, 메인 12-26 "부스러기가 너무 많다", 완성에서 그리기 312): 벌레 패로 늘어난 입이 저마다 흩어진 나비 조각과
## 먹 꽃을 찍던 것을 줄인다. 피해·속성 사건·떨림·소리는 그대로, 그림만. 패가 없으면 (perch 0) 예전 그대로.


## 조각 그림을 찍는 입인지: 작은 나비와 갈라진 나비는 안 찍고, 패가 있으면 큰 벌레의 첫 입과 마지막 입만. c.hits = 이 입까지 센 수.
static func crumbs(c: SummonCritter) -> bool:
	if c.little or c.spilled:
		return false
	return c.perch <= 0.0 or c.hits <= 1 or (c.bites > 0 and c.hits >= c.bites)


static func play(c: SummonCritter, t: Enemy) -> void:
	var s := c.ctx.skill
	var was := s.impact_art if s else true
	if s and not crumbs(c):
		s.impact_art = false
	c.ctx.impact(t.global_position)  # 문 자리에 매화 꽃잎
	if s:
		s.impact_art = was
	if c.bite_vfx and not c.little and not c.spilled:
		Feedback.vfx_burst(c.bite_vfx, t.global_position, t.global_position - c.global_position, 0)  # 작은 먹 꽃
