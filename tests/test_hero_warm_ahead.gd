extends GdUnitTestSuite
## 전장 목록에서 영웅 몫 미리 데우기 (HeroWarmAhead, 끊김 37): 본 화면에 비치지 않고, 손짓 때 쉬고, 판 시작에 남은 몫은 나눠 마저 한다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func before_test() -> void:
	TextWarmCache.enabled = false
	WarmMarks.clear()
	HeroWarmAhead.force = true


func after_test() -> void:
	WarmMarks.clear()
	HeroWarmAhead.force = false


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _host() -> Node:
	var host: Node = auto_free(Node.new())
	add_child(host)
	return host


func _node(host: Node) -> HeroWarmAhead:
	return host.get_node_or_null(HeroWarmAhead.NODE) as HeroWarmAhead


func _finish(host: Node) -> void:
	for i in 6000:
		if WarmMarks.done:
			return
		await get_tree().process_frame


## 목록 화면(본 화면)에는 아무것도 그리지 않는다: 그리는 것은 모두 숨은 작은 화면 안 ("시작할 때 번쩍" 되살아나지 않게).
func test_nothing_is_drawn_outside_the_hidden_view() -> void:
	for id: String in HEROES:
		WarmMarks.clear()
		var host := _host()
		HeroWarmAhead.begin(host, _hero(id))
		var n := _node(host)
		var views := 0
		for i in 400:
			await get_tree().process_frame
			for c in n.find_children("*", "CanvasItem", true, false) + n.find_children("*", "CanvasLayer", true, false):
				assert_object(c.get_viewport()).override_failure_message("%s: %s" % [id, c]).is_not_same(host.get_viewport())
			for sv: SubViewport in n.find_children("*", "SubViewport", true, false):
				views += 1
				assert_int(sv.size.x).is_less_equal(FxWarmup.SIZE_PX)
				assert_bool(sv.get_parent() is SubViewportContainer).is_false()
		assert_int(views).override_failure_message(id).is_greater(0)
		for c in host.get_children():  # 본 화면 쪽에 남긴 것도 없다
			assert_bool(c is CanvasItem or c is CanvasLayer).is_false()
		HeroWarmAhead.stop(host)


## 다 데우면 판 시작 예열에 영웅 몫이 남지 않는다: 셰이더·그림·글자·패 그림.
func test_run_skips_what_was_warmed() -> void:
	var host := _host()
	var h := _hero("yi_sun_sin")
	HeroWarmAhead.begin(host, h)
	await _finish(host)
	assert_bool(WarmMarks.done).is_true()
	var found := FxWarmup.collect([h])
	for t in found["textures"]:
		assert_bool(WarmMarks.has(t)).override_failure_message((t as Texture2D).resource_path).is_true()
	for sh in found["flow"]:
		assert_bool(WarmMarks.has(sh)).override_failure_message((sh as Shader).resource_path).is_true()
	for t in PickFirstDraw.card_pictures(h):
		assert_bool(WarmMarks.has(t)).is_true()
	assert_array(WarmMarks.fresh(UpgradeCardWarm.texts(h, host.get_viewport().get_visible_rect().size.x))).is_empty()
	FxWarmup.run(host, h, null)
	assert_object(_node(host)).is_null()
	var layer: FxWarmupLayer = host.get_children().filter(func(c: Node) -> bool: return c is SubViewport)[0].get_child(0)
	for t in found["textures"]:
		assert_bool(layer.textures.has(t)).is_false()
	for sh in found["flow"]:
		assert_bool(layer.flow.has(sh)).is_false()


## 덜 데우고 바로 출전: 남은 것은 모두 판 시작 예열에 있고, 틀마다 셰이더 하나·그림 몇 장씩만 는다.
func test_leftover_is_finished_in_pieces_at_the_start() -> void:
	var host := _host()
	var h := _hero("gwanggaeto")
	HeroWarmAhead.begin(host, h)
	for i in 60:
		await get_tree().process_frame
	var found := FxWarmup.collect([h, load("res://data/stages/manchuria_395.tres")])
	FxWarmup.run(host, h, load("res://data/stages/manchuria_395.tres"))
	var layer: FxWarmupLayer = host.get_children().filter(func(c: Node) -> bool: return c is SubViewport)[0].get_child(0)
	for t in found["textures"]:
		assert_bool(layer.textures.has(t) != WarmMarks.has(t)).is_true()  # 둘 가운데 하나에는 꼭
	for sh in found["flow"]:
		assert_bool(layer.flow.has(sh) != WarmMarks.has(sh)).is_true()
	var pics := layer.textures.size()
	var flows := layer.flow.size()
	assert_int(flows).is_greater(1)
	var tex_seen := 0
	var flow_seen := 0
	for i in 1000:
		if not is_instance_valid(layer) or layer.is_queued_for_deletion():
			break
		assert_int(layer._tex_i - tex_seen).is_less_equal(FxWarmupLayer.TEXTURES_PER_FRAME)
		assert_int(layer._flow_i - flow_seen).is_less_equal(1)
		tex_seen = layer._tex_i
		flow_seen = layer._flow_i
		await get_tree().process_frame
	assert_int(tex_seen).is_equal(pics)
	assert_int(flow_seen).is_equal(flows)


## 손가락이 닿아 있는 동안과 뗀 직후에는 쉰다.
func test_rests_while_touched() -> void:
	var host := _host()
	HeroWarmAhead.begin(host, _hero("sejong"))
	var n := _node(host)
	n._quiet = 0.0
	assert_bool(n.resting()).is_false()
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = true
	n._input(e)
	n._process(1.0)
	assert_bool(n.resting()).is_true()
	var left := n._tasks.size()
	n._process(1.0)
	assert_int(n._tasks.size()).is_equal(left)
	var up := InputEventScreenTouch.new()
	up.index = 0
	n._input(up)
	assert_bool(n.resting()).is_true()
	n._process(HeroWarmAhead.REST * 0.5)
	assert_bool(n.resting()).is_true()
	n._process(HeroWarmAhead.REST)
	assert_bool(n.resting()).is_false()


