class_name EarphoneWatch
extends Node
## 이어폰이 빠지면 (줄·블루투스) 소리를 멈추고 싸움을 세운다 (안드로이드 출시 점검 12-24).
## 안드로이드는 이어폰이 빠지면 소리를 스피커로 돌린다: 지하철에서 노래가 터져 나오지 않게.
## 엔진이 알려 주지 않아(ACTION_AUDIO_BECOMING_NOISY를 안 받음) 소리 나가는 곳 목록을 CHECK_MS마다 본다.
## 되돌리기: 화면을 누르거나 이어폰을 다시 꽂으면 소리가 난다. 자바 호출은 AndroidVibrator와 같은 방식.

const CHECK_MS := 1000
## 귀에 꽂는 것 (AudioDeviceInfo.TYPE_*): 줄 이어폰 3·4, 블루투스 7·8, USB 이어폰 22, 보청기 23, 새 블루투스 26.
const EAR_TYPES := [3, 4, 7, 8, 22, 23, 26]
const GET_DEVICES_OUTPUTS := 2

var main: Node
var _audio: Variant = null
var _next := 0
var _had := false
var _hushed := false


## 안드로이드에서만 붙는다 (그 밖엔 null).
static func attach(host: Node) -> EarphoneWatch:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return null
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var am = activity.getSystemService("audio") if activity else null
	if am == null:
		return null
	var w := EarphoneWatch.new()
	w.name = "EarphoneWatch"
	w.main = host
	w._audio = am
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(w)
	return w


## 순수: 귀에 꽂은 것이 있나.
static func has_ear(types: Array) -> bool:
	return types.any(func(t: Variant) -> bool: return EAR_TYPES.has(int(t)))


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _next:
		return
	_next = now + CHECK_MS
	var us := Time.get_ticks_usec()
	var types := _types()
	FrameLogTally.java(us)
	on_types(types)


## 지금 소리 나가는 곳들을 봤다 (시험에서 바로 부른다).
func on_types(types: Array) -> void:
	var has := has_ear(types)
	if _had and not has:
		_hush(true)
		if main and main.flow:
			main.flow.app_paused()  # 싸우는 중이면 설정을 열어 멈춘다 (전화·홈과 같은 길)
	elif has and _hushed:
		_hush(false)
	_had = has


func is_hushed() -> bool:
	return _hushed


func _input(event: InputEvent) -> void:
	if _hushed and event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_hush(false)


func _exit_tree() -> void:
	if _hushed:
		_hush(false)


func _hush(on: bool) -> void:
	_hushed = on
	AudioServer.set_bus_mute(0, on)


func _types() -> Array:
	var out: Array = []
	var list = _audio.getDevices(GET_DEVICES_OUTPUTS)
	if list is Array:
		for d in list:
			if d:
				out.append(d.getType())
	return out
