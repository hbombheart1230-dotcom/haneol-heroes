class_name BladeStormFx
extends RefCounted
## 해일검기 '칼바람' 그림만 (BladeStormSkill이 부른다, 판정·피해 없음): 몸 순간이동 벰, 잔 칼줄, 타격 자국, 마지막 큰 칼·해일 부서짐.
## 값은 BladeStormLook (비면 그리지 않음).


## 칼질 동안 몸이 부채 안을 번쩍이며 벤다 (BodyMotion.blink, 멈칫 없이 — 큰 멈춤은 첫 칼·마지막 칼만).
## live: 거짓이면 영웅 몸은 그만 번쩍인다 (떠남 → 그림자 YiStormShadow가 이어 벤다).
static func body(ctx: SkillContext, s: BladeStormSkill, dir: Vector2, total: float, live := Callable()) -> void:
	var m := s.look.body_motion if s.look else null
	if m == null or ctx.player == null or m.blink_step <= 0.0:
		return
	if s.look:
		StageLookFx.play_growth(s.look.accents, s.vfx_level, ctx.player.global_position, dir, s.radius)
	var keep := s.body_motion
	s.body_motion = m
	BodyMotion.blink(ctx.player, s, body_dirs(s, m, dir, total), false, live)
	s.body_motion = keep


## 칼질 동안 몸이 번쩍일 쪽들 (blink_step초마다 하나, 영웅·그림자 공통).
static func body_dirs(s: BladeStormSkill, m: BodyMotionData, dir: Vector2, total: float) -> Array[Vector2]:
	var half := deg_to_rad(s.cone_deg) * 0.35
	var dirs: Array[Vector2] = []
	for k in maxi(floori(total / m.blink_step), 1):
		dirs.append(dir if (s.look and s.look.flurry) or s.is_line() else dir.rotated([-half, half, 0.0][k % 3]))  # 환영검무식: 앞만 보고 제자리
	return dirs


## 잔 칼에 맞은 적 하나: tick_every 칼마다, 그 칼의 첫 적에게만 접점 섬광·퍽 (SkillMultiHit). 맞은 적마다 찍으면
## 순신 타격 자국(붓 물보라)이 무리 수만큼 겹쳐 크림색 조각으로 쌓인다 (시안 12-08).
static func tick(ctx: SkillContext, en: Enemy, k: int, nth: int) -> void:
	var every := s_look_every(ctx)
	if nth == 0 and every > 0 and k % every == 0:
		SkillMultiHit.tick(ctx, en)


## 맞은 번쩍임 (한지 먹 번쩍임)은 적마다 flash_every 칼에 한 번, 짧게 (flash_time): 칼마다 켜거나 다 같이 켜면 묶인 무리가
## 크림색 실루엣으로 덮인다 (시안 12-08). slot = 칼 번호 + 그 칼에서 몇째로 맞았나 → 적마다 엇갈려 깜빡인다.
static func flash(s: BladeStormSkill, en: Enemy, slot: int) -> void:
	var l := s.look
	if l == null or l.flash_every <= 1:
		return
	en._flash = minf(en._flash, l.flash_time) if slot % l.flash_every == 0 else 0.0


static func s_look_every(ctx: SkillContext) -> int:
	var s := ctx.skill as BladeStormSkill
	return s.look.tick_every if s and s.look else 1


