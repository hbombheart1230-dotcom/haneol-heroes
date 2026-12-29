class_name CounterBlades
extends RefCounted
## 울돌목 사방 검기(뻗는 검)와 해룡참 칼 갈래가 쏘는 관통 검기 (CounterSlashSkill에서 뗌: 400줄 규칙). 값은 모두 s(기술)의 blade_* 자료.


## 사방 검기 n개 (빈 값 = radial_blades, 큰 변형; 해룡참 칼 갈래 간판도 부른다). 반환: 쏜 수.
## art: 있으면 곧은 획 대신 이 그림 (해룡참 완성의 초승달 검기). look_k: 굵기·밝기 배율 (해룡참 검기 폭풍은 용보다 한 단계 약하게, astra 12-19).
static func fire(s: CounterSlashSkill, ctx: SkillContext, n: int = -1, look_k: float = 1.0, trail_px: float = -1.0,
		art: Texture2D = null, art_size: Vector2 = Vector2.ZERO, tint: Color = Color.WHITE) -> int:
	var count := s.radial_blades if n < 0 else n
	var from := ctx.player.global_position if ctx.player else Vector2.ZERO
	var aim := SkillAim.cone_dir(ctx, from) if count > 0 else Vector2.RIGHT
	for i in count:
		var dir := blade_dir(s, aim, i, count)
		var p := ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
			pr.direction = dir
			pr.speed = 760.0
			pr.lifetime = s.blade_life
			pr.trail_len = s.blade_trail_px if trail_px < 0.0 else trail_px
			pr.trail_color = s.blade_trail_color
			pr.emerge_px = s.blade_emerge_px + [0.0, 0.1, 0.05][i % 3] * s.radius  # 나오는 자리를 앞뒤로 엇갈려 부채살처럼 붙지 않게 (astra)
			if look_k < 1.0:
				pr.modulate = Color(look_k, look_k, lerpf(look_k, 1.0, 0.3))
			pr.pierce = true
			pr.damage = s.blade_damage
			pr.knockback = s.blade_push
			pr.size_scale = 1.3
			if s.blade_art:  # 가늘고 짧은 먹 검기 한 획 + 흰 붓결 심 (사용자 12-22 "물방울 덩어리 별로": 물마루 그림 뺌)
				pr.art = s.blade_art
				pr.art_size = s.blade_art_size * Vector2(1.0, look_k * (0.85 if count > 2 and (i == 0 or i == count - 1) else 1.0))  # 양 끝은 가늘게 (가운데 전진 강조)
				pr.art_front = s.blade_art_front
				pr.wave_style = true
				pr.flicker = s.blade_flicker
			if art:
				pr.art = art
				pr.art_size = art_size
				pr.art_front = 0.4
				pr.modulate = tint
				pr.ghosts = 2
			elif tint != Color.WHITE:  # 곧은 획 머리에만 물빛 (순백 쐐기로 안 보이게). 자취는 modulate에 곱해지니 나눠 두어 29 색 그대로
				pr.modulate = tint
				pr.trail_color = Color(s.blade_trail_color.r / maxf(tint.r, 0.01), s.blade_trail_color.g / maxf(tint.g, 0.01), s.blade_trail_color.b / maxf(tint.b, 0.01), s.blade_trail_color.a))
		if p and s.blade_rake_hits > 1:  # 사방 검기도 지나가며 잘게 긁는다 (다다닥)
			var rake := WaveRake.attach(ctx, p, WaveRake.plan(s.blade_damage, s.blade_rake_hits, 2.0, s.blade_push, 0.35),
				s.blade_rake_interval, 24)
			rake.finale = false  # 멈춤은 반격 자신의 한 번만 (검기가 사라질 때 또 멈추지 않는다)
	return count


## 검기 i번째 방향: 겨눈 쪽 부채 s.blade_fan_deg를 count칸으로 나눈 칸 가운데. 360 이상이면 예전 사방 고르게.
static func blade_dir(s: CounterSlashSkill, aim: Vector2, i: int, count: int) -> Vector2:
	if s.blade_fan_deg >= 360.0:
		return Vector2.from_angle(aim.angle() + TAU * i / float(count))
	var half := deg_to_rad(s.blade_fan_deg) * 0.5
	var t := (float(i) + 0.5) / float(count)  # 칸 가운데 (8줄 ±52.5°, 2줄 ±30°)
	return Vector2.from_angle(aim.angle() + lerpf(-half, half, t))
