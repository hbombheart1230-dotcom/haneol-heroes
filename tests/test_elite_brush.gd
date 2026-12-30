extends GdUnitTestSuite
## 한산·명량 정예·중장의 제 붓 획 (35, EliteBrush): 어느 기술에 걸리나, 맞는 틀에 다 그어지나, 다른 무대는 그대로인가.

const TROOP := {"hansan": "res://data/vfx/element/waki_dry_troop.tres", "myeongnyang": "res://data/vfx/element/kurushima_typhoon_troop.tres"}
## 사임당 전장 셋 (이끼·잎·꿀): 내려찍기까지 제 획.
const GARDEN := {"chochungdo": "res://data/vfx/element/oidang_moss.tres", "deulkkot": "res://data/vfx/element/jungnim_leaves.tres", "mukpodo": "res://data/vfx/element/mukpo_bees.tres"}
## 곧은 찌르기만 제 획 (37): 나머지는 예전 그림.
const CUT_ONLY := ["galohan_earth", "oshiwake_iron", "galdahap_snow_troop", "limanju_ice_troop", "murongxi_blizzard_troop", "shimazu_fire", "soda_powder"]
const K := EnemyAttackData.Kind
const HIT := "res://data/vfx/hit/%s.tres"


func _attack(kind: int, title: String = "") -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.move_name = title
	d.length = 300.0
	d.width = 60.0
	return d


func _brush(stage: String) -> EliteBrushData:
	return (load(TROOP.get(stage, GARDEN.get(stage))) as BossElementSet).elite


func test_only_these_stages_have_it() -> void:
	assert_object(BossElementSet.new().elite).is_null()
	for f in DirAccess.get_files_at("res://data/vfx/element"):
		var s := load("res://data/vfx/element/" + f) as BossElementSet
		if s:
			assert_bool(s.elite != null).override_failure_message(f).is_equal((TROOP.values() + GARDEN.values()).has("res://data/vfx/element/" + f) or CUT_ONLY.has(f.get_basename()))


## 앞서 긋는 획: 베기는 모두, 둘레 치기는 이름을 적은 것만.
func test_which_moves_are_led() -> void:
	for stage in TROOP:
		assert_object(EliteBrush.led(_brush(stage), _attack(K.CONE))).is_not_null()
		assert_object(EliteBrush.led(_brush(stage), _attack(K.SHOCKWAVE, "개머리판"))).is_null()
		assert_object(EliteBrush.led(_brush(stage), _attack(K.SLAM))).is_null()
	assert_object(EliteBrush.led(_brush("hansan"), _attack(K.SHOCKWAVE, "북채 밀쳐내기"))).is_not_null()
	assert_object(EliteBrush.led(null, _attack(K.CONE))).is_null()


## 맞기 0.12초 앞에 붓끝이 나오고, 맞는 틀에 다 그어진다.
func test_stroke_starts_just_before_the_hit() -> void:
	for stage in TROOP:
		var s := _brush(stage).cone
		assert_float(s.draw_on).is_equal_approx(0.12, 0.001)
		assert_float(EliteBrush.lead_age(s.draw_on, 0.2)).is_less(0.0)
		assert_float(StrokeReveal.progress(EliteBrush.lead_age(s.draw_on, 0.0), s.draw_on)).is_equal_approx(1.0, 0.001)
		assert_float(EliteBrush.lead_age(s.draw_on, -0.1)).is_equal_approx(s.draw_on, 0.001)


## 가로로 쓰는 띠와 미는 찌르기는 일섬이 아니다.
func test_only_straight_thrusts_are_slashes() -> void:
	var d := _attack(K.THRUST)
	assert_bool(EliteBrush.slashes(d)).is_true()
	d.push_distance = 100.0
	assert_bool(EliteBrush.slashes(d)).is_false()
	d = _attack(K.THRUST)
	d.band_tilt_deg = 90.0
	assert_bool(EliteBrush.slashes(d)).is_false()
	assert_bool(EliteBrush.slashes(_attack(K.CHARGE))).is_false()


## 불길 바닥만 불 원소로, 나머지와 다른 무대는 벌 그대로.
func test_fire_move_wears_fire() -> void:
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	fx.home = load(TROOP["myeongnyang"])
	assert_str(String(EliteBrush.dressed(fx, _attack(K.SLAM, "불길 바닥")).element_set().element)).is_equal("fire")
	assert_object(EliteBrush.dressed(fx, _attack(K.SLAM, "내려찍기"))).is_same(fx)
	fx.home = load(TROOP["hansan"])
	assert_object(EliteBrush.dressed(fx, _attack(K.SLAM, "불길 바닥"))).is_same(fx)


