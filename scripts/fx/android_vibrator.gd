class_name AndroidVibrator
extends RefCounted
## 안드로이드 진동을 '미디어(게임)' 쓰임으로 낸다.
## 엔진의 Input.vibrate_handheld는 쓰임 없이 Vibrator.vibrate(effect)만 불러, 안드로이드가 게임 진동을
## '터치' 진동으로 친다. 그래서 폰의 터치 진동을 끈 사람은 "타격 진동"을 켜도 아무것도 못 느꼈다
## (S20 dumpsys: 판 내내 ignored_for_settings, 12-18). 안드로이드 13(API 33)부터 있는
## Vibrator.vibrate(effect, VibrationAttributes)로 USAGE_MEDIA를 붙인다. 그 아래 버전이나
## 자바 객체를 못 얻으면 false를 돌려주고, 부르는 쪽(Haptics.pulse)이 엔진 진동으로 낸다.
## 자바 호출은 엔진의 AndroidRuntime·JavaClassWrapper (FrameLogShare와 같은 방식).

## 미디어 쓰임이 있는 가장 낮은 안드로이드 (vibrate(effect, attributes)가 API 33).
const MIN_ANDROID := 13

## null = 아직 안 해 봄, false = 이 기기에선 못 씀, true = 준비됨.
static var _ready_state: Variant = null
static var _vibrator: Variant = null
static var _effects: Variant = null
static var _attrs: Variant = null


## 미디어 쓰임으로 진동했으면 true (못 쓰는 기기면 false → 엔진 진동으로).
static func pulse(ms: int, amplitude: float) -> bool:
	if not _prepare():
		return false
	var effect = _effects.createOneShot(ms, amplitude_byte(amplitude))
	if effect == null:
		return false
	_vibrator.vibrate(effect, _attrs)
	return true


## 이어진 무늬를 한 번에 (createWaveform). 못 쓰는 기기·실패면 false → 부르는 쪽이 하나씩 낸다.
static func wave(steps: Array) -> bool:
	if not _prepare():
		return false
	var w := waveform(steps)
	var effect = _effects.createWaveform(w[0], w[1], -1)
	if effect == null:
		return false
	_vibrator.vibrate(effect, _attrs)
	return true


## 무늬 → [길이들(ms), 세기들(0~255, 쉼은 0)]. 순수: 시험용.
static func waveform(steps: Array) -> Array:
	var ms: Array = []
	var amp: Array = []
	var t := 0
	for s: Array in steps:
		var at := roundi(float(s[0]) * 1000.0)
		if at > t:
			ms.append(at - t)
			amp.append(0)
		ms.append(int(s[1]))
		amp.append(maxi(amplitude_byte(float(s[2])), 1))
		t = maxi(at, t) + int(s[1])
	return [ms, amp]


## 세기 0~1 → 안드로이드 1~255 (엔진과 같은 반올림 내림; 0이면 기기 기본 세기 -1).
static func amplitude_byte(amplitude: float) -> int:
	var a := clampf(amplitude, 0.0, 1.0)
	if a <= 0.0:
		return -1
	return clampi(int(a * 255.0), 1, 255)


## 안드로이드 큰 버전 (예: "13" → 13, 못 읽으면 0). 순수: 시험용.
static func major_version(version: String) -> int:
	var head := version.strip_edges().get_slice(".", 0)
	return int(head) if head.is_valid_int() else 0


static func _prepare() -> bool:
	if _ready_state != null:
		return bool(_ready_state)
	_ready_state = false
	if OS.get_name() != "Android" or major_version(OS.get_version()) < MIN_ANDROID:
		return false
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var attrs_cls = JavaClassWrapper.wrap("android.os.VibrationAttributes")
	_effects = JavaClassWrapper.wrap("android.os.VibrationEffect")
	if activity == null or attrs_cls == null or _effects == null:
		return false
	_vibrator = activity.getSystemService("vibrator")
	_attrs = attrs_cls.createForUsage(attrs_cls.USAGE_MEDIA)
	if _vibrator == null or _attrs == null:
		return false
	_ready_state = true
	return true
