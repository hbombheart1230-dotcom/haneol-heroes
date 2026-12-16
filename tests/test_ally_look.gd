extends GdUnitTestSuite
## 아군 지원 모습 (12-16 안 가·나·다·라, AllyLookData): 켜면 그림만 바뀐다. 역사 장면(12-16 안 가)이 쓰는 한산·경복궁 모습은 켜 두고,
## 기병(말 리그 정하기 전)·불려 온 영웅(그대로 두기로)은 꺼 둔다.

const LOOKS := ["hansan", "silla", "gyeongbok", "summon"]
const ON_BY_DEFAULT := ["hansan", "gyeongbok"]
const SHOWS := ["hansan_ships", "silla_riders", "gyeongbok_singijeon"]


func test_looks_default_and_wired() -> void:
	for n in LOOKS:
		var l := load("res://data/vfx/ally/look/%s.tres" % n) as AllyLookData
		assert_object(l).is_not_null()
		assert_bool(l.on).override_failure_message(n).is_equal(n in ON_BY_DEFAULT)
		assert_float(l.ring_life).is_less_equal(0.15)  # 충격은 0.15초 이하
	for s in SHOWS:
		assert_object((load("res://data/vfx/ally/%s.tres" % s) as AllyShowData).look).is_not_null()
	assert_object((load("res://data/summon/home_summon.tres") as HomeSummonData).ally_look).is_not_null()


func test_no_red_or_gold_outside_fire() -> void:
	for n in LOOKS:
		var l := load("res://data/vfx/ally/look/%s.tres" % n) as AllyLookData
		for c: Color in [l.part_color, l.ring_color, l.trail_end]:
			assert_bool(c.r > c.b + 0.15 and c.r > c.g + 0.15 and c.a > 0.1).override_failure_message("%s 빨강·금빛 %s" % [n, c]).is_false()


func test_reveal_and_dry_curves() -> void:
	var l := AllyLookData.new()
	l.reveal_time = 0.4
	l.reveal_delay = 0.1
	l.dry_time = 0.5
	assert_float(AllyLook.reveal_of(0.05, l)).is_equal(0.0)
	assert_float(AllyLook.reveal_of(0.5, l)).is_equal(1.0)
	assert_float(AllyLook.reveal_of(0.3, l)).is_between(0.3, 0.99)
	assert_float(AllyLook.dry_of(1.0, l)).is_equal(0.0)
	assert_float(AllyLook.dry_of(0.0, l)).is_equal(1.0)


func test_off_show_has_no_look_painter() -> void:
	var d := (load("res://data/vfx/ally/silla_riders.tres") as AllyShowData)
	var show := AllyShow.new(d, null)
	assert_object(show._lp).is_null()
	assert_object(show.material).is_null()
	show.free()


func test_on_show_attaches_reveal_material() -> void:
	var d := (load("res://data/vfx/ally/silla_riders.tres") as AllyShowData)
	d.look.on = true
	var show := AllyShow.new(d, null)
	assert_object(show._lp).is_not_null()
	assert_object(show.material).is_not_null()
	d.look.on = false
	show.free()


func test_ribbon_skips_degenerate_path() -> void:
	var n := Node2D.new()
	var tex := load("res://assets/vfx/ally/ally_fx.png") as Texture2D
	assert_int(AllyLook.ribbon(n, tex, Rect2(0, 544, 512, 64), PackedVector2Array([Vector2.ZERO, Vector2(0.5, 0)]),
		Vector2(10, 2), Color.WHITE, Color.WHITE)).is_equal(0)
	n.free()
