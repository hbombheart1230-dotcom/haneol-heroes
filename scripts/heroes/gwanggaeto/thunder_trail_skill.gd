class_name ThunderTrailSkill
extends SkillDef
## 광개토대왕 · 벽력돌파(가칭): 방금 돌격한 경로를 한 박자 뒤 천둥이 따라 내리친다.
## 천둥은 우르릉-쾅 (beats번, BeatHits): 가는 번개가 먼저 긁고 굵은 벼락이 크게. 총 피해는 그대로 나눔.

@export var delay: float = 0.3
@export var width: float = 110.0
## 띠 그림 폭에 더하는 적 몸(px, 양쪽 각각): 띠 폭 = 판정 폭 + 몸 둘 (강화 패 "넓은 벼락"이 보이게).
@export var strip_edge_px: float = 20.0
@export var damage: int = 35
## 대시 경로가 이보다 짧으면 바라보는 방향으로 이 길이를 쓴다.
@export var min_length: float = 200.0
## 길 번개 붓 획 (사용자 18.9 "2번·3번이 둘 다 둥근 원"): 쾅 때 길을 따라 꺾인 붓 번개를 한 번 더 긋는다 — 2번은 '줄'로 읽힌다.
@export var line_tex: Texture2D
@export var line_width: float = 70.0
@export var line_time: float = 0.6
@export_group("박자 (BeatHits, 우르릉-쾅)")
## 적마다 타수 (1이면 예전처럼 한 번에), 타 사이(초), 마지막 타 비중.
@export var beats: int = 2
@export var beat_interval: float = 0.12
@export var beat_last_weight: float = 2.0
@export var beat_sfx: StringName = &"mat_lightning"
@export_group("큰 변형 · 감전 지대")
## 0보다 크면 내리친 경로 가운데에 이 시간(초) 감전 지대가 남는다.
@export var field_time: float = 0.0
@export var field_damage: int = 6
@export_group("끌어모으기 (사용자 2026-11-29: 내닫은 뒤 끌어당기고 단단해짐)")
## 0보다 크면 벽력돌파가 나가는 순간 내닫은 길에서 이 거리(px) 안 적을 길 위 가장 가까운 점으로 끈다 (천둥이 모인 적에 맞는다).
@export var gather_radius: float = 0.0
## 끄는 거리 상한 (px). 끌기는 큰 기술 "크게 날리기"(ComboSteps.launch, 정해진 거리·곡선)를 그대로 쓴다:
## 적 knockback_scale × 갑옷 poise가 곱해져 무거운 적은 덜, 우두머리·갑옷 정예는 끌리지 않는다.
@export var gather_max_px: float = 160.0
## 끌어당긴 직후 단단해짐: brace_time초 받는 피해 × brace_mult (HeroBrace, 금빛 테두리). brace_invuln초 무적 (0이면 없음).
@export var brace_time: float = 0.0
@export var brace_mult: float = 1.0
@export var brace_invuln: float = 0.0
## 단단해짐 테두리 색 (알파 0 = 회피 금테 색 그대로). 사용자 고름 기다림 (추천: 벽력에 맞춘 푸른 흰빛).
@export var brace_rim_color: Color = Color(0, 0, 0, 0)
## 끌리는 방향 먹선 (적마다, 많으면 앞의 몇만).
@export var gather_line_color: Color = Color(0.08, 0.07, 0.12, 0.7)
@export var gather_lines_max: int = 8
## 끌기가 보이게 (사용자 2026-11-30 "끌어당기기가 안 보인다"): 먹선 굵기(px), 끌리는 동안 뜨는 높이(px),
## 끄는 순간 짧은 멈춤(초, 0이면 없음)과 소리 (비면 없음). 하나라도 끌었을 때만.
@export var gather_line_width: float = 4.0
@export var gather_lift_px: float = 0.0
@export var gather_stop: float = 0.0
@export var gather_sfx: StringName = &""
@export_group("끌린 뒤 천둥 (사용자 시험판 8: 끌리는 순간 다 죽어 끌림이 안 보임)")
## 켜면 천둥을 끌린 적이 다 내려앉은 뒤로 미룬다 (끌기 시간 = CombatFeelData big_push_hold + big_push_time).
## 내려앉는 순간 land_hold초 그 자리에 묶고(한데 모인 모습) 먹 고리(land_ring px)·멈춤(land_stop초), 그 뒤 land_gap초에 천둥.
## 끄면 예전대로 delay초에 친다. 끈 적이 없으면 늘 예전대로.
@export var wait_landing: bool = false
@export var land_gap: float = 0.12
@export var land_hold: float = 0.0
@export var land_ring: float = 0.0
@export var land_stop: float = 0.0
@export_group("내닫는 순간 먹 번개 (사용자 2026-12-04 숏폼 A)")
## 0보다 크면 내닫는 순간 길을 따라 먹 번개를 바로 긋는다 (천둥은 그대로 한 박자 뒤): 첫 1초가 비지 않게,
## 금 모래 바닥에서도 읽히게 검은 먹 몸 + 보라 번짐 테두리. 그림만 (판정·피해 없음).
@export var dash_ink_width: float = 0.0
@export var dash_ink_time: float = 0.5
@export var dash_ink_color: Color = Color(0.08, 0.06, 0.14, 0.95)
@export var dash_ink_edge: Color = Color(0.5, 0.36, 0.85, 0.55)
@export var dash_ink_edge_width: float = 1.7
@export var dash_ink_segments: int = 9
@export var dash_ink_jitter: float = 24.0
@export var dash_ink_shake: float = 0.0
@export var dash_ink_sfx: StringName = &""
@export_group("갈래 간판 · 벼락 길 (벼락 갈래 6장, 메인 12-16)")
## 0보다 크면 천둥이 칠 때 길 위에 낙뢰(차지 기술 LightningSkill)의 벼락을 이 수만큼 차례로 떨군다 (피해·그림은 낙뢰 데이터).
@export var path_bolts: int = 0
@export var path_bolt_beat: float = 0.08


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var b := ctx.player.global_position
	var a := ctx.player.dash_start_position()
	if a.distance_to(b) < min_length:
		a = b - ctx.player.facing * min_length
	ctx.foretell((a + b) * 0.5)  # 예고: 길 가운데로 번개 기운이 모인다
	if ctx.fx and not GwBrush.line(ctx, a, b, width * 0.15, 0.5, 0.0, vfx_impact):  # 사임당식: 옅은 붓 길이 그어짐
		ctx.fx.add_slash(a, b, width * 0.15, delay, Color(fx_color, 0.5))  # 예고: 옅은 번개 길
	ink_line(ctx, a, b)
	var pulled: Array = []
	gather(ctx, a, b, pulled)
	var run := TrailRun.new(self, ctx, a, b)
	if wait_landing and not pulled.is_empty():
		var f := Feedback.feel_data()
		run.pulled = pulled
		run.land_left = f.big_push_hold + f.big_push_time  # 끌림이 다 끝날 때
		run.left = maxf(run.land_left, 0.0)
	if GwBrush.on():  # 사임당식: 쾅(천둥) 순간이 정점이 되게 길 그림을 미리 긋기 시작
		GwBrush.thunder_path(ctx, self, a, b, run.left + (land_gap + land_hold if not run.pulled.is_empty() else 0.0)
			+ beat_interval * maxf(beats - 1, 0))
	return run


