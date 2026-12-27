class_name BoltCatch
extends RefCounted
## 낙뢰의 벼락 하나가 정예부터의 큰 적을 아슬하게 빗나가지 않게 (32, 메인 12-27): 벼락은 스스로 떨어지는 기술이라 빗나감은 플레이어 몫이 아니다.
## 넓게 0~2장은 벼락의 원이 31보다 10px쯤 작아졌다. 그만큼 모자라 비껴간 벼락만 큰 적 쪽으로 당겨, 원의 끝이 몸에 닿게 한다 (LightningSkill.boss_catch).
## 크기·수·피해는 그대로다. 졸병의 모자람은 soldier_fill이 채운다.

const TOUCH := 0.5  ## 원의 끝이 몸에 이만큼(px) 들어온다


## 반경 r의 벼락이 떨어질 자리: 이미 큰 적에 닿거나, 당기는 거리보다 더 모자라면 spot 그대로. 끝 큰 벼락은 원이 큰 만큼 더 당긴다.
static func onto(l: LightningSkill, ctx: SkillContext, spot: Vector2, r: float) -> Vector2:
	if l.boss_catch.is_empty():
		return spot
	var most := l.boss_catch[mini(SkillGrowthData.get_default().wide_cards(l.vfx_level), l.boss_catch.size() - 1)] * r / maxf(l.splash_radius, 1.0)
	if most <= 0.0:
		return spot
	var short := INF
	var to := spot
	for en in ctx.enemies_in_radius(spot, r + most):
		if StrongestFoe.rank(en) == 0 or not FoeMark.here(en) or not StrongestFoe.seen(en):  # 숨었거나 화면 밖이면 당기지 않는다
			continue
		var gap := en.global_position.distance_to(spot) - r - SkillContext.edge_of(en)
		if gap < short:
			short = gap
			to = en.global_position
	return spot.move_toward(to, short + TOUCH) if short > 0.0 and to != spot else spot
