class_name FocusWatch
extends Node
## 알림창을 내리거나, 화면을 나눠 옆 앱을 만지면 싸움을 멈춘다 (안드로이드, 출시 검토 12-25).
## 엔진은 이때 아무 신호도 주지 않는다: 4.7.2 안드로이드 라이브러리에 onWindowFocusChanged가 없고, APPLICATION_FOCUS_OUT은
## 앱이 뒤로 갈 때(onPause)만 PAUSED와 함께 온다. 그래서 창 초점(Activity.hasWindowFocus)을 CHECK_MS마다 직접 본다 (EarphoneWatch와 같은 방식).
## 초점을 잃으면 한 번만 멈춘다 (멈춘 것을 손으로 풀면 다시 얻었다 잃을 때까지 그대로). 폴드에서 화면을 나눠도 이쪽을 만지는 동안은 그대로 논다.

const CHECK_MS := 200
## 이만큼 이어서 없어야 잃은 것으로 친다 (접고 펴기처럼 잠깐 비는 것은 넘긴다).
const LOST_CHECKS := 2

var main: Node
var _activity: Variant = null
var _next := 0
var _missing := 0
var _handled := false  # 이번에 잃은 것으로 이미 멈췄다
## 이번 실행에 초점을 한 번이라도 봤나 (장면을 다시 읽어도 남는다). 초점을 못 알려 주는 기기에서 늘 멈추지 않게.
static var _seen := false


## 안드로이드에서만 붙는다 (그 밖엔 null).
static func attach(host: Node) -> FocusWatch:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return null
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null:
		return null
	var w := FocusWatch.new()
	w.name = "FocusWatch"
	w.main = host
	w._activity = activity
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(w)
	return w


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _next:
		return
	_next = now + CHECK_MS
	var us := Time.get_ticks_usec()
	var has := bool(_activity.hasWindowFocus())
	FrameLogTally.java(us)
	on_focus(has)


## 지금 창에 초점이 있나를 봤다 (시험에서 바로 부른다).
func on_focus(has: bool) -> void:
	if has:
		_seen = true
		_handled = false
		_missing = 0
		return
	if not _seen or _handled:
		return
	_missing += 1
	if _missing < LOST_CHECKS or not _fighting():  # 다른 멈춤(광폭·패 고르기·전장 여는 중)이면 풀릴 때까지 기다린다
		return
	main.flow.app_paused()  # 설정을 열어 멈춘다 (전화·홈과 같은 길)
	_handled = main.settings.is_open()


func _fighting() -> bool:
	return main and main.flow and main.settings and main.state and main.state.is_playing() and not main.waiting_pick \
		and not get_tree().paused
