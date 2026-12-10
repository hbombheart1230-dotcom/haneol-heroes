class_name HapticPattern
extends Resource
## 진동 무늬 하나: 짧은 진동을 이어 붙인다 (안드로이드 vibrate_handheld는 길이·세기 한 번뿐이라).
## i번째 진동은 ms[i] 밀리초, 세기 amp[i]. 다음 진동은 앞 진동이 시작하고 gap_ms[i] 뒤에 시작한다.

## 설정 화면·시험에서 부르는 이름 (예: "징-징").
@export var label: String = ""
@export var ms: PackedInt32Array = PackedInt32Array()
@export var amp: PackedFloat32Array = PackedFloat32Array()
## 앞 진동 시작에서 다음 진동 시작까지 (ms.size() - 1 개).
@export var gap_ms: PackedInt32Array = PackedInt32Array()


## 진동 차례 (순수): [시작 초, 밀리초, 세기]의 배열. 빈 진동(0ms 이하)은 뺀다.
func steps() -> Array:
	var out: Array = []
	var t := 0.0
	for i in ms.size():
		if i > 0:
			t += maxf(0.0, (gap_ms[i - 1] if i - 1 < gap_ms.size() else 0)) / 1000.0
		if ms[i] > 0:
			out.append([t, ms[i], clampf(amp[i] if i < amp.size() else 0.5, 0.0, 1.0)])
	return out


## 무늬 전체 길이 (초): 마지막 진동이 끝나는 때.
func length() -> float:
	var s := steps()
	if s.is_empty():
		return 0.0
	return float(s[-1][0]) + int(s[-1][1]) / 1000.0
