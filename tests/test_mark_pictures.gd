extends GdUnitTestSuite
## 표시 자리의 그림 (37, '예고대로 맞았는데 그 자리에 아무것도 없다'): 돌·꽂힌 칼·불화살·통나무·도토리·포도알이 표시에 제 그림을 갖는다.

const DRAW := "res://data/enemies/draw/"
const HITS := {
	"manchuria_mid/bow_lane": "fire_lane", "gwanggaeto_mid/fire_arrow_lane": "fire_lane", "sejong_saimdang_mid/ts_fire_lane": "fire_lane",
	"gwanggaeto_mid/one_stone": "stone_burst", "manchuria_mid/shaman_stone": "stone_burst", "sejong_saimdang_mid/fg_log": "log_crush",
}


func test_marks_have_their_own_picture() -> void:
	for f: String in HITS:
		var a := load(DRAW + f + ".tres") as EnemyAttackData
		assert_str(a.marks.hit.resource_path.get_file().get_basename()).override_failure_message(f).is_equal(HITS[f])
	assert_object((load(DRAW + "sejong_saimdang_mid/mk_acorn.tres") as EnemyAttackData).marks.fall).is_not_null()
	for a: EnemyAttackData in load(DRAW + "mukpo_pool.tres").skills:
		if a.draw_name == "포도알":
			assert_object(a.marks.hit).is_not_null()


func test_stuck_blades_burst_as_steel() -> void:
	for id in ["myeong_shadow", "ny_twin_blade"]:
		var seen := 0
		for a: EnemyAttackData in (load("res://data/enemies/%s.tres" % id) as EnemyData).patterns:
			while a:
				if a.marks and a.marks.place == BossMarkData.Place.STUCK:
					seen += 1
					assert_bool(a.marks.hit != null and a.marks.hit.chip_shard).override_failure_message(id).is_true()
				a = a.follow_up
		assert_int(seen).override_failure_message(id).is_greater(0)


func test_log_is_at_the_middle_when_it_strikes() -> void:
	var d := (load(DRAW + "sejong_saimdang_mid/fg_log.tres") as EnemyAttackData).marks.roll
	assert_float(d.at(0.0)).is_equal(0.0)
	assert_float(d.alpha(0.0)).is_equal(1.0)
	assert_float(d.alpha(-d.lead - 0.01)).is_equal(0.0)
	assert_float(d.alpha(d.after + d.fade + 0.01)).is_equal(0.0)
	assert_float(d.at(-d.lead)).is_less(-400.0)  # 화면 밖에서 굴러 온다


func test_log_rolls_down_the_screen() -> void:
	for a in 24:
		var v := LogRollFx.rolls(Vector2.from_angle(TAU * a / 24.0))
		assert_float(v.length()).is_equal_approx(1.0, 0.001)
		assert_float(v.y).is_greater_equal(-0.002)


## 끊긴 띠의 통나무는 같이 사라지고, 터진 띠의 통나무는 마저 구른다.
func test_log_follows_its_mark() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	for struck_at: float in [-0.02, -0.3]:
		var m := BossMark.new()
		m.data = (load(DRAW + "sejong_saimdang_mid/fg_log.tres") as EnemyAttackData).marks
		m._fire_left = 1.0
		host.add_child(m)
		var f := LogRollFx.attach(m)
		assert_object(f).is_not_null()
		f.set_process(false)
		f._t = struck_at
		m.struck = true
		m.free()
		assert_bool(f.is_queued_for_deletion()).is_equal(struck_at < -LogRollFx.JUST)


func test_warmup_knows_the_log() -> void:
	assert_object(FxWarmup.flow_shader(load("res://data/combat/log_roll_look.tres"))).is_same(LogRollFx.SHADER)


## 줄 공격의 획은 맞는 틀에 이미 다 그어져 있다 (시마즈 칼·구루시마 뱃칼·묵포공 덮치기·갈로한 말 돌진).
func test_lane_strokes_are_drawn_at_the_strike() -> void:
	for f in ["shimazu_fire", "kurushima_typhoon", "mukpo_bees"]:
		var s := (load("res://data/vfx/element/%s.tres" % f) as BossElementSet).own_band
		assert_float(StrokeReveal.progress(s.start_age(), s.draw_on)).override_failure_message(f).is_greater(0.9)
	var road := (load("res://data/vfx/hit/galohan_hoof.tres") as BossHitData).road
	assert_float(StrokeReveal.progress(road.start_age(), road.draw_on)).is_greater(0.9)


func test_shimazu_thrust_keeps_the_fire_at_the_tip() -> void:
	var fx := load("res://data/vfx/enemy/shimazu_fx.tres") as EnemyFxSet
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.length = 340.0
	d.width = 100.0
	assert_object(BossElementFx.own_band(fx, d)).is_not_null()
	assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.STRIKE)).is_null()
	assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.IMPACT)).is_not_null()
	d.kind = EnemyAttackData.Kind.CHARGE
	assert_object(BossElementFx.own_band(fx, d)).is_null()  # 돌진은 제 불 띠 그대로


func test_kurushima_tide_is_the_thick_wave() -> void:
	for a: EnemyAttackData in load(DRAW + "kurushima_pool.tres").skills:
		if a.draw_name == "물살 띠":
			assert_bool(a.marks.hit != null and a.marks.hit.surge).is_true()


