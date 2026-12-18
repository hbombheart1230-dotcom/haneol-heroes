extends GdUnitTestSuite
## 0.4.5 C3: 다 모은 한 방이 대형 구성원 둘 이상을 맞히면 줄 전체가 한꺼번에 넘어지고 (예고 끊김) 글·한 박자 (FormationRout).
## 짧게 놓은 한 방·한 명만 맞힘은 그대로.

const GUNNER := preload("res://data/enemies/waegun_gunner.tres")


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	GameTime.reset()
	EnemyAttack.active_windups = 0


func _ctx(stop_on: bool = true) -> SkillContext:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.hit_stop_enabled = stop_on
	return ctx


func _formation(n: int) -> FormationBrain:
	var d := FormationData.new()
	d.shape = FormationData.Shape.LINE
	d.count = n
	d.spacing = 70.0
	d.member = GUNNER
	var b := FormationBrain.new(d, null, Vector2(0, -600), Vector2.DOWN)
	for i in n:
		var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
		e.data = GUNNER
		b.join(e, i)
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = Vector2(-70 + 70 * i, -600)
	return b


func _down(b: FormationBrain) -> int:
	return b.alive().filter(func(e: Enemy) -> bool: return e.reaction.is_down()).size()


func test_data_defaults() -> void:
	var d := FormationRout.DATA
	assert_int(d.min_hits).is_equal(2)
	assert_bool(d.topple_all).is_true()
	assert_str(d.label).is_equal("멀리 꿰뚫음")
	assert_float(d.label_color.r - d.label_color.g).is_less(0.3)  # 붉은색 아님 (금빛)