func _foe(id: String, stage: String) -> Enemy:
	var d := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
	d.attack_fx = d.attack_fx.at_home(load(GARDEN[stage]) as BossElementSet)
	var e := auto_free(Enemy.new()) as Enemy
	e.data = d
	return e


## 몸·무기로 땅을 내려치는 것만: 부르기·자세, 제 그림이 있는 것, 하늘에서 떨어지는 것은 그대로.
func test_only_body_slams_are_stomps() -> void:
	var d := _attack(K.SLAM)
	d.radius = 0.0
	assert_bool(EliteBrush.stomps(d)).is_false()
	d.radius = 120.0
	assert_bool(EliteBrush.stomps(d)).is_true()
	assert_bool(EliteBrush.slams(_foe("cc2_bamboo_mantis", "deulkkot"), d)).is_true()
	d.move_name = "창 비"
	assert_bool(EliteBrush.slams(_foe("cc_hopper_captain", "chochungdo"), d)).is_false()
	d.drop_weight = SlamWeightData.new()
	d.drop_weight.falls = SlamWeightData.Falls.DROP
	assert_bool(EliteBrush.stomps(d)).is_false()
	d.drop_weight.falls = SlamWeightData.Falls.SHADOW
	assert_bool(EliteBrush.stomps(d)).is_true()
	d.impact_vfx = SkillVfxData.new()
	assert_bool(EliteBrush.stomps(d)).is_false()


## 베기는 중장·정예 모두 전장 획 (쌍낫·철갑동·묵암의 벤 자국이 점과 빗살로 깨져 보이던 것).
func test_every_cut_wears_the_stage_brush() -> void:
	var d := _attack(K.CONE)
	d.radius = 200.0
	d.angle_degrees = 120.0
	assert_object(EliteBrush.brush(_foe("cc_mantis", "chochungdo"), d)).is_not_null()
	assert_object(EliteBrush.brush(_foe("mk_mantis_chief", "mukpodo"), d)).is_not_null()
	assert_object(EliteBrush.brush(_foe("cc2_bamboo_mantis", "deulkkot"), d)).is_not_null()


## 내려찍기 획도 맞는 틀에 다 그어지고, 판정 안에서 몸 아래로, 땅이 답한다. 보라는 사임당 몫이라 안 쓴다.
func test_garden_slams_land_on_the_hit() -> void:
	for stage in GARDEN:
		var b := _brush(stage)
		assert_float(b.slam.draw_on).is_equal_approx(0.12, 0.001)
		assert_bool(b.slam.ring_fit and b.slam.ring_under).is_true()
		assert_object(b.slam_hit).is_not_null()
		assert_object(b.charge_hit).is_not_null()
		assert_object(b.pull).is_not_null()
		for c: Color in [b.slam_hit.palette.core, b.slam_hit.palette.body, b.slam_hit.chip_light, b.slam_hit.chip_dark]:
			assert_float(c.b).override_failure_message(stage).is_less(c.g)


## 당기기 획은 겨눈 자리에서 몸까지, 판정 띠 밖으로 안 나간다.
func test_pull_reaches_only_to_the_target() -> void:
	assert_float(EliteBrush.pull_reach(Vector2.ZERO, Vector2.DOWN, Vector2(10, 200), 500.0)).is_equal_approx(200.0 - EliteBrush.PULL_GAP, 0.01)
	assert_float(EliteBrush.pull_reach(Vector2.ZERO, Vector2.DOWN, Vector2(0, 900), 500.0)).is_equal_approx(500.0, 0.01)
	assert_float(EliteBrush.pull_reach(Vector2.ZERO, Vector2.DOWN, Vector2(0, -50), 500.0)).is_equal_approx(125.0, 0.01)


func _stage() -> FxLayer:
	var fb := auto_free(Feedback.new()) as Feedback
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	return fb.fx


func _live(id: String, stage: String) -> Enemy:
	var e := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.data = _foe(id, stage).data
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.attack.aim_dir = Vector2.DOWN
	e.attack.target_point = e.global_position + Vector2(0, 200)
	return e


