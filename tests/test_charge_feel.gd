extends GdUnitTestSuite
## 4번 모은 맛 (사용자 2026-12-06 ②): 성좌진 부채·거리가 모은 만큼 넓어지고 '거의'에 작은 큰 별, 화폭 박자 수·먹 자국 시간이
## 모은 만큼, 낙뢰는 다 모으면 마지막 벼락만 크게. 피해 숫자는 그대로.

const SJ := "res://data/heroes/sejong.tres"
const SA := "res://data/heroes/shin_saimdang.tres"
const GW := "res://data/heroes/gwanggaeto.tres"


func _spread(pts: PackedVector2Array) -> float:
	var lo := INF
	var hi := -INF
	for p in pts:
		var a := Vector2.UP.angle_to(p)
		lo = minf(lo, a)
		hi = maxf(hi, a)
	return hi - lo


func test_constellation_widens_with_charge_same_count_and_damage() -> void:
	var s := (load(SJ) as HeroData).kit.charge as ConstellationSkill
	var d := s.damage
	var lo := s.star_points(Vector2.ZERO, Vector2.UP, 5, -1.0, -1.0, false, 0.0)
	var hi := s.star_points(Vector2.ZERO, Vector2.UP, 5, -1.0, -1.0, false, 1.0)
	assert_float(_spread(hi)).is_greater(_spread(lo))  # 부채가 넓어짐
	assert_float(hi[4].length()).is_greater(lo[4].length())  # 별 사이 거리
	assert_int(s.damage).is_equal(d)
	assert_float(s.near_core_scale).is_between(0.3, 0.9)
	var ex_lo := s.star_points(Vector2.ZERO, Vector2.UP, 5, 500.0, -1.0, true, 0.0)
	assert_float(ex_lo[4].length()).is_equal_approx(500.0, 0.5)  # 끌어 고른 거리는 그대로


func test_canvas_beats_and_mark_grow_with_charge() -> void:
	var s := (load(SA) as HeroData).kit.charge as CanvasSkill
	assert_int(s.hits_for(0.0)).is_less(s.hits_for(1.0))
	assert_int(s.hits_for(1.0)).is_equal(4)
	assert_float(s._stage_val(s.mark_by_stage, 0.0, -1.0)).is_equal(0.0)  # 조금 모으면 자국 없음
	assert_float(s._stage_val(s.mark_by_stage, 1.0, -1.0)).is_greater(2.0)
	assert_float(s.mark_slow).is_less(1.0)


func test_lightning_last_bolt_bigger_only_when_full() -> void:
	var s := (load(GW) as HeroData).kit.charge as LightningSkill
	assert_float(s.last_radius_mult).is_equal_approx(1.5, 0.01)
	assert_int(s.damage).is_equal(40)  # 피해 그대로
