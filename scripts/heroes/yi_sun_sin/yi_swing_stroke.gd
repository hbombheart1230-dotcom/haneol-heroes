class_name YiSwingStroke
extends RefCounted
## 순신 효과 '사임당식' (12-18 사용자 '그림은 정리판'): 정리판이 그리는 그림·크기·자리·개수 그대로, 시간 층만 — 맞기 직전까지 칠함 곡선으로 그어져 맞는 순간 가장 굵고 진하고, 맞은 뒤 꼬리부터 갉아지며 마른다
## (SwingStripData, VfxDecals.swing). 판정·피해는 각 기술 그대로 (그림만). 켜짐 = 스위치 '순신 효과' 사임당식 (기본).


static func on() -> bool:
	return YiFinisherFrame.get_default().is_brush()


## 기술 띠 하나: 사임당식이면 hit_in초 뒤 판정 순간에 다 칠해지게 (맞기 전 시간이 짧으면 그만큼만 칠하고, 바로 맞으면 그 순간 가득),
## 아니면 정리판 그대로 (Feedback.vfx_strip).
## shadow: 띠 밑 먹 그림자 (정리판과 같게, 사임당식은 칠해지기 시작할 때 같이).
static func strip(ctx: SkillContext, tex: Texture2D, a: Vector2, b: Vector2, w: float, time: float, reveal: float,
		bright := 1.0, hit_in := 0.0, shadow := Color(0, 0, 0, 0), shadow_size := 1.3) -> void:
	var f := YiFinisherFrame.get_default()
	if not on() or f.swing_hit == null:
		if hit_in <= 0.0 or ctx == null or ctx.player == null:
			Feedback.vfx_strip(tex, a, b, w, time, reveal, bright, shadow, shadow_size)
		else:
			_later(ctx, hit_in, func() -> void: Feedback.vfx_strip(tex, a, b, w, time, reveal, bright, shadow, shadow_size))
		return
	var sw := _drawn(f.swing_hit, minf(f.swing_hit.draw, maxf(hit_in, 0.0)), time)
	_later(ctx, hit_in - sw.draw, func() -> void:
		Feedback.vfx_swing(tex, a, b, w, bright, sw)
		if shadow.a > 0.0 and Feedback.instance and Feedback.instance.decals:
			Feedback.instance.decals.ink_shadow.add_strip(tex, a, b, w * shadow_size, shadow, sw.life()))


static var _cache := {}


## draw초 동안 칠해지는 사본, 맞은 뒤(머묾 + 갉아짐)는 정리판 띠 수명 after초와 같게 (12-18 '그림은 정리판':
## 맞은 뒤 화면에 남는 시간도 정리판과 같아 한 시각에 보이는 칼줄 수가 같다). 같은 값은 한 번만 만든다.
static func _drawn(base: SwingStripData, draw: float, after: float) -> SwingStripData:
	var d := snappedf(draw, 0.01)
	var t := snappedf(maxf(after, 0.02), 0.01)
	var key := "%d:%.2f:%.2f" % [base.get_instance_id(), d, t]
	if not _cache.has(key):
		var sw := base.duplicate() as SwingStripData
		sw.draw = d
		var k := t / maxf(base.hold + base.dry, 0.001)
		sw.hold = base.hold * k
		sw.dry = base.dry * k
		_cache[key] = sw
	return _cache[key]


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


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	if delay <= 0.0:
		fn.call()
	elif is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, delay, fn)