func _count(fx: FxLayer) -> int:
	return fx.get_children().filter(func(n: Node) -> bool: return n is ElementStrokeFx and not n.is_queued_for_deletion()).size()


## 치는 순간 정말 획이 화면에 놓인다: 중장·정예의 제 기술 자료로 (내려찍기·이름 붙은 밀치기·당기기·베기·돌진).
func test_real_moves_draw_strokes_on_the_strike() -> void:
	var was := Feedback.instance
	var fx := _stage()
	var seen := {}
	for row: Array in [["cc2_toad", "deulkkot"], ["cc2_old_frog", "deulkkot"], ["cc_beetle_drummer", "chochungdo"], ["cc_mantis", "chochungdo"], ["mk_beast", "mukpodo"]]:
		var e := _live(row[0], row[1])
		var drawn := 0
		for p: EnemyAttackData in (e.data.patterns if not e.data.patterns.is_empty() else [e.data.attack]):
			for d: EnemyAttackData in [p, p.follow_up]:
				if d == null or (EliteBrush.brush(e, d) == null and not d.kind in [K.PULL, K.CHARGE]):
					continue
				var before := _count(fx)
				assert_bool(EliteBrush.strike(e, d)).override_failure_message("%s %s" % [row[0], d.move_name]).is_true()
				assert_int(_count(fx) - before).override_failure_message("%s %s" % [row[0], d.move_name]).is_greater(0)
				seen[d.kind] = true
				drawn += 1
		assert_int(drawn).override_failure_message(row[0]).is_greater(0)
	Feedback.instance = was
	for k in [K.SLAM, K.SHOCKWAVE, K.PULL, K.CONE, K.CHARGE]:
		assert_bool(seen.has(k)).override_failure_message(str(k)).is_true()


## 한 바퀴 베기는 획도 둘레를 다 돌되, 두 끝이 맞닿은 고리로 닫히지 않는다 (안에서 시작해 판정 끝으로).
func test_garden_spins_go_all_round_but_stay_open() -> void:
	var was := Feedback.instance
	var fx := _stage()
	var d := _attack(K.CONE)
	d.radius = 200.0
	d.angle_degrees = 360.0
	assert_bool(EliteBrush.strike(_live("mk_beast", "mukpodo"), d)).is_true()
	assert_bool(EliteBrush.strike(_live("cc_mantis", "chochungdo"), d)).is_true()
	Feedback.instance = was
	assert_int(_count(fx)).is_greater_equal(2)
	for n in fx.get_children():
		if n is ElementStrokeFx:
			var s := n as ElementStrokeFx
			assert_float(rad_to_deg(s.half) * 2.0).is_greater_equal(360.0)
			assert_float(s.point(1.0).length() - s.point(0.0).length()).is_greater(20.0)


## 획 자료에 없는 칸 이름은 조용히 버려진다 (조각 테두리가 획 쪽에 적혀 있던 것).
func test_chip_edges_sit_on_the_hits() -> void:
	for stage in GARDEN:
		for h: BossHitData in [_brush(stage).slam_hit, _brush(stage).charge_hit]:
			assert_float(h.chip_edge.a).override_failure_message(stage).is_greater(0.9)


## 사임당 전장의 비·침·줄 (36): 땅은 갈색 흙이 아니라 제 원소, 줄은 널판이 아니라 꽂히는 것, 장막은 별 터짐 없이.
func _hit(id: String) -> BossHitData:
	return load(HIT % id) as BossHitData


## 땅에서 튀는 것은 풀빛이고 (초록이 붉은빛보다 셈), 보라는 사임당 몫이라 안 쓴다.
func test_ground_wears_the_stage() -> void:
	for id in ["rain_spear", "rain_spear_leaf", "spit_land"]:
		var h := _hit(id)
		assert_bool(h.shade).override_failure_message(id).is_false()
		assert_bool(h.jets).override_failure_message(id).is_false()  # 솟는 줄기는 풀포기·풀대로 읽혔다
		for c: Color in [h.palette.core, h.palette.body, h.chip_dark, h.chip_light]:
			assert_float(c.g).override_failure_message(id).is_greater_equal(c.r)
			assert_float(c.g).override_failure_message(id).is_greater(c.b)