## 잔 칼 한 번의 칼줄: 부채 안 엇갈린 각·자리에 가는 흰 붓 줄 streaks_per_cut개 (황금비로 고르게 흩음).
## gap = 다음 칼까지 초, side = 완성의 옆 칼 (초승달만 읽는다).
## hit_in: 이 칼의 판정까지 남은 초 (사임당식은 미리 불러 판정 순간에 다 칠해지게, 정리판은 그만큼 늦게 = 같은 그림·자리).
static func cut(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, k: int, n: int, hit_in := 0.0, gap := 0.06, side := false) -> void:
	var l := s.look
	if l and l.crescent:
		YiCrescentFx.cut(ctx, s, center, dir, k, hit_in, gap, side)
		return
	if l == null or l.streak_tex == null:
		return
	if l.flurry:
		_flurry_cut(ctx, s, l, center, dir, k, hit_in)
		return
	var half := deg_to_rad(s.cone_deg) * 0.5
	var per := GrowthStep.n(l.streaks_by_stage, s.vfx_level, l.streaks_per_cut)
	var wk := GrowthStep.k(l.streak_w_by_stage, s.vfx_level)
	var w := l.streak_w * wk * lerpf(0.85, 1.25, float(k) / maxf(n - 1, 1))
	if l.streak_bundle > 0.0:  # 한 칼 = 한 방향 덩어리: 몸이 번쩍이는 쪽(왼 → 오른 → 가운데)에 나란한 굵은 줄
		var a := dir.rotated([-half, half, 0.0][k % 3] * 0.6)
		var mid := center + a * s.radius * 0.55
		var cross := a.orthogonal().rotated(0.55 if k % 2 == 0 else -0.55)
		var len := s.radius * l.streak_len_k.y
		if s.is_line():  # 외줄기: 영웅 앞에서 닿는 끝까지 길게 (가로 획은 화면 밖에 걸리고 맞는 줄보다 넓었다, 12-25)
			mid = center + a * s.radius * 0.5
			cross = a.rotated(0.05 if k % 2 == 0 else -0.05)
		var along := cross.orthogonal()
		for j in per:
			var o := along * w * l.streak_bundle * (j - (per - 1) * 0.5)
			YiSwingStroke.strip(ctx, l.streak_tex, mid + o - cross * len * 0.5, mid + o + cross * len * 0.5, w, l.streak_time,
				l.streak_reveal, l.streak_bright, hit_in, l.streak_shadow, l.streak_shadow_size)
		if GrowthStep.on(l.ghost_from_stage, s.vfx_level) and ctx and ctx.player:  # 잔상: 덩어리 양옆 ghost_gap_px 밖 가는 평행 두 줄, 조금 늦게
			var edge := w * l.streak_bundle * (per - 1) * 0.5 + w * 0.5 + l.ghost_gap_px
			for sgn: float in [-1.0, 1.0]:
				var g := mid + along * edge * sgn
				YiSwingStroke.strip(ctx, l.streak_tex, g - cross * len * 0.45, g + cross * len * 0.45, w * 0.45, l.streak_time * 2.0,
					l.streak_reveal, l.ghost_bright, hit_in + l.ghost_delay)
		return
	for j in per:
		var q := k * per + j
		var a := dir.rotated(lerpf(-half, half, fmod(q * 0.618034, 1.0)))
		var mid := center + a * s.radius * lerpf(0.3, 0.8, fmod(q * 0.381966 + 0.2, 1.0))
		var cross := a.orthogonal().rotated(0.55 if q % 2 == 0 else -0.55)
		var len := s.radius * lerpf(l.streak_len_k.x, l.streak_len_k.y, fmod(q * 0.7548, 1.0))
		YiSwingStroke.strip(ctx, l.streak_tex, mid - cross * len * 0.5, mid + cross * len * 0.5, w, l.streak_time, l.streak_reveal,
			l.streak_bright, hit_in, l.streak_shadow, l.streak_shadow_size)


## 외줄기 (32, 메인 12-26): 막타 한 획 = 칼끝에서 시작해 0.08초에 끝까지 뻗는 붓 획. 짙은 쪽빛 몸 + 밝은 날 한 줄, 앞(영웅 쪽)은 굵고
## 끝은 갈라지며, 판정 순간(hit_in) 뒤 먹이 뒤에서부터 마른다. 맞는 폭(LINE_W)과 보이는 폭이 같다. 그림만.
const LINE_INK := Color(0.02, 0.05, 0.16, 0.95)
const LINE_W := 66.0
const LINE_FROM := 70.0
static var _line_sw: SwingStripData = null


