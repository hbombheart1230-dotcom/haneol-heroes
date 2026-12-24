extends GdUnitTestSuite
## 대장 평타 (CommanderBasic, 12-22 시마즈 시안): 기술 사이 칼질 차례·여유·묶어 두기 금지, 광폭 싸움 방식.

const SHIMAZU := "res://data/enemies/noryang_shimazu.tres"
const SLOWEST := 342.0


func before_test() -> void:
	CommanderBasic.override = null
	CommanderBasic.reset()


func after_test() -> void:
	CommanderBasic.override = null


func _boss() -> Enemy:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load(SHIMAZU)
	e.ai_seed = 3
	add_child(e)
	return e


func _row() -> CommanderBasicData:
	return CommanderBasic.table().row(&"noryang_shimazu")


## 기술 하나를 친 것처럼 (사슬 끝).
func _landed(e: Enemy, d: EnemyAttackData, hit: bool = false) -> void:
	e.attack.data = d
	e.attack.last_kind = BossPatternPicker.shape_of(d)
	e.attack.last_hit = hit
	e.attack._next_pattern(100.0)


func _solo(d: EnemyAttackData) -> EnemyAttackData:
	var c := d.duplicate() as EnemyAttackData
	c.follow_up = null
	return c


## 표에는 시마즈·오시와케 (12-23)·이만주 (12-24)만, 다른 대장·정예·중장은 기술만.
func test_only_the_listed_commanders() -> void:
	assert_array(CommanderBasic.table().rows.keys()).is_equal([&"noryang_shimazu", &"silla_relief_chief", &"four_garrisons_chief"])
	assert_object(_boss().attack.basic).is_not_null()
	var o: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	o.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(o)
	assert_object(o.attack.basic if o.attack else null).is_null()


## 중장·정예 줄도 받는다 (지금 표엔 없음): 기술이 하나뿐인 적장도 칼질 뒤 제 기술로 돌아온다. 졸병 줄은 안 받는다.
func test_table_takes_mid_and_elite() -> void:
	var t := CommanderBasicTable.new()
	var row := _row()
	t.rows = {&"my_vice_admiral": row, &"cc_beetle_drummer": row, &"cc2_hopper_leader": row, &"waegun_soldier": row}
	CommanderBasic.override = t
	for f: String in ["my_vice_admiral", "cc_beetle_drummer", "cc2_hopper_leader"]:
		var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
		e.data = load("res://data/enemies/%s.tres" % f)
		add_child(e)
		assert_object(e.attack.basic).override_failure_message(f).is_not_null()
		_landed(e, _solo(e.attack.data))
		assert_bool(CommanderBasic.is_basic(e.attack.data)).override_failure_message(f).is_true()
		for i in 2:  # 쿨이 긴 기술 뒤엔 두 번
			_landed(e, e.attack.data)
			if not CommanderBasic.is_basic(e.attack.data):
				break
		assert_bool(CommanderBasic.is_basic(e.attack.data)).override_failure_message(f + " 기술로 안 돌아옴").is_false()
		var own: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.root_data]
		assert_bool(own.has(e.attack.data)).override_failure_message(f).is_true()
	var g: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	g.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(g)
	assert_object(g.attack.basic if g.attack else null).is_null()


## 자료 한 줄로 꺼진다.
func test_switch_off_by_data() -> void:
	var t := CommanderBasic.table().duplicate(true) as CommanderBasicTable
	var d := _row().duplicate() as CommanderBasicData
	d.enabled = false
	t.rows = {&"noryang_shimazu": d}
	CommanderBasic.override = t
	assert_object(_boss().attack.basic).is_null()


## 걸어서 피할 여유가 3장 띠 (.10~.25초) 안, 큰 한 방 문턱 아래 (숨죽임을 안 부름).
func test_walkable_and_small() -> void:
	for id: StringName in [&"noryang_shimazu", &"four_garrisons_chief"]:
		var d := CommanderBasic.table().row(id)
		for s in d.swings:
			assert_float(CommanderBasicData.walk_margin(s, 393.0, d.react)).is_between(0.10, 0.25)
			assert_float(CommanderBasicData.walk_margin(s, SLOWEST, d.react)).is_between(0.10, 0.25)
			assert_bool(BigHit.is_big(s)).is_false()
		for lv in 3:
			assert_int(d.damage_at(lv)).is_less(20)


