extends GdUnitTestSuite
## 반격이 돌려 둔 몸과 막아 낸 적 표시 (ParryFx, HitLog.evade_from), 반격 띠 마름 (BladeTrailFx.dry_by_turn) — 12-26 독립 검토.

var _p: Player
var _view: PlayerView
var _aa: AutoAttack


func before_test() -> void:
	_p = auto_free(Player.new())
	_view = PlayerView.new()
	_view.name = "PlayerView"
	_p.add_child(_view)
	_aa = AutoAttack.new()
	_aa.name = "AutoAttack"
	_p.add_child(_aa)


func _counter(dir: Vector2) -> void:
	BodyMotion.look(_view, dir, 0.3)
	ParryFx._hold_look(_p, _view)


## 평타 없이 반격이 잇달아 나가도 (세종은 근접 평타가 아예 없다) 연결은 하나이고, 다음 평타에 새 쪽을 놓는다.
func test_two_counters_in_a_row_connect_once_and_the_next_swing_frees_the_body() -> void:
	_counter(Vector2.UP)
	_counter(Vector2.LEFT)
	assert_int(_aa.melee_windup.get_connections().size()).is_equal(1)
	_aa.melee_windup.emit(Vector2.RIGHT)
	assert_float(_view.body_look_left).is_equal(0.0)
	assert_bool(_p.has_meta(ParryFx.LOOK)).is_false()


func test_a_ranged_swing_frees_the_body_too() -> void:
	_counter(Vector2.UP)
	_aa.ranged_windup.emit(Vector2.RIGHT)
	assert_float(_view.body_look_left).is_equal(0.0)


## 반격 뒤 다른 기술이 돌린 몸은 평타가 건드리지 않는다.
func test_a_swing_leaves_a_body_turned_by_another_skill() -> void:
	_counter(Vector2.UP)
	BodyMotion.look(_view, Vector2.RIGHT, 0.3)
	_aa.melee_windup.emit(Vector2.LEFT)
	assert_float(_view.body_look_left).is_greater(0.0)


## 표시 주인이 이미 풀렸어도 회피는 되고, 앞에 적힌 적은 그대로 돌아온다.
func test_evade_from_a_freed_owner_is_safe() -> void:
	var gone := Node.new()
	gone.free()
	var before: Node = auto_free(Node.new())
	HitLog.cur = before
	HitLog.evade_from(gone, _p, true)
	assert_object(HitLog.cur).is_same(before)
	assert_bool(_p.last_evade_big).is_true()
	HitLog.cur = null


## 획이 되꺾여도 한번 마른 뒤쪽은 다시 젖지 않는다.
func test_a_dried_tail_stays_dry_when_the_stroke_turns_back() -> void:
	var src: Array[Dictionary] = []
	for i in 30:
		src.append({"tip": Vector2.from_angle(-TAU * i / 40.0) * 80.0})
	var at: Vector2 = src[-1]["tip"]
	for i in range(1, 20):
		src.append({"tip": at + Vector2.from_angle(TAU * i / 20.0) * 60.0})
	var dry := BladeTrailFx.dry_by_turn(src, deg_to_rad(270.0))
	for i in src.size() - 1:
		assert_float(dry[i]).is_greater_equal(dry[i + 1])
