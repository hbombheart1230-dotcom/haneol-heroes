extends GdUnitTestSuite
## 적장 획은 맞기 전부터 그어져 맞는 틀에 다 그어진다 (35, StrikeLead), 큰 한 방의 숨 (SlamBeat). 진짜 자료와 진짜 길로 — 치는 때는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	var f := auto_free(Feedback.new()) as Feedback
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	add_child(f)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0
	Feedback.instance = _was


func _open(id: String, move: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	for d: EnemyAttackData in e.data.patterns:
		if BossElementFx.move_id(d) == move:
			e.attack.data = d
	assert_str(BossElementFx.move_id(e.attack.data)).is_equal(move)
	e.attack._end_windup()
	e.attack.state = EnemyAttack.State.READY
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyAttackFx.windup(e)
	return e


func _strokes() -> Array:
	return Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return n is ElementStrokeFx and not n.is_queued_for_deletion())


## 예고 끝까지: [미리 그어지기 시작한 때 (치기 전 초), 치기까지 걸린 초].
func _run(e: Enemy) -> Array:
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	assert_object(lead).is_not_null()
	lead.set_process(false)
	var began := -1.0
	var t := 0.0
	while e.attack.state == EnemyAttack.State.WINDUP and t < 5.0:
		e.attack.tick(DT, e.global_position, null)
		t += DT
		if e.attack.state == EnemyAttack.State.WINDUP:
			lead._process(DT)
			if began < 0.0 and lead._on:
				began = e.attack.strike_left()
	return [began, t]


func test_stroke_is_whole_on_the_hit_frame() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	var d := e.attack.data
	var had := _strokes().size()
	var got := _run(e)
	assert_float(got[0]).is_between(StrikeLead.LEAD - 0.02, StrikeLead.LEAD)
	assert_float(got[1]).is_equal_approx(d.windup, DT * 1.5)  # 치는 때는 그대로
	var n := _strokes().size()
	assert_int(n).is_greater(had)
	EnemyAttackFx.strike(e)
	assert_int(_strokes().size()).is_equal(n)  # 두 번 긋지 않는다
	assert_float((_strokes().back() as ElementStrokeFx)._t).is_greater_equal((_strokes().back() as ElementStrokeFx).data.draw_on - 0.001)


func test_cut_windup_leaves_nothing() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	var had := _strokes().size()
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	lead.set_process(false)
	while e.attack.strike_left() > 0.05:
		e.attack.tick(DT, e.global_position, null)
		lead._process(DT)
	assert_int(_strokes().size()).is_greater(had)
	e.attack.cancel()
	lead._process(DT)
	assert_int(_strokes().size()).is_less_equal(had)


func test_turned_aim_is_drawn_again() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	_run(e)
	e.attack.aim_dir = e.attack.aim_dir.rotated(0.5)
	assert_bool(StrikeLead.land(e, e.attack.data)).is_false()


## 맞는 순간 터지는 그래픽은 원래 제때: 앞당기지 않는다.
func test_bursts_keep_their_own_time() -> void:
	var e := _open("boss_general", "도끼 내려찍기")
	assert_object(MetaRef.live(e, StrikeLead.META)).is_null()


## 숨: 몸의 시계만 꼭대기에서 멎고, 처음과 끝은 그대로 이어진다.
func test_breath_holds_at_the_top_only() -> void:
	var stop := 0.3
	assert_float(SlamBeat.shown_left(1.0, 1.0, stop)).is_equal_approx(1.0, 0.001)
	assert_float(SlamBeat.shown_left(stop + SlamBeat.BREATH, 1.0, stop)).is_equal_approx(stop, 0.001)
	assert_float(SlamBeat.shown_left(stop + 0.01, 1.0, stop)).is_equal_approx(stop, 0.001)
	assert_float(SlamBeat.shown_left(0.1, 1.0, stop)).is_equal(0.1)
	var was := 9.0
	for i in 61:
		var x := SlamBeat.shown_left(1.0 - i / 60.0, 1.0, stop)
		assert_float(x).is_less_equal(was)
		was = x
	assert_float(SlamBeat.shown_left(0.45, 0.5, stop)).is_equal(0.45)  # 짧은 예고는 나누지 않는다
