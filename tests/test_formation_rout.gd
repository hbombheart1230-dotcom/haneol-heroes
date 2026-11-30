extends GdUnitTestSuite
## 0.4.5 C3: 다 모은 한 방이 대형 구성원 둘 이상을 맞히면 줄 전체가 한꺼번에 넘어지고 (예고 끊김) 글·한 박자 (FormationRout).
## 짧게 놓은 한 방·한 명만 맞힘은 그대로.

const GUNNER := preload("res://data/enemies/waegun_gunner.tres")


func after_test() -> void:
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
