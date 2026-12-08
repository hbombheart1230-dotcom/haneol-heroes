class_name BladeStormSkill
extends SkillDef
## 시안 (probe 가지만, 사용자 12-08 "제자리에서 칼질 엄청 많이"): 순신이 그 자리에 서서 모은 만큼 짧은 시간에 칼질을 아주 많이.
## 연타 중엔 맞은 적을 제자리에 묶고 (hold, 넉백 없음), 마지막 큰 한 칼에서 크게 날리고 화면 안에서 부서지는 짧은 해일로 끝맺음.
## 반격 부채 벰(CounterSkill._cut)·SkillMultiHit(다다닥 + 마지막 큰 멈춤)·해일 물결 그림을 다시 씀. 칼선은 FxLayer 붓 획만.

@export var radius: float = 250.0
@export var cone_deg: float = 220.0
@export var cuts_min: int = 8
@export var cuts_max: int = 18
@export var time_min: float = 0.6
@export var time_max: float = 1.1
@export var damage: int = 66
@export var final_share: float = 0.35
@export var final_knockback: float = 560.0
@export var final_launch: float = 40.0
@export var slash_color: Color = Color(0.85, 0.95, 1.0, 1.0)
@export var slash_color2: Color = Color(0.35, 0.65, 1.0, 1.0)
@export var slash_tex: Texture2D
## 잔 칼질 칼선 (가는 흰 붓 줄, 해일 칼선 곁줄 ink_streak). 큰 마지막 칼만 초승달 slash_tex.
@export var streak_tex: Texture2D
@export var streak_w: float = 18.0
@export var slash_w: float = 40.0
@export var slash_time: float = 0.2
@export var slash_reveal: float = 0.05
@export var break_vfx: SkillVfxData
@export var finish_wave: Texture2D
@export var finish_wave_size: Vector2 = Vector2(154, 56)
@export var finish_scale: float = 2.4
@export var finish_speed: float = 420.0
@export var finish_life: float = 0.4


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var c := clampf(charge, 0.0, 1.0)
	var n := maxi(roundi(lerpf(cuts_min, cuts_max, c)), 2)
	var total := lerpf(time_min, time_max, c)
	var gap := total / float(n - 1)
	var center := ctx.player.global_position
	var dir := aim(ctx)
	var small := roundi(damage * (1.0 - final_share) / float(n - 1))
	var first := _cut(ctx, center, dir, 0, n, gap, small)
	for k in range(1, n):
		var kk := k
		TickDelay.after(ctx.player.get_parent(), gap * k, func() -> void:
			if is_instance_valid(ctx.player):
				if kk == n - 1:
					_final(ctx, center, dir)
				else:
					_cut(ctx, center, dir, kk, n, gap, small))
	return SkillRun.instant(first)


func _in_cone(center: Vector2, dir: Vector2, en: Enemy) -> bool:
	return absf(dir.angle_to(en.global_position - center)) <= deg_to_rad(cone_deg) * 0.5 + 0.15


## 잔 칼질 한 번: 부채 안 적을 묶고 (넉백 없음) 작은 몫, 붓 칼선 하나 (부채 안 엇갈린 각·자리).
func _cut(ctx: SkillContext, center: Vector2, dir: Vector2, k: int, n: int, gap: float, dmg: int) -> int:
	var hits := 0
	for en in ctx.enemies_in_radius(center, radius):
		if not _in_cone(center, dir, en):
			continue
		en.hold(gap * 2.5)
		if ctx.hit(en, dmg, k == 0):
			hits += 1
			if k % 2 == 0:  # 타격 자국은 두 칼에 한 번 (붓 물보라가 쌓여 덮지 않게)
				SkillMultiHit.tick(ctx, en)
	if true:
		var half := deg_to_rad(cone_deg) * 0.5
		var a := dir.rotated(lerpf(-half, half, fmod(k * 0.618, 1.0)))
		var mid := center + a * radius * lerpf(0.35, 0.75, fmod(k * 0.37, 1.0))
		var cross := a.orthogonal().rotated(0.5 if k % 2 == 0 else -0.5)
		var L := radius * lerpf(0.45, 0.7, fmod(k * 0.53, 1.0))
		if streak_tex:  # 가는 흰 붓 칼줄 (Feedback.vfx_strip), 길게 부채를 가로지름
			Feedback.vfx_strip(streak_tex, mid - cross * L * 0.7, mid + cross * L * 0.7, streak_w * lerpf(0.8, 1.3, float(k) / n),
				slash_time, slash_reveal)
		else:
			ctx.fx.add_slash(mid - cross * L * 0.5, mid + cross * L * 0.5, 4.0, 0.2, slash_color if k % 3 != 2 else slash_color2)
	return hits


## 마지막 큰 한 칼: 부채를 가로지르는 두 큰 칼선 + 크게 날림 + 큰 멈춤, 화면 안에서 솟아 부서지는 짧은 해일.
func _final(ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	var dmg := roundi(damage * final_share)
	for en in ctx.enemies_in_radius(center, radius * 1.1):
		if not _in_cone(center, dir, en):
			continue
		ComboSteps.push_out(en, center, final_launch, final_knockback)
		ctx.hit(en, dmg, true)
	SkillMultiHit.finale(ctx)
	if true:
		var side := dir.orthogonal()
		for s: float in [-1.0, 1.0]:
			var a := center + dir * radius * 0.15 + side * radius * 0.9 * s
			var b := center + dir * radius * 0.95 - side * radius * 0.5 * s
			if slash_tex:
				Feedback.vfx_strip(slash_tex, a, b, slash_w * 2.6, slash_time * 1.8, slash_reveal * 1.5)
			else:
				ctx.fx.add_slash(a, b, 10.0, 0.35, slash_color)
	ctx.impact(center + dir * radius * 0.55, dir, radius * 0.6)
	if break_vfx:  # 해일 부서짐 (해일 칼선 마무리 그림 그대로)
		Feedback.vfx_burst(break_vfx, center + dir * radius * 0.55, dir, vfx_level)
	if finish_wave:
		ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
			pr.direction = dir
			pr.speed = finish_speed
			pr.lifetime = finish_life
			pr.pierce = true
			pr.damage = 0
			pr.knockback = 0.0
			pr.size_scale = finish_scale
			pr.art = finish_wave
			pr.art_size = finish_wave_size
			pr.wave_style = true)
