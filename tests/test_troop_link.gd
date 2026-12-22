extends GdUnitTestSuite
## 합이 보이게 '먹 깃' (TroopLink, 메인 12-22): 기본은 지금 그대로, 가 = 고리 대신 깃 (판정·겨눔 같음), 나 = 한산 조총 줄이 북 마지막 박자에.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")
const CAPTAIN := preload("res://data/enemies/waegun_gunner_captain.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const LINE := preload("res://data/formations/hansan_gunner_line.tres")

var player: Player
var sp: EnemySpawner
var now := 0.0


func before_test() -> void:
	BossSim.reset_globals()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	TroopLink.override = -1
	await get_tree().process_frame  # 예고 층이 다음 틀에 붙는다 (RangedTelegraphLayer) — 그 뒤에 치움
	sp.formations.clear()
	for c in sp.get_children():
		c.free()
	BossSim.reset_globals()


func _spawn(d: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(d, at)
	e.set_physics_process(false)
	return e


func _drum(at := Vector2(0, -200)) -> DrumVolley:
	var v := _spawn(DRUMMER, at).get_node("DrumVolley") as DrumVolley
	v.set_physics_process(false)
	return v


func _strike(v: DrumVolley) -> void:
	for i in 300:
		now += 0.05
		if v.tick(0.05) >= v.data.beats:
			return


## 다 모여 겨눔 차례(AIM)에 선 조총 줄.
func _line_at_aim() -> FormationBrain:
	var b := FormationBrain.new(LINE, sp, Vector2(0, -300), Vector2.DOWN)
	for i in LINE.count:
		b.join(_spawn(LINE.member, b.slot_point(i)), i)
	sp.formations.append(b)
	for i in 400:
		now += 0.05
		b.tick(0.05)
		if b.cycle.phase == FormationCycle.Phase.AIM:
			return b
	return b


func _winding(b: FormationBrain) -> int:
	return b.alive().filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP).size()


func test_default_is_now() -> void:
	assert_int((load(TroopLink.PATH) as TroopLinkData).level).is_equal(TroopLinkData.Level.NOW)


func test_signs_do_not_change_who_winds_up() -> void:
	var got: Array = []
	for lv in [0, 1]:
		TroopLink.override = lv
		EnemyAttack.active_windups = 0
		var v := _drum()
		var c := _spawn(CAPTAIN, Vector2(0, -250))
		var s := _spawn(SOLDIER, Vector2(20, 0))
		_strike(v)
		got.append([c.attack.state, s.attack.state])
		for e in [v.drummer, c, s]:
			e.free()
	assert_array(got[1]).is_equal(got[0])
	assert_int(got[0][0]).is_equal(EnemyAttack.State.WINDUP)
	assert_int(got[0][1]).is_equal(EnemyAttack.State.READY)


func test_receiver_gets_a_feather_and_stun_drops_only_the_beat() -> void:
	TroopLink.override = 1
	var v := _drum()
	var c := _spawn(CAPTAIN, Vector2(0, -250))
	var s := _spawn(SOLDIER, Vector2(40, -200))
	s.boost(1.3, 9.0)
	var l := TroopLinkLayer.of(sp)
	_strike(v)
	assert_int(l.count(TroopLinkLayer.Kind.GET)).is_equal(1)
	l.step(1.0)
	assert_int(l.heel_count()).is_equal(1)
	v.drummer._stun_left = 2.0
	v.tick(0.05)
	v.tick(0.05)
	assert_int(l.count(TroopLinkLayer.Kind.BREAK)).is_equal(2)  # 북잡이 + 조총 명수 (빨라진 졸병은 실제로 안 끊김), 한 번만
	assert_object(c).is_not_null()


func test_death_drops_the_boosted_too() -> void:
	TroopLink.override = 1
	var v := _drum()
	var s := _spawn(SOLDIER, Vector2(40, -200))
	s.boost(1.3, 9.0)
	var l := TroopLinkLayer.of(sp)
	TroopLink.on_break(v, true)
	assert_int(l.count(TroopLinkLayer.Kind.BREAK)).is_equal(2)


func test_no_receiver_no_flight() -> void:
	TroopLink.override = 1
	var v := _drum()
	var l := TroopLinkLayer.of(sp)
	for i in 80:
		now += 0.05
		v.tick(0.05)
		assert_int(l.count(TroopLinkLayer.Kind.FLY)).is_equal(0)


func test_flights_and_marks_are_capped() -> void:
	TroopLink.override = 1
	var v := _drum()
	var l := TroopLinkLayer.of(sp)
	for i in 14:
		var s := _spawn(SOLDIER, Vector2(i * 10.0, -150))
		s.boost(1.3, 9.0)
		TroopLink.received(v, s)
	assert_int(l.count(TroopLinkLayer.Kind.FLY)).is_equal(0)  # 바로 옆이면 날리지 않는다
	for i in 6:
		TroopLink.received(v, _spawn(SOLDIER, Vector2(i * 10.0, 200)))
	l.step(0.01)
	assert_int(l.count(TroopLinkLayer.Kind.FLY)).is_less_equal(TroopLink.data().max_fly)
	assert_int(l.count(TroopLinkLayer.Kind.GET)).is_less_equal(TroopLink.data().max_marked)
	assert_int(l.heel_count()).is_less_equal(TroopLink.data().max_marked)


func test_line_waits_for_the_last_beat_only_at_level_two() -> void:
	for lv in [1, 2]:
		TroopLink.override = lv
		EnemyAttack.active_windups = 0
		var v := _drum()
		var b := _line_at_aim()
		if lv == 1:
			assert_int(_winding(b)).is_greater(0)
		else:
			assert_int(_winding(b)).is_equal(0)
			assert_bool(b.drum.mutes()).is_true()  # 북소리는 북잡이 한 곳에서만
			_strike(v)
			b.tick(0.05)
			assert_int(_winding(b)).is_greater(0)
		b.finish()
		sp.formations.clear()
		for e in b.alive():
			e.free()
		v.drummer.free()


func test_broken_drum_sends_the_line_back_to_reload() -> void:
	TroopLink.override = 2
	var v := _drum()
	var b := _line_at_aim()
	assert_int(_winding(b)).is_equal(0)
	v.drummer._stun_left = 2.0
	v.tick(0.05)
	b.tick(0.05)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.RELOAD)  # 끊은 순간 바로 쏘지 않는다
	assert_int(_winding(b)).is_equal(0)
	var t := 0.0
	while _winding(b) == 0 and t < 12.0:  # 끊긴 채면 제 박자로 쏜다
		now += 0.05
		t += 0.05
		b.tick(0.05)
	assert_int(_winding(b)).is_greater(0)
	assert_float(t).is_greater_equal(LINE.reload_time)


