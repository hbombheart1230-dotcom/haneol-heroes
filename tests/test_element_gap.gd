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


## 욕심 떨치기: 네 대장 모두 둘레 획이 있고, 획은 이 기술(과 배 튕기기)에만.
func test_the_shrug_has_a_ring_stroke() -> void:
	for b: String in ["galdahap_snow", "oidang_moss", "jungnim_leaves", "mukpo_bees"]:
		var el := load("res://data/vfx/element/%s.tres" % b) as BossElementSet
		assert_object(el.ring).override_failure_message(b).is_not_null()
		assert_object(el.ring.body_tex).override_failure_message(b).is_not_null()
		assert_bool(el.ring_moves.has("greed_shrug")).override_failure_message(b).is_true()
		assert_float(el.ring.ring_span.y).is_less_equal(1.0)  # 획 가운데가 판정 둘레까지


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
		assert_float(drawn.life()).is_less_equal(0.351)
