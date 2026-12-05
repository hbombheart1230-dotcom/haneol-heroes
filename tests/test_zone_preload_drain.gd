extends GdUnitTestSuite
## ZonePreload.clear는 아직 읽는 중인 부탁을 기다리지 않는다 (_drain에 두고 다 읽히면 받아서 놓는다).
## 예전엔 비우는 자리에서 끝날 때까지 기다려 다시 하기·판 시작이 S20에서 ~0.66초 멈췄다 (끊김 12-05).

## 꽤 큰 그림 (뒤 읽기가 바로 끝나지 않게).
const BIG := "res://assets/backgrounds/hansan_sekibune.png"


func after_test() -> void:
	for i in 200:
		ZonePreload.drain()
		if ZonePreload._drain.is_empty():
			break
		await get_tree().process_frame


## 비울 때 읽는 중이면 기다리지 않고 놓을 목록에 두고, 다 읽히면 받아서 비운다.
func test_clear_does_not_wait_and_drains_later() -> void:
	if ResourceLoader.has_cached(BIG):
		return  # 이미 읽혀 있으면 뒤 읽기가 없다 (앞 스위트가 쥐고 있음)
	var p := ZonePreload.new()
	p.request(BIG)
	assert_array(p.pending()).contains([BIG])
	p.clear()
	assert_array(p.pending()).is_empty()
	for i in 600:
		ZonePreload.drain()
		if not ZonePreload._drain.has(BIG):
			break
		await get_tree().process_frame
	assert_bool(ZonePreload._drain.has(BIG)).is_false()  # 다 읽힌 뒤 받아서 놓았다


## 놓으려던 부탁을 다시 부탁하면 새로 읽지 않고 그대로 이어 받는다 (같은 그림).
func test_request_again_reuses_a_draining_load() -> void:
	if ResourceLoader.has_cached(BIG):
		return
	var a := ZonePreload.new()
	a.request(BIG)
	a.clear()
	var b := ZonePreload.new()
	b.request(BIG)
	assert_bool(ZonePreload._drain.has(BIG)).is_false()
	assert_array(b.pending()).contains([BIG])
	assert_object(b.take(BIG)).is_not_null()