## 기술 → 칼질 하나 → 기술. 칼질은 '바로 전 종류'를 덮지 않는다 (칼 베기가 이어서 나올 수 있게).
func test_skill_basic_skill() -> void:
	var e := _boss()
	var charge := _solo(e.data.patterns[1])
	charge.cooldown = 1.0
	_landed(e, charge)
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_true()
	assert_float(e.attack._cooldown).is_equal_approx(_row().rest_before, 0.01)
	_landed(e, e.attack.data)
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_false()
	assert_int(e.attack.last_kind).is_equal(BossPatternPicker.shape_of(charge))
	assert_float(e.attack._cooldown).is_greater_equal(_row().rest_after - 0.01)


## 쿨이 긴 기술 뒤엔 두 번, 사슬이 남은 기술 뒤엔 사슬 먼저.
func test_counts_and_chain_first() -> void:
	var e := _boss()
	var long := _solo(e.data.patterns[1])
	long.cooldown = 2.0
	_landed(e, long)
	_landed(e, e.attack.data)
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_true()
	_landed(e, e.attack.data)
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_false()
	var planks: EnemyAttackData = e.data.patterns[2]
	_landed(e, planks)
	assert_object(e.attack.data).is_same(planks.follow_up)


## 맞은 뒤 다음 타까지 after_hit초 이상, 걸어서 못 피하는 기술 앞은 tight_rest 이상 (내닫기 두 번 연달아 요구하지 않게).
func test_no_pin_and_tight_rest() -> void:
	var e := _boss()
	var b := e.attack.basic
	var cut := (e.data.patterns[0] as EnemyAttackData).duplicate() as EnemyAttackData
	cut.windup = 0.61
	assert_float(b.rest_to(cut, true, 393.0) + cut.windup).is_greater_equal(b.data.after_hit - 0.001)
	e.set_meta(BossFrenzy.META, true)
	assert_float(CommanderBasicData.walk_margin(cut, 393.0, b.data.react)).is_less(b.data.tight_margin)
	assert_float(b.rest_to(cut, false, 393.0)).is_equal_approx(b.data.tight_rest, 0.001)
	cut.windup = 1.2
	assert_float(b.rest_to(cut, false, 393.0)).is_equal_approx(b.data.frenzy_rest_after, 0.001)


## 영웅이 안 닿으면 give_up초 뒤 기술 차례로.
func test_gives_up() -> void:
	var e := _boss()
	_landed(e, _solo(e.data.patterns[1]))
	assert_bool(e.attack.basic.waiting()).is_true()
	e.attack.age += _row().rest_before + _row().give_up + 0.05
	e.attack.basic.wait_tick(400.0)
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_false()


## 끊기면 (휘청) 칼질 없이 다음 기술을 고른다.
func test_cancel_skips_basic() -> void:
	var e := _boss()
	e.attack.data = _solo(e.data.patterns[1])
	e.attack._next_pattern(100.0, false)
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_false()


## 붙어 있기: 광폭 전은 칼질을 기다리는 동안만, 광폭은 늘. 광폭 전엔 피하기 그대로.
func test_stay_and_dodge() -> void:
	var e := _boss()
	assert_bool(e.attack.basic.stays()).is_false()
	assert_bool(CommanderBasic.no_dodge(e)).is_false()
	_landed(e, _solo(e.data.patterns[1]))
	assert_bool(e.attack.basic.stays()).is_true()
	e.set_meta(BossFrenzy.META, true)
	e.attack.data = e.data.patterns[0]
	assert_bool(e.attack.basic.stays()).is_true()
	assert_bool(CommanderBasic.no_dodge(e)).is_true()


