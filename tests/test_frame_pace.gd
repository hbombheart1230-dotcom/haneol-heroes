extends GdUnitTestSuite
## 화면 박자에 맞춰 그림 내기 (FramePace·FramePacer, 40): 자리 고르기, 늦은 틀, 못 맞추는 화면, 예전 상한과 견주기.


func _pace(hz: float = 120.0, vsync: float = 0.0) -> FramePace:
	var p := FramePace.new()
	p.set_grid(vsync, hz, 60, 3000.0, 4000.0)
	return p


func test_split_only_when_60_divides_the_screen() -> void:
	assert_int(FramePace.split(120.0, 60)).is_equal(2)
	assert_int(FramePace.split(119.88, 60)).is_equal(2)
	assert_int(FramePace.split(60.0, 60)).is_equal(1)
	assert_int(FramePace.split(90.0, 60)).is_equal(0)
	assert_int(FramePace.split(144.0, 60)).is_equal(0)
	assert_int(FramePace.split(0.0, 60)).is_equal(0)


## 내는 때는 늘 마감(화면 바뀌기 3ms 앞)보다 4ms 앞, 그다음은 화면 두 번 뒤.
func test_swaps_land_at_the_same_place_before_the_deadline() -> void:
	var p := _pace()
	var tick := 1000000.0 / 120.0
	var now := 20000.0
	var last := -1.0
	for i in 200:
		now += 5000.0 + 30.0 * (i % 7)
		now += p.wait(now)
		var left := fposmod(-3000.0 - now, tick)
		assert_float(left).is_between(3990.0, 4010.0)
		if last >= 0.0:
			assert_float(now - last).is_between(tick * 2.0 - 10.0, tick * 2.0 + 10.0)
		last = now


## 늦은 틀은 기다리지 않고, 다음 틀은 예전 박자로 돌아간다. 아주 늦으면 밀린 것을 몰아 내지 않는다.
func test_late_frame_goes_out_at_once_and_rhythm_returns() -> void:
	var p := _pace()
	var now := 10000.0
	now += p.wait(now)
	var slot := now
	now = slot + 20000.0  # 16.7ms 자리에 3.3ms 늦음
	assert_int(p.wait(now)).is_equal(0)
	now += 4000.0
	now += p.wait(now)
	assert_float(now - slot).is_between(33320.0, 33345.0)  # 예전 박자 그대로 (두 그림 뒤)
	now += 300000.0  # 크게 멈춤
	assert_int(p.wait(now)).is_equal(0)
	var after := now + 2000.0
	assert_int(p.wait(after)).is_greater(0)  # 바로 다음 그림부터 다시 기다린다


## 한 번 기다림은 그림 하나 길이를 크게 넘지 않는다 (시계가 튀어도 화면이 얼지 않게).
func test_never_sleeps_long_even_if_the_clock_jumps() -> void:
	var p := _pace()
	var now := 50000.0
	for jump in [0.0, -40000.0, 5000000.0, -5000000.0, 100.0]:
		p.set_grid(float(jump), 120.0, 60, 3000.0, 4000.0)
		now += 3000.0
		var us := p.wait(now)
		assert_int(us).is_between(0, 21000)
		now += us
	now -= 2000000.0  # 게임 시계가 뒤로
	assert_int(p.wait(now)).is_between(0, 21000)


func test_no_grid_means_no_wait() -> void:
	var p := FramePace.new()
	assert_int(p.wait(1234.0)).is_equal(0)
	assert_bool(p.set_grid(0.0, 90.0, 60, 3000.0, 4000.0)).is_false()
	assert_int(p.wait(1234.0)).is_equal(0)


## 켜는 조건: 켜 둠 + 상한 걸림 + 화면 시각이 새것.
func test_wants() -> void:
	assert_bool(FramePacer.wants(true, true, 200000.0, 1500)).is_true()
	assert_bool(FramePacer.wants(false, true, 200000.0, 1500)).is_false()
	assert_bool(FramePacer.wants(true, false, 200000.0, 1500)).is_false()
	assert_bool(FramePacer.wants(true, true, 1600000.0, 1500)).is_false()
	assert_bool(FramePacer.wants(true, true, INF, 1500)).is_false()