static func line_swing() -> SwingStripData:
	if _line_sw == null:
		var f := YiFinisherFrame.get_default()
		if f.swing_hit == null:
			return null
		_line_sw = f.swing_hit.duplicate() as SwingStripData
		_line_sw.draw = 0.08  # 칼끝에서 끝까지 순식간에
		_line_sw.peak_at = 0.95
		_line_sw.hold = 0.12
		_line_sw.dry = 0.4
		_line_sw.swell = Vector2(1.0, 0.5)
		_line_sw.taper_in = 0.0
		_line_sw.taper_out = 0.55  # 끝이 가늘어지며
		_line_sw.tail_min = 0.1
		_line_sw.along = Vector2(1.2, 0.6)  # 앞(영웅 쪽) 굵고 끝은 가늘게
		_line_sw.chew = 0.7  # 끝은 갈라져 마른다
		_line_sw.chew_edge = 0.25
		_line_sw.ink_peak = 0.0
	return _line_sw


static func line_blade(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in: float) -> void:
	var l := s.look
	if l == null or ctx == null:
		return
	var tex: Texture2D = l.final_stroke_tex if l.final_stroke_tex != null else l.streak_tex
	var sw := line_swing()
	if tex == null or sw == null:
		return
	var a := center + dir * LINE_FROM
	var b := center + dir * s.radius
	YiSwingStroke.paint(ctx, sw, tex, a, b, LINE_W, 0.45, hit_in, LINE_INK, 1.25)  # 짙은 쪽빛 몸 (밑 먹 윤곽 위에)
	YiSwingStroke.paint(ctx, sw, tex, a, b, LINE_W * 0.14, 2.2, hit_in)  # 밝은 날 한 줄


## 마지막 큰 칼: 부채를 가로지르는 엇갈린 큰 초승달 두 칼 + 해일 부서짐.
static func final(_ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, strips := true) -> void:
	var l := s.look
	if l == null:
		return
	if l.final_tex and strips:
		var side := dir.orthogonal()
		var w := l.final_w * GrowthStep.k(l.final_w_by_stage, s.vfx_level) * s.radius / 250.0
		for pair in GrowthStep.n(l.final_pairs_by_stage, s.vfx_level, 1):
			var o := dir * s.radius * l.final_pair_ahead * pair
			var x := l.final_x_from_stage < 0 or GrowthStep.on(l.final_x_from_stage, s.vfx_level)
			for sgn: float in ([-1.0, 1.0] if x else [1.0]):
				var a := center + o + dir * s.radius * l.final_x.x + side * s.radius * l.final_x.y * sgn
				var b := center + o + dir * s.radius * l.final_x.z - side * s.radius * l.final_x.y * sgn
				Feedback.vfx_strip(l.final_tex, a, b, w * pow(0.8, pair), l.final_time, l.final_reveal, l.final_bright)
	StageLookFx.play_growth(l.final_accents, s.vfx_level, center, dir, s.radius)
	if l.break_vfx:
		Feedback.vfx_burst(l.break_vfx, center + dir * s.radius * 0.55, dir, s.vfx_level)
	if l.final_spray:
		Feedback.vfx_burst(l.final_spray, center + dir * s.radius * 0.55, dir, s.vfx_level)
	if l.final_shake > 0.0:
		Feedback.shake(l.final_shake)


## 환영검무식 칼 하나 (BladeStormLook.flurry): 짧고 곧은 줄 하나. 사임당식은 hit_in초 뒤 판정 순간이 정점이 되게 미리 칠하기 시작
## (YiSwingStroke.paint, 0.24초), 정리판은 지금(명중 순간)부터 flurry_draw초에 칠한다.
## 자리·각도·기울기·길이는 칼 번호의 황금비 수열로 흩어 서로 엇갈린다 (VfxRng 없이 정해진 값 — 시뮬 결정성).
static func _flurry_cut(ctx: SkillContext, s: BladeStormSkill, l: BladeStormLook, center: Vector2, dir: Vector2, k: int,
		hit_in := 0.0) -> void:
	var spread := deg_to_rad(l.flurry_spread_deg)
	var off := lerpf(-spread, spread, fmod(k * 0.618034 + 0.11, 1.0))
	if k == 0:
		off = 0.0  # 첫 칼은 무리 가운데를 길게 (astra 12-19)
	elif l.flurry_side_every > 0 and k % l.flurry_side_every == l.flurry_side_every - 1:
		off = deg_to_rad(lerpf(l.flurry_side_deg.x, l.flurry_side_deg.y, fmod(k * 0.381966, 1.0))) * (1.0 if (k / l.flurry_side_every) % 2 == 0 else -1.0)
	var a := dir.rotated(off)
	var mid := center + a * s.radius * (0.55 if k == 0 else lerpf(l.flurry_at_k.x, l.flurry_at_k.y, fmod(k * 0.381966 + 0.27, 1.0)))
	var side := 1.0 if k % 2 == 0 else -1.0  # 좌상향·우상향 번갈아
	var tilt := side * l.flurry_tilt + lerpf(-l.flurry_tilt_jitter, l.flurry_tilt_jitter, fmod(k * 0.754878 + 0.5, 1.0))
	var cross := a.orthogonal().rotated(tilt)
	var len := s.radius * s.cut_len_k * (l.flurry_len_k.y if k == 0 else lerpf(l.flurry_len_k.x, l.flurry_len_k.y, fmod(k * 0.569840 + 0.3, 1.0)))
	var w := _flurry_w(s, l) * l.flurry_w_k
	_paint(ctx, l, mid - cross * len * 0.5, mid + cross * len * 0.5, w, l.flurry_time, l.flurry_draw, l.flurry_bright, hit_in)


