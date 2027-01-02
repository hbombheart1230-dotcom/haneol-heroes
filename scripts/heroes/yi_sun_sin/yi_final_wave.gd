class_name YiFinalWave
extends RefCounted
## 칼바람 막타 (35, 사용자 12-28 "차라리 29 막타가 훨 나아"): 29의 훑는 한 획(YiSweepStroke, 크기·각·굵기도 29 값) +
## 획이 정면을 지나는 순간 칼끝에서 떠나는 가는 흰 물결 한 줄 (잔 칼과 같은 재료, 벌어지고 얇아지며 길이 끝에서 풀어진다, 다 채움은 화면 밖까지).
## 판정: 훑는 획이 닿는 데는 그 순간, 그 너머는 흰 줄이 지날 때. 한 적은 한 번.

const EXIT_META := &"kal_exit_px"  ## 이 시전에서 그린 나가는 거리: 떠난 뒤 카메라가 움직여도 그린 만큼만 맞는다
const EASE := 1.6  ## YiBowStroke._arc_now의 가속


static func on(s: BladeStormSkill) -> bool:
	return s.look != null and s.look.crescent != null and s.look.crescent.tex_stroke and s.look.final_stroke_tex != null


## 막타(훑는 획이 정면을 지나는) 때: 흰 줄이 끝까지 가는 만큼 칼질 총 시간보다 앞선다. 짧은 모음도 두 번 휘두르고 당길 틈은 남긴다.
static func hit_total(s: BladeStormSkill, span: float) -> float:
	if not on(s) or s.is_line():
		return span
	var m := s.look.body_motion
	var least := 0.08 + YiCrescentFx.SWING_END + (m.pull_lead if m != null else 0.3)
	return minf(maxf(span - s.look.crescent.finale_early, least), span)


## 이 시전의 몸 동작 자료: 휘두름 간격만 step으로 (영웅·그림자 공통).
static func motion(s: BladeStormSkill, total: float) -> BodyMotionData:
	var m := s.look.body_motion.duplicate() as BodyMotionData
	m.blink_step = YiCrescentFx.step(s, total)
	if YiStormBurst.of(s):
		YiStormBurst.quicken(YiStormBurst.of(s), m)
	return m


## 29의 막타 한 획. pre = 완성의 먼저 스치는 가는 획도 (30, YiGrandFinish.storm).
static func finale(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float, pre := false) -> void:
	if pre:
		var small := sweep(ctx, s, center, dir, hit_in - s.look.crescent.pre_lead, YiCrescentFx.charge_step(s, hit_in))
		if small:
			small.side = -1.0
			small.w *= 0.5
			small.r1 *= 0.85
			small.trail_a *= 0.5
	var big := sweep(ctx, s, center, dir, hit_in)
	if s.look.body_motion != null and not s.is_line():
		YiBladeTurn.plan(ctx, big, hit_in, s.look.body_motion.pull_lead)
	_wave(ctx, s, center, dir, hit_in)


static func sweep(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float, step := -1) -> YiSweepStroke:
	var n := YiSweepStroke.spawn(ctx, s.look, s, center, dir, hit_in)
	if n:
		n.r1 = sweep_r(s) * s.look.final_stroke_len_k
		n.half = sweep_half(s)
		var l := s.look.crescent
		if step < 0:
			step = YiCrescentFx.charge_step(s, hit_in)
		n.w *= l.charge_thick[step]
		n.t_hold = l.sweep_stay.x * l.charge_stay[step]
		n.t_out = l.sweep_stay.y * l.charge_stay[step]
	return n


static func sweep_r(s: BladeStormSkill) -> float:
	return GrowthStep.k(s.look.crescent.sweep_r, s.vfx_level, 334.0)


static func sweep_half(s: BladeStormSkill) -> float:
	return deg_to_rad(minf(s.look.crescent.sweep_deg, s.cone_deg) if s.is_line() else s.look.crescent.sweep_deg) * 0.5


## 훑는 획이 닿는 적을 지금 맞힌다. 반환: 맞은 적 번호.
static func sweep_hits(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg_hit: Callable) -> Dictionary:
	var struck := {}
	for en in ctx.enemies_in_radius(center, sweep_r(s) * s.look.final_stroke_len_k):
		if sweep_touches(s, center, dir, en):
			struck[en.get_instance_id()] = true
			dmg_hit.call(en)
	return struck


