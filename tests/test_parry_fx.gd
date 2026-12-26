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
	# 반격하는 순간 K1+K2 (사용자 2026-12-01, Ronin 막는 순간 기준): 둘레 적 휘청 + 한지색 화면 번쩍. 예전 '적 행동 안 건드림'을 바꿈.
	assert_float(d.stagger_radius).is_equal_approx(180.0, 0.001)
	assert_float(d.stagger_time).is_equal_approx(0.45, 0.001)
	assert_float(d.screen_flash_alpha).is_equal_approx(0.35, 0.001)
	assert_float(d.screen_flash_hold).is_equal_approx(0.15, 0.001)
	assert_float(d.screen_flash_fade).is_equal_approx(0.3, 0.001)
	assert_float(d.slash_len).is_greater(0.0)  # 한칼도 켜짐 (사용자 결정 12-01)
	assert_float(d.slash_time).is_between(0.1, 0.2)  # 12-26: 짧게 (예전 0.55초)
	assert_float(d.slash_len).is_less_equal(260.0)  # 영웅과 막은 적 사이만 (예전 640px = 화면을 가로지름)


func test_comparison_presets_load_and_none_is_all_zero() -> void:
	for n in ["none", "a_spark", "b_stagger", "c_slash"]:
		assert_object(load(DIR + n + ".tres") as ParryFeelData).is_not_null()
	var z := load(DIR + "none.tres") as ParryFeelData
	assert_int(z.spark_count).is_equal(0)
	assert_float(z.slash_len).is_equal(0.0)
	assert_float(z.evade_stop_time).is_equal(0.0)
	assert_float(z.counter_stop_time).is_equal(0.0)
	assert_float(z.stagger_radius).is_equal(0.0)


func _enemy_of(path: String, pos: Vector2) -> Enemy:
	var e: Enemy = auto_free(ENEMY.instantiate())
	e.data = load(path)
	add_child(e)
	e.global_position = pos
	return e


## 회피 성공 휘청은 전투 쪽 (EnemyHits.parry_near, Codex d51d8d9e): 반경 안 잡몹만 경직, 먼 적·우두머리는 그대로.
func test_parry_stagger_hits_trash_in_radius_not_bosses() -> void:
	var near := _enemy_of("res://data/enemies/waegun_soldier.tres", Vector2(100, 0))
	var far := _enemy_of("res://data/enemies/waegun_soldier.tres", Vector2(900, 0))
	var boss := _enemy_of("res://data/enemies/waegun_commander.tres", Vector2(0, 100))
	var n := EnemyHits.parry_near([near, far, boss], Vector2.ZERO, 280.0, 0.45)
	assert_int(n).is_equal(1)
	assert_bool(near.reaction.is_staggered()).is_true()
	assert_bool(far.reaction.is_staggered()).is_false()
	assert_bool(boss.is_stunned()).is_false()  # 우두머리는 자세·면역 규칙 그대로 (회피마다 멈추지 않음)
	assert_bool(boss.reaction == null or not boss.reaction.is_staggered()).is_true()
	if boss.reaction:  # 묶지 않고 그림만 움찔 (메인 결정)
		assert_bool(boss.reaction.squash_mult() != Vector2.ONE or boss.reaction._age == 0.0).is_true()


## 빠른 연속 회피로 잡몹을 계속 묶지 못한다: 같은 적은 stagger_cooldown(1.5초) 안에 다시 안 걸림 (시뮬 시계 EnemyAttack.clock).
func test_same_enemy_waits_the_cooldown_before_staggering_again() -> void:
	var e := _enemy_of("res://data/enemies/waegun_soldier.tres", Vector2(50, 0))
	var t := [10.0]
	EnemyAttack.clock = func() -> float: return t[0]
	assert_float(ParryFeelData.get_default().stagger_cooldown).is_equal_approx(1.5, 0.001)
	assert_bool(EnemyHits.parry_stagger(e, 0.45, 1.5)).is_true()
	for k in 120:  # 경직(0.45)과 그 뒤 다시 안 걸리는 쉼(stagger_guard 0.6)까지 다 풀림 — 쿨만 남는다
		e.reaction.tick(1.0 / 60.0)
	t[0] = 11.0  # 1초 뒤: 쿨 안
	assert_bool(EnemyHits.parry_stagger(e, 0.45, 1.5)).is_false()
	t[0] = 11.6  # 1.6초 뒤: 다시 걸림
	assert_bool(EnemyHits.parry_stagger(e, 0.45, 1.5)).is_true()
	EnemyAttack.clock = Callable()


