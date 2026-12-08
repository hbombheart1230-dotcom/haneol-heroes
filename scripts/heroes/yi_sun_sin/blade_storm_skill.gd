class_name BladeStormSkill
extends SkillDef
## 이순신 · 해일검기 '칼바람' (사용자 12-08 승인 "제자리에서 칼질 엄청 많이"): 그 자리에 서서 앞 부채 안을 모은 만큼
## 짧은 시간에 아주 많이 벤다. 잔 칼질 중 맞은 적은 제자리에 묶고 (넉백 없음), 마지막 엇갈린 큰 두 칼에서 크게 날리고
## 화면 안에서 부서지는 짧은 해일로 끝맺는다. 칼질 동안 무적·제자리 (Player.stand_left).
## 적 하나당 총 피해 = 예전 해일 물결 한 줄기와 같은 셈 (charge_scaling.damage_at(min_damage, max_damage)) → 잔 칼 / 마지막 칼로 나눔.
## 반격 부채 벰(CounterSkill)·SkillMultiHit·해일 칼선 붓 그림(HaeilCutData)·해일 부서짐 그림을 다시 쓴다. 그림은 BladeStormFx.

@export var min_damage: int = 14
@export var max_damage: int = 66
## 칼끝 반경 (성장 배율 hit_props "radius"로 커짐)과 부채 각.
@export var radius: float = 250.0
@export var cone_deg: float = 220.0
## 모은 만큼 (charge_scaling 곡선 k): 칼 수 x~y, 걸리는 시간 x~y초 (첫 칼 ~ 마지막 큰 칼).
@export var cuts: Vector2i = Vector2i(8, 18)
@export var cut_time: Vector2 = Vector2(0.6, 1.1)
## 마지막 큰 칼 몫 (나머지는 잔 칼에 고르게). 이름에 ratio/share가 들어 TapCombo.scaled_def가 키우지 않는다.
@export var final_share: float = 0.35
@export var final_knockback: float = 560.0
@export var final_launch: float = 0.0  # 0보다 크면 넉백 대신 날리기 px (ComboSteps.push_out은 둘 중 하나)
## 잔 칼에 맞은 적을 묶는 시간 = 칼 간격 × 이 값 (Enemy.stun: 우두머리는 무력화 게이지, 정예는 거듭 짧게 — EnemyStatus).
@export var hold_gaps: float = 2.5
## 칼질 동안 무적·제자리 (마지막 칼 뒤 이만큼 더).
@export var invuln_tail: float = 0.1
## 큰 변형 · 세 갈래 / 4단계 '하나 더': 끝 해일을 양옆으로 더 (쌍으로 퍼짐). 더한 해일만 피해 (총 피해 비교는 한 줄기 기준).
@export var extra_waves: int = 0
@export var spread_degrees: float = 24.0
@export var extra_wave_ratio: float = 0.35
## 갈래 변형 · 물길 (카드 개편 4a): 0보다 크면 끝 해일이 간 길에 물길이 이 시간(초) 남아 파도격이 따라 친다 (YiWaterPath).
@export var path_time: float = 0.0
@export var path_tex: Texture2D
## 끝 해일 (화면 안에서 짧게 나아가다 부서짐): 그림·크기·빠르기·수명. 크기는 반경 비례.
@export var finish_wave: Texture2D
@export var finish_wave_size: Vector2 = Vector2(154, 56)
@export var finish_scale: float = 2.4
@export var finish_speed: float = 420.0
@export var finish_life: float = 0.4
## 베는 동안 가장 가까운 적 무리 쪽으로 천천히 미끄러짐 (메인 12-09 '가': 흩어진 중간 우두머리 셋에 반경이 안 닿던 것).
## 가장 가까운 적이 칼끝(반경 × slide_reach_k) 밖일 때만, 그 적이 칼끝 안에 들 만큼 (최대 slide_px) 무리 쪽으로 칼마다 고르게.
## 이미 닿는 적이 있으면 제자리 (12씨앗 경보: 늘 무리 가운데로 미끄러지면 한산 30→44·명량 28→46으로 너무 쉬워짐, 12-09).
## 무리 = slide_seek 안 가장 가까운 적 둘레 slide_group px 안 적들의 가운데. 벽·걸을 곳 끝이면 멈춘다. 칼 자리도 몸을 따라간다.
@export var slide_px: float = 120.0
@export var slide_seek: float = 700.0
@export var slide_group: float = 220.0
@export var slide_reach_k: float = 0.8
## 칼선·끝 그림 (BladeStormFx).
@export var look: BladeStormLook


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var c := clampf(charge, 0.0, 1.0)
	var n := cut_count(c)
	var total := cut_total(c)
	var gap := total / float(n - 1)
	var center := ctx.player.global_position
	var dir := aim(ctx)
	var dmg := charge_scaling.damage_at(min_damage, max_damage, c) if charge_scaling else roundi(lerpf(min_damage, max_damage, c))
	var small := maxi(roundi(dmg * (1.0 - final_share) / float(n - 1)), 1)
	var last := maxi(dmg - small * (n - 1), 1)
	ctx.player.grant_invulnerability(total + invuln_tail)
	ctx.player.stand_left = maxf(ctx.player.stand_left, total + invuln_tail)
	ctx.player.facing = dir
	BladeStormFx.body(ctx, self, dir, total)
	var first := _cut(ctx, center, dir, 0, n, gap, small)
	var slide := {"step": slide_step(ctx, center, n), "stopped": false}
	for i in range(1, n):
		var kk := i
		TickDelay.after(ctx.player, gap * i, func() -> void:
			if not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			_slide(ctx, slide)
			var at := ctx.player.global_position
			if kk == n - 1:
				_final(ctx, at, dir, last, c)
			else:
				_cut(ctx, at, dir, kk, n, gap, small))
	return SkillRun.instant(first)