## 쉬는 동안에는 숨은 화면의 그리기도 나아가지 않는다.
func test_layer_waits_while_resting() -> void:
	var layer: FxWarmupLayer = auto_free(FxWarmupLayer.new())
	layer.rest = func() -> bool: return true
	add_child(layer)
	for i in 5:
		layer._process(0.016)
	assert_int(layer._tick).is_equal(0)


## 영웅을 바꾸면 앞 영웅의 표를 버리고 새로 데운다. 화면 폭이 바뀌면 글자만 버린다.
func test_other_hero_drops_the_marks() -> void:
	var host := _host()
	var tex := GradientTexture2D.new()
	WarmMarks.open(&"yi_sun_sin", "720|1.00")
	WarmMarks.add(tex)
	WarmMarks.add_text(UiStyle.BODY_FONT, "가", 24, 5)
	WarmMarks.open(&"yi_sun_sin", "960|1.40")
	assert_bool(WarmMarks.has(tex)).is_true()
	assert_int(WarmMarks.count().y).is_equal(0)
	HeroWarmAhead.begin(host, _hero("yi_sun_sin"))
	HeroWarmAhead.begin(host, _hero("sejong"))
	assert_bool(WarmMarks.has(tex)).is_false()
	assert_str(String(_node(host).hero.id)).is_equal("sejong")
	assert_int(host.get_children().filter(func(c: Node) -> bool: return c is HeroWarmAhead).size()).is_equal(1)


## 글 목록은 처음 나오는 글자만 (거듭 나오는 글자는 글꼴이 이미 쥐고 있다): 크기·테두리마다 따로.
func test_fresh_keeps_each_new_glyph_once() -> void:
	var f := UiStyle.BODY_FONT
	WarmMarks.add_text(f, "나", 24, 5)
	var out := WarmMarks.fresh([[f, "가나 가다", 24, 5], [f, "가다", 24, 5], [f, "가", 30, 5]])
	assert_int(out.size()).is_equal(2)
	assert_str(out[0][1]).is_equal("가다")
	assert_str(out[1][1]).is_equal("가")


## 세종 붓 글자 예열은 자리를 받아야 정말 그려진다 (12-25에 show_at이 주석 안으로 들어가 크기 0이던 것).
func test_sejong_band_has_a_size() -> void:
	var layer: FxWarmupLayer = auto_free(FxWarmupLayer.new())
	layer.flow = [SjBand.SHADER]
	add_child(layer)
	var bands := layer.get_children().filter(func(c: Node) -> bool: return c is SjBand)
	assert_int(bands.size()).is_greater(0)
	for b: SjBand in bands:
		assert_float(b.multimesh.get_instance_transform_2d(0).get_scale().x).is_greater(0.0)


## 여러 겹짜리 셰이더 묶음(광개토 낙뢰)은 한 틀에 한 겹씩 드러내고, 모두 드러낸 뒤에야 데웠다고 적는다.
func test_heavy_bundle_is_shown_one_layer_a_frame() -> void:
	var layer := FxWarmupLayer.new()
	layer.flow = [GwStorm.BOLT]
	layer.flow_per_frame = 1
	layer.mark = true
	add_child(layer)
	layer._process(0.016)
	var left := layer._reveal.size()
	assert_int(left).is_greater(5)
	for i in left:
		assert_bool(WarmMarks.has(GwStorm.BOLT)).is_false()
		layer._process(0.016)
		assert_int(layer._reveal.size()).is_equal(left - i - 1)
	assert_bool(layer._held.is_empty()).is_true()
	layer._process(0.016)
	assert_bool(WarmMarks.has(GwStorm.BOLT)).is_true()
	layer.free()


## 싸움 중 폴드를 접으면(FoldRewarm) 목록에서 데운 글자도 새 배율로 다시 그린다.
func test_fold_forgets_warmed_text() -> void:
	WarmMarks.open(&"yi_sun_sin", "720|1.00")
	WarmMarks.add_text(UiStyle.BODY_FONT, "가", 24, 5)
	WarmMarks.done = true
	var w: FoldRewarm = auto_free(FoldRewarm.new())
	add_child(w)
	w._on_size()
	assert_int(WarmMarks.fresh([[UiStyle.BODY_FONT, "가", 24, 5]]).size()).is_equal(1)
	assert_bool(WarmMarks.done).is_false()


## 패 그림은 숨은 화면 가운데로 옮긴 뒤에만 그린 것으로 센다 (첫 틀 앞의 그리기는 화면 밖이라 잘린다).
func test_card_pictures_count_only_when_placed() -> void:
	var host := _host()
	PickFirstDraw.ahead(host, _hero("sejong"), func() -> bool: return false)
	var n: PickFirstDraw = host.get_child(0).get_child(0)
	n._draw()
	assert_int(n._at).is_equal(0)
	assert_int(WarmMarks.count().x).is_equal(0)


## 적장 사냥의 다음 싸움(FxWarmup.more)도 본 화면이 아니라 숨은 화면에.
func test_more_draws_in_the_hidden_view() -> void:
	var host := _host()
	FxWarmup.more(host, [load("res://data/enemies/boss_general.tres")])
	assert_int(host.get_child_count()).is_equal(1)
	assert_bool(host.get_child(0) is SubViewport).is_true()