## 광폭 걷기는 이 대장 값 하나가 뒤 단계 배율을 갈음한다 (곱해지지 않음). 0이면 뒤 단계 그대로.
func test_frenzy_walk_replaces_the_stage_ratio() -> void:
	var e := _boss()
	e.data = e.data.duplicate()
	e.data.set_meta(BossSpeedAfter.MOVE, 1.35)
	assert_float(BossSpeedAfter.move_ratio(e)).is_equal_approx(1.75, 0.001)
	var d := _row().duplicate() as CommanderBasicData
	d.frenzy_move = 0.0
	e.attack.basic.data = d
	assert_float(BossSpeedAfter.move_ratio(e)).is_equal_approx(1.35, 0.001)


## 광폭 몸 동작: 줄어든 예고와 같은 비율로만 빨라지고 (곱해지지 않음), 예고 길이·맞닿는 때는 그대로. 광폭 전·다른 적은 1.
func test_swing_speeds_up_with_the_shorter_tell_only_in_frenzy() -> void:
	var e := _boss()
	var cut := (e.data.patterns[0] as EnemyAttackData).duplicate() as EnemyAttackData
	cut.set_meta(BossSpeedAfter.PRE, BossSpeedAfter.vals(cut))
	var post := BossSpeedAfter.vals(cut)
	post["w"] = cut.windup * 0.72
	cut.set_meta(BossSpeedAfter.POST, post)
	var fast := BossSpeedAfter.shift(cut)
	e.attack.data = fast
	assert_float(CommanderBasic.swing_speed(e)).is_equal(1.0)
	e.set_meta(BossFrenzy.META, true)
	assert_float(CommanderBasic.swing_speed(e)).is_equal_approx(cut.windup / fast.windup, 0.01)
	e.attack.data = e.attack.basic._swings[0]
	assert_float(CommanderBasic.swing_speed(e)).is_equal_approx(_row().frenzy_swing_basic, 0.001)
	assert_float(e.attack.data.windup).is_equal_approx(0.7, 0.001)  # 평타 예고는 광폭 빠르기를 안 탄다
	var times := [0.1, 0.35, 0.6, 1.0, 1.2, 1.4, 1.7]
	assert_float(LiveAttackMotion.windup_index(times, 4, 1.0, 0.6, 1.0, 1.39)).is_equal_approx(4.0, 0.001)  # 예고 끝 = 맞닿음


## 광폭 화면 밖 따라붙기: 시마즈만 켜지고, 빠르기는 광폭 전 따라붙기와 같다 (광폭 걷기와 곱해지지 않음).
func test_offscreen_catchup_in_frenzy_does_not_stack() -> void:
	var e := _boss()
	var c := OffscreenCatchup.get_default()
	var calm := OffscreenCatchup.mult_for(e, c)
	assert_bool(OffscreenCatchup.eligible(e)).is_true()
	e.set_meta(BossFrenzy.META, true)
	assert_bool(OffscreenCatchup.eligible(e)).is_true()
	assert_float(OffscreenCatchup.mult_for(e, c) * BossSpeedAfter.move_ratio(e)).is_equal_approx(calm, 0.001)
	e.attack.basic = null
	assert_bool(OffscreenCatchup.eligible(e)).is_false()


## 광폭 천장: 지난 10초에 cap번 쳤으면 칼질이 양보하고 기술 차례로.
func test_swings_yield_at_the_strike_cap() -> void:
	var full: Array[float] = []
	for i in 10:
		full.append(20.0 + i * 0.5)
	assert_bool(CommanderBasic.crowded(full, 25.0, 10)).is_true()
	assert_bool(CommanderBasic.crowded(full, 31.0, 10)).is_false()
	assert_bool(CommanderBasic.crowded(full, 25.0, 0)).is_false()
	var e := _boss()
	e.set_meta(BossFrenzy.META, true)
	e.attack.age = 25.0
	var on := _row().duplicate() as CommanderBasicData  # 지금 자료는 광폭 평타 0 (12-23) — 천장은 켰을 때를 본다
	on.frenzy_swings = 1
	e.attack.basic.data = on
	e.attack.basic._struck = full
	_landed(e, _solo(e.data.patterns[1]))
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_false()


