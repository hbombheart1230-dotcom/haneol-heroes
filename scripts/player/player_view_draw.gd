class_name PlayerViewDraw
extends RefCounted
## 영웅 바닥·몸 그리기 (PlayerView._draw에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 대시 잔상(먹 번짐),
## 무게감 먹 그림자, 스프라이트가 없을 때 그리는 몸(두루마기·갓·검). v(PlayerView) 위에 그린다.


static func trail_color(v: PlayerView) -> Color:
	var ds := v.player.hero.dash_style if v.player.hero else null
	return ds.trail_color if ds else Ink.WATER


static func draw(v: PlayerView) -> void:
	if v.player == null:
		return
	var r := v.player.body_radius
	# 대시 잔상: 물빛 먹 번짐
	for i in (v._trail.size() if v.player.hero == null or v.player.hero.dash_style == null else 0):  # 회피 띠가 있으면 동그라미 자취 없음
		var a := float(i + 1) / float(v._trail.size() + 1)
		Ink.blob(v, v.to_local(v._trail[i]) + Vector2(0, -r * 0.4), r * (0.5 + 0.4 * a), Color(trail_color(v), 0.28 * a), i)
	var hd := v.player.hero
	if hd:  # 무게감 먹 그림자 (착지 순간 살짝 넓게)
		var spread := 1.0 + 0.25 * (v._land_left / maxf(hd.land_time, 0.001))
		var lift := maxf(-(v.position.y - BodyMotion.offset(v).y), 0.0)  # 순간이동 벰(BodyMotion)으로 위로 옮긴 몫은 뜬 게 아니다  # 구역 건너뛰기로 떠 있으면 그림자는 갑판에 남고 작아진다 (ZoneHop)
		var flat := not v.scale.is_equal_approx(Vector2.ONE)
		if flat:  # 눌리거나 늘어난 것은 몸뿐: 그림자는 땅에 제 모양 그대로
			v.draw_set_transform_matrix(Transform2D(v.transform.x, v.transform.y, Vector2.ZERO).affine_inverse())
		Ink.weight_shadow(v, Vector2(0, r * 0.8 + lift), r * hd.shadow_scale * spread * clampf(1.0 - lift / 400.0, 0.4, 1.0), hd.shadow_alpha)
		if flat:
			v.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		Ink.shadow(v, Vector2(0, r * 0.8), r * 1.1)
	if v._sprite:
		return  # 몸은 스프라이트가 그린다
	var robe := v.player.hero.body_color if v.player.hero else Ink.INDIGO
	if v.player.is_dashing():
		robe = Ink.WATER
	if v.player.skill_invuln_left() > 0.0 and not v.player.is_dashing():
		robe = Ink.GOLD  # 회피 무적: 금빛
	var hurt := v.player.hurt_time_left()
	if hurt > 0.0 and not v.player.is_dashing() and int(hurt * 20.0) % 2 == 0:
		robe = Ink.SEAL
	var sway := sin(v._t * 6.0) * 2.0 * minf(v.player.move_input.length(), 1.0)
	# 두루마기 (아래가 넓은 덩어리)
	Ink.blob(v, Vector2(sway * 0.5, -r * 0.2), r * 0.95, robe, 2.0, 0.14, 1.15)
	# 얼굴과 갓
	var head := Vector2(sway, -r * 1.25)
	v.draw_circle(head, r * 0.38, Color(0.95, 0.88, 0.76))
	Ink.blob(v, head + Vector2(0, -r * 0.12), r * 0.75, Ink.INK, 5.0, 0.05, 0.22)  # 갓 챙
	v.draw_circle(head + Vector2(0, -r * 0.32), r * 0.3, Ink.INK)  # 갓 모자
	# 검: 바라보는 방향으로 먹 획 + 푸른 날
	var hand := Vector2(0, -r * 0.4) + v.player.facing * r * 0.6
	var tip := hand + v.player.facing * r * 1.4
	Ink.stroke(v, hand, tip, 7.0, Ink.INK)
	v.draw_line(hand + v.player.facing * 4.0, tip, Color(0.75, 0.9, 1.0), 2.0)
