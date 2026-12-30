class_name FrameLogTally
extends RefCounted
## 끊김 기록용 바깥 일 세기 (폴드 홀로 선 51~93ms 멈칫의 까닭 가리기, 12-31): 진동 부름·새 소리 시작·화면 주사율.
## 틀마다 더하기 하나뿐이고 화면에는 아무것도 띄우지 않는다. 기록이 꺼져 있어도 더하기는 같다 (정수 하나).

## 마지막 진동 부름의 때 (마이크로초), 0 = 아직 없음.
static var vib_at_us := 0
static var vib_n := 0
static var snd_n := 0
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


## 마지막 진동에서 지난 ms (5초 넘었거나 없으면 -1).
static func vib_ago_ms() -> int:
	if vib_at_us == 0:
		return -1
	var d := (Time.get_ticks_usec() - vib_at_us) / 1000
	return d if d <= 5000 else -1