## 금은 맞는 틀에 이미 벌어져 있고 풀빛이 아니다 (초록 금에 잎이 튀면 덩굴처럼 보였다).
func test_cracks_are_open_and_earthy() -> void:
	for id in ["rain_spear", "rain_spear_leaf"]:
		var h := _hit(id)
		assert_float(h.crack_early).override_failure_message(id).is_greater(0.04)
		assert_float(h.crack_color.a).override_failure_message(id).is_equal(1.0)
		assert_float(h.crack_color.g).override_failure_message(id).is_less(h.crack_color.r)
		var n := BossHitFx.make(h)  # 자료가 정말 그림까지 간다
		_world().add_child(n)
		n.hit(Vector2.ZERO, 80.0)
		assert_float(n._cracks.data[0].r).override_failure_message(id).is_equal_approx(fposmod(n._now - h.crack_early, GwStormLayer.WRAP), 0.001)
		assert_that((n._cracks.material as ShaderMaterial).get_shader_parameter("gold")).override_failure_message(id).is_equal(h.crack_color)
		n.get_parent().free()


## 전장마다 제 비: 초충도는 이끼, 들꽃은 댓잎. 지옥의 줄도 꽂히는 것으로 채운다.
func test_each_attack_points_at_its_hit() -> void:
	var draw := "res://data/enemies/draw/"
	for row: Array in [["chochung_mid/hopper_lane", "rain_spear"], ["sejong_saimdang_mid/c2_spear_rain", "rain_spear_leaf"], ["sejong_saimdang_mid/mk_ink_lane", "rain_ink"]]:
		var a := load(draw + row[0] + ".tres") as EnemyAttackData
		assert_object(a.marks.hit).override_failure_message(row[0]).is_same(_hit(row[1]))
		assert_int(a.marks.hit.shots).override_failure_message(row[0]).is_greater(0)
	var fx := load("res://data/vfx/enemy/garden_mid_fx.tres") as EnemyFxSet
	assert_object(fx.hits["침 장판"]).is_same(_hit("spit_land"))


## 먹비 장막은 한 번에 뜨는 별 터짐 없이 젖은 바닥이 번진다: 치는 틀에 이미 젖어 있고, 곧 끝까지. 탄은 처음부터 지운다.
func test_curtain_spreads_instead_of_bursting() -> void:
	assert_float(_hit("ink_splash").peak).is_equal(0.0)
	var c := RainCurtain.spawn(auto_free(_world()), Vector2.ZERO, 140.0, 3.0)
	var mat := c._look.material as ShaderMaterial
	c._age = 0.0
	c._show()
	assert_float(mat.get_shader_parameter("spread")).is_between(0.5, 0.95)
	assert_float(mat.get_shader_parameter("fade")).is_greater(0.7)
	c._age = RainCurtain.SPREAD
	c._show()
	assert_float(mat.get_shader_parameter("spread")).is_equal_approx(1.0, 0.001)


## 맞는 틀에 절반 넘게 이미 꽂혀 있고 (가운데부터), 나머지는 0.1초 안, 다 꽂힌 것은 0.4초쯤 뒤 옅어진다 (메인 12-28).
func test_falling_things_land_by_the_strike() -> void:
	assert_str(FileAccess.get_file_as_string("res://shaders/boss_hit_shot.gdshader")).contains("mix(COLOR.b, COLOR.g, order) * scatter")
	const FALL := 0.06  # boss_hit_shot.gdshader
	for id in ["rain_spear", "rain_spear_leaf", "rain_ink", "rain_spit", "spit_land", "ink_splash", "rain_arrow", "rain_arrow_ice", "rain_ball", "rain_flare", "rain_bolt"]:
		var h := _hit(id)
		assert_float(h.shot_lead).override_failure_message(id).is_greater(0.0)
		var down := 0
		for i in BossHitMesh.SHOTS:
			var land := FALL + (i + 0.5) / BossHitMesh.SHOTS * h.shot_scatter - BossHitExtra.LEAD
			down += int(land <= 0.0)
			assert_float(land + BossHitExtra.LEAD_ROLL).override_failure_message(id).is_less(0.1)
		assert_int(down * 2).override_failure_message(id).is_greater(BossHitMesh.SHOTS)
		assert_float(h.shot_life * 0.62 - BossHitExtra.LEAD).override_failure_message(id).is_between(0.3, 0.45)


func _windup(e: Enemy, d: EnemyAttackData, left: float) -> void:
	e.attack.data = d
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.windup_serial += 1
	e.attack._timer = left
	e.attack.late_hold = 0.0


