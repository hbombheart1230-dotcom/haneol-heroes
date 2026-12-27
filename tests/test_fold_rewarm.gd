extends GdUnitTestSuite
## 폴드 접고 펼 때 글자 다시 데우기 (FoldRewarm): 무엇을 언제 하는지 정하는 규칙과, 달기·그리기가 한 번에 하나만 도는지.


func before_test() -> void:
	TextWarmCache.enabled = false  # 저장 파일을 읽거나 쓰지 않는다


func after_test() -> void:
	TextWarmCache.enabled = true


func test_plan_follows_size_and_pause() -> void:
	assert_str(String(FoldRewarm.plan("720|1.00", "720|1.00", false))).is_equal("none")
	assert_str(String(FoldRewarm.plan("720|1.00", "720|1.00", true))).is_equal("none")
	assert_str(String(FoldRewarm.plan("720|1.00", "960|1.40", false))).is_equal("light")  # 싸우는 중: 가벼운 목록만
	assert_str(String(FoldRewarm.plan("720|1.00", "960|1.40", true))).is_equal("full")  # 멈춘 때: 전체
	assert_str(String(FoldRewarm.plan("720|1.00", "720|1.40", false))).is_equal("light")  # 폭이 같아도 배율이 바뀌면


func test_key_has_width_and_oversampling() -> void:
	var sv: SubViewport = auto_free(SubViewport.new())
	sv.size = Vector2i(321, 100)
	add_child(sv)
	assert_str(FoldRewarm.key_of(sv)).starts_with("321|")


func test_watch_adds_one_node_and_updates_hero() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	FoldRewarm.watch(host, null, null)
	FoldRewarm.watch(host, load("res://data/heroes/yi_sun_sin.tres") as HeroData, null)
	var found := 0
	for c in host.get_children():
		if c is FoldRewarm:
			found += 1
	assert_int(found).is_equal(1)
	assert_str(String((host.get_node("FoldRewarm") as FoldRewarm).hero.id)).is_equal("yi_sun_sin")
	assert_int((host.get_node("FoldRewarm") as FoldRewarm).process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)


func test_light_draw_makes_hidden_view_that_frees_itself() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	FoldRewarm.watch(host, load("res://data/heroes/yi_sun_sin.tres") as HeroData, null)
	var w := host.get_node("FoldRewarm") as FoldRewarm
	w._draw(false)
	var views := w.get_children().filter(func(c: Node) -> bool: return c is SubViewport)
	assert_int(views.size()).is_equal(1)  # 본 화면이 아니라 숨은 화면
	for i in 400:  # 글 묶음 수만큼 틀을 돌리면 스스로 지운다
		await get_tree().process_frame
		if not is_instance_valid(views[0]):
			break
	assert_bool(is_instance_valid(views[0]) and not views[0].is_queued_for_deletion()).is_false()


func test_pause_fills_in_the_full_list_once() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	FoldRewarm.watch(host, null, null)
	var w := host.get_node("FoldRewarm") as FoldRewarm
	w._dirty_full = true
	w._process(0.0)  # 멈추지 않았으면 아무것도 안 한다
	assert_bool(w._dirty_full).is_true()
	assert_int(w.get_children().size()).is_equal(0)
