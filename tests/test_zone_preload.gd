extends GdUnitTestSuite
## 다음 구역 배 그림 미리 읽기 (2026-12-02 물결 전환 멈칫): 구역 넘기 한가운데 배 그림 load()가 한 프레임 73~78ms
## (클라우드 헤드리스 perf/wave-hitch-zone, 폰 1.38초). 구역에 들어서면 다음 배 그림을 뒤에서 읽고, 넘길 때 그것을 쓴다.

const HANSAN := preload("res://data/stages/hansan_1592.tres")


func test_request_then_take_gives_the_same_texture_as_load() -> void:
	var path := ZoneLook.path_of(HANSAN.zones[1], HANSAN)
	assert_str(path).is_not_empty()
	var pre := ZonePreload.new()
	pre.request(path)
	assert_array(pre.pending()).contains([path])
	var t := pre.take(path)
	assert_object(t).is_not_null()
	assert_object(t).is_same(load(path))
	assert_array(pre.pending()).is_empty()  # 한 번 쓰면 놓는다 (쥐는 것은 다음 그림 하나뿐)


func test_take_without_request_loads_on_the_spot() -> void:
	var path := ZoneLook.path_of(HANSAN.zones[2], HANSAN)
	assert_object(ZonePreload.new().take(path)).is_not_null()


func test_bad_paths_are_ignored() -> void:
	var pre := ZonePreload.new()
	pre.request("")
	pre.request("res://nope/none.png")
	assert_array(pre.pending()).is_empty()


func test_path_of_falls_back_to_the_stage() -> void:
	var z := ZoneData.new()
	assert_str(ZoneLook.path_of(z, HANSAN)).is_equal(HANSAN.background_path)
	assert_str(ZoneLook.path_of(null, HANSAN)).is_empty()


## 넘기기 쪽이 실제로 다음 배 그림을 부탁하고 ZoneLook에 넘긴다 (_reset·_enter 뒤).
func test_zone_hop_requests_the_next_zone_and_passes_it_to_zone_look() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/zone_hop.gd")
	assert_int(src.count("preload_tex.request(ZoneLook.path_of(plan.next_zone(), _stage))")).is_equal(2)
	assert_bool(src.contains("ZoneLook.apply(arena, z, _stage, preload_tex)")).is_true()
	var hop := ZoneHop.new()
	hop.plan = ZonePlan.new(HANSAN.zones)
	hop._stage = HANSAN
	hop.preload_tex.request(ZoneLook.path_of(hop.plan.next_zone(), HANSAN))
	assert_array(hop.preload_tex.pending()).contains([ZoneLook.path_of(HANSAN.zones[1], HANSAN)])
	hop.free()


## 읽는 중에 비워도 부탁을 받아 놓는다 (엔진에 남지 않게).
func test_clear_collects_in_flight_requests() -> void:
	var path := ZoneLook.path_of(HANSAN.zones[2], HANSAN)
	var pre := ZonePreload.new()
	pre.request(path)
	pre.clear()
	assert_array(pre.pending()).is_empty()
	# 비울 때 기다리지 않는다 (끊김 12-05): 읽는 중이면 놓을 목록(_drain)에 두었다가 다 읽히면 받는다 — 결국 남는 부탁이 없어야 한다
	for i in 600:
		ZonePreload.drain()
		if not ZonePreload._drain.has(path):
			break
		await get_tree().process_frame
	assert_int(ResourceLoader.load_threaded_get_status(path)).is_equal(ResourceLoader.THREAD_LOAD_INVALID_RESOURCE)