func _lead(fx: FxLayer) -> BossHitExtra.Lead:
	for n in fx.get_children():
		if n is BossHitExtra.Lead and not n.is_queued_for_deletion():
			return n as BossHitExtra.Lead
	return null


## 진짜 길로: 0.12초 앞에 떨어지고, 맞는 순간 또 떨어지지 않으며, 끊기면 거둔다. 원·줄·장막 모두.
func test_shots_fall_before_the_strike_once() -> void:
	var was := Feedback.instance
	var fx := _stage()
	var draw := "res://data/enemies/draw/"
	for row: Array in [["cc2_frog", "deulkkot", "sejong_saimdang_mid/c2_spear_rain", 4], ["cc_hopper_captain", "chochungdo", "chochung_mid/hopper_lane", 15], ["mk_frog", "mukpodo", "sejong_saimdang_mid/mk_ink_lane", 15], ["cc2_toad", "deulkkot", "sejong_saimdang_mid/c2_spit", 1]]:
		for cut: bool in [false, true]:
			var name: String = "%s %s" % [row[2], cut]
			var e := _live(row[0], row[1])
			var field: Node2D = auto_free(_world())  # 표시는 Node2D 부모에만 놓인다
			e.reparent(field)
			var d := load(draw + row[2] + ".tres") as EnemyAttackData
			_windup(e, d, 0.5)
			if d.marks:
				BossMark.spawn(e)
			BossHitFx.brace(e)
			var lead := _lead(fx)
			assert_object(lead).override_failure_message(name).is_not_null()
			lead._process(0.0)
			assert_int(lead._drops.size()).override_failure_message(name).is_equal(0)  # 아직 이르다
			e.attack._timer = 0.1
			lead._process(0.0)
			assert_int(lead._drops.size()).override_failure_message(name).is_equal(row[3])
			var n := lead._drops[0][0] as BossHitFx
			assert_int(n._shots.live()).override_failure_message(name).is_equal(row[3])
			var at: Vector2 = lead._drops[0][1][0]
			if cut:
				e.attack.state = EnemyAttack.State.READY
			else:
				e.attack.state = EnemyAttack.State.RECOVER
				if d.radius > 1.0:
					assert_bool(BossHitFx.strike(e, d, e.data.attack_fx)).override_failure_message(name).is_true()
				if d.marks:
					BossMark.fire(e)
				assert_bool(n._took(at)).override_failure_message(name).is_true()
			lead._process(0.0)
			assert_int(n._shots.live()).override_failure_message(name).is_equal(0 if cut else row[3])
			assert_int(n._fallen.size()).override_failure_message(name).is_equal(0)
			n._shots.clear()
	Feedback.instance = was


## 먹비 장막도 같은 길: 치기 전에 떨어지고, 장막이 설 때 또 떨어지지 않는다. 덮어쓴 칸은 남의 것이라 거두지 않는다.
func test_curtain_drops_fall_before_it_stands() -> void:
	var was := Feedback.instance
	var fx := _stage()
	var e := _live("mk_frog", "mukpodo")
	var d := (e.data.patterns.filter(func(p: EnemyAttackData) -> bool: return p.curtain_px > 0.0)[0]) as EnemyAttackData
	_windup(e, d, 0.1)
	BossHitFx.brace(e)
	var lead := _lead(fx)
	lead._process(0.0)
	assert_int(lead._drops.size()).is_equal(1)
	var n := lead._drops[0][0] as BossHitFx
	e.attack.state = EnemyAttack.State.RECOVER
	RainCurtain.spawn(auto_free(_world()), RainCurtain.spot_of(e), d.curtain_radius, d.curtain_life)
	assert_int(n._shots.live()).is_equal(1)
	lead._process(0.0)
	assert_int(n._shots.live()).is_equal(1)
	_windup(e, d, 0.1)  # 이번에는 끊기는데, 그 사이 다른 적이 칸을 모두 덮었다
	BossHitFx.brace(e)
	lead = _lead(fx)
	lead._process(0.0)
	for i in n.d.slots:
		n._shots.put(Transform2D.IDENTITY, n._now, 0.05, 0, 0.0, 0.8, 0.8)
	assert_bool(n._took(RainCurtain.spot_of(e))).is_false()
	e.attack.state = EnemyAttack.State.READY
	lead._process(0.0)
	assert_int(n._shots.live()).is_equal(n.d.slots)
	Feedback.instance = was


func _world() -> Node2D:
	var n := Node2D.new()
	add_child(n)
	return n