## 막타가 부채 밖(옆·등 뒤) 졸병에게 주는 몫: 잔 칼이 안 닿던 데까지 훑으니 떼에게 갑자기 세지지 않게 (12-28). 정면과 대장·중장은 온몫.
static func side_k(s: BladeStormSkill, en: Enemy, center: Vector2, dir: Vector2) -> float:
	if not on(s) or s.in_cone(center, dir, en.global_position) or StrongestFoe.rank(en) >= 2:
		return 1.0
	var arr := s.look.crescent.side_share
	return arr[arr.size() - 1] if exits(s) and not arr.is_empty() else GrowthStep.k(arr, s.vfx_level, 1.0)


## 훑는 획이 이 적에 닿는가 (그림의 보이는 끝까지).
static func sweep_touches(s: BladeStormSkill, center: Vector2, dir: Vector2, en: Enemy) -> bool:
	var off := en.global_position - center
	return off.length() <= sweep_r(s) * s.look.final_stroke_len_k * s.look.crescent.sweep_tip_k + SkillContext.edge_of(en) \
		and (off.length_squared() < 1.0 or absf(dir.angle_to(off)) <= sweep_half(s) + 0.1)


## 흰 줄의 모양 [떠나는 거리, 끝의 현, 끝의 원호 반지름]. 거리에 비례해 통째로 커진다 (= 부채 폭만큼 벌어진다).
static func shape(s: BladeStormSkill, dir: Vector2) -> Array:
	var h := sin(deg_to_rad(s.cone_deg) * 0.5)
	var chord := 2.0 * s.radius * h
	var l := s.look.crescent
	return [minf(l.wave_from + 70.0 * maxf(-dir.y, 0.0), s.radius * 0.8), chord, chord * clampf(0.5 / maxf(h, 0.01), l.wave_round.x, l.wave_round.y)]


