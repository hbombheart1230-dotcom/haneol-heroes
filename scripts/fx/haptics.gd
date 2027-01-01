class_name Haptics
extends RefCounted
## 타격 진동 (설정 "타격 진동"을 따른다). 안드로이드는 내보내기 설정의 VIBRATE 권한이 필요하다.

## 마지막 진동 요청 (테스트·진단용): [밀리초, 세기].
static var last: Array = []
## 진동 부탁을 엿보는 곳 (tools/audit/hurt_overlap_trace.gd·시험만 채운다): (밀리초, 세기). 간격 규칙에 버려지기 전에 불러 삼켜진 것도 보인다.
static var probe: Callable


static func pulse(ms: int = 30, amplitude: float = 0.5) -> bool:
	if not GameSettings.haptics_enabled or ms <= 0:
		return false
	last = [ms, amplitude]
	FrameLogTally.vib()
	var us := Time.get_ticks_usec()
	if not AndroidVibrator.pulse(ms, amplitude):  # 미디어(게임) 쓰임 — 터치 진동 설정에 막히지 않게
		Input.vibrate_handheld(ms, clampf(amplitude, 0.0, 1.0))
	FrameLogTally.java(us)
	return true


## 이어진 무늬 하나 (HapticPattern.steps: [시작 초, 밀리초, 세기]…). 안드로이드 13부터는 한 번의 부름으로 (박자가 틀에 안 흔들림),
## 그 밖은 첫 진동 + 실제 시간 타이머. 냈으면 true.
static func wave(steps: Array) -> bool:
	if not GameSettings.haptics_enabled or steps.is_empty():
		return false
	last = [int(steps[0][1]), float(steps[0][2])]
	FrameLogTally.vib()
	var us := Time.get_ticks_usec()
	var sent := AndroidVibrator.wave(steps)
	FrameLogTally.java(us)
	if sent:
		return true
	pulse(int(steps[0][1]), float(steps[0][2]))
	var tree := Engine.get_main_loop() as SceneTree
	for i in range(1, steps.size() if tree else 1):
		tree.create_timer(float(steps[i][0]), true, false, true).timeout.connect(pulse.bind(int(steps[i][1]), float(steps[i][2])))
	return true


## 더 센 진동이 간격을 뚫어도, 앞 진동에서 이만큼(초)은 지나야 한다 (한 프레임·몰아 처치에 진동이
## 겹겹이 나가던 것: S20 만주 판 진동 사이 50번 중 7번이 50ms 안, 가장 짧은 2ms, 12-18).
const OVERRIDE_MIN := 0.05


## 간격 규칙 (순수): 앞 진동에서 gap초가 지났거나, 이번 진동(ms × 세기)이 앞 것보다 세고 OVERRIDE_MIN이 지났으면 낸다.
## 예전엔 간격 안이면 늘 버려서, 4타(해룡참)가 누르는 순간 낸 약한 진동(15ms)이 0.1초 뒤 칼이 닿을 때의
## 센 진동(30ms)을 막았다 (폴드 7 0570b0b "4타가 진동이랑 타격감이 없다", PC 실측 13번 중 9번).
static func passes_gap(since: float, gap: float, power: float, last_power: float) -> bool:
	return since >= gap or (power > last_power and since >= OVERRIDE_MIN)
