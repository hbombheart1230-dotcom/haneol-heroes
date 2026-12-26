class_name PilsalAnswerSpots
extends RefCounted
## 필살 답 물체를 어디에 세우나 (BossPilsalAnswer에서 나눔, 상태 없음): 멀리 세우는 답과 둘레에 세우는 답, 화면 안으로 넣기.


## 답 물체 자리.
static func spots(d: PilsalAnswerData, e: Enemy, sp: EnemySpawner) -> PackedVector2Array:
	if d.kind == PilsalAnswerData.Kind.FAR:
		var out := PackedVector2Array()
		var view := view_rect()
		if d.far_spread:
			var from := BossFlagFar.fight_center(e)
			for p in PilsalFarSpot.spread(from.lerp(e.global_position, 0.5), from, e.global_position, d,
					view.grow_individual(-45, -80, -45, -30)):  # 몸이 다 보이게 (화면 끝·위 글 띠에 안 걸림)
				out.append(sp.safe_point(p, p, 40.0, 160.0))
			return out
		var hero := MetaRef.valid(e.target) as Player
		if d.min_boss_px > 0.0 and hero:  # 대장 반대편 멀리 (소다 12-22)
			var at := PilsalFarSpot.pick(hero.global_position, hero.global_position - e.global_position, d.far_px, d.min_boss_px, view, PilsalPushPlan.space_of(e, hero), hero.global_position, AnswerView.reach(), AnswerView.strip())
			if at.is_finite():
				return PackedVector2Array([at])
		var mid := BossFlagFar.fight_center(e) if d.far_from_hero else BossFlagFar.center_of(sp, e)
		for p in BossFlagFar.points(mid, e.global_position, d.far_px, d.count):
			out.append(away_from(clamp_into(sp.safe_point(p, p, 40.0, 160.0), view), BossFlagFar.fight_center(e), d.hero_gap, view))  # 멀리 두되 화면 안 (12-17 영상: 280px 북수가 세로 화면 밖)
		return out
	return ring(e.global_position, e.body_radius * EnemySprite.look(e) * d.ring_mult + d.ring_px, d.count)


## 답 물체를 놓을 화면 안쪽 (여백 규칙은 AnswerView 한 곳). 카메라가 없으면 빈 사각.
static func view_rect() -> Rect2:
	return AnswerView.rect()


## 순수: p가 영웅에게 gap보다 가까우면 영웅에서 멀어지는 쪽으로 gap까지 밀고 다시 사각 안으로 (12-18: 화면 안에 넣다가 북수가 영웅 곁에 붙어 서 있기만 해도 베어짐).
static func away_from(p: Vector2, hero: Vector2, gap: float, r: Rect2) -> Vector2:
	var dv := p - hero
	if gap <= 0.0 or dv.length() >= gap:
		return p
	var dir := dv.normalized() if dv.length() > 1.0 else Vector2.UP
	var q := clamp_into(hero + dir * gap, r)
	if q.distance_to(hero) < gap * 0.8:  # 가장자리에 막히면 반대쪽으로
		q = clamp_into(hero - dir * gap, r)
	return q


## 순수: p를 사각 안으로 (빈 사각이면 그대로).
static func clamp_into(p: Vector2, r: Rect2) -> Vector2:
	if not r.has_area():
		return p
	return p.clamp(r.position, r.end)


## 순수: center 둘레 r에 n개, 위(머리 쪽)부터 고르게.
static func ring(center: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in maxi(n, 1):
		out.append(center + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / float(maxi(n, 1))) * r)
	return out
