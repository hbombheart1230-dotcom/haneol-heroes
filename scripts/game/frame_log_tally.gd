class_name FrameLogTally
extends RefCounted
## 끊김 기록용 바깥 일 세기 (폴드 홀로 선 51~93ms 멈칫의 까닭 가리기, 12-31): 진동 부름·새 소리 시작·화면 주사율.
## 틀마다 더하기 하나뿐이고 화면에는 아무것도 띄우지 않는다. 기록이 꺼져 있어도 더하기는 같다 (정수 하나).

## 마지막 진동 부름의 때 (마이크로초), 0 = 아직 없음.
static var vib_at_us := 0
static var vib_n := 0
static var snd_n := 0
## 3D 그림 화면(SubViewport) 크기를 바꾼 횟수와 마지막 때, 안드로이드에 물은 부름 가운데 이 틀에 가장 길었던 것 (마이크로초) — 40 폴드 멈칫.
static var view_at_us := 0
static var view_n := 0
static var java_us := 0
## 이번 1초 구간 합 (FrameLog가 1초마다 base 줄로 내고 비운다).
static var sec_vib := 0
static var sec_snd := 0


static func vib() -> void:
	vib_at_us = Time.get_ticks_usec()
	vib_n += 1
	sec_vib += 1


static func snd() -> void:
	snd_n += 1
	sec_snd += 1


static func view() -> void:
	view_at_us = Time.get_ticks_usec()
	view_n += 1


## 안드로이드 부름 하나가 끝났다 (from_us = 부르기 바로 앞 시각).
static func java(from_us: int) -> void:
	java_us = maxi(java_us, Time.get_ticks_usec() - from_us)


## 마지막 진동에서 지난 ms (5초 넘었거나 없으면 -1).
static func vib_ago_ms() -> int:
	return ago_ms(vib_at_us)


static func ago_ms(at_us: int) -> int:
	if at_us == 0:
		return -1
	var d := (Time.get_ticks_usec() - at_us) / 1000
	return d if d <= 5000 else -1


## 화면 주사율: 안드로이드로 넘어가는 호출이라 5초에 한 번만 묻고 둔 값을 쓴다 (느린 틀·base 줄이 새로 묻지 않게).
const HZ_EVERY_MS := 5000
static var _hz := 0.0
static var _hz_at_ms := -HZ_EVERY_MS


static func hz() -> float:
	var now := Time.get_ticks_msec()
	if now - _hz_at_ms >= HZ_EVERY_MS:
		_hz_at_ms = now
		_hz = DisplayServer.screen_get_refresh_rate()
	return _hz


## 새 판 시작 (FrameLog._ready): 앱을 안 껐다 켜도 앞 판 몫이 남지 않게 비운다.
static func reset() -> void:
	vib_at_us = 0
	vib_n = 0
	snd_n = 0
	view_at_us = 0
	view_n = 0
	java_us = 0
	sec_vib = 0
	sec_snd = 0
	_hz_at_ms = -HZ_EVERY_MS
