class_name BladeLineShot
extends RefCounted
## 순신 칼바람 외줄기 막타 (32, 메인 12-26): 29 막타 그림(kalbaram_final_b)을 원래 가로세로 비율 그대로 칼끝(LINE_FROM)에서 line_len까지
## 날려 보낸다 (LINE_SPEED px/초, 크기·진하기 그대로, 끝에서 LINE_FADE초에 사라짐). 줄 위 적은 그림이 지나는 순간 맞는다 (그때 줄 밖이면 빗나감).
## 지나간 자리에 가는 먹 자국 한 줄이 0.15초 남는다. 앞 칼 셋(초승달)은 YiCrescentFx.line_place.

const LINE_FROM := 60.0
const LINE_SPEED := 2100.0
const LINE_FADE := 0.08
const ART_H := 0.73  ## 그림 높이 = 맞는 폭(line_w) × 이 값


static func fire(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int) -> void:
	var tex := s.look.final_stroke_tex if s.look != null else null
	var flight := (s.line_len - LINE_FROM) / LINE_SPEED
	if tex != null:
		var h := s.line_w * ART_H
		var sz := Vector2(h * float(tex.get_width()) / float(tex.get_height()), h)
		ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
			pr.direction = dir
			pr.speed = LINE_SPEED
			pr.lifetime = flight + LINE_FADE
			pr.pierce = true
			pr.damage = 0
			pr.knockback = 0.0
			pr.size_scale = 1.0
			pr.art = tex
			pr.art_size = sz
			pr.ignore_collisions = true
			pr.monitoring = false)
		if s.look.streak_tex != null:
			YiSwingStroke.strip(ctx, s.look.streak_tex, center + dir * LINE_FROM, center + dir * s.line_len, 9.0, 0.15, 0.0, 0.55)
	for en in ctx.enemies_in_radius(center, s.line_len + 40.0):
		var along := (en.global_position - center).dot(dir)
		if along < 0.0 or along > s.line_len:
			continue
		var who := en
		TickDelay.after(ctx.player, maxf(along - LINE_FROM, 0.0) / LINE_SPEED, func() -> void:
			if ctx.stopped or not is_instance_valid(who) or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			if not s.on_line(center, dir, who.global_position):
				return  # 비켜섰다
			ComboSteps.push_out(who, center, s.final_launch, s.final_knockback)
			ctx.hit(who, s._vs(who, dmg), true))
