class_name YiSwingStroke
extends RefCounted
## 순신 효과 '사임당식' (12-18 사용자 '그림은 정리판', 메인 '사임당 방식은 눈에 보이게 다'): 정리판이 그리는 그림 종류·자리·개수 그대로,
## 그리는 방식만 사임당 (saimdang_method.md): 띠는 사임당 띠(꼬리 → 머리 칠함 곡선, 머리 부풂·꼬리 0.75, 꼬리부터 마름),
## 터짐 그림은 StrokeReveal 사임당 칠함 + StrikePeak 부풂. 판정·피해는 각 기술 그대로. 켜짐 = 스위치 '순신 효과' 사임당식 (기본).


static func on() -> bool:
	return YiFinisherFrame.get_default().is_brush()


## 기술 띠 하나: 사임당식이면 사임당 띠 (brush_draw초 꼬리 → 머리 칠함 곡선, 판정 hit_in초 전부터; 머리 부풂·꼬리부터 마름),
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
	var lead := minf(f.brush_draw, maxf(hit_in, 0.0))  # 맞기 전 시간만큼 앞서 칠하기 시작 (없으면 맞는 순간부터 칠해짐)
	var life := f.brush_draw + maxf(time, f.brush_after)
	_later(ctx, hit_in - lead, func() -> void:
		Feedback.vfx_strip_painted(tex, a, b, w, life, f.brush_draw, bright, shadow, shadow_size))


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