## 칼 한 번마다 미끄러질 몫 (from에서 가장 가까운 적 무리 쪽, 칼 n-1번에 나눠). 무리가 없거나 이미 가까우면 ZERO.
func slide_step(ctx: SkillContext, from: Vector2, n: int) -> Vector2:
	if slide_px <= 0.0 or n < 2:
		return Vector2.ZERO
	var near := Targeting.nearest(ctx.enemies(), from, slide_seek) as Node2D
	if near == null:
		return Vector2.ZERO
	var sum := Vector2.ZERO
	var cnt := 0
	for e in ctx.enemies():
		var en := e as Node2D
		if en and is_instance_valid(en) and en.global_position.distance_to(near.global_position) <= slide_group:
			sum += en.global_position
			cnt += 1
	var to := (sum / float(maxi(cnt, 1))) - from
	var go := minf(slide_px, from.distance_to(near.global_position) - radius * slide_reach_k)
	if go <= 1.0:
		return Vector2.ZERO
	return to.normalized() * go / float(n - 1)


## 한 칼만큼 미끄러짐: 벽에 닿으면 (move_and_collide) 그 뒤로는 멈춤, 걸을 수 있는 곳 밖이면 끝으로 당기고 멈춤.
func _slide(ctx: SkillContext, slide: Dictionary) -> void:
	var p := ctx.player
	var v: Vector2 = slide["step"]
	if slide["stopped"] or v == Vector2.ZERO or not p.is_inside_tree():
		return
	var want := p.global_position + v
	if p.move_and_collide(v) != null:
		slide["stopped"] = true
	if p.walk_area.size() >= 3:
		p.global_position = WalkArea.clamp_point(p.walk_area, p.global_position)
	elif p.arena_rect.has_area():
		p.global_position = p.global_position.clamp(p.arena_rect.position, p.arena_rect.end)
	if p.global_position.distance_to(want) > 1.0:
		slide["stopped"] = true


## 충전 c의 칼 수 (첫 칼 + 잔 칼 + 마지막 큰 칼).
func cut_count(c: float) -> int:
	var k := charge_scaling.k(c) if charge_scaling else clampf(c, 0.0, 1.0)
	return maxi(roundi(lerpf(cuts.x, cuts.y, k)), 2)


## 충전 c에서 첫 칼 ~ 마지막 큰 칼까지 걸리는 시간(초).
func cut_total(c: float) -> float:
	var k := charge_scaling.k(c) if charge_scaling else clampf(c, 0.0, 1.0)
	return lerpf(cut_time.x, cut_time.y, k)


func in_cone(center: Vector2, dir: Vector2, p: Vector2) -> bool:
	var off := p - center
	return off.length_squared() < 1.0 or absf(dir.angle_to(off)) <= deg_to_rad(cone_deg) * 0.5 + 0.15


