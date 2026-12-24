class_name ScreenAwake
extends Node
## 화면 꺼짐 막기를 싸우는 동안과 영상이 나오는 동안에만 건다 (안드로이드 출시 점검 12-24).
## 엔진 기본(project의 keep_screen_on)은 늘 켬이라, 전장 목록이나 설정을 열어 둔 채 놓아두면 화면이 밤새 켜져 배터리가 닳았다.
## 앱을 켤 때(boot)는 엔진 기본 그대로 켜져 있고, 본 장면이 뜨면 이 노드가 맡는다.

## 싸움이 멈춰도 이만큼(ms, 실제 시간)은 그대로 둔다: 짧은 멈춤(광폭·패 고르기)마다 껐다 켜지 않게.
const LINGER_MS := 5000

static var _on := true
var main: Node
var _last_wanted := 0


static func attach(host: Node) -> ScreenAwake:
	var w := ScreenAwake.new()
	w.name = "ScreenAwake"
	w.main = host
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(w)
	return w


## 순수: 지금 막아야 하나.
static func wants(fighting: bool, paused: bool, video: bool) -> bool:
	return video or (fighting and not paused)


## 순수: 마지막으로 필요했던 때부터 since_ms가 지난 지금의 상태.
static func held(want: bool, since_ms: int) -> bool:
	return want or since_ms < LINGER_MS


static func is_on() -> bool:
	return _on


func _ready() -> void:
	_last_wanted = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if main == null:
		return
	var now := Time.get_ticks_msec()
	var fighting: bool = main.state != null and main.state.is_playing() and not main.waiting_pick
	var want := wants(fighting, get_tree().paused, main.opening_video != null and main.opening_video.visible)
	if want:
		_last_wanted = now
	var on := held(want, now - _last_wanted)
	if on != _on:
		_on = on
		DisplayServer.screen_set_keep_on(on)