## 연결: 회피 성공(Player.evaded) → SkillCaster.on_evade가 둘레 잡몹을 휘청 (연출 없는 시뮬에도 들어간다).
func test_skill_caster_on_evade_staggers_nearby_trash() -> void:
	var e := _enemy_of("res://data/enemies/waegun_soldier.tres", Vector2(60, 0))
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = p
	c.enemy_source = func() -> Array: return [e]
	c.on_evade()
	assert_bool(e.reaction.is_staggered()).is_true()


func test_effects_without_feedback_do_nothing() -> void:
	ParryFx.on_evade(null, ParryFeelData.new())
	ParryFx.on_counter(null, ParryFeelData.new())
	assert_int(EnemyHits.parry_near([], Vector2.ZERO, 100.0, 1.0)).is_equal(0)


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
	HitLog.cur = null
	EnemyAttack.clock = Callable()  # 시계를 바꾼 시험이 실패해도 남지 않게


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


func test_counter_slash_sits_between_the_burst_and_the_telegraph_and_fades() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var d := load(DIR + "ac_both.tres") as ParryFeelData
	ParryFx.on_counter(f, d)
	var slashes := f.fx.get_children().filter(func(n: Node) -> bool: return n is ParrySlash)
	assert_int(slashes.size()).is_equal(1)
	var s: ParrySlash = slashes[0]
	assert_bool(s.z_as_relative).is_false()
	var rim_z: int = Enemy.ai_data().telegraph_rim_z
	assert_int(s.z_index).is_greater(20)  # 폭발 그림·접점 섬광(20) 위
	assert_int(s.z_index).is_less(rim_z)  # 적 위험 예고 고리 아래 (예고는 가려지지 않는다)
	assert_float(s.a.distance_to(s.b)).is_equal_approx(ParryFx.MIN_LEN, 1.0)  # 적이 없으면 짧게
	assert_float(ParrySlash.fade_at(0.1)).is_greater(ParrySlash.fade_at(0.5))  # 시간이 흐르며 옅어짐
	assert_float(ParrySlash.fade_at(0.5)).is_greater(ParrySlash.fade_at(0.95))
	assert_float(ParrySlash.fade_at(1.0)).is_equal(0.0)
	s._t = s.life  # 시간이 다 되면 사라진다
	s._process(0.016)
	assert_bool(s.is_queued_for_deletion()).is_true()


## 반격 멈칫이 막 걸린 틀 (delta는 여느 빠르기, 배율은 이미 0.05): 짧은 획이 그려지기 전에 사라지지 않는다.
func test_short_slash_survives_the_frame_the_stop_starts() -> void:
	var fp := _feedback_with_player()
	var s := ParrySlash.spawn((fp[0] as Feedback).fx, Vector2.ZERO, Vector2(100, 0), 30.0, 0.15, Color.WHITE)
	Engine.time_scale = 0.05
	s._process(1.0 / 60.0)
	Engine.time_scale = 1.0
	assert_bool(s.is_queued_for_deletion()).is_false()
	assert_float(s._t).is_less(s.life * 0.5)


