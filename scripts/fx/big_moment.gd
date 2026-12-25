class_name BigMoment
extends RefCounted
## 큰 순간 소리·진동·음악 낮춤 내기 (BigMomentData). 부르는 쪽: `if not BigMoment.fire(&"phase"): <예전 소리>`.
## 시뮬(GameTime.clock)·Feedback 없음이면 아무것도 안 한다.


## 그 순간을 낸다. replace 칸이면 true (부른 쪽은 예전 소리를 건너뛴다). 칸이 없으면 false.
static var _quiet_until := -INF


static func fire(id: StringName) -> bool:
	var d := BigMomentData.get_default().entry(id)
	if d.is_empty():
		return false
	if FeedbackAudio.probe.is_valid():
		FeedbackAudio.probe.call(StringName("moment:" + String(id)), 0.0, 1.0, 0.0, true)  # 시뮬에서도 (소리는 안 나도 자리는 보이게)
	var fb := Feedback.instance
	if fb == null or GameTime.clock.is_valid():
		return bool(d.get("replace", false))
	var slot := StringName(d.get("slot", &""))
	for s: Array in [] if slot != &"" and SoundSlots.play_key(slot) else d.get("snd", []):
		fb.play_db(StringName(s[0]), float(s[1]) if s.size() > 1 else 0.0, float(s[2]) if s.size() > 2 else 1.0)
	var h: Array = d.get("hap", [])
	if h.size() >= 2 and int(h[0]) > 0:
		HapticPlayer.request(fb, int(h[0]), float(h[1]), true)
		_quiet_until = Time.get_ticks_msec() / 1000.0 + BigMomentData.get_default().quiet_after
	var k: Array = d.get("duck", [])
	if k.size() >= 2:
		fb.duck_music(float(k[0]), 0.05, float(k[1]), 0.4)
	var fo: Array = d.get("focus", [])
	if fo.size() >= 2:
		SfxFocus.hold(float(fo[0]), float(fo[1]))
	return bool(d.get("replace", false))


## HapticPlayer.cue가 예전 값이 0인 상황(내닫기·반격·처치)에 쓸 한 번짜리 진동 (ms, 세기). 없으면 (0, 0).
static func pulse(id: StringName) -> Vector2:
	var h: Array = BigMomentData.get_default().entry(id).get("hap", [])
	return Vector2(float(h[0]), float(h[1])) if h.size() >= 2 else Vector2.ZERO


## 큰 순간 멈춤을 묶임에서 빼는가.
static func keep_stop() -> bool:
	return BigMomentData.get_default().keep_stops


## 평타 진동 (HitImpact.on_swing): 큰 순간 쉼 안이면 건너뛴다.
static func basic_hit(fb: Feedback, ms: int, amp: float) -> void:
	if Time.get_ticks_msec() / 1000.0 < _quiet_until:
		return
	fb.haptic(ms, amp)
