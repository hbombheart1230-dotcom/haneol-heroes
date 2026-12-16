class_name BigMoment
extends RefCounted
## 큰 순간 소리·진동·음악 낮춤 내기 (BigMomentData). 부르는 쪽: `if not BigMoment.fire(&"phase"): <예전 소리>`.
## 시뮬(GameTime.clock)·Feedback 없음이면 아무것도 안 한다.


## 그 순간을 낸다. replace 칸이면 true (부른 쪽은 예전 소리를 건너뛴다). 꺼져 있으면 false.
static var _quiet_until := -INF


static func fire(id: StringName) -> bool:
	var d := BigMomentData.get_default().entry(id)
	if d.is_empty():
		return false
	var fb := Feedback.instance
	if fb == null or GameTime.clock.is_valid():
		return bool(d.get("replace", false))
	for s: Array in d.get("snd", []):
		fb.play_db(StringName(s[0]), float(s[1]) if s.size() > 1 else 0.0, float(s[2]) if s.size() > 2 else 1.0)
	var h: Array = d.get("hap", [])
	if h.size() >= 2 and int(h[0]) > 0:
		fb.haptic(int(h[0]), float(h[1]))
		_quiet_until = Time.get_ticks_msec() / 1000.0 + BigMomentData.get_default().quiet_after
	var k: Array = d.get("duck", [])
	if k.size() >= 2:
		fb.duck_music(float(k[0]), 0.05, float(k[1]), 0.4)
	return bool(d.get("replace", false))


## HapticPlayer.cue가 예전 값이 0인 상황(내닫기·반격·처치)에 쓸 한 번짜리 진동 (ms, 세기). 없으면 (0, 0).
static func pulse(id: StringName) -> Vector2:
	var h: Array = BigMomentData.get_default().entry(id).get("hap", [])
	return Vector2(float(h[0]), float(h[1])) if h.size() >= 2 else Vector2.ZERO


## 큰 순간 멈춤을 묶임에서 빼는가.
static func keep_stop() -> bool:
	var d := BigMomentData.get_default()
	return d.on and d.keep_stops


## 평타 진동 (HitImpact.on_swing): 큰 순간 쉼 안이면 건너뛰고, 평타 A/B(basic_hit_mode)를 건다. 꺼져 있으면 예전 그대로.
static func basic_hit(fb: Feedback, step: int, ms: int, amp: float, full_step: int = 3) -> void:
	var d := BigMomentData.get_default()
	if d.on:
		if Time.get_ticks_msec() / 1000.0 < _quiet_until:
			return
		if step < full_step:
			if d.basic_hit_mode == 1:
				return
			if d.basic_hit_mode == 2:
				ms = 6
				amp = 0.2
	fb.haptic(ms, amp)