## 잔 칼 한 번: 부채 안 적을 묶고 (넉백 없음) 작은 몫, 멈춤은 첫 칼만 (가운데는 흘려 다다닥).
func _cut(ctx: SkillContext, center: Vector2, dir: Vector2, k: int, n: int, gap: float, dmg: int) -> int:
	var hits := 0
	for en in ctx.enemies_in_radius(center, radius):
		if not in_cone(center, dir, en.global_position):
			continue
		_hold(en, k, gap, n)
		if ctx.hit(en, dmg, k == 0, HitReaction.Power.LIGHT):  # 잔 칼은 가벼운 반응 (넘어짐·먼지 없이 묶인 채 다다닥)
			BladeStormFx.tick(ctx, en, k, hits)
			BladeStormFx.flash(self, en, k + hits)
			hits += 1
	BladeStormFx.cut(ctx, self, center, dir, k, n)
	return hits


## 묶기 (멈춤(freeze)으로 묶으면 그림이 멈춘 채 번쩍임이 남아 크림색 실루엣이 된다, 시안 12-08 → 기절 규칙):
## 잡몹은 칼마다 짧게 이어 묶는다. 거듭 걸면 짧아지는 적(CcResist: 정예·중간 우두머리)은 첫 칼에 한 번 칼질 내내,
## 우두머리는 묶지 않는다 — 칼마다 걸면 CC 저항이 바닥나 4초 동안 다른 기절이 안 걸리고, 우두머리 무력화 게이지가
## 한 번에 9~16% 차 버린다 (검토 12-08).
func _hold(en: Enemy, k: int, gap: float, n: int) -> void:
	if en.data and en.data.is_boss:
		return
	if CcResist.applies(en):
		if k == 0:
			en.stun(gap * (n - 1) + gap * hold_gaps)
		return
	en.stun(gap * hold_gaps)


## 마지막 큰 칼: 엇갈린 두 칼 + 크게 날림 + 큰 멈춤 한 번, 화면 안에서 부서지는 짧은 해일 (세 갈래면 양옆으로 더).
func _final(ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int, c: float) -> void:
	for en in ctx.enemies_in_radius(center, radius * 1.1):
		if not in_cone(center, dir, en.global_position):
			continue
		ComboSteps.push_out(en, center, final_launch, final_knockback)
		ctx.hit(en, dmg, true)
	SkillMultiHit.finale(ctx)
	ctx.impact(center + dir * radius * 0.55, dir, radius * 0.6)
	BladeStormFx.final(ctx, self, center, dir)
	_finish_wave(ctx, center, dir, 0)
	for i in extra_waves:
		var side := 1.0 if i % 2 == 0 else -1.0
		var step := float(floori(i / 2.0) + 1)
		_finish_wave(ctx, center, dir.rotated(deg_to_rad(spread_degrees * step * side)),
			maxi(roundi(charge_scaling.damage_at(min_damage, max_damage, c) * extra_wave_ratio) if charge_scaling else 1, 1))
	if path_time > 0.0:  # 물길: 끝 해일이 간 길 (시작·끝·폭만 넘긴다)
		YiWaterPath.leave(ctx, center, center + dir * (radius + finish_reach()), radius * 0.5, path_time, path_tex)


## 끝 해일이 가는 거리(px).
func finish_reach() -> float:
	return finish_speed * finish_life


## 끝 해일 하나: dmg 0이면 그림만 (부딪힘 없음, 총 피해는 칼에 다 들어 있다).
func _finish_wave(ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int) -> void:
	if finish_wave == null:
		return
	var s := finish_scale * radius / 250.0
	ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
		pr.direction = dir
		pr.speed = finish_speed
		pr.lifetime = finish_life
		pr.pierce = true
		pr.damage = dmg
		pr.knockback = 0.0
		pr.size_scale = s
		pr.art = finish_wave
		pr.art_size = finish_wave_size
		pr.wave_style = true
		if dmg <= 0:
			pr.ignore_collisions = true
			pr.monitoring = false)


## 조준: 칼끝 반경까지의 부채 (영웅 발밑 기준 먹 꺾은선).
func aim_length(_c: float) -> float:
	return radius


func aim_width(_c: float) -> float:
	return 10.0


func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, _power: float = 1.0) -> bool:
	var pts := PackedVector2Array([Vector2.ZERO])
	var half := deg_to_rad(cone_deg) * 0.5
	for i in 13:
		pts.append(dir.rotated(lerpf(-half, half, i / 12.0)) * radius)
	pts.append(Vector2.ZERO)
	ChargeAim.draw_polyline_aim(canvas, pts, 6.0, c, d)
	return true
