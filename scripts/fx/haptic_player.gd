class_name HapticPlayer
extends RefCounted
## 상황별 진동 무늬 내기. 설정 "진동 무늬"(GameSettings.haptic_pattern)가 지금(0)이면 예전 한 번짜리 진동,
## 가·나면 HapticBook의 무늬를 이어 낸다. 첫 진동은 Feedback.haptic의 간격 규칙(haptic_min_gap)을 따르고,
## 첫 진동이 나갔을 때만 나머지를 이어 낸다 (같은 무늬 안의 진동끼리는 간격 규칙에 막히지 않게).
## 이어지는 진동은 멈춤·느려짐(GameTime)·일시정지와 상관없이 실제 시간으로 나간다. 진동 끄기는 Haptics.pulse가 따른다.

const BOOK_PATH := "res://data/feel/haptic_book.tres"
static var _book: HapticBook


static func book() -> HapticBook:
	if _book == null:
		_book = load(BOOK_PATH) as HapticBook
		if _book == null:
			_book = HapticBook.new()
	return _book


## 지금 설정에서 그 상황의 무늬 (지금 그대로면 null).
static func chosen(id: StringName) -> HapticPattern:
	return book().pattern_for(id, GameSettings.haptic_pattern)


## 상황 id의 진동. 무늬를 골랐으면 무늬, 아니면 legacy_ms·legacy_amp 한 번 (0ms면 진동 없음).
## 진동(첫 진동)이 나갔으면 true.
static func cue(fb: Feedback, id: StringName, legacy_ms: int = 0, legacy_amp: float = 0.0) -> bool:
	if fb == null:
		return false
	var p := chosen(id)
	if p == null:
		return legacy_ms > 0 and fb.haptic(legacy_ms, legacy_amp)
	return play(fb, p)


## 무늬 하나를 낸다 (설정 화면 미리 느끼기도 이것). 첫 진동이 나갔으면 true.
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
