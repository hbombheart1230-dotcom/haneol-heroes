extends GdUnitTestSuite
## 판정이 한 바퀴인 베기는 획도 한 바퀴 (35, EliteBrushData.turn): 등 뒤에서 맞아도 왜 맞았는지 보이게.

const SETS := ["chochungdo", "deulkkot", "mukpodo"]
const FULL := "res://data/enemies/draw/chochung_mid/mantis_spin.tres"


func _brush(at: String) -> EliteBrushData:
	return load("res://data/vfx/element/elite/%s.tres" % at) as EliteBrushData


func test_full_turn_picks_the_turn_stroke() -> void:
	var d := load(FULL) as EnemyAttackData
	var part := d.duplicate() as EnemyAttackData
	part.angle_degrees = 150.0
	for at: String in SETS:
		var b := _brush(at)
		assert_object(EliteBrush.led(b, d)).is_same(b.turn)
		assert_object(EliteBrush.led(b, part)).is_same(b.cone)


## 비면 부채 획 그대로 (한산·명량).
func test_empty_turn_keeps_the_cone() -> void:
	var b := EliteBrushData.new()
	b.cone = ElementStrokeData.new()
	assert_object(EliteBrush.led(b, load(FULL) as EnemyAttackData)).is_same(b.cone)


## 둘레를 빈틈없이 돌고, 두 끝은 맞닿지 않으며(안에서 시작), 끝은 판정 끝에 닿되 넘지 않는다.
func test_turn_covers_all_round_without_closing() -> void:
	var to: Node2D = auto_free(Node2D.new())
	add_child(to)
	for at: String in SETS:
		var s := _brush(at).turn
		var fx := ElementStrokeFx.cone(to, s, Vector2.ZERO, Vector2.DOWN, 210.0, 360.0, 1.0, 1)[0]
		assert_float(fx.half * 2.0).is_greater_equal(TAU)
		assert_float(fx.radius * (fx.spiral_out - fx.spiral_in)).is_greater(20.0)
		assert_float(fx.radius * fx.spiral_out + fx.width * 0.5).is_less_equal(210.5)
		assert_float(fx.point(0.5).length()).is_equal_approx(fx.point(1.0).length(), 0.1)  # 겨눈 앞쪽에서는 이미 판정 끝


## 부채 획의 시작 자리는 예전 그대로.
func test_arc_in_default_is_the_edge() -> void:
	assert_float(ElementStrokeData.new().arc_in).is_equal(1.0)
