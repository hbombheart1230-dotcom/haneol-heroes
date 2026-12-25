class_name HapticPlayer
extends RefCounted
## 상황별 진동 내기. 지금은 늘 CHOICE 0(지금 그대로 = 예전 한 번짜리 진동): 설정 "진동 무늬 (시험)" 줄은
## 사용자가 가·나를 고르지 않아 12-09에 뺐다. HapticBook의 가·나 무늬는 데이터로 남겨 두고, CHOICE를 1·2로 바꾸면
## 그 무늬를 이어 낸다. 첫 진동은 Feedback.haptic의 간격 규칙(haptic_min_gap)을 따르고,
## 첫 진동이 나갔을 때만 나머지를 이어 낸다 (같은 무늬 안의 진동끼리는 간격 규칙에 막히지 않게).
## 이어지는 진동은 멈춤·느려짐(GameTime)·일시정지와 상관없이 실제 시간으로 나간다. 진동 끄기는 Haptics.pulse가 따른다.

const BOOK_PATH := "res://data/feel/haptic_book.tres"
static var _book: HapticBook
## 고정한 무늬 고르기 (0 지금 그대로 · 1 가 · 2 나). 저장·설정에서 읽지 않는다.
const CHOICE := 0


static func book() -> HapticBook:
	if _book == null:
		_book = load(BOOK_PATH) as HapticBook
		if _book == null:
			_book = HapticBook.new()
	return _book


## 지금 설정에서 그 상황의 무늬 (지금 그대로면 null).
static func chosen(id: StringName) -> HapticPattern:
	return book().pattern_for(id, CHOICE)


## 상황 id의 진동. 무늬를 골랐으면 무늬, 아니면 legacy_ms·legacy_amp 한 번 (0ms면 진동 없음).
## 진동(첫 진동)이 나갔으면 true.
static func cue(fb: Feedback, id: StringName, legacy_ms: int = 0, legacy_amp: float = 0.0) -> bool:
	if fb == null:
		return false
	var p := chosen(id)
	if p == null:
		if legacy_ms <= 0:  # 예전에 진동이 없던 상황 (내닫기·반격·처치): 큰 순간 시험판이면 그 한 번짜리
			var bm := BigMoment.pulse(id)
			return bm.x > 0.0 and fb.haptic(int(bm.x), bm.y)
		return fb.haptic(legacy_ms, legacy_amp)
	return play(fb, p)


## 무늬 하나를 낸다. 첫 진동이 나갔으면 true.
static func play(fb: Feedback, p: HapticPattern) -> bool:
	var s := p.steps() if p else []
	if s.is_empty():
		return false
	if fb:
		if not fb.haptic(int(s[0][1]), float(s[0][2])):
			return false
	elif not Haptics.pulse(int(s[0][1]), float(s[0][2])):
		return false
	var tree := Engine.get_main_loop() as SceneTree
	for i in range(1, s.size()):
		var st: Array = s[i]
		if tree == null:
			break
		tree.create_timer(float(st[0]), true, false, true).timeout.connect(_later.bind(int(st[1]), float(st[2])))
	return true


static func _later(ms: int, amp: float) -> void:
	Haptics.pulse(ms, amp)


## 맞음 (HurtCueData, 12-25): 간격 규칙과 상관없이 늘 나가는 두 박자 무늬, 그 뒤 rest초는 내 공격 진동이 쉰다.
## 예전엔 짧은 한 번(30ms×0.6)이라 마무리·반격과 구별되지 않고, 더 센 내 진동 0.12초 안이면 아예 안 나갔다.
static func hurt(fb: Feedback, big: bool) -> bool:
	var d := HurtCueData.get_default()
	var p := d.haptic_big if big else d.haptic
	var s := p.steps() if p else []
	if fb == null or s.is_empty():
		return false
	if Haptics.probe.is_valid():
		Haptics.probe.call(int(s[0][1]), float(s[0][2]))
	if not Haptics.wave(s):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	fb._last_haptic = now
	fb._last_haptic_power = int(s[0][1]) * float(s[0][2])
	fb._haptic_rest = now + (d.rest_big if big else d.rest)
	return true


## 맞음 진동 뒤 쉬는 중인가.
static func resting(fb: Feedback) -> bool:
	return fb != null and Time.get_ticks_msec() / 1000.0 < fb._haptic_rest


## 진동 하나 부탁 (Feedback.haptic): haptic_min_gap 안에 다시 오면 무시 (더 센 진동만 덮어씀, Haptics.passes_gap). 진동했으면 true.
## notice = 알림(필살 예고·우두머리 등장…): 맞은 뒤 쉼(hurt)에도 나간다. 그 밖(내 공격·내닫기·처치)은 쉰다.
static func request(fb: Feedback, ms: int, amplitude: float, notice: bool = false) -> bool:
	if Haptics.probe.is_valid():
		Haptics.probe.call(ms, amplitude)
	var now := Time.get_ticks_msec() / 1000.0
	if resting(fb) and not notice:
		return false
	if not Haptics.passes_gap(now - fb._last_haptic, fb.feel.haptic_min_gap, ms * amplitude, fb._last_haptic_power):
		return false
	if not Haptics.pulse(ms, amplitude):
		return false
	fb._last_haptic = now
	fb._last_haptic_power = ms * amplitude
	return true
