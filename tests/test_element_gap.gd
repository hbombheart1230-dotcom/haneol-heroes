extends GdUnitTestSuite
## 원소가 빠졌던 북방·사임당 전장의 띠 표시와 대장 공격 (33).

const STAGES := {"manchuria_395": "north_fx", "gyeongbokgung_1433": "north_mid_fx", "yodong_402": "north_mid_fx", "four_garrisons_1443": "north_fx",
	"tsushima_1419": "waegun_mid_fx", "chochungdo": "garden_fx", "chochungdo2_garden": "garden_mid_fx", "mukpodo_garden": "garden_mid_fx"}


func after_test() -> void:
	EnemyFxSet.stage_now = null


## 정예·중장의 띠는 군대 붓 그림에 그 전장 색 — 전장끼리 색이 다르고 군대 색이 아니다.
func test_troop_bands_wear_the_stage_colour() -> void:
	var seen := {}
	for id: String in STAGES:
		var fx := load("res://data/vfx/enemy/%s.tres" % STAGES[id]) as EnemyFxSet
		EnemyFxSet.stage_now = (load("res://data/stages/%s.tres" % id) as StageTheme).element
		var p := BandMarkFx.piece_of(fx)
		assert_object(p.tex).override_failure_message(id).is_same(fx.band_piece.tex)
		assert_bool(p.body.is_equal_approx(fx.band_piece.body)).override_failure_message(id).is_false()
		assert_object(p.road).is_null()
		assert_object(p.hit).is_null()
		assert_object(BandMarkFx.piece_of(fx)).is_same(p)  # 사본은 한 번만
		seen[p.body.to_html()] = id
	assert_int(seen.size()).is_equal(STAGES.size())


## 대장은 제 띠 조각 그대로, 무대 원소가 없으면 군대 색 그대로.
func test_bosses_and_bare_stages_keep_their_own_piece() -> void:
	EnemyFxSet.stage_now = load("res://data/vfx/element/limanju_ice_troop.tres")
	var boss := load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet
	assert_object(BandMarkFx.piece_of(boss)).is_same(boss.band_piece)
	EnemyFxSet.stage_now = null
	var army := load("res://data/vfx/enemy/north_fx.tres") as EnemyFxSet
	assert_object(BandMarkFx.piece_of(army)).is_same(army.band_piece)


## 욕심 떨치기: 갈다합은 눈 획 셋, 죽림공·묵포공은 옅은 획 하나와 떼. 오이당은 떼만 (같은 조각을 둘레에 붙이지 않는다).
func test_the_shrug_has_its_own_stroke() -> void:
	var snow := load("res://data/vfx/element/galdahap_snow.tres") as BossElementSet
	assert_bool(snow.ring != null and snow.ring_moves.has("greed_shrug")).is_true()
	for b: String in ["jungnim_leaves", "mukpo_bees"]:
		var el := load("res://data/vfx/element/%s.tres" % b) as BossElementSet
		assert_object(el.shrug).override_failure_message(b).is_not_null()
		assert_object(el.shrug.body_tex).override_failure_message(b).is_not_null()
		assert_bool(el.shrug.ring_under).override_failure_message(b).is_true()  # 영웅을 덮지 않는다
		for tier in 5:
			assert_int(el.shrug.strokes(tier)).override_failure_message(b).is_less_equal(2)
			assert_int(el.shrug.dust_by_tier[mini(tier, el.shrug.dust_by_tier.size() - 1)]).is_equal(0)


## 획의 바깥 끝은 몸이 아무리 커도 판정 안에 멎는다.
func test_the_shrug_stroke_stays_inside_the_hit() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	for b: String in ["jungnim_leaves", "mukpo_bees"]:
		var s := (load("res://data/vfx/element/%s.tres" % b) as BossElementSet).shrug
		for k: float in [1.0, 2.6]:
			for fx in ElementStrokeFx.ring(host, s, Vector2.ZERO, Vector2.DOWN, 150.0, 0.0, 4, k):
				assert_float(fx.radius * fx.spiral_out + fx.width * s.grow * 0.5).override_failure_message(b).is_less_equal(150.1)