## 내닫는 순간 먹 번개 (dash_ink_width > 0). 반환: 그었는지 (시험).
func ink_line(ctx: SkillContext, a: Vector2, b: Vector2) -> bool:
	if dash_ink_width <= 0.0 or ctx.fx == null:
		return false
	if not GwBrush.bolt(ctx, a, b, dash_ink_width, 0.25, 0.0, vfx_impact):  # 사임당식: 먹 번개 붓획
		ctx.fx.add_bolt(a, b, dash_ink_width, dash_ink_time, dash_ink_color, dash_ink_segments, dash_ink_jitter, 1.0,
			dash_ink_edge, dash_ink_edge_width)
	if dash_ink_shake > 0.0:
		ctx.shake(dash_ink_shake)
	if dash_ink_sfx != &"" and Feedback.instance:
		Feedback.instance.play(dash_ink_sfx, 0.0)
	return true


## 끌어모으기 + 단단해짐. 끈 적 수를 돌려준다 (시험).
func gather(ctx: SkillContext, a: Vector2, b: Vector2, out: Array = []) -> int:
	var n := 0
	if gather_radius > 0.0:
		for en in BeatHits.alive(ctx.enemies_near_segment(a, b, gather_radius)):
			HeroCues.note_pull(en, ctx.skill)  # 끌기 판정에 듦 (요동 돌격 기병, 끌리지 않는 정예도)
			var to := Geometry2D.get_closest_point_to_segment(en.global_position, a, b) - en.global_position
			if to.length() < 1.0:
				continue
			ComboSteps.launch(en, to, minf(to.length(), gather_max_px), gather_lift_px)
			if not en.launch.active():  # 우두머리·갑옷 정예: 끌리지 않는다 (먹선도 없음)
				continue
			if ctx.fx and n < gather_lines_max and not GwBrush.line(ctx, en.global_position, en.global_position + to,
					gather_line_width, 0.1):
				ctx.fx.add_slash(en.global_position, en.global_position + to, gather_line_width, delay, gather_line_color)  # 끌리는 먹선
			out.append(en)
			n += 1
		if n > 0 and ctx.fx and not GwBrush.bolt(ctx, a, b, width * 0.12, 0.8, 0.0, vfx_impact):
			ctx.bolt(a, b, width * 0.12, delay, Color(fx_color, 0.6))  # 끄는 번개 줄
		if n > 0:
			ctx.hit_stop(gather_stop)  # 끄는 순간 묵직하게 (멈춤·쿵)
			if gather_sfx != &"" and Feedback.instance:
				Feedback.instance.play(gather_sfx, 0.0)
	if ctx.player:
		if brace_time > 0.0:
			ctx.player.brace.start(brace_time, brace_mult, brace_rim_color)
		if brace_invuln > 0.0:
			ctx.player.grant_invulnerability(brace_invuln)
	return n