func test_pacer_only_on_android() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	assert_object(FramePacer.attach(host)).is_null()
	assert_int(host.get_child_count()).is_equal(0)


## 흉내: 화면이 120에서 조금 어긋나도 (실제 패널) 예전보다 고르고, 보이기까지 늦어지지 않는다.
func test_steadier_than_the_clock_only_cap_and_not_later() -> void:
	for hz in [119.88, 119.98, 120.02]:
		var was := FramePaceSim.run(false, hz, 9.0, 7)
		var now := FramePaceSim.run(true, hz, 9.0, 7)
		assert_float(now["odd"]).override_failure_message("%.2fHz %s → %s" % [hz, was, now]).is_less(was["odd"])
		assert_float(now["worst"]).is_less(0.1)
		assert_float(now["delay_ms"]).is_less(was["delay_ms"] + 0.5)


## 흉내: 틀이 16.7ms를 넘게 걸리는 때에도 예전보다 그림이 줄지 않는다.
func test_heavy_frames_are_not_slowed() -> void:
	var was := FramePaceSim.run(false, 119.98, 22.0, 3)
	var now := FramePaceSim.run(true, 119.98, 22.0, 3)
	assert_int(now["frames"]).is_greater_equal(int(was["frames"]) - 2)


## 가짜 안드로이드 시계: 120Hz 화면, 물을 때마다 막 지난 화면 시각을 준다.
class FakeDisplay extends RefCounted:
	func getAppVsyncOffsetNanos() -> int:
		return 1000000

	func getPresentationDeadlineNanos() -> int:
		return 3000000


class FakeClock extends FramePacer.VsyncClock:
	const AHEAD_US := 7000000.0  # 안드로이드 시계가 게임 시계보다 앞선 만큼
	var rate := 120.0

	func _init() -> void:
		ok = true
		display = FakeDisplay.new()

	func ask() -> void:
		var tick := 1000000.0 / 120.0
		frame_ns = int((floorf(Time.get_ticks_usec() / tick) * tick + AHEAD_US) * 1000.0) + 1000000

	func offset_us() -> float:
		return AHEAD_US

	func hz() -> float:
		return rate


## 켜고 끄기: 화면 시각을 받으면 맞추고 엔진 상한을 조금 올린다 · 못 나누는 화면이나 낡은 시각이면 예전 상한으로 · 나가면 되돌린다.
func test_pacer_engages_and_falls_back() -> void:
	var was_fps := Engine.max_fps
	var was_events := FrameCap.events.duplicate()
	var d := FrameCap.data()
	var clock := FakeClock.new()
	FramePacer._clock = clock
	FrameCap._on = true
	var p := FramePacer.new()
	add_child(p)
	clock.ask()
	p._retime(d)
	assert_int(Engine.max_fps).is_equal(d.cap + d.pace_spare_fps)
	assert_str(FramePacer.summary).starts_with("on per=2")
	var hit := 0
	for i in 8:  # 잔 뒤: 마감(3ms)보다 4ms 앞 (바쁜 기계는 늦게 깰 수 있어 여러 번 중 한 번이면 됨)
		p._last_frame = -1
		p._on_drawn()
		hit += int(fposmod(-3000.0 - Time.get_ticks_usec(), 1000000.0 / 120.0) <= 4100.0)
	assert_int(hit).is_greater(0)
	clock.rate = 90.0
	p._retime(d)
	assert_int(Engine.max_fps).is_equal(d.cap)
	clock.rate = 120.0
	clock.frame_ns -= 2000000000  # 2초 낡음
	p._retime(d)
	assert_str(FramePacer.summary).starts_with("off")
	clock.ask()
	p._retime(d)
	assert_int(Engine.max_fps).is_equal(d.cap + d.pace_spare_fps)
	remove_child(p)
	p.free()
	assert_int(Engine.max_fps).is_equal(d.cap)
	FrameCap._on = false
	FrameCap.events = was_events
	FramePacer._clock = null
	FramePacer.summary = "off"
	Engine.max_fps = was_fps