## 밀쳐내기는 밖으로 밀려 나가는 획, 한 바퀴 베기는 예전 소용돌이 그대로 (서로 갈리게).
func test_pushes_go_outward() -> void:
	for row: Array in [["gyeongbokgung", "나팔 밀쳐내기"], ["manchuria", "방울 밀쳐내기"], ["manchuria", "guest_horn"], ["yodong", "guest_horn"]]:
		var b := load("res://data/vfx/element/elite/%s.tres" % row[0]) as EliteBrushData
		var d := EnemyAttackData.new()
		d.kind = EnemyAttackData.Kind.SHOCKWAVE
		d.radius = 190.0
		d.move_name = row[1]
		var s := EliteBrush.led(b, d)
		assert_object(s).override_failure_message(row[0]).is_same(b.push)
		assert_float(s.ring_span.y - s.ring_span.x).is_greater(0.6)  # 안에서 밖으로
		assert_float(360.0 / s.strokes(2) * s.sweep_k).is_less(60.0)  # 돌지 않는다
		assert_object(b.push_hit).is_not_null()
		d.kind = EnemyAttackData.Kind.CONE
		d.angle_degrees = 360.0
		assert_object(EliteBrush.led(b, d)).is_null()


func test_floor_moves_answer_with_their_own_ground() -> void:
	var hits := (load("res://data/vfx/enemy/waegun_mid_fx.tres") as EnemyFxSet).hits
	for id in ["여울 진흙", "모래 장판", "북 박자@noryang_lantern"]:
		assert_object(hits.get(id) as BossHitData).override_failure_message(id).is_not_null()
	assert_bool((hits["모래 장판"] as BossHitData).chips).is_false()  # 모래에는 돌이 없다


func _owner(left: float, late: float) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.attack.data = load(DRAW + "sejong_saimdang_mid/fg_log.tres")
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.late_hold = late
	e.attack._holding = false
	e.attack._chain_hit = false
	e.attack._timer = left
	return e


## 늦게 치는 한 박자도 센다: 고리가 찬 뒤 시계가 되감겨 통나무·도토리가 뒤로 튀지 않는다 (검토 12-29).
func test_mark_clock_counts_the_late_beat() -> void:
	var e := _owner(0.01, 0.25)
	var m := auto_free(BossMark.new()) as BossMark
	m.data = e.attack.data.marks
	m.source = e
	assert_float(m.time_left()).is_equal_approx(0.26, 0.001)
	e.attack._holding = true
	e.attack._timer = 0.25
	assert_float(m.time_left()).is_equal_approx(0.25, 0.001)


## 맞기 직전에 끊긴 띠의 통나무는 헛구르지 않는다.
func test_log_stops_when_broken_at_the_last_moment() -> void:
	var e := _owner(0.02, 0.0)
	assert_bool(LogRollFx._broken(e)).is_false()
	e.attack.state = EnemyAttack.State.RECOVER
	assert_bool(LogRollFx._broken(e)).is_false()
	e.attack.state = EnemyAttack.State.READY
	assert_bool(LogRollFx._broken(e)).is_true()
	assert_bool(LogRollFx._broken(null)).is_false()  # 주인 없이 떨어지는 표시


## 물살은 맞는 틀에 벌써 굵고, 불화살 줄에는 불 획이 깔린다.
func test_lanes_are_thick_at_the_strike() -> void:
	var t := auto_free(TideBandFx.make(load("res://data/vfx/hit/tide_full.tres"), 900.0, 120.0)) as TideBandFx
	assert_float(t._age).is_greater(0.15)
	var old := auto_free(TideBandFx.make(load("res://data/vfx/hit/tide.tres"), 900.0, 120.0)) as TideBandFx
	assert_float(old._age).is_equal_approx(0.03, 0.001)
	var road := (load("res://data/vfx/hit/fire_lane.tres") as BossHitData).road
	assert_float(StrokeReveal.progress(road.start_age(), road.draw_on)).is_greater(0.9)


## 요동 손님 뿔피리꾼의 실제 자료가 그 이름으로 밀쳐내기 획을 찾는다.
func test_guest_horn_finds_its_push() -> void:
	var horn: Array = (load("res://data/enemies/gu_jurchen_horn.tres") as EnemyData).patterns.filter(
		func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOCKWAVE)
	assert_int(horn.size()).is_equal(1)
	for id in ["yodong", "manchuria"]:
		var b := load("res://data/vfx/element/elite/%s.tres" % id) as EliteBrushData
		assert_object(EliteBrush.led(b, horn[0])).override_failure_message(id).is_same(b.push)


## 가려진 띠(반드시 맞는 필살)에는 불 획도 통나무도 없다.
func test_hidden_marks_draw_nothing() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	var m := BossMark.new()
	m.data = (load(DRAW + "sejong_saimdang_mid/fg_log.tres") as EnemyAttackData).marks
	m._fire_left = 1.0
	host.add_child(m)
	var f := LogRollFx.attach(m)
	f.set_process(false)
	f._t = -0.01
	m.struck = true
	m._must_hidden = true
	m.free()
	assert_bool(f.is_queued_for_deletion()).is_true()
	var before := get_tree().get_node_count()
	var lane := (load(DRAW + "manchuria_mid/bow_lane.tres") as EnemyAttackData).marks
	assert_bool(BossHitFx.marked(lane, Vector2.ZERO, Vector2.RIGHT, 0.0)).is_true()
	assert_int(get_tree().get_node_count()).is_equal(before)