## 굵은 벼락 (마지막 쾅, 또는 한 번에 칠 때).
## 벼락 갈래 간판: 길 a→b 위에 낙뢰 벼락 path_bolts개 (낙뢰가 다른 기술이면 없음). 반환: 맞을 적 수 (시험).
func path_strike(ctx: SkillContext, a: Vector2, b: Vector2) -> int:
	if path_bolts <= 0 or ctx == null or ctx.player == null or ctx.player.hero == null or ctx.player.hero.kit == null:
		return 0
	var l := ctx.player.hero.kit.charge as LightningSkill
	return l.bolts_along(ctx, a, b, path_bolts, path_bolt_beat) if l else 0


func thunder(ctx: SkillContext, a: Vector2, b: Vector2) -> void:
	if GwBrush.on():  # 사임당식: 길 그림은 cast에서 미리 그어져 지금이 정점 (GwBrush.thunder_path) — 여기선 기록만
		HeroLine.note(ctx.player, self, a, b)
	else:
		ctx.strip(a, b, width + 2.0 * strip_edge_px)  # 길을 따라 번개 줄기 (폭 = 판정 폭 + 적 몸 둘)
		if line_tex:
			Feedback.vfx_strip(line_tex, a, b, line_width, line_time, 0.05, 1.3)  # 길 붓 번개 (그림만)
		ctx.bolt(a, b, width * 0.5, 0.3, fx_color)
		light_bolts(ctx, a, b)
	ctx.impact(b, b - a)
	ctx.shake(0.25)


## 띠 빛 벼락 (vfx_impact.strip_light): 쾅 때 길 위 벼락 단계 수 (꼬리 → 머리 bolt_beat초 간격) + 길 끝 큰 벼락. 그림만. 반환: 벼락 수 (시험).
func light_bolts(ctx: SkillContext, a: Vector2, b: Vector2, hit_in := 0.0) -> int:
	var v := vfx_impact
	var sl := v.strip_light if v else null
	if sl == null or ctx.fx == null or not v.has_bolt() or not is_instance_valid(ctx.player):
		return 0
	var n := sl.bolt_count(vfx_level)
	var bs := LookDecor.bolt_style(v)
	var fx := ctx.fx
	if GwBrush.on():  # 사임당식: 벼락마다 그 박자에 정점이 되게 하늘 → 땅 붓 번개
		for i in n:
			GwBrush.sky(ctx, v, a.lerp(b, (i + 0.5) / n), sl.bolt_k, hit_in + sl.bolt_beat * i)
		if GrowthStep.on(sl.end_bolt_from_stage, vfx_level):
			GwBrush.sky(ctx, v, b, sl.end_k, hit_in + sl.bolt_beat * n)
		return n + int(GrowthStep.on(sl.end_bolt_from_stage, vfx_level))
	var drop := func(at: Vector2, k: float) -> void:
		if is_instance_valid(fx):
			fx.add_bolt(at + Vector2(0, -v.bolt_height), at, v.bolt_width * k, v.bolt_time, bs[0], v.bolt_segments,
				v.bolt_jitter, 1.0, bs[1], bs[2])
	for i in n:
		TickDelay.after(ctx.player, sl.bolt_beat * i, drop.bind(a.lerp(b, (i + 0.5) / n), sl.bolt_k))
	var big := GrowthStep.on(sl.end_bolt_from_stage, vfx_level)
	if big:
		TickDelay.after(ctx.player, sl.bolt_beat * n, drop.bind(b, sl.end_k))
	return n + int(big)


