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
	assert_int(a.get_child_count()).is_equal(2)  # 뿌리 지도(작은 화면) + 몸 뒤 기운
	assert_int(a._front.get_parent().get_index()).is_greater(e.sprite.get_index())  # 가는 획은 몸 앞
	var body := FrenzyAuraFx.body_of(e)
	var r := a._back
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
	assert_float(a.global_position.x).is_equal_approx(e.global_position.x + a._hip().x, 0.1)  # 늦지 않고 바로 (12-23 "살짝 뜬다")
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
	assert_float(a._back.size.y).is_greater(h0 * 1.3)  # 몸은 2배지만 거인 칸은 몸 키 대비 낮다 (REACH)
	GameTime.clock = was


## 뿌리는 몸 그림에서: 칸 → 몸 그림 자리 셈이 맞고 (몸 가운데가 그림 가운데), 뒤집힌 몸도.
func test_field_maps_onto_the_drawn_body() -> void:
	var was := GameTime.clock
	GameTime.clock = Callable()
	var e := _enemy()
	e.set_physics_process(false)
	var a := FrenzyAuraFx.attach(e, _el("waki").aura)
	for flip in [false, true]:
		e.sprite.flip_h = flip
		a._follow(0.016)
		var q: Vector2 = (e.sprite.global_position - a.global_position - a._rect.position) / a._rect.size  # 몸 그림 가운데의 칸 자리
		var uv: Vector2 = a._root_mat.get_shader_parameter("o") + q.x * a._root_mat.get_shader_parameter("mx") + q.y * a._root_mat.get_shader_parameter("my")
		assert_vector(uv).is_equal_approx(Vector2(0.5, 0.5), Vector2(0.02, 0.02))
		assert_bool((a._root_mat.get_shader_parameter("mx") as Vector2).x < 0.0).is_equal(flip)
	GameTime.clock = was


## 끌림: 움직이면 끝이 뒤로 휘고 (두세 틀 안에), 멈추면 곧 위로.
func test_tips_trail_behind_and_settle() -> void:
	var was := GameTime.clock
	GameTime.clock = Callable()
	var e := _enemy()
	e.set_physics_process(false)
	var a := FrenzyAuraFx.attach(e, _el("waki").aura)
	for i in 6:
		e.global_position.x += 5.0  # 오른쪽 초당 300px
		a._follow(1.0 / 60.0)
	assert_float(a._trail.x).is_less(-20.0)
	assert_float(a._trail.length()).is_less_equal(a._reach * FrenzyAuraFx.TRAIL_MAX + 0.1)
	for i in 20:
		a._follow(1.0 / 60.0)
	assert_float(absf(a._trail.x)).is_less(2.0)
	GameTime.clock = was


## 몸빛 (12-25): 켜면 셰이더 값이 차오르고, 꺼지면 0. 자료가 0인 대장은 값도 안 넣는다.
func test_body_light_follows_the_level() -> void:
	var e := _enemy()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/enemy_live.gdshader")
	e.sprite.material = m
	var el := _el("shimazu")
	assert_bool(FrenzyBodyLight.on(el)).is_true()
	FrenzyBodyLight.step(e, el, 0.5, 5.0)
	var v: Vector3 = m.get_shader_parameter("fz_light")
	assert_float(v.x).is_equal_approx(el.body_rim * 0.5, 0.001)
	assert_float(v.y).is_equal_approx(el.body_gap * 0.5, 0.001)
	assert_float(v.z).is_equal(0.0)
	FrenzyBodyLight.step(e, el, 0.0, 5.0)
	assert_object(m.get_shader_parameter("fz_light")).is_equal(Vector3.ZERO)
	var none := FrenzyElementData.new()
	none.aura = el.aura
	var clean := ShaderMaterial.new()
	clean.shader = m.shader
	e.sprite.material = clean
	FrenzyBodyLight.step(e, none, 1.0, 0.0)
	assert_object(clean.get_shader_parameter("fz_light")).is_null()
	assert_float(FrenzyBodyLight.flare(0.0)).is_equal(1.0)
	assert_float(FrenzyBodyLight.flare(2.0)).is_equal(0.0)


## 기운과 이어진 길: 차오르고, 필살 금빛 동안 낮아지고, 쓰러지거나 기운이 걷히면 꺼진다.
func test_body_light_yields_to_gold_and_goes_out() -> void:
	var was := GameTime.clock
	GameTime.clock = Callable()
	var e := _enemy()
	e.set_physics_process(false)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/enemy_live.gdshader")
	e.sprite.material = m
	var a := FrenzyAuraFx.attach(e, _el("shimazu").aura)
	a._el = _el("shimazu")
	a._process(3.0)
	assert_float((m.get_shader_parameter("fz_light") as Vector3).x).is_equal_approx(a._el.body_rim, 0.01)
	var gold: Node = auto_free(Node.new())
	add_child(gold)
	e.set_meta(PilsalBodyGold.META, gold)
	a._process(1.0)
	assert_float((m.get_shader_parameter("fz_light") as Vector3).x).is_equal_approx(a._el.body_rim * a._el.body_quiet, 0.01)
	e.remove_meta(PilsalBodyGold.META)
	a._process(1.0)
	assert_float((m.get_shader_parameter("fz_light") as Vector3).x).is_equal_approx(a._el.body_rim, 0.01)
	a.get_parent().remove_child(a)
	assert_float((m.get_shader_parameter("fz_light") as Vector3).x).is_equal(0.0)
	a.free()
	GameTime.clock = was


## 열두 대장 모두 몸빛이 켜져 있고, 그 색도 빨강·보라가 아니다.
func test_every_boss_has_a_body_light() -> void:
	for n: String in SETS:
		var el := _el(n)
		assert_bool(FrenzyBodyLight.on(el)).override_failure_message(n).is_true()
		var c := el.body_main if el.body_main.a > 0.0 else el.aura.main
		assert_bool(c.g > c.r * 0.4).override_failure_message("%s 빨강 %s" % [n, c]).is_true()
		assert_bool(c.b > c.g + 0.1 and c.r > c.g).override_failure_message("%s 보라 %s" % [n, c]).is_false()