static func _wave(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	var l := s.look.crescent
	var out := exit_px(ctx, s, center, dir)
	ctx.set_meta(EXIT_META, out)
	var g := shape(s, dir)
	var sw := YiFinisherFrame.get_default().swing_hit.duplicate() as SwingStripData
	sw.draw = l.row_draw
	sw.peak_at = 1.0
	var step := YiCrescentFx.charge_step(s, hit_in)
	sw.hold = l.fly_time - l.row_draw + (0.4 if out > 0.0 else l.wave_hold)
	sw.dry = l.wave_dry
	YiCrescentFx._at(ctx, 0.0, hit_in, func(_parent: Node, age: float) -> void:
		var n := YiStormStrokes.crescent(ctx, s, sw, center, dir, 1.0, YiStormStrokes.wave_px(s) * l.charge_thick[step], g[1], s.radius)
		if n == null:
			return
		n.cres_ratio = float(g[2]) / maxf(g[1], 1.0)
		n.cres_sin = clampf(0.5 / maxf(n.cres_ratio, 0.01), 0.9, 0.9999)  # 번지는 바람: 흰 줄도 바로 옆까지 감는 반원 (맞는 자리 그대로)
		n.cres_chord0_k = float(g[0]) / s.radius
		n.cres_thin = l.wave_thin
		n.fly_r0 = g[0]
		n.fly_t = l.fly_time
		n.exit_px = out
		n._t = age
		n.z_as_relative = false
		n.z_index = 2)  # 적(0) 위, 순신(시전 6)보다는 아래


## 막타 순간에 부름: 훑는 획이 닿는 적은 지금, 나머지는 흰 줄이 그 자리를 지나는 때. 한 적은 한 번.
static func hits(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg_hit: Callable) -> void:
	var struck := sweep_hits(s, ctx, center, dir, dmg_hit)
	var out := float(ctx.get_meta(EXIT_META, 0.0)) if exits(s) else 0.0
	var g := shape(s, dir)
	var gen := CastLife.zone_of(ctx)
	for en in ctx.enemies_in_radius(center, s.radius + out):
		if struck.has(en.get_instance_id()):
			continue
		var inside := s.in_cone(center, dir, en.global_position) and en.global_position.distance_to(center) <= s.radius + SkillContext.edge_of(en)
		var t := arrive(s, g, en.global_position - center, dir, out, inside)
		if t < 0.0:
			continue
		var id := en.get_instance_id()
		TickDelay.after(ctx.player, t, func() -> void:
			var who: Enemy = instance_from_id(id) if is_instance_id_valid(id) else null
			if ctx.stopped or who == null or CastLife.over(ctx, gen):
				return
			var rel := who.global_position - center
			if rel.dot(dir) <= 0.0:  # 그새 등 뒤로 돌아간 적은 안 맞는다
				return
			if s.in_cone(center, dir, who.global_position) or absf(rel.dot(dir.orthogonal())) <= float(g[1]) * 0.5:  # 그새 옆으로 빠진 적은 안 맞는다
				var was := ctx.origin
				ctx.origin = center  # 맞는 쪽도 시전 자리에서 바깥으로 (그새 영웅이 내달렸어도)
				dmg_hit.call(who)
				ctx.origin = was)


## 흰 줄이 rel 자리를 지나는 때 (떠난 뒤 초, 안 닿으면 -1). inside = 길이 끝 안 부채 안 (끝에서라도 꼭 닿은 것으로).
static func arrive(s: BladeStormSkill, g: Array, rel: Vector2, dir: Vector2, out: float, inside: bool) -> float:
	var l := s.look.crescent
	var along := rel.dot(dir)
	var y := absf(rel.dot(dir.orthogonal()))
	if along <= 0.0 or (not inside and y > float(g[1]) * 0.5):
		return -1.0
	var rc: float = g[2]
	var over := along + rc - sqrt(maxf(rc * rc - y * y, 0.0)) - s.radius  # 길이 끝의 모양으로 더 나가야 하는 거리
	if over > 0.0:
		if inside:
			over = minf(over, out)
		if over > out:
			return -1.0
		return l.fly_time + (-1.0 + sqrt(1.0 + 12.0 * over / YiBowStroke.EXIT_V)) / 6.0
	var lo := float(g[0])
	var hi := s.radius
	for i in 12:  # 앞날 거리 r의 줄은 r에 비례한 같은 모양: 그 자리를 지나는 r을 반씩 좁혀 찾는다
		var r := (lo + hi) * 0.5
		var c := rc * r / s.radius
		if r - c + sqrt(maxf(c * c - y * y, 0.0)) < along:
			lo = r
		else:
			hi = r
	return l.fly_time * pow(clampf((hi - float(g[0])) / maxf(s.radius - float(g[0]), 1.0), 0.0, 1.0), 1.0 / EASE)


## 다 채움(넓게·많이 모두 가득): 흰 줄이 길이 끝(radius) 너머 겨눈 쪽 화면 밖까지 날아간다 (사용자 12-28).
static func exits(s: BladeStormSkill) -> bool:
	var lv := s.vfx_level
	return on(s) and not s.is_line() and SkillRows.packed(lv) and SkillRows.wide_of(lv) >= SkillRows.full() and SkillRows.many_of(lv) >= SkillRows.full()


## 길이 끝 너머로 더 나갈 거리 (화면 끝은 시전 때 카메라가 보는 곳까지 상한 1100, 거기에 줄의 처진 양 끝과 굵기를 더한다). 아니면 0.
static func exit_px(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2) -> float:
	if not exits(s) or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0.0
	var t := _edge(ctx, center, dir)
	var g := shape(s, dir)
	var sag := minf(float(g[2]) - sqrt(maxf(float(g[2]) * float(g[2]) - float(g[1]) * float(g[1]) * 0.25, 0.0)), YiStormRows.ROW_SAG * float(g[1]))  # 반원의 양 끝은 이미 화면 옆 밖이라 더 나갈 것 없다
	return maxf(minf(t + 60.0, 1100.0) + sag + YiStormStrokes.wave_px(s) - s.radius, 0.0)


## 시전 자리에서 겨눈 쪽 화면 끝까지의 거리 (화면을 모르면 INF).
static func _edge(ctx: SkillContext, center: Vector2, dir: Vector2) -> float:
	var vp := ctx.player.get_viewport()
	var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var t := INF
	if absf(dir.x) > 0.001:
		t = minf(t, ((r.end.x if dir.x > 0.0 else r.position.x) - center.x) / dir.x)
	if absf(dir.y) > 0.001:
		t = minf(t, ((r.end.y if dir.y > 0.0 else r.position.y) - center.y) / dir.y)
	return t


## 줄을 화면 안에 놓을 때 쓰는 거리: 시전 자리가 화면 밖이면 (시험·시뮬) INF = 자르지 않는다.
static func seen(ctx: SkillContext, center: Vector2, dir: Vector2) -> float:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return INF
	var vp := ctx.player.get_viewport()
	var at := vp.get_canvas_transform() * center
	return _edge(ctx, center, dir) if vp.get_visible_rect().grow(-1.0).has_point(at) else INF


## 겨눈 쪽을 가로지르는 화면 폭 (모르면 INF).
static func across(ctx: SkillContext, dir: Vector2) -> float:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return INF
	var size := (ctx.player.get_viewport().get_canvas_transform().affine_inverse() * ctx.player.get_viewport().get_visible_rect()).size
	return absf(dir.orthogonal().x) * size.x + absf(dir.orthogonal().y) * size.y