class TrailRun extends SkillRun:
	var skill: ThunderTrailSkill
	var ctx: SkillContext
	var a: Vector2
	var b: Vector2
	var left: float
	## 끌린 적 (wait_landing): 내려앉는 순간까지 남은 초 (음수면 이미 내려앉음·안 기다림).
	var pulled: Array = []
	var land_left: float = -1.0

	func _init(p_skill: ThunderTrailSkill, p_ctx: SkillContext, p_a: Vector2, p_b: Vector2) -> void:
		skill = p_skill
		ctx = p_ctx
		a = p_a
		b = p_b
		left = p_skill.delay

	## 구역 넘기 전 (ZoneHop → SkillCaster.cancel_runs)·영웅이 쓰러지면: 아직 안 친 천둥과 끌린 적 묶기를 버린다
	## (넘은 뒤 새 구역에서 묶거나 치지 않게, 통합 검토 4f0bb8ab). 이미 친 뒤면 그만둘 것이 없다.
	func cancel() -> bool:
		if finished:
			return false
		pulled.clear()
		land_left = -1.0
		finished = true
		cancelled = true
		return true

	func tick(delta: float) -> bool:
		if not finished and (ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead()):
			cancel()
			return finished
		left -= delta
		if left > 0.0 or finished:
			return finished
		if land_left >= 0.0:  # 끌린 적이 막 내려앉았다: 묶고 한 박자 뒤 천둥
			land_left = -1.0
			left += skill.land_gap + skill.land_hold  # 넘친 시간(left ≤ 0)을 이어서
			_landed()
			if left > 0.0:
				return finished
		var targets := BeatHits.alive(ctx.enemies_near_segment(a, b, skill.width * 0.5))
		var pa0 := a
		var pb0 := b
		skill.play_beats(a, b - a, a.distance_to(b), func(p: float) -> Vector2: return pa0.lerp(pb0, p),  # 짜인 연출: 번개 길 따라, 쾅에 맞은 적마다 몸 위 호
			FxBeatPlay.hits_of(targets, skill.beat_interval * maxf(skill.beats - 1, 0)))
		if skill.beats <= 1:
			for en in targets:
				if ctx.hit(en, skill.damage):  # 실제로 맞은 적만 센다 (죽어서 지워지기 전인 적 제외)
					hits += 1
			skill.thunder(ctx, a, b)
		else:
			var rake := BeatHits.start(ctx, (a + b) * 0.5, targets, skill.damage, skill.beats, skill.beat_interval,
				skill.beat_last_weight, true, skill.beat_sfx)
			hits = targets.size()
			if not GwBrush.on():  # 사임당식은 가는 번개가 미리 그어지는 길 그림에 든다 (GwBrush.thunder_path)
				ctx.bolt(a, b, skill.width * 0.25, 0.18, Color(skill.fx_color, 0.8))  # 우르릉: 가는 번개
			ctx.shake(0.12)
			var s := skill
			var c := ctx
			var pa := a
			var pb := b
			rake.schedule_fx(skill.beat_interval * (skill.beats - 1), func() -> void: s.thunder(c, pa, pb))  # 쾅
		hits += skill.path_strike(ctx, a, b)
		if skill.field_time > 0.0:
			var z := DamageZone.new()
			z.ctx = ctx
			z.radius = maxf(a.distance_to(b) * 0.5, skill.width)
			z.duration = skill.field_time
			z.interval = 0.35
			z.damage = skill.field_damage
			z.color = skill.fx_color
			ctx.add_to_world(z, (a + b) * 0.5)
		finished = true
		return finished

	## 내려앉은 끌린 적을 land_hold초 묶고, 모인 가운데 먹 고리·멈춤.
	func _landed() -> void:
		var al := BeatHits.alive(pulled.filter(func(e: Variant) -> bool: return is_instance_valid(e)))
		if al.is_empty():
			return
		var mid := Vector2.ZERO
		for en: Enemy in al:
			mid += en.global_position
			if skill.land_hold > 0.0:
				en.hold(skill.land_hold)
		mid /= al.size()
		if skill.land_ring > 0.0 and ctx.fx:
			ctx.fx.add_ring(mid, skill.land_ring, maxf(skill.land_hold, 0.2), Color(0.08, 0.07, 0.12, 0.8))
		if skill.land_stop > 0.0:
			ctx.hit_stop(skill.land_stop)
