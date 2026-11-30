extends GdUnitTestSuite
## 회피 성공(튕김)·반격(한칼) 연출 (ParryFeelData·ParryFx): 데이터, 자세 무너짐 범위, 보통 연출 없음.

const ENEMY := preload("res://scenes/enemy.tscn")
const DIR := "res://data/feel/parry/"


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = auto_free(ENEMY.instantiate())
	e.data = load("res://data/enemies/waegun_gunner.tres")
	add_child(e)
	e.global_position = pos
	return e


func test_active_feel_loads_and_adds_only_visuals() -> void:
	var d := ParryFeelData.get_default()
	assert_int(d.spark_count).is_greater(0)  # 추천: 튕김 불꽃
	assert_float(d.spark_time).is_between(0.3, 0.6)  # 기준 약 0.45초
	assert_float(d.stagger_radius).is_equal(0.0)  # 추천은 적 행동을 안 건드림
	var c := load(DIR + "c_slash.tres") as ParryFeelData
	assert_float(c.slash_time).is_between(0.3, 0.7)  # 한칼 기준 약 0.5초 (아직 켜지 않음: 지금 반격 큰 그림에 가려짐)


func test_comparison_presets_load_and_none_is_all_zero() -> void:
	for n in ["none", "a_spark", "b_stagger", "c_slash"]:
		assert_object(load(DIR + n + ".tres") as ParryFeelData).is_not_null()
	var z := load(DIR + "none.tres") as ParryFeelData
	assert_int(z.spark_count).is_equal(0)
	assert_float(z.slash_len).is_equal(0.0)
	assert_float(z.evade_stop_time).is_equal(0.0)
	assert_float(z.counter_stop_time).is_equal(0.0)
	assert_float(z.stagger_radius).is_equal(0.0)


func test_stagger_stuns_only_enemies_inside_the_radius() -> void:
	var near := _enemy_at(Vector2(100, 0))
	var far := _enemy_at(Vector2(900, 0))
	assert_int(ParryFx.stagger_near(get_tree(), Vector2.ZERO, 280.0, 0.7)).is_equal(1)
	assert_bool(near.is_stunned()).is_true()
	assert_bool(far.is_stunned()).is_false()


func test_effects_without_feedback_do_nothing() -> void:
	ParryFx.on_evade(null, ParryFeelData.new())
	ParryFx.on_counter(null, ParryFeelData.new())
	assert_int(ParryFx.stagger_near(null, Vector2.ZERO, 100.0, 1.0)).is_equal(0)


func _feedback_with_player() -> Array:
	Feedback.instance = null
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	f.player = p
	add_child(f)
	return [f, p]


func after_test() -> void:
	GameTime.reset()
	Feedback.instance = null


func test_evade_spark_runs_for_real_and_stays_under_the_fx_cap() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var d := ParryFeelData.get_default()
	var before: int = f.fx._fx.size()
	ParryFx.on_evade(f, d)
	assert_int(f.fx._fx.size() - before).is_equal(d.spark_count)  # 불꽃 한 줄마다 획 하나
	for i in 40:  # 연달아 회피해도 FxLayer 상한 안
		ParryFx.on_evade(f, d)
	assert_int(f.fx._fx.size()).is_less_equal(FxLayer.MAX_FX)


func test_stop_is_skipped_when_the_hero_caster_switch_is_off() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var p: Player = fp[1]
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = p
	add_child(c)
	var d := ParryFeelData.new()
	d.evade_stop_time = 0.2
	d.counter_stop_time = 0.2
	c.hit_stop_enabled = false
	assert_bool(ParryFx.stop_allowed(f)).is_false()
	ParryFx.on_evade(f, d)
	ParryFx.on_counter(f, d)
	assert_bool(GameTime.is_stopped()).is_false()  # 끄면 판이 멈추지 않는다
	c.hit_stop_enabled = true
	assert_bool(ParryFx.stop_allowed(f)).is_true()
	ParryFx.on_evade(f, d)
	assert_bool(GameTime.is_stopped()).is_true()


func test_counter_slash_appears_on_top_and_expires() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var d := load(DIR + "ac_both.tres") as ParryFeelData
	ParryFx.on_counter(f, d)
	var slashes := f.fx.get_children().filter(func(n: Node) -> bool: return n is ParrySlash)
	assert_int(slashes.size()).is_equal(1)
	var s: ParrySlash = slashes[0]
	assert_int(s.z_index).is_greater(0)  # 폭발 그림 위
	assert_float(s.a.distance_to(s.b)).is_equal_approx(d.slash_len, 1.0)
	s._t = s.life  # 시간이 다 되면 사라진다
	s._process(0.016)
	assert_bool(s.is_queued_for_deletion()).is_true()
