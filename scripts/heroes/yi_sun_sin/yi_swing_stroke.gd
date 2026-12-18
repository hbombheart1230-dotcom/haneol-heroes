class_name YiSwingStroke
extends RefCounted
## 순신 효과 '사임당식' (12-18 사용자 '사임당식으로 전부'): 정리판과 같은 기술 그림(칼줄·초승달·물줄기·연타 띠·물길·검기)을
## 칼질 박자대로 그린다 — 맞기 직전까지 칠함 곡선으로 그어져 맞는 순간 가장 굵고 진하고, 맞은 뒤 꼬리부터 갉아지며 마른다
## (SwingStripData, VfxDecals.swing). 판정·피해는 각 기술 그대로 (그림만). 켜짐 = 스위치 '순신 효과' 사임당식 (기본).


static func on() -> bool:
	return YiFinisherFrame.get_default().is_brush()


## 기술 띠 하나: 사임당식이면 hit_in초 뒤 판정 순간에 다 칠해지게 (맞기 전 시간이 짧으면 그만큼만 칠하고, 바로 맞으면 그 순간 가득),
## 아니면 정리판 그대로 (Feedback.vfx_strip).
static func strip(ctx: SkillContext, tex: Texture2D, a: Vector2, b: Vector2, w: float, time: float, reveal: float,
		bright := 1.0, hit_in := 0.0) -> void:
	var f := YiFinisherFrame.get_default()
	if not on() or f.swing_hit == null:
		if hit_in <= 0.0 or ctx == null or ctx.player == null:
			Feedback.vfx_strip(tex, a, b, w, time, reveal, bright)
		else:
			_later(ctx, hit_in, func() -> void: Feedback.vfx_strip(tex, a, b, w, time, reveal, bright))
		return
	var sw := _drawn(f.swing_hit, minf(f.swing_hit.draw, maxf(hit_in, 0.0)))
	_later(ctx, hit_in - sw.draw, func() -> void: Feedback.vfx_swing(tex, a, b, w, bright, sw))


## 사방 검기 하나의 붓 꼬리 (사임당식): from에서 dir로 speed px/s, time초 나는 검기 머리를 따라가는 짧은 꼬리 (그림만, 머리는 투사체 그림).
static func blade(tex: Texture2D, from: Vector2, dir: Vector2, speed: float, time: float, w: float) -> void:
	var f := YiFinisherFrame.get_default()
	if not on() or f.swing_blade == null or tex == null:
		return
	Feedback.vfx_swing_follow(tex, from, dir, speed, time, speed * time * f.blade_tail_k, w * f.blade_w_k, 1.0, f.swing_blade)


static var _cache := {}


## draw초 동안 칠해지는 사본 (같은 값은 한 번만 만든다).
static func _drawn(base: SwingStripData, draw: float) -> SwingStripData:
	var d := snappedf(draw, 0.01)
	if is_equal_approx(d, base.draw):
		return base
	var key := "%d:%.2f" % [base.get_instance_id(), d]
	if not _cache.has(key):
		var sw := base.duplicate() as SwingStripData
		sw.draw = d
		_cache[key] = sw
	return _cache[key]