func test_only_full_release_arms_the_rout() -> void:
	var def: SkillDef = (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.charge
	var short := _ctx()
	ChargeRelease.play(short, def, 0.3, Vector2.ZERO, Vector2.UP)
	assert_object(short.rout).is_null()
	var full := _ctx()
	ChargeRelease.play(full, def, 1.0, Vector2.ZERO, Vector2.UP)
	assert_object(full.rout).is_not_null()


func test_two_hits_topple_the_whole_line_and_cut_the_volley() -> void:
	var b := _formation(4)
	var routed := [0]
	b.routed.connect(func() -> void: routed[0] += 1)
	var al := b.alive()
	(al[3] as Enemy).attack.state = EnemyAttack.State.WINDUP  # 맞지 않은 사람이 겨누는 중
	var ctx := _ctx()
	FormationRout.arm(ctx)
	ctx.hit(al[0], 1)
	assert_int(routed[0]).is_equal(0)  # 한 명은 아직
	ctx.hit(al[1], 1)
	assert_int(routed[0]).is_equal(1)
	assert_int(_down(b)).is_equal(4)  # 맞지 않은 둘까지 넘어진다
	assert_int((al[3] as Enemy).attack.state).is_equal(EnemyAttack.State.READY)  # 예고 끊김
	assert_bool(GameTime.is_stopped()).is_true()  # 한 박자
	ctx.hit(al[2], 1)
	assert_int(routed[0]).is_equal(1)  # 대형마다 한 번
	assert_int(ctx.rout.routed_count()).is_equal(1)


func test_without_full_release_nothing_topples() -> void:
	var b := _formation(4)
	var al := b.alive()
	var ctx := _ctx()  # 다 모으지 않음 (rout 없음)
	ctx.hit(al[0], 1)
	ctx.hit(al[1], 1)
	assert_bool((al[3] as Enemy).reaction.is_down()).is_false()


func test_helper_cast_topples_but_does_not_stop_the_game() -> void:
	var b := _formation(3)
	var al := b.alive()
	var ctx := _ctx(false)  # 같이 싸우기 도우미: 멈춤 끔
	FormationRout.arm(ctx)
	ctx.hit(al[0], 1)
	ctx.hit(al[2], 1)
	assert_int(_down(b)).is_equal(3)
	assert_bool(GameTime.is_stopped()).is_false()


func test_two_formations_each_rout_once_with_one_beat() -> void:
	var a := _formation(3)
	var c := _formation(3)
	var ctx := _ctx()
	FormationRout.arm(ctx)
	ctx.hit(a.alive()[0], 1)
	ctx.hit(c.alive()[0], 1)  # 서로 다른 대형 한 명씩은 무너지지 않는다
	assert_int(ctx.rout.routed_count()).is_equal(0)
	ctx.hit(a.alive()[1], 1)
	ctx.hit(c.alive()[1], 1)
	assert_int(ctx.rout.routed_count()).is_equal(2)


## 무너지면 줄을 가로지르는 붓 획(0.5초)과 글이 남는다 (Ronin 큰 타 칼자국 응용).
func test_rout_leaves_a_brush_slash_across_the_line_and_a_label() -> void:
	var b := _formation(4)
	var al := b.alive()
	var ctx := _ctx()
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	FormationRout.arm(ctx)
	ctx.hit(al[0], 1)
	var before: int = ctx.fx._fx.filter(func(f: Dictionary) -> bool: return f["kind"] == "slash").size()
	ctx.hit(al[1], 1)
	var slashes: Array = ctx.fx._fx.filter(func(f: Dictionary) -> bool: return f["kind"] == "slash")
	assert_int(slashes.size()).is_equal(before + 1)
	var s: Dictionary = slashes.back()
	assert_float((s["a"] as Vector2).distance_to(s["b"])).is_greater(70.0 * 3)  # 양 끝 너머까지
	assert_float(float(s["dur"])).is_equal_approx(0.5, 0.001)
	assert_int(ctx.fx._fx.filter(func(f: Dictionary) -> bool: return f.get("text", "") == "멀리 꿰뚫음").size()).is_equal(1)


## 끊김 갑옷이 걸린 예고(guard_next 뒤)도 무너짐이 끊는다: 그 한 명만 쏘는 일제 사격 일부가 남지 않게.
func test_rout_cuts_an_armored_windup_too() -> void:
	var b := _formation(3)
	var al := b.alive()
	var guarded := al[2] as Enemy
	guarded.attack.guard_next = true
	assert_bool(guarded.attack.begin_windup(guarded.global_position, _ctx().player)).is_true()
	assert_bool(guarded.attack.can_interrupt()).is_false()  # 보통 맞음으로는 안 끊긴다
	var ctx := _ctx()
	FormationRout.arm(ctx)
	ctx.hit(al[0], 1)
	ctx.hit(al[1], 1)
	assert_int(guarded.attack.state).is_equal(EnemyAttack.State.READY)


## 원거리(사격) 대형에만: 구성원 공격이 사격이 아닌 대형은 다 모은 한 방에 여럿 맞아도 무너지지 않는다.
func test_only_ranged_formations_rout() -> void:
	var b := _formation(3)
	var melee := FormationData.new()
	melee.member = load("res://data/enemies/chaser.tres")
	assert_bool(FormationRout.counts(b, FormationRout.DATA)).is_true()
	b.data = melee
	assert_bool(FormationRout.counts(b, FormationRout.DATA)).is_false()
	var ctx := _ctx()
	FormationRout.arm(ctx)
	ctx.hit(b.alive()[0], 1)
	ctx.hit(b.alive()[1], 1)
	assert_int(ctx.rout.routed_count()).is_equal(0)
	for f: String in ["hansan_gunner_line", "manchuria_khitan_arc", "gyeongbok_jurchen_ring", "chochungdo_hopper_swarm"]:
		var fb := FormationBrain.new(load("res://data/formations/%s.tres" % f), null, Vector2.ZERO, Vector2.DOWN)
		assert_bool(FormationRout.counts(fb, FormationRout.DATA)).override_failure_message(f).is_true()  # 네 전장 대형은 모두 사격


## 무너진 뒤에도 대형 주기는 돈다: 끊긴 일제 사격은 장전으로 넘어가고, 일어난 뒤 다시 같이 겨눈다.
func test_cycle_resumes_after_rout() -> void:
	var ctx := _ctx()
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.target = ctx.player
	var b := _formation(3)
	b.spawner = sp
	b.data.form_time = 0.0
	b.data.move_time = 0.1
	b.data.halt_time = 0.0
	b.data.reload_time = 0.3
	var aims := [0]
	b.aimed.connect(func(_m: Array) -> void: aims[0] += 1)
	var dt := 1.0 / 60.0
	for i in 60:
		b.tick(dt)
		if aims[0] > 0:
			break
	assert_int(aims[0]).is_equal(1)
	FormationRout.arm(ctx)
	ctx.hit(b.alive()[0], 1)
	ctx.hit(b.alive()[1], 1)
	assert_int(ctx.rout.routed_count()).is_equal(1)
	b.tick(dt)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.RELOAD)  # 끊긴 사격 = 쏜 것으로 장전
	for i in 600:  # 넘어짐(down_time)이 풀리면 다시 겨눈다
		b.tick(dt)
		for e: Enemy in b.alive():
			e.reaction.tick(dt)
		if aims[0] > 1:
			break
	assert_int(aims[0]).is_equal(2)


## FxLayer 상한이 차도 막 생긴 붓 획·글은 그려진다 (가장 오래된 기록을 뺀다).
func test_fx_cap_keeps_the_newest() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	for i in FxLayer.MAX_FX:
		fx.add_slash(Vector2.ZERO, Vector2(i, 0), 10.0, 5.0, Color.WHITE)
	fx.add_label(Vector2.ZERO, "멀리 꿰뚫음", Color.WHITE)
	assert_int(fx._fx.size()).is_equal(FxLayer.MAX_FX)
	assert_str(String(fx._fx.back().get("text", ""))).is_equal("멀리 꿰뚫음")
	assert_float((fx._fx.front()["b"] as Vector2).x).is_equal(1.0)  # 맨 처음 것이 빠졌다


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)