## 쏟아지는 벌떼·댓잎: 한 장으로 묶여 그려지고, 몸 쪽에서 떠나 판정 안에서 멎는다. 작다 (영웅 머리보다 훨씬).
func test_the_swarm_pours_out_and_stops_inside() -> void:
	for b: String in ["jungnim_leaves", "mukpo_bees"]:
		var d := (load("res://data/vfx/element/%s.tres" % b) as BossElementSet).shrug_swarm
		var bits := OutburstFx.bits(d, 150.0)
		assert_int(bits.size()).override_failure_message(b).is_between(40, 70)
		assert_float(d.life()).override_failure_message(b).is_less_equal(0.7)
		for x in bits:
			var from := OutburstFx.at(x, d, 150.0, 0.0).length()
			var to := OutburstFx.at(x, d, 150.0, 1.0).length()
			assert_float(from).is_less(to)
			assert_float(to + float(x["px"]) * 0.5).override_failure_message(b).is_less_equal(150.1)
		var host := auto_free(Node2D.new()) as Node2D
		add_child(host)
		var fx := OutburstFx.play(host, d, Vector2.ZERO, 150.0)
		assert_int(fx.get_child_count()).is_equal(1)
		assert_object(FxWarmup.flow_shader(d)).is_same(OutburstFx.SHADERS[d.look])
	assert_float((load("res://data/vfx/element/mukpo_bees.tres") as BossElementSet).shrug_swarm.size.y).is_less_equal(20.0)


## 돌진 둘은 띠를 덮는 눈 획 하나, 다른 대장의 제 띠만큼만 남는다.
func test_galdahap_charges_leave_a_snow_stroke() -> void:
	var fx := load("res://data/vfx/enemy/galdahap_fx.tres") as EnemyFxSet
	for f: String in ["charge_slam", "far_single"]:
		var s := BossElementFx.own_band(fx, load("res://data/enemies/draw/galdahap/%s.tres" % f))
		assert_object(s).override_failure_message(f).is_not_null()
		var n := auto_free(Node2D.new()) as Node2D
		add_child(n)
		var drawn := ElementStrokeFx.band(n, s, Vector2.ZERO, Vector2.RIGHT, 450.0, 100.0)
		assert_object(drawn).is_not_null()
		assert_float(s.life()).is_less_equal(0.75)  # 등급 맞추기 (01-03): 대장 기술 그림이 짧아 모자랐다. 다음 예고 전에는 마른다


## 오이당: 획 없이 젖은 이끼와 물방울만, 큰 몸 밖까지 튀고 갈수록 처진다. 벌·댓잎은 판정 안 그대로.
func test_the_frog_shakes_wet_moss_past_its_body() -> void:
	var el := load("res://data/vfx/element/oidang_moss.tres") as BossElementSet
	assert_object(el.shrug).is_null()
	var d := el.shrug_swarm
	assert_int(d.look).is_equal(OutburstData.Look.MOSS)
	assert_float(d.life()).is_less_equal(0.7)
	var bits := OutburstFx.bits(d, 150.0)
	assert_int(bits.size()).is_between(60, 100)
	for x in bits:
		assert_float(float(x["end"]) + float(x["px"]) * 0.5).is_between(170.0, 150.0 * d.past + 0.1)
		assert_float(OutburstFx.at(x, d, 150.0, 1.0).y - sin(float(x["angle"])) * float(x["end"])).is_equal_approx(d.sag - d.lift, 0.1)
	for b: String in ["jungnim_leaves", "mukpo_bees"]:
		var s := (load("res://data/vfx/element/%s.tres" % b) as BossElementSet).shrug_swarm
		assert_vector(Vector3(s.past, s.lift, s.sag)).is_equal(Vector3(1, 0, 0))


## 예열도 진짜와 같은 길(MultiMesh)로 그린다: 첫 떨치기에서 셰이더를 새로 짜지 않게.
func test_the_swarm_shader_is_warmed_on_its_own_path() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	for sh: Shader in OutburstFx.SHADERS.values():
		assert_bool(OutburstFx.warm(host, sh)).is_true()
		var fx := host.get_child(host.get_child_count() - 1) as OutburstFx
		assert_object((fx.get_child(0) as MultiMeshInstance2D).material.get("shader")).is_same(sh)
		assert_float(fx._mesh.get_instance_color(0).a).is_greater(0.0)
	assert_bool(OutburstFx.warm(host, FlowPieceFx.SHADER)).is_false()