func test_counter_slash_count_is_capped() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var d := load(DIR + "ac_both.tres") as ParryFeelData
	var all := []
	for i in 10:  # 빠른 반격이 겹쳐도
		all.append(ParrySlash.spawn(f.fx, Vector2.ZERO, Vector2(100, 0), 60.0, 0.55, Color.WHITE))
	var alive := all.filter(func(n: ParrySlash) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	assert_int(alive.size()).is_less_equal(ParrySlash.MAX_LIVE)
	assert_bool(is_instance_valid(all[all.size() - 1]) and not all[all.size() - 1].is_queued_for_deletion()).is_true()  # 가장 새것은 남는다


func test_blade_polygon_is_skipped_when_it_would_be_degenerate() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var a := Vector2(0, 0)
	var b := Vector2(640, 0)
	assert_bool(ParrySlash.fill_blade(pts, a, b, 0.0)).is_false()  # 처음 프레임(펼침 0): 한 줄로 겹침
	assert_bool(ParrySlash.fill_blade(pts, a, b, 0.2)).is_false()
	assert_bool(ParrySlash.fill_blade(pts, a, a, 30.0)).is_false()  # 두 끝이 같은 점
	assert_bool(ParrySlash.fill_blade(pts, a, b, NAN)).is_false()  # 값이 망가져도 건너뜀
	assert_bool(ParrySlash.fill_blade(pts, Vector2(NAN, 0), b, 30.0)).is_false()
	assert_bool(ParrySlash.fill_blade(pts, a, Vector2(INF, 0), 30.0)).is_false()
	var buf_before := pts
	assert_bool(ParrySlash.fill_blade(pts, a, b, 30.0)).is_true()
	assert_int(pts.size()).is_equal(4)  # 같은 네 칸을 고쳐 씀 (할당 없음)
	assert_bool(Geometry2D.triangulate_polygon(pts).size() >= 3).is_true()  # 넓이가 있어 삼각분할이 된다
	assert_array(buf_before).is_equal(pts)


## 칼자국은 막아 낸 적까지만 (12-26 사용자 "칼질하고 상관이 없다"): 더 가까운 딴 적이 있어도 회피한 그 적 쪽.
func test_slash_goes_to_the_parried_foe_not_the_nearest() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var foe := _enemy_at(Vector2(0, -170))
	_enemy_at(Vector2(80, 60))
	HitLog.cur = foe
	ParryFx.on_evade(f, ParryFeelData.new())
	HitLog.cur = null
	assert_object(ParryFx.foe_of(f, Vector2.ZERO)).is_same(foe)
	ParryFx.on_counter(f, ParryFeelData.get_default())
	var s: ParrySlash = f.fx.get_children().filter(func(n: Node) -> bool: return n is ParrySlash)[0]
	assert_vector(s.a).is_equal_approx(Vector2.ZERO, Vector2.ONE)
	assert_vector(s.b).is_equal_approx(Vector2(0, -170), Vector2.ONE)


func test_parried_foe_note_ends_with_the_counter_window_and_survives_a_freed_foe() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var t := [10.0]
	EnemyAttack.clock = func() -> float: return t[0]
	var foe := ENEMY.instantiate() as Enemy
	foe.data = load("res://data/enemies/waegun_gunner.tres")
	add_child(foe)
	foe.global_position = Vector2(0, -170)
	var near := _enemy_at(Vector2(80, 60))
	HitLog.cur = foe
	ParryFx.on_evade(f, ParryFeelData.new())
	HitLog.cur = null
	t[0] = 11.5  # 반격 시간(1초)이 지남
	assert_object(ParryFx.foe_of(f, Vector2.ZERO)).is_same(near)
	t[0] = 10.5
	foe.free()
	assert_object(ParryFx.foe_of(f, Vector2.ZERO)).is_same(near)


## 제 틱에서 치는 표시·화약통: 곁에서 다른 적이 공격 중이어도 표시 주인 쪽. 쓰고 나면 지워진다.
func test_mark_evade_notes_the_mark_owner_and_counter_spends_the_note() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var p: Player = fp[1]
	var boss := _enemy_at(Vector2(0, -170))
	var near := _enemy_at(Vector2(80, 60))
	var on_evade := func() -> void: ParryFx.on_evade(f, ParryFeelData.new())
	p.evaded.connect(on_evade)
	HitLog.evade_from(boss, p, true)
	assert_object(HitLog.cur).is_null()
	assert_object(ParryFx.foe_of(f, Vector2.ZERO)).is_same(boss)
	ParryFx.on_counter(f, ParryFeelData.get_default())
	assert_bool(p.has_meta(ParryFx.FOE)).is_false()
	assert_object(ParryFx.foe_of(f, Vector2.ZERO)).is_same(near)


## 손뼈를 읽는 띠가 반격을 그리면 공통 획은 안 뜬다 (칼자국은 하나).
func test_no_common_slash_when_the_weapon_trail_draws_the_counter() -> void:
	var fp := _feedback_with_player()
	var f: Feedback = fp[0]
	var t: BonedTrail = auto_free(BonedTrail.new())
	t._slots = {"COUNTER": 0.5}
	(fp[1] as Player).set_meta(BladeTrailFx.META, t)
	assert_bool(t.draws_counter()).is_true()
	ParryFx.on_counter(f, ParryFeelData.get_default())
	assert_int(f.fx.get_children().filter(func(n: Node) -> bool: return n is ParrySlash).size()).is_equal(0)


class BonedTrail extends BladeTrailFx:
	func _boned() -> bool:
		return true

	func _process(_delta: float) -> void:
		pass

	func _ready() -> void:
		pass


func test_ranged_evade_notes_no_foe() -> void:
	var fp := _feedback_with_player()
	var foe := _enemy_at(Vector2(0, -170))
	(fp[1] as Player).last_evade_ranged = true
	HitLog.cur = foe
	ParryFx.on_evade(fp[0], ParryFeelData.new())
	HitLog.cur = null
	assert_bool((fp[1] as Player).has_meta(ParryFx.FOE)).is_false()


func test_reach_is_capped_and_never_zero() -> void:
	var p: Player = _feedback_with_player()[1]
	var far := _enemy_at(Vector2(900, 0))
	assert_vector(ParryFx.reach(p, far, 240.0)).is_equal_approx(Vector2(240, 0), Vector2.ONE)
	far.global_position = Vector2.ZERO  # 영웅과 같은 자리: 몸이 보는 쪽으로 짧게
	assert_float(ParryFx.reach(p, far, 240.0).length()).is_equal_approx(ParryFx.MIN_LEN, 1.0)


## 칼끝 띠가 반격을 그리는 영웅은 띠가 칼자국이다 (광개토 창·사임당 붓). 순신은 울돌목 그림만.
func test_weapon_trail_is_the_counter_slash_where_there_is_one() -> void:
	var heroes := BladeTrailFx.load_data().heroes
	for id in ["gwanggaeto", "shin_saimdang"]:
		assert_float(float(heroes[id].get("parry_share", 0.0))).is_greater(0.0)
		assert_bool((heroes[id]["slots"] as Dictionary).has("COUNTER")).is_true()
	assert_bool((heroes["yi_sun_sin"] as Dictionary).has("parry_share")).is_false()
	var t: BladeTrailFx = auto_free(BladeTrailFx.new())
	t._slots = heroes["shin_saimdang"]["slots"]
	t.parry_share = 0.4
	t._on_cast(SkillCaster.Slot.COUNTER, 1)
	assert_bool(t._parry).is_true()
	t._on_cast(SkillCaster.Slot.TAP, 1)
	assert_bool(t._parry).is_false()  # 다른 기술의 띠는 제 색
	t._on_cast(SkillCaster.Slot.COUNTER, 1)
	t._on_basic(Vector2.RIGHT)
	assert_bool(t._parry).is_false()  # 이어진 평타도 제 색
	assert_bool(t.draws_counter()).is_false()  # 손뼈를 못 읽으면 막은 적까지의 획으로


## 반격 띠 색: 사임당은 제 남보라 먹 (영웅마다 붓 하나), 광개토만 금빛. 한 바퀴 돌아도 고리로 닫히지 않는다.
func test_parry_trail_keeps_the_hero_ink_and_never_closes_a_ring() -> void:
	var h := BladeTrailFx.load_data().heroes
	assert_bool(bool(h["gwanggaeto"].get("parry_gold", false))).is_true()
	assert_bool((h["shin_saimdang"] as Dictionary).has("parry_gold")).is_false()
	var ring: Array[Dictionary] = []
	for i in 41:  # 한 바퀴 (오래된 점이 앞)
		ring.append({"tip": Vector2.from_angle(TAU * i / 40.0) * 80.0})
	var sweep := deg_to_rad(float(h["shin_saimdang"]["parry_sweep"]))
	var dry := BladeTrailFx.dry_by_turn(ring, sweep)
	assert_float(dry[40]).is_equal(0.0)  # 붓끝은 젖어 있고
	assert_float(dry[8]).is_equal(1.0)  # 꼬리(279도 뒤)는 다 마른다
	assert_float(dry[20]).is_between(0.2, 0.8)
	assert_int(BladeTrailFx.dry_by_turn(ring, 0.0).size()).is_equal(0)


## 화면 번쩍: 기본값은 꺼짐, 켜면 한지색 판이 바로 진해졌다가 머문 뒤 걷힌다 (붉은색 아님, Ink.SEAL은 적 위험 전용).
func test_screen_flash_off_by_default_and_hanji_when_on() -> void:
	assert_float(ParryFeelData.new().screen_flash_alpha).is_equal(0.0)
	var a := _feedback_with_player()
	var f: Feedback = a[0]
	var d := ParryFeelData.new()
	d.screen_flash_alpha = 0.35
	var tw := ParryFx.flash(f, d)
	var rect := ImpactFx.flash_rect(f)
	assert_float(rect.modulate.a).is_equal_approx(0.35, 0.001)
	assert_bool(rect.color.r > 0.8 and rect.color.g < 0.35 and rect.color.b < 0.35).is_false()
	tw.custom_step(0.1)  # 머무는 동안은 그대로
	assert_float(rect.modulate.a).is_equal_approx(0.35, 0.001)
	tw.custom_step(0.4)  # 머묾 0.15 + 걷힘 0.3 지나면 다 걷힘 (타이머 대신 트윈을 밀어 본다: 시험 도구 시간에 안 기댐)
	assert_float(rect.modulate.a).is_less(0.05)


## 공용 번짐 막: 새 번쩍이 앞 트윈을 죽인다 (옛 걷힘이 새 번쩍을 줄이지 않게), 구역 넘기·판 끝에서 바로 지운다.
func test_shared_flash_restarts_and_clears() -> void:
	var a := _feedback_with_player()
	var f: Feedback = a[0]
	var first := ImpactFx.flash(f, Color.WHITE, 0.5, 0.0, 0.3)
	first.custom_step(0.2)
	var second := ImpactFx.flash(f, Color.WHITE, 0.35, 0.15, 0.3)
	assert_bool(first.is_valid()).is_false()
	var rect := ImpactFx.flash_rect(f)
	assert_float(rect.modulate.a).is_equal_approx(0.35, 0.001)
	second.custom_step(0.1)
	assert_float(rect.modulate.a).is_equal_approx(0.35, 0.001)
	ImpactFx.clear_flash(f)
	assert_float(rect.modulate.a).is_equal(0.0)
	assert_bool(second.is_valid()).is_false()


## 우선순위: 보스 끝 번쩍이 걷히는 중엔 회피 번쩍이 덮지 않는다, 끝난 뒤엔 다시 걸린다.
func test_finale_flash_is_not_cut_by_a_parry_flash() -> void:
	var a := _feedback_with_player()
	var f: Feedback = a[0]
	var fin := ImpactFx.flash(f, Color.WHITE, 0.8, 0.0, 0.6, ImpactFx.FLASH_FINALE)
	var rect := ImpactFx.flash_rect(f)
	assert_object(ImpactFx.flash(f, Color.WHITE, 0.35, 0.15, 0.3, ImpactFx.FLASH_PARRY)).is_null()
	assert_bool(fin.is_valid()).is_true()
	assert_float(rect.modulate.a).is_equal_approx(0.8, 0.001)
	fin.custom_step(0.7)  # 끝 번쩍이 다 걷힘
	assert_object(ImpactFx.flash(f, Color.WHITE, 0.35, 0.15, 0.3, ImpactFx.FLASH_PARRY)).is_not_null()
	assert_float(rect.modulate.a).is_equal_approx(0.35, 0.001)
