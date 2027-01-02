class_name FramePacer
extends Node
## 그림을 화면 박자에 맞춰 내보낸다 (안드로이드만, 셈은 FramePace, 값은 data/feel/frame_cap.tres, 40).
## 엔진의 Swappy는 Vulkan에만 이어져 있어 이 게임(gl_compatibility)에는 간격을 맞춰 주는 것이 없다 (4.7.2 소스 확인).
## 엔진을 바꾸지 않고: 안드로이드 Choreographer에서 화면이 바뀐 시각을 1초에 네 번쯤 받고, 그리기가 끝난 뒤(frame_post_draw)
## 엔진이 max_fps로 자던 자리에서 대신 잔다. 화면 시각을 못 받으면 예전 상한(FrameCap)으로 돌아간다.
## 판 결과에는 닿지 않는다: 물리는 여전히 지난 시간만큼 돈다.

## 판 사이에도 하나만 (안드로이드 쪽 부름이 이 객체를 쥔다).
static var _clock: VsyncClock
## 기록 머리글: 켜짐·끔, 화면 횟수, 낸 그림 수, 기다리지 못한(늦은) 그림 수.
static var summary := "off"

var _pace := FramePace.new()
var _next_ask := 0
var _on := false
var _last_frame := -1
var _shown := 0
var _late := 0


## 화면이 바뀐 시각을 안드로이드에서 받아 둔다. on_frame은 안드로이드 화면 스레드에서 불린다 (정수 하나만 적는다).
class VsyncClock extends RefCounted:
	var frame_ns := 0
	var display = null
	var ok := false
	var _system = null
	var _choreo_class = null
	var _choreo = null
	var _callback = null
	var _start = null
	var _started := false

	func open() -> bool:
		if not Engine.has_singleton("AndroidRuntime"):
			return false
		var rt := Engine.get_singleton("AndroidRuntime")
		var activity = rt.getActivity()
		_system = JavaClassWrapper.wrap("java.lang.System")
		_choreo_class = JavaClassWrapper.wrap("android.view.Choreographer")
		_callback = JavaClassWrapper.create_sam_callback("android.view.Choreographer$FrameCallback", on_frame)
		if activity == null or _system == null or _choreo_class == null or _callback == null:
			return false
		var displays = activity.getSystemService("display")  # DisplayManager. 창에서 얻는 화면 객체는 숨은 클래스를 거친다
		display = displays.getDisplay(0) if displays != null else null  # 0 = 기본 화면 (폴드는 접든 펴든 같은 번호)
		if display == null:
			return false
		_start = rt.createRunnableFromGodotCallable(_on_ui)
		activity.runOnUiThread(_start)  # Choreographer는 화면 스레드의 것을 써야 한다
		ok = true
		return true

	func _on_ui() -> void:
		_choreo = _choreo_class.getInstance()
		_started = true  # 다 넣은 뒤에 알린다 (읽는 쪽은 게임 스레드)

	func on_frame(ns: int) -> void:
		frame_ns = ns

	## 다음 화면 시각을 알려 달라고 한다 (어느 스레드에서나 된다).
	func ask() -> void:
		if _started and _choreo != null:
			_choreo.postFrameCallback(_callback)

	func hz() -> float:
		return DisplayServer.screen_get_refresh_rate()

	## 안드로이드 시계(나노초) − 게임 시계(마이크로초), 마이크로초.
	func offset_us() -> float:
		var a := Time.get_ticks_usec()
		var ns: int = _system.nanoTime()
		return ns / 1000.0 - (a + Time.get_ticks_usec()) * 0.5


static func attach(host: Node) -> FramePacer:
	if OS.get_name() != "Android":
		return null
	var p := FramePacer.new()
	p.name = "FramePacer"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(p)
	return p


## 맞출 수 있는 때인지 (순수 계산): 켜 두었고, 상한이 걸려 있고, 받은 화면 시각이 낡지 않았을 때.
static func wants(enabled: bool, capped: bool, age_us: float, stale_ms: int) -> bool:
	return enabled and capped and age_us >= -100000.0 and age_us <= stale_ms * 1000.0


func _ready() -> void:
	if _clock == null:
		_clock = VsyncClock.new()
		if not _clock.open():
			summary = "off (no vsync clock)"
	RenderingServer.frame_post_draw.connect(_on_drawn)


func _exit_tree() -> void:
	_engage(false)
	RenderingServer.frame_post_draw.disconnect(_on_drawn)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _next_ask or not _clock.ok:
		return
	var d := FrameCap.data()
	_next_ask = now + d.pace_ask_ms
	_retime(d)
	if d.pace and FrameCap.is_on():
		_clock.ask()


## 지난번에 물은 화면 시각으로 박자를 고친다.
func _retime(d: FrameCap) -> void:
	var vsync := _clock.frame_ns / 1000.0 - _clock.offset_us() if _clock.frame_ns > 0 else -INF
	var can := wants(d.pace, FrameCap.is_on(), Time.get_ticks_usec() - vsync, d.pace_stale_ms)
	if can:
		vsync -= int(_clock.display.getAppVsyncOffsetNanos()) / 1000.0
		can = _pace.set_grid(vsync, _clock.hz(), d.cap, int(_clock.display.getPresentationDeadlineNanos()) / 1000.0, d.pace_margin_ms * 1000.0)
	_engage(can)


## 켜면 엔진 상한은 조금 위로 (우리가 자니 걸리지 않는다, 우리 잠이 멈춰도 120으로 달리지 않게 남겨 둔다). 끄면 예전 상한.
func _engage(on: bool) -> void:
	if on != _on:
		_on = on
		if not on:
			_pace.reset()
		FrameCap.events.append("%.1fs pace %s" % [Time.get_ticks_msec() / 1000.0, "on" if on else "off"])
	if FrameCap.is_on():
		Engine.max_fps = FrameCap.data().cap + (FrameCap.data().pace_spare_fps if on else 0)
	summary = "%s per=%d shown=%d late=%d" % ["on" if on else "off", _pace.per_frame, _shown, _late]


func _on_drawn() -> void:
	var f := Engine.get_process_frames()
	if not _on or f == _last_frame:  # 한 틀에 두 번 그리는 때(미리 그리기)는 한 번만 잔다
		return
	_last_frame = f
	var us := _pace.wait(Time.get_ticks_usec())
	_shown += 1
	if us > 0:
		OS.delay_usec(us)
	else:
		_late += 1
