class_name YiGrandFinish
extends Object
## 완성의 모습 (30, 메인 12-25 '발전시킨 쪽', 사용자 12-25 "자연스럽게 간지나게 사임당식 낙뢰식, 기본은 너무 바꾸지 말고"): 기술마다 grand 켜면 완성에만.
## 새 그림 없음 — 29의 칼붓 띠·용·훑기로, 그어짐 → 맞는 순간 가장 진함 → 꼬리부터 마름 (YiFinisherFrame.swing_hit).
## 한 번 꽂히는 것은 작은 것 → 숨 멈춤 → 하나. 피해 합은 29 큰 변형 그대로 (나누는 차례만).

## 울돌목: 가는 두 줄이 겨눈 적 위에서 엇갈리고 (초), 숨 멈춘 뒤 영웅을 지나 앞뒤로 뻗는 큰 줄 하나.
const LINE_AT: Array[float] = [0.0, 0.09, 0.3]
const LINE_DEG: Array[float] = [62.0, -58.0, 0.0]
const LINE_W: Array[float] = [0.7, 0.8, 1.7]
const LINE_LEN: Array[float] = [0.8, 0.8, 1.0]
const LINE_SHARE: Array[float] = [0.25, 0.25, 0.5]
const SMOOTH_SLICES := 36


## 붓획 하나: hit_in초 뒤 맞는 순간이 정점, 그 뒤 꼬리부터 마른다.
## smooth: 마를 때 조각으로 끊겨 모서리 각진 회색 조각이 남지 않게 (울돌목 완성 12-26) — 잘게 나눠 갉지 않고 꼬리부터 고르게 마른다.
static func stroke(ctx: SkillContext, tex: Texture2D, a: Vector2, b: Vector2, w: float, hit_in: float, smooth := false, fine := 0) -> void:
	if tex == null:
		return
	if YiSwingStroke.on():
		var sw := YiFinisherFrame.get_default().swing_hit
		if smooth:
			sw = sw.duplicate() as SwingStripData
			sw.slices = SMOOTH_SLICES
			sw.chew = 0.0
			sw.chew_edge = 0.0
			sw.tail_min = 0.0  # 끝이 세로로 뚝 잘리지 않고 뾰족하게 가늘어져 마른다
			sw.taper_out = maxf(sw.taper_out, 0.6)
		elif fine > 0:  # 미는 물살 (38): 토막을 잘게 이어
			sw = sw.duplicate() as SwingStripData
			sw.fine = fine
		YiSwingStroke.paint(ctx, sw, tex, a, b, w, 1.0, hit_in)
	else:
		Feedback.vfx_strip(tex, a, b, w, 0.35, 0.05, 1.0)


## 울돌목 완성: 이어 베기 세 번이 영웅을 지나는 긴 칼줄 셋. dmg = 세 번의 합. lead초 뒤 첫 줄이 맞는다.
static func lines(s: CounterSlashSkill, ctx: SkillContext, dmg: int, lead: float) -> void:
	var c := ctx.player.global_position
	var dir := s.cone_dir(ctx, c)
	var cross := c + dir * aim_dist(s, ctx, c, dir)  # 엇갈리는 자리 = 겨눈 적: 세 줄이 다 맞는다
	var bodies: Array[Vector2] = []  # 몸 = 그 벰이 때리는 쪽 안 (본 벰과 같은 BODY_IN)
	for d in LINE_DEG:
		bodies.append(dir.rotated(deg_to_rad(d) * CounterSlashSkill.BODY_IN))
	BodyMotion.blink(ctx.player, s, bodies, false, Callable(), s.body_px())
	ctx.player.grant_invulnerability(lead + LINE_AT[2] + 0.1)
	for i in 3:
		var ray := dir.rotated(deg_to_rad(LINE_DEG[i])) * (s.radius + s.ring_edge_px) * LINE_LEN[i]
		var w := s.cut_w * LINE_W[i]
		var share := maxi(roundi(dmg * LINE_SHARE[i]), 1)
		TickDelay.after(ctx.player, lead + LINE_AT[i], func() -> void:  # 그림 = 그 벰의 몸 쪽 한 획 (같은 붓, 그림 끝 = 맞는 끝)
			if not ctx.stopped and is_instance_valid(ctx.player):
				s.draw_stroke(ctx, c, dir, i, i == 2, deg_to_rad(LINE_DEG[i]), deg_to_rad(LINE_DEG[i - 1]) if i > 0 else -deg_to_rad(LINE_DEG[0])))
		var mid := cross if i < 2 else c
		# 그림은 CounterSlashSkill._cut의 마지막 벰 획 하나가 맡는다 (한 붓 규칙: 따로 긋는 줄 셋 없음). 여기는 맞히기만.
		TickDelay.after(ctx.player, lead + LINE_AT[i], func() -> void:
			if ctx.stopped or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			var reach := s.radius + s.ring_edge_px
			var half := deg_to_rad(s.cone_deg) * 0.5 + 0.15
			for en in ctx.enemies_in_radius(mid, ray.length()):
				if absf((en.global_position - mid).cross(ray.normalized())) > w * 1.2 + SkillContext.edge_of(en):
					continue
				var off := en.global_position - c  # 그림 끝 = 맞는 끝: 부채 안(닿는 끝까지)만 (32 판정 줄 줄임)
				if off.length() > reach or absf(dir.angle_to(off)) > half:
					continue
				if i == 2:
					ComboSteps.push_out(en, c, s.launch_px, s.knockback)
				ctx.hit(en, maxi(roundi(share * (s.follow_boss_k if en.data != null and en.data.is_boss else 1.0)), 1), i == 2))


## 겨눈 쪽 (±25도) 가장 가까운 적까지의 거리 (없으면 닿는 끝의 절반).
static func aim_dist(s: CounterSlashSkill, ctx: SkillContext, c: Vector2, dir: Vector2) -> float:
	var best := INF
	for en in ctx.enemies_in_radius(c, s.radius):
		var off := en.global_position - c
		if absf(dir.angle_to(off)) <= deg_to_rad(25.0):
			best = minf(best, off.length())
	return minf(best, s.radius) if best < INF else s.radius * 0.5


## 파도격 완성: 되짚는 벰이 흐린 띠 대신, 끝에서 영웅 쪽으로 되돌아오는 진한 물결 하나 (맞는 폭 그대로).
static func wave_back(s: PadoSkill, ctx: SkillContext, a: Vector2, b: Vector2, hit_in: float) -> void:
	stroke(ctx, s.vfx_impact.strip if s.vfx_impact else null, b, a, s.width + 2.0 * s.strip_edge_px, hit_in, false, s.band_fine)


## 칼바람 완성: 막타의 한 획 직전에 가는 획이 반대쪽에서 먼저 스치고 (작은 것 → 하나), 막타 획은 천천히 마른다. 그림만 (먼저 스치는 초승달의 피해는 BladeStormSkill._pre_cut).
static func storm(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, hit_in: float) -> void:
	if YiFinalWave.on(s):
		YiFinalWave.finale(ctx, s, center, dir, hit_in, true)
		return
	if s.look.crescent:
		YiCrescentFx.grand_last(ctx, s, center, dir, hit_in)
		return
	var small := YiSweepStroke.spawn(ctx, s.look, s, center, dir, hit_in - 0.16)
	if small:
		small.side = -1.0
		small.w *= 0.5
		small.r1 *= 0.85
		small.trail_a *= 0.5
	var big := YiSweepStroke.spawn(ctx, s.look, s, center, dir, hit_in)
	if big:
		big.w *= 1.15
		big.t_out *= 1.7