## 환영검무식 막타 한 칼: 부채 앞을 비스듬히 가로지르는 크고 긴 곧은 줄 (막타 명중 순간부터).
## 사임당식 + final_stroke: 대신 영웅 → 앞으로 뻗는 큰 파도 모양 검기 한 획 (hit_in초 뒤 막타 판정 순간이 정점, 회색 그을음 먼저).
static func flurry_final(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, hit_in := 0.0) -> void:
	var l := s.look
	if l and l.crescent:
		YiCrescentFx.last(ctx, s, center, dir, hit_in)
		return
	if l and l.final_stroke and l.final_stroke_tex and YiSwingStroke.on() and l.final_sweep:  # 훑기 (12-21)
		YiSweepStroke.spawn(ctx, l, s, center, dir, hit_in)
		return
	if l and l.final_stroke and l.final_stroke_tex and YiSwingStroke.on():
		var f := YiFinisherFrame.get_default()
		var d := dir.rotated(l.final_stroke_tilt)
		YiSwingStroke.paint(ctx, f.swing_final, l.final_stroke_tex, center + d * 24.0, center + d * s.radius * l.final_stroke_len_k,
			l.final_stroke_w * GrowthStep.k(l.final_w_by_stage, s.vfx_level) / maxf(l.final_w_by_stage[0] if l.final_w_by_stage.size() > 0 else 1.0, 0.01),
			l.final_stroke_bright, hit_in, l.final_soot, l.final_soot_k)
		return
	if l == null or not l.flurry or (l.flurry_tex if l.flurry_tex else l.streak_tex) == null:
		return
	var side := dir.orthogonal()
	var half := s.radius * l.flurry_final_len_k * 0.5
	var mid := center + dir * s.radius * 0.6
	var along := side.rotated(-0.35)
	var w := _flurry_w(s, l) * l.flurry_final_w_k
	_paint(ctx, l, mid - along * half, mid + along * half, w, l.flurry_final_time, l.flurry_final_draw, l.flurry_final_bright, hit_in)


## 칼줄 굵기: flurry_w × 성장 단계 굵기 배율 (첫 단계 대비).
static func _flurry_w(s: BladeStormSkill, l: BladeStormLook) -> float:
	var k0 := l.streak_w_by_stage[0] if l.streak_w_by_stage.size() > 0 else 1.0
	return l.flurry_w * GrowthStep.k(l.streak_w_by_stage, s.vfx_level) / maxf(k0, 0.01)


static func _paint(ctx: SkillContext, l: BladeStormLook, a: Vector2, b: Vector2, w: float, time: float, draw: float, bright: float,
		hit_in := 0.0) -> void:
	var tex := l.flurry_tex if l.flurry_tex else l.streak_tex
	if YiSwingStroke.on():
		YiSwingStroke.paint(ctx, l.flurry_swing if l.flurry_swing else YiFinisherFrame.get_default().swing_hit, tex, a, b, w, bright, hit_in,
			l.flurry_shadow, l.flurry_shadow_size)
	else:
		Feedback.vfx_strip(tex, a, b, w, time, draw, bright, l.flurry_shadow, l.flurry_shadow_size)