## 칼질 내내: 칼 i(gap × i초 판정)마다 그 칼이 든 몸 번쩍임 쪽(BladeStormFx.body와 같은 왼 → 오른 → 가운데)의 칼줄,
## 마지막 큰 칼(total초)은 큰 초승달이 판정 순간 peak가 되게 먼저 그어지기 시작.
static func kalbaram(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, n: int, gap: float) -> void:
	var f := YiFinisherFrame.get_default()
	var l := s.look
	if l == null or l.streak_tex == null or ctx.player == null:
		return
	var step := l.body_motion.blink_step if l.body_motion and l.body_motion.blink_step > 0.0 else 0.16
	var half := deg_to_rad(s.cone_deg) * 0.35
	var w0 := l.streak_w * GrowthStep.k(l.streak_w_by_stage, s.vfx_level)
	var per_blink := maxi(ceili(step / maxf(gap, 0.001)), 1)
	for i in n - 1:
		var hit_t := gap * i
		var b := floori(hit_t / step)
		var j := i - ceili(b * step / maxf(gap, 0.001))  # 이 번쩍임 안에서 몇째 칼
		var a := dir.rotated([-half, half, 0.0][b % 3])
		var mid := center + a * s.radius * 0.55
		var cross := a.orthogonal().rotated(0.55 if b % 2 == 0 else -0.55)
		var len := s.radius * l.streak_len_k.y
		var o := cross.orthogonal() * w0 * maxf(l.streak_bundle, 0.6) * (j - (per_blink - 1) * 0.5)
		var w := w0 * lerpf(0.85, 1.25, float(i) / maxf(n - 2, 1))
		var pa := mid + o - cross * len * 0.5
		var pb := mid + o + cross * len * 0.5
		if b % 2 == 1:  # 칼이 오가는 쪽: 번쩍임마다 긋는 방향이 바뀐다
			var tmp := pa
			pa = pb
			pb = tmp
		_later(ctx, hit_t - f.swing_cut.peak_t(), func() -> void:
			Feedback.vfx_swing(l.streak_tex, pa, pb, w, l.streak_bright, f.swing_cut))
	if l.final_tex and f.swing_final:
		var total := gap * (n - 1)
		_later(ctx, total - f.swing_final.peak_t(), func() -> void: _final(s, center, dir, f.swing_final))


## 끝 해일 띠를 쓰는가 (사임당식·정리판): 그러면 한 장 파도 그림은 숨김 (판정은 그대로).
static func wave_on() -> bool:
	var f := YiFinisherFrame.get_default()
	return f.swing_wave_tex != null and (f.swing_wave if on() else (f.clean_wave if f.mode == YiFinisherFrame.Mode.CLEAN else null)) != null


## 사임당식 끝 해일: 머리가 마지막 큰 칼(total초) 판정 순간 앞줄 적 너머에 닿아 가장 굵고 진하게, 그 전에 칠해지기 시작.
static func waves_ahead(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, total: float) -> void:
	var f := YiFinisherFrame.get_default()
	if f.swing_wave == null or not wave_on():
		return
	_later(ctx, total - f.swing_wave.peak_t(), func() -> void:
		for d in s.wave_dirs(dir):
			wave(s, center, d))


## 끝 해일 하나: 한 장 파도 그림 대신 물 띠가 영웅 → 앞줄 적 너머(wave_len px)를 꼬리 → 머리로 칠해지며 나아감
## (사임당식 swing_wave: 판정 순간 머리 도착, 정리판 clean_wave: 판정 순간부터 0.08초). 먹 윤곽 먼저, 물 띠 위에.
static func wave(s: BladeStormSkill, center: Vector2, dir: Vector2) -> void:
	var f := YiFinisherFrame.get_default()
	var sw := f.swing_wave if on() else f.clean_wave
	if sw == null or f.swing_wave_tex == null:
		return
	var w := f.swing_wave_w
	var b := center + dir * f.swing_wave_len
	Feedback.vfx_swing(f.swing_wave_tex, center, b + dir * w * 0.05, w * f.swing_wave_rim_k, f.swing_wave_rim_bright, sw)
	Feedback.vfx_swing(f.swing_wave_tex, center, b, w, 1.0, sw)


## BladeStormFx.final의 큰 초승달 자리 그대로, 사임당 방식으로.
static func _final(s: BladeStormSkill, center: Vector2, dir: Vector2, sw: SwingStripData) -> void:
	var l := s.look
	var side := dir.orthogonal()
	var w := l.final_w * GrowthStep.k(l.final_w_by_stage, s.vfx_level) * s.radius / 250.0
	for pair in GrowthStep.n(l.final_pairs_by_stage, s.vfx_level, 1):
		var o := dir * s.radius * l.final_pair_ahead * pair
		var x := GrowthStep.on(l.final_x_from_stage, s.vfx_level)
		for sgn: float in ([-1.0, 1.0] if x else [1.0]):
			var a := center + o + dir * s.radius * l.final_x.x + side * s.radius * l.final_x.y * sgn
			var b := center + o + dir * s.radius * l.final_x.z - side * s.radius * l.final_x.y * sgn
			Feedback.vfx_swing(l.final_tex, a, b, w * pow(0.8, pair), l.final_bright, sw)


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	if delay <= 0.0:
		fn.call()
	elif is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, delay, fn)
