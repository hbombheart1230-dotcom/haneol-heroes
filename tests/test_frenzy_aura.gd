extends GdUnitTestSuite
## 광폭 기운과 고리 원소색 (사용자 12-23): 자료 색이 예고(빨강)·보라와 헷갈리지 않고, 그림 판에서만 몸 뒤에 한 번 붙는다.

const SETS := {"soda": "soda_powder", "waki": "waki_wind", "shimazu": "shimazu_fire", "kurushima": "kurushima_typhoon", "galohan": "galohan_earth",
	"murongxi": "murongxi_blizzard", "oshiwake": "oshiwake_iron", "limanju": "limanju_ice", "galdahap": "galdahap_snow", "oidang": "oidang_moss",
	"jungnim": "jungnim_leaves", "mukpo": "mukpo_bees"}


func _el(n: String) -> FrenzyElementData:
	return (load("res://data/vfx/element/%s.tres" % SETS[n]) as BossElementSet).frenzy


func test_colours_are_not_telegraph_red_or_purple() -> void:
	for n: String in SETS:
		var el := _el(n)
		assert_object(el).override_failure_message(n).is_not_null()
		for c: Color in [el.aura.main, el.aura.light]:
			assert_bool(c.g > c.r * 0.4).override_failure_message("%s 빨강 %s" % [n, c]).is_true()
			assert_bool(c.b > c.g + 0.1 and c.r > c.g).override_failure_message("%s 보라 %s" % [n, c]).is_false()
		assert_float(el.aura.ink.get_luminance()).override_failure_message(n).is_less(0.3)


func _enemy() -> Enemy:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/waegun_commander.tres")
	add_child(e)
	return e


func test_attaches_behind_the_body_only_when_drawn() -> void:
	var e := _enemy()
	var was := GameTime.clock
	GameTime.clock = func() -> int: return 0
	assert_object(FrenzyAuraFx.attach(e, _el("waki").aura)).is_null()  # 시뮬: 안 붙음
	GameTime.clock = Callable()
	var a := FrenzyAuraFx.attach(e, _el("waki").aura)
	assert_object(a).is_not_null()
	assert_int(a.get_index()).is_less(e.sprite.get_index())
	assert_int(a.get_child_count()).is_equal(1)  # 그리기 호출 하나 (바닥 빛 끔)
	assert_int(a._front.get_parent().get_index()).is_greater(e.sprite.get_index())  # 무적 껍질은 몸 앞
	var body := FrenzyAuraFx.body_of(e)
	var r := a.get_child(0) as ColorRect
	assert_float(r.size.y).is_greater(body.y * 1.3)  # 몸보다 크게
	assert_object(FrenzyAuraFx.attach(e, null)).is_null()
	GameTime.clock = was


## 무적 동안 두껍게, 풀리는 순간 한 번 걷히고 얇아진다.
func test_shell_fills_then_bursts_once() -> void:
	var a: FrenzyAuraFx = auto_free(FrenzyAuraFx.new())
	a.data = _el("waki").aura
	for i in 30:
		a.step(1.0 / 60.0, true)
	assert_float(a.shell).is_equal(1.0)
	assert_float(a.burst).is_equal(0.0)
	a.step(1.0 / 60.0, false)
	assert_float(a.burst).is_greater(0.9)
	assert_float(a.shell).is_equal(0.0)
	for i in 60:
		a.step(1.0 / 60.0, false)
	assert_float(a.burst).is_equal(0.0)


## 무대 장치 층이 있으면 거기(바닥 위·모든 몸 아래)에서 대장을 따라가고, 대장이 사라지면 같이 사라진다.
func test_follows_from_the_floor_layer() -> void:
	var host: StageHazards = auto_free(StageHazards.new())
	host.add_to_group(StageHazards.GROUP)
	add_child(host)
	var was := GameTime.clock
	GameTime.clock = Callable()
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/waegun_commander.tres")
	add_child(e)
	e.set_physics_process(false)
	var a := FrenzyAuraFx.attach(e, _el("waki").aura)
	assert_object(a.get_parent()).is_same(host)
	e.global_position = Vector2(120, -40)
	a._process(0.016)
	assert_vector(a.global_position).is_equal_approx(e.global_position + a._feet, Vector2(0.1, 0.1))
	e.free()
	await get_tree().process_frame
	assert_bool(is_instance_valid(a)).is_false()
	GameTime.clock = was


## 전장 우두머리 열둘 모두 기운이 있어 노란 고리(광폭 표시)가 남지 않는다.
func test_every_stage_boss_has_an_aura_and_no_gold_ring() -> void:
	var was := GameTime.clock
	GameTime.clock = Callable()
	for sid: String in DodgeBuild.STAGES:
		var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
		e.data = DodgeBuild.stage(sid).boss
		add_child(e)
		var a := BossFrenzyAura.attach(e, BossFrenzy.data_of(e))
		assert_object(a.el).override_failure_message(sid).is_not_null()
		assert_object(a.el.aura).override_failure_message(sid).is_not_null()
		assert_float(a.ring_color.a).override_failure_message(sid).is_equal(0.0)
	GameTime.clock = was


## 시마즈는 불꽃 꼴이 아니라 가는 기운 줄기 (12-22 사용자 "불덩이는 부자연스러워"). 열둘 모두 무적이 풀리면 낮아진다.
func test_shimazu_is_not_flames_and_all_drop_after_the_shell() -> void:
	assert_float(_el("shimazu").aura.tongue).is_less(0.4)
	for k: String in SETS:
		assert_float(_el(k).aura.rest).override_failure_message(k).is_less_equal(0.85)


## 거인은 봉우리, 사람은 그대로. 몸이 커지면 (거인 변신) 기운도 따라 커진다.
func test_giant_peaks_and_refit() -> void:
	assert_float(FrenzyAuraFx.giant_of(FrenzyAuraFx.REF_H)).is_equal(0.0)
	assert_float(FrenzyAuraFx.giant_of(FrenzyAuraFx.REF_H * 1.9)).is_equal(1.0)
	var was := GameTime.clock
	GameTime.clock = Callable()
	var e := _enemy()
	var a := FrenzyAuraFx.attach(e, _el("murongxi").aura)
	var h0 := a._back.size.y
	e.size_mult *= 2.0
	a._process(0.016)
	assert_float(a._back.size.y).is_greater(h0 * 1.3)  # 몸은 2배지만 거인 칸은 몸 키 대비 낮다 (GIANT_SIZE.y 1.45 < size.y)
	GameTime.clock = was
