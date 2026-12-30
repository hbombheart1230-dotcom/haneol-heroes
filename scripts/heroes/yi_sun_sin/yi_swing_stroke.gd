class_name YiSwingStroke
extends RefCounted
## 순신 효과 '사임당식' (12-18 사용자 '그림은 정리판', 메인 '사임당 방식은 눈에 보이게 다'): 정리판이 그리는 그림 종류·자리·개수 그대로,
## 그리는 방식만 사임당 (saimdang_method.md): 띠는 사임당 띠(꼬리 → 머리 칠함 곡선, 머리 부풂·꼬리 0.75, 꼬리부터 마름),
## 터짐 그림은 StrokeReveal 사임당 칠함 + StrikePeak 부풂. 판정·피해는 각 기술 그대로. 켜짐 = 사임당식 띠 값이 있을 때 (12-20 스위치 접음).


static func on() -> bool:
	return YiFinisherFrame.get_default().is_brush()


## 기술 띠 하나: 사임당식이면 사임당 띠 (brush_draw초 꼬리 → 머리 칠함 곡선, 판정 hit_in초 전부터; 머리 부풂·꼬리부터 마름),
## 아니면 정리판 그대로 (Feedback.vfx_strip).
## shadow: 띠 밑 먹 그림자 (정리판과 같게, 사임당식은 칠해지기 시작할 때 같이).
static func strip(ctx: SkillContext, tex: Texture2D, a: Vector2, b: Vector2, w: float, time: float, reveal: float,
		bright := 1.0, hit_in := 0.0, shadow := Color(0, 0, 0, 0), shadow_size := 1.3, fine := 0) -> void:
	var f := YiFinisherFrame.get_default()
	if not on() or f.swing_hit == null:
		if hit_in <= 0.0 or ctx == null or ctx.player == null:
			Feedback.vfx_strip(tex, a, b, w, time, reveal, bright, shadow, shadow_size)
		else:
			_later(ctx, hit_in, func() -> void: Feedback.vfx_strip(tex, a, b, w, time, reveal, bright, shadow, shadow_size))
		return
	paint(ctx, fit_life(f.swing_hit, time, fine) if f.clean_life else f.swing_hit, tex, a, b, w, bright, hit_in,
		shadow if shadow.a > 0.0 else f.paint_ink, shadow_size if shadow.a > 0.0 else f.paint_ink_size)


static var _fit: Dictionary = {}


## fine: 토막을 잘게 이어 그린다 (SwingStripData.fine).
## 사임당 띠 sw를 맞은 뒤 정리판 수명 time초만 남게 (hold 20%·dry 80%), 정점 밝힘 없이. 같은 수명은 한 번만 만든다 (띠마다 새 자원 안 만듦).
static func fit_life(sw: SwingStripData, time: float, fine := 0) -> SwingStripData:
	if sw == null or time <= 0.0:
		return sw
	var key := "%d:%d:%d" % [sw.get_instance_id(), roundi(time * 1000.0), fine]
	if not _fit.has(key):
		var d := sw.duplicate() as SwingStripData
		d.hold = time * 0.2
		d.dry = time * 0.8
		d.fine = fine
		d.ink_peak = 0.0  # 정리판 밝기 그대로 (정점 더 밝힘 없음: 칼바람 잔 칼 흰 몫 20.14의 2.6배였음, 12-21)
		_fit[key] = d
	return _fit[key]


