extends GdUnitTestSuite
## 폴드 접고 펼 때 글자 다시 데우기 (FoldRewarm): 언제 하는지, 느린 몫이 한 틀에 몰리지 않고 쪼개져도 결과가 같은지.

const VIEW_W := 960.0
const YI := "res://data/heroes/yi_sun_sin.tres"


func test_plan_only_when_width_or_scale_changes() -> void:
	assert_bool(FoldRewarm.plan("720|1.00", "720|1.00")).is_false()
	assert_bool(FoldRewarm.plan("720|1.00", "960|1.40")).is_true()
	assert_bool(FoldRewarm.plan("720|1.00", "720|1.40")).is_true()  # 폭이 같아도 배율이 바뀌면


func test_key_has_width_and_oversampling() -> void:
	var sv: SubViewport = auto_free(SubViewport.new())
	sv.size = Vector2i(321, 100)
	add_child(sv)
	assert_str(FoldRewarm.key_of(sv)).starts_with("321|")


func test_watch_adds_one_node_and_updates_hero() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	FoldRewarm.watch(host, null, null)
	FoldRewarm.watch(host, load(YI) as HeroData, null)
	var found := host.get_children().filter(func(c: Node) -> bool: return c is FoldRewarm)
	assert_int(found.size()).is_equal(1)
	assert_str(String((host.get_node("FoldRewarm") as FoldRewarm).hero.id)).is_equal("yi_sun_sin")
	assert_int((host.get_node("FoldRewarm") as FoldRewarm).process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)


## 쪼개 세어도 한 번에 센 것과 같다 (순서·글 모두), 그리고 한 걸음이 한 건을 넘어 몰리지 않는다.
func test_card_job_in_small_steps_equals_one_go() -> void:
	var hero := load(YI) as HeroData
	var whole := UpgradeCardWarm.texts(hero, VIEW_W)
	var job := UpgradeCardWarm.begin(hero, VIEW_W)
	var steps := 0
	while UpgradeCardWarm.step(job, 0.0):  # 예산 0 = 한 걸음에 한 건만
		steps += 1
	var parts := UpgradeCardWarm.finish(job)
	assert_int(steps).is_greater(10)  # 여러 틀로 나뉜다
	assert_int(parts.size()).is_equal(whole.size())
	for i in whole.size():
		assert_str(parts[i][1]).is_equal(whole[i][1])
		assert_int(parts[i][2]).is_equal(whole[i][2])
		assert_int(parts[i][3]).is_equal(whole[i][3])


func test_empty_job_for_no_hero() -> void:
	assert_bool(UpgradeCardWarm.begin(null, VIEW_W).is_empty()).is_true()
	assert_array(UpgradeCardWarm.finish({})).is_empty()


func test_process_spreads_work_and_draws_once() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	FoldRewarm.watch(host, load(YI) as HeroData, null)
	var w := host.get_node("FoldRewarm") as FoldRewarm
	w._view_w = VIEW_W
	w._card_job = UpgradeCardWarm.begin(w.hero, VIEW_W)
	w.set_process(true)
	var frames := 0
	while w.is_processing() and frames < 5000:
		w._process(0.0)
		frames += 1
	assert_int(frames).is_greater(1)  # 한 틀에 다 하지 않는다
	assert_int(w.get_children().filter(func(c: Node) -> bool: return c is SubViewport).size()).is_equal(1)  # 다 세고 한 번에 그림


func test_cancel_frees_the_card_view() -> void:
	var host: Node = auto_free(Node.new())
	add_child(host)
	FoldRewarm.watch(host, load(YI) as HeroData, null)
	var w := host.get_node("FoldRewarm") as FoldRewarm
	w._card_job = UpgradeCardWarm.begin(w.hero, VIEW_W)
	var c: Node = w._card_job["c"]
	w._cancel()
	assert_bool(is_instance_valid(c)).is_false()
	assert_bool(w._card_job.is_empty()).is_true()