func test_line_does_not_wait_forever() -> void:
	TroopLink.override = 2
	var v := _drum()  # 북을 굴리지 않음 = 박자가 끝내 안 옴
	var b := _line_at_aim()
	var t := 0.0
	while _winding(b) == 0 and t < 20.0:
		now += 0.05
		t += 0.05
		b.tick(0.05)
	assert_float(t).is_between(v.data.solo_after - 0.2, v.data.solo_after + 0.3)


func test_waiting_line_keeps_up_with_the_hero() -> void:
	TroopLink.override = 2
	_drum()
	var b := _line_at_aim()
	b.tick(0.05)
	assert_bool(b.drum.waiting).is_true()
	player.global_position = Vector2(0, 700)
	var far := b.anchor.distance_to(player.global_position)
	for i in 60:
		now += 0.05
		b.tick(0.05)
	assert_float(b.anchor.distance_to(player.global_position)).is_less(far - 50.0)


func test_a_short_hit_stop_does_not_scatter_the_line() -> void:
	TroopLink.override = 2
	var v := _drum()
	var b := _line_at_aim()
	b.tick(0.05)
	v.drummer._freeze_left = 0.1
	b.tick(0.05)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.AIM)
	v.drummer._freeze_left = 0.0
	v.drummer.health.kill()
	b.tick(0.05)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.RELOAD)