## 사임당 붓획 하나 (12-20 사용자 '사임당식 그리기 전부'): sw.draw초 동안 꼬리 → 머리로 칠함 곡선(1-(1-k)²)에 그어지며
## 굵기 swell.x → 1 (맞닿는 순간이 정점, 1.0 → 1.35배), 지나면 꼬리부터 갉아지며 마름. 차례 = 먹(밑 먹 윤곽, paint_ink_lead초 먼저)
## → 색(띠) → 빛(정점 밝기 ink_peak). hit_in: 맞닿을 때까지 남은 초 — 그만큼 앞서 칠하기 시작 (없으면 맞는 순간부터 그어짐).
static func paint(ctx: SkillContext, sw: SwingStripData, tex: Texture2D, a: Vector2, b: Vector2, w: float, bright: float,
		hit_in := 0.0, ink := Color(0, 0, 0, 0), ink_k := 1.3) -> void:
	var f := YiFinisherFrame.get_default()
	if sw == null or tex == null:
		return
	var start := hit_in - minf(sw.peak_t(), maxf(hit_in, 0.0))
	if ink.a > 0.0:  # 먹 먼저: 밑 먹 윤곽 (먹 그림자 층, 띠 수 상한을 쓰지 않음)
		_later(ctx, start - f.paint_ink_lead, func() -> void:
			Feedback.vfx_ink_strip(tex, a, b, w * ink_k, ink, sw.life(), sw.draw))
	_later(ctx, start, func() -> void: Feedback.vfx_swing(tex, a, b, w, bright, sw))


## 사임당식 노드 그림 (먹 용·울돌목 물살 가닥): brush_draw초 동안 굵기가 brush_grow로 부풀고, brush_after초 더 머물다 마른다.
## 정리판이면 그대로 (탁 나타났다 사라짐). 그림 종류·자리·개수·판정은 같다. 반환: 받은 노드 (이어 쓰기).
static func brush_node(fx: Node2D) -> Node2D:
	var f := YiFinisherFrame.get_default()
	if fx == null or not on():
		return fx
	fx.set(&"swell_to", f.brush_grow)
	fx.set(&"swell_in", f.brush_draw)
	fx.set(&"body_in", f.brush_draw)
	fx.set(&"body_keep", f.dragon_body_keep)  # 먹 용: 몸이 머리 뒤를 따라 그어짐 (다른 노드엔 없는 값이라 무시됨)
	fx.set(&"linger", f.brush_after + f.brush_node_extra)
	return fx


## 부풂 배율: t < into 동안 1 → to (칠함 곡선 1-(1-k)^2), 그 뒤 to. into 0이면 1.
static func swell(t: float, into: float, to: float) -> float:
	if into <= 0.0 or is_equal_approx(to, 1.0):
		return 1.0
	var k := clampf(t / into, 0.0, 1.0)
	return lerpf(1.0, to, 1.0 - (1.0 - k) * (1.0 - k))


## 끝 해일 띠를 쓰는가: 그러면 한 장 파도 그림은 숨김 (판정은 그대로).
static func wave_on() -> bool:
	var f := YiFinisherFrame.get_default()
	return on() and f.swing_wave_tex != null and f.swing_wave != null


## 사임당식 끝 해일: 머리가 마지막 큰 칼(total초) 판정 순간 앞줄 적 너머에 닿아 가장 굵고 진하게, 그 전에 칠해지기 시작.
static func waves_ahead(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2, total: float) -> void:
	var f := YiFinisherFrame.get_default()
	if f.swing_wave == null or not wave_on():
		return
	_later(ctx, total - f.swing_wave.peak_t(), func() -> void:
		for d in s.wave_dirs(dir):
			wave(s, center, d))


## 끝 해일 하나: 한 장 파도 그림 대신 물 띠가 영웅 → 앞줄 적 너머(wave_len px)를 꼬리 → 머리로 칠해지며 나아감
## (사임당식 swing_wave: 판정 순간 머리 도착). 먹 윤곽 먼저, 물 띠 위에.
static func wave(s: BladeStormSkill, center: Vector2, dir: Vector2) -> void:
	var f := YiFinisherFrame.get_default()
	var sw := f.swing_wave if on() else null
	if sw == null or f.swing_wave_tex == null:
		return
	var w := f.swing_wave_w
	var b := center + dir * f.swing_wave_len
	Feedback.vfx_swing(f.swing_wave_tex, center, b + dir * w * 0.05, w * f.swing_wave_rim_k, f.swing_wave_rim_bright, sw)
	Feedback.vfx_swing(f.swing_wave_tex, center, b, w, 1.0, sw)


## (외부 호출용)
static func later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	_later(ctx, delay, fn)


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	if delay <= 0.0:
		fn.call()
	elif is_instance_valid(ctx.player):
		TickDelay.after(ctx.player, delay, func() -> void:
			if not ctx.stopped:
				fn.call())