## 광폭에서 졸병만 풀린다 (정예는 숨죽임 그대로), 광폭 전엔 아무도 안 풀린다.
func test_frees_only_trash_in_frenzy() -> void:
	var b := _boss()
	var t: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	t.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(t)
	assert_bool(CommanderBasic.frees_trash(b, t)).is_false()
	b.set_meta(BossFrenzy.META, true)
	assert_bool(CommanderBasic.frees_trash(b, t)).is_true()
	t.data = t.data.duplicate()
	t.data.is_elite = true
	assert_bool(CommanderBasic.frees_trash(b, t)).is_false()


## 외침 고리 그림은 피해가 끝날 때 사라지고 다음 고리와 안 겹친다.
func test_ring_art_ends_with_damage() -> void:
	var d := load(FrenzyRing.DATA_PATH) as FrenzyRingData
	assert_float(d.art_time()).is_equal_approx(d.life * d.hit_until, 0.001)
	assert_float(d.art_time()).is_less(d.every)


## 평타 둘 = 부채 하나 + 곧게 내려베는 띠 하나 (12-22 사용자): 답이 다르게 (물러나기 / 옆으로). 띠 여유는 순신 .12초.
func test_one_fan_and_one_lane() -> void:
	var sw := _row().swings
	assert_int(sw.size()).is_equal(2)
	assert_int(sw[0].kind).is_equal(EnemyAttackData.Kind.CONE)
	assert_int(sw[1].kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(CommanderBasicData.walk_margin(sw[1], 393.0, _row().react)).is_equal_approx(0.12, 0.01)
	var l := load("res://data/live3d/noryang_shimazu.tres") as Live3DHeroData
	for s in sw:
		assert_bool(l.clip(String(s.live_anim)).has("strike_i")).is_true()


## 광폭 빠르기를 거는 길(BossFrenzySwap·BossSpeed.attack_at)이 평타를 건드리지 않는다 (표시가 실제로 붙어 있나).
func test_swings_keep_their_tell_in_frenzy() -> void:
	var e := _boss()
	e.set_meta(BossFrenzy.META, true)
	for s in e.attack.basic._swings:
		assert_bool(s.has_meta(BossFrenzySwap.BASIC)).is_true()
		assert_object(BossFrenzySwap.live(e, s)).is_same(s)


## 내려베기가 게임의 시작 문(거리·쉼·동시 상한)을 지나 겨누고, 끝나면 띠 앞의 영웅은 맞고 옆으로 60px 비킨 영웅은 안 맞는다.
func test_lane_cut_starts_and_hits_only_its_lane() -> void:
	var e := _boss()
	e.set_physics_process(false)
	var p: Player = auto_free(Player.new())
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	e.global_position = Vector2.ZERO
	p.global_position = Vector2(0, 200)
	var a := e.attack
	AttackSwap.basic(a, a.basic._swings[1])
	a._cooldown = 0.0
	a.hold_left = 0.0
	assert_bool(EnemyAttackPhase.may_start(a, e.global_position, p)).is_true()
	a.tick(1.0 / 60.0, e.global_position, p)
	assert_int(a.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(a._windup_total).is_equal_approx(0.6, 0.01)
	assert_bool(a.contains(Vector2(0, 200))).is_true()
	assert_bool(a.contains(Vector2(60, 200))).is_false()
	assert_bool(a.contains(Vector2(0, 300))).is_false()
	for i in 50:
		a.tick(1.0 / 60.0, e.global_position, p)
	assert_int(a.strikes).is_equal(1)


## 23.1은 23보다 어려워지지 않게 (12-23 사용자 "살짝 빡세다"): 광폭 동안 평타를 끼우지 않는다, 광폭 전에는 끼운다.
func test_no_swings_in_frenzy() -> void:
	var e := _boss()
	_landed(e, _solo(e.data.patterns[1]))
	assert_bool(CommanderBasic.is_basic(e.attack.data)).is_true()
	var f := _boss()
	f.set_meta(BossFrenzy.META, true)
	_landed(f, _solo(f.data.patterns[1]))
	assert_bool(CommanderBasic.is_basic(f.attack.data)).is_false()


## 오시와케 평타 (12-23): 부채 하나, 걸어서 피할 여유는 시마즈 부채와 같은 범위, 큰 한 방 문턱 아래, 광폭엔 평타 없음, 3D 칼 베기 동작에 맞닿는 칸이 있다.
func test_oshiwake_basic_row() -> void:
	var d := CommanderBasic.table().raw(&"silla_relief_chief")  # 보류 중이라 row()는 null
	assert_object(CommanderBasic.table().row(&"silla_relief_chief")).is_null()
	assert_bool(d.enabled).is_false()
	assert_int(d.swings.size()).is_equal(1)
	var s: EnemyAttackData = d.swings[0]
	assert_int(s.kind).is_equal(EnemyAttackData.Kind.CONE)
	assert_float(CommanderBasicData.walk_margin(s, 393.0, d.react)).is_between(0.10, 0.25)
	assert_float(CommanderBasicData.walk_margin(s, SLOWEST, d.react)).is_between(0.10, 0.25)
	assert_int(d.damage_at(2)).is_less(BigHit.DATA.min_damage)  # 지옥 값까지
	assert_int(d.frenzy_swings).is_equal(0)
	var l := load("res://data/live3d/silla_relief_chief.tres") as Live3DHeroData
	assert_bool(l != null and l.clip(String(s.live_anim)).has("strike_i")).is_true()


## 평타 그래픽 쓸기 (12-23 메인): 그림 없이, 기술 쓸기(소다)보다 가늘고(폭 0.5배 이하), 총 0.25초 안에 마름. 두 대장 모두 자료가 있다.
func test_basic_flow_thin_and_short() -> void:
	var soda := load("res://data/vfx/flow/soda_sweep.tres") as FlowRibbonData
	for id: StringName in [&"noryang_shimazu", &"silla_relief_chief"]:
		var f := CommanderBasic.table().raw(id).flow
		assert_object(f).override_failure_message(String(id)).is_not_null()
		assert_float(f.life()).is_less_equal(0.25 + 0.001)
		assert_float(f.thick).is_less_equal(soda.thick * 0.5)
		assert_object(f.palette).is_not_null()


## 곧은 줄 쓸기(내려베기): 몸 쪽 끝 0, 바깥 끝 = 판정 길이, 두께는 폭의 몫.
func test_flow_line_runs_along_the_lane() -> void:
	var fx: FlowLineFx = auto_free(FlowLineFx.line(self, CommanderBasic.table().raw(&"noryang_shimazu").flow, Vector2.ZERO, Vector2.RIGHT, 260.0, 100.0))
	assert_object(fx).is_not_null()
	assert_vector(fx.at(0.0, 0.5)).is_equal_approx(Vector2(0, 0), Vector2(0.01, 0.01))
	assert_vector(fx.at(1.0, 0.5)).is_equal_approx(Vector2(260, 0), Vector2(0.01, 0.01))
	assert_float(fx.at(1.0, 1.0).y).is_greater(0.0)
	assert_float(fx.at(1.0, 1.0).y).is_less_equal(40.0)


## 기술 칼 베기 칼붓(길)은 자료로 남기되 꺼 둔다 (12-23 메인): 두 대장 모두 그 이름의 기술이 실제로 있고 부채이며, skill_flow는 있고 skill_moves는 비었다 → 안 그린다.
func test_skill_flow_lands_on_existing_cut() -> void:
	for id: StringName in [&"noryang_shimazu", &"silla_relief_chief"]:
		var row := CommanderBasic.table().raw(id)
		assert_object(row.skill_flow).override_failure_message(String(id)).is_not_null()
		assert_array(row.skill_moves).is_empty()  # 꺼 둠. 켜려면 [&"칼 베기"]
		var data := load("res://data/enemies/%s.tres" % id) as EnemyData
		var cut: EnemyAttackData = null
		for p: EnemyAttackData in data.patterns:
			if p.move_name == "칼 베기":
				cut = p
		assert_object(cut).override_failure_message(String(id)).is_not_null()
		assert_bool(cut.kind == EnemyAttackData.Kind.CONE or cut.swept()).is_true()  # 부채 또는 가로 띠 (오시와케 12-24)
		assert_float(row.skill_flow.thick).is_greater(row.flow.thick)
