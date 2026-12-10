extends GdUnitTestSuite
## 와키자카 시험 설정 (12-10 '지금 / 빠름 / 아주 빠름', BossModePick): 고르기(시험 화면 pick·시뮬 HH_WAKI_MODE)가 데이터를 고르고,
## 지금 = 19.2 그대로, 빠름 = 빠른 작은 수 0.45~0.6초·느린 큰 수·쉬는 시간 1.5~2초·쉬는 장치 절반, 둘째 칼은 내닫기 끝 자리에
## 내닫기 시작 0.35~0.5초 뒤 (무적 끝), 아주 빠름은 한 걸음 더. Play 빌드(디버그 아님)·headless는 시험 화면도 적용도 없음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BASE := preload("res://data/enemies/waegun_commander.tres")
const SET := preload("res://data/enemies/waki/waki_modes.tres")
const NOW := preload("res://data/enemies/waki/mode_now.tres")
const FAST := preload("res://data/enemies/waki/mode_fast.tres")
const VFAST := preload("res://data/enemies/waki/mode_vfast.tres")
const FRAME_NOW := preload("res://data/combat/boss_frame.tres")
const FRAME_FAST := preload("res://data/combat/boss_frame_fast.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	player.health.max = 200
	player.health.current = 200
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	BossModePick.set_override = null


func _attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	for l in lists:
		for x0: EnemyAttackData in l:
			var x := x0
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func test_picker_selects_data() -> void:
	assert_object(SET.pick).is_same(FAST)  # 기본 빠름 (Play 빌드도 이 값)
	assert_object(BossModePick.chosen(SET, "")).is_same(FAST)
	assert_object(BossModePick.chosen(SET, "now")).is_same(NOW)
	assert_object(BossModePick.chosen(SET, "vfast")).is_same(VFAST)
	assert_object(BossModePick.chosen(SET, "zzz")).is_same(FAST)
	var s := SET.duplicate() as BossModeSet
	s.pick = VFAST
	BossModePick.set_override = s
	var v := BossModePick.apply(BASE)
	assert_object(v.boss_feel.frame).is_same(VFAST.frame)
	assert_object(v.boss_feel.big_beat).is_same(VFAST.big_beat)
	assert_object(BASE.boss_feel.frame).is_same(FRAME_NOW)  # 원본은 그대로
	s.pick = NOW
	assert_object(BossModePick.apply(BASE)).is_same(BASE)
	var other := load("res://data/enemies/boss_general.tres") as EnemyData
	s.pick = FAST
	assert_object(BossModePick.apply(other)).is_same(other)  # 다른 우두머리는 그대로
	var item: Dictionary = TestToggles.data().items.filter(func(it: Dictionary) -> bool: return it["id"] == &"waki_mode")[0]
	assert_str(String(item["label"])).is_equal("와키자카")
	assert_array((item["values"] as Array).map(func(r: Resource) -> String: return r.resource_name)).is_equal(["지금", "빠름", "아주 빠름"])
	assert_int(int(item["default"])).is_equal(1)


func test_now_matches_19_2() -> void:
	var f := BossModePick.with_mode(BASE, NOW).boss_feel.frame
	assert_object(f).is_same(FRAME_NOW)
	assert_float(f.get("check_time")).is_equal(3.0)
	assert_int(int(f.get("check_window_count"))).is_equal(2)
	assert_float(f.get("check_window_time")).is_equal(0.8)
	assert_bool(bool(f.get("pilsal_dodge"))).is_false()
	assert_float(f.get("hold_scale")).is_equal(0.5)
	assert_float(f.get("gap_mult")).is_equal(0.85)
	assert_float(f.brace.streak_time).is_equal(1.2)  # 19.2 욕심 벌 수치 그대로 (버티기로 합침)
	assert_float(f.brace.streak_gap).is_equal(0.75)
	assert_float(f.brace.cooldown).is_equal(4.0)
	assert_float(f.brace.attack.frame_hp_frac).is_equal(0.11)
	assert_object(f.get("check_shove_attack")).is_not_null()
	var bb := BASE.boss_feel.big_beat
	assert_str(bb.label).is_equal("깃발을 올려라!")
	assert_float(bb.attack.windup).is_equal(1.2)
	assert_float(BASE.move_speed).is_equal(140.0)


func test_fast_two_speed_tells_and_gaps() -> void:
	var d := BossModePick.with_mode(BASE, FAST)
	assert_float(d.move_speed).is_greater(BASE.move_speed)
	assert_float(d.boss_feel.frame.hold_scale).is_equal_approx(FRAME_NOW.hold_scale * 0.5, 0.001)  # 쉬는 장치 절반
	var smalls := 0
	var lates := 0
	for a in _attacks(d):
		assert_float(a.cooldown).is_between(FAST.gap.x, FAST.gap.y)
		if not CommanderKit.plain(a) or a.kind == EnemyAttackData.Kind.SHOOT:
			continue
		if a.windup < 0.8:
			assert_float(a.windup).is_between(0.449, 0.601)
			assert_float(a.frame_hp_frac).is_between(0.1, 0.15)
			smalls += 1
		lates += 1 if a.late_hold > 0.0 else 0
	assert_int(smalls).is_greater(0)
	assert_int(lates).is_greater(0)
	var v := BossModePick.with_mode(BASE, VFAST)
	assert_float(v.move_speed).is_greater(d.move_speed)
	assert_float(VFAST.gap.y).is_less(FAST.gap.y)
	assert_float(v.boss_feel.frame.hold_scale).is_less(d.boss_feel.frame.hold_scale)
	assert_float(v.boss_feel.big_beat.attack.windup).is_less(d.boss_feel.big_beat.attack.windup)


func test_second_blade_lands_at_dash_end_as_iframes_end() -> void:
	var d := BossModePick.with_mode(BASE, FAST)
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	var second: EnemyAttackData = null
	for a in _attacks(d):
		if a.follow_up and CommanderKit.plain(a.follow_up) and a.follow_up.kind != EnemyAttackData.Kind.SHOOT:
			second = a.follow_up
			break
	assert_object(second).is_not_null()
	player._since_dash_start = 0.1  # 0.1초 전에 내닫기 시작, 아직 내닫는 중
	player._dash_time_left = 0.08
	player.velocity = Vector2(1000, 0)
	var a := b.attack
	AttackSwap.relock(a, second, false)
	a._chained = true
	assert_bool(a.begin_windup(b.global_position, player)).is_true()
	EnemyActions.on_windup(b)
	var land := 0.1 + a._windup_total
	assert_float(land).is_between(0.35, 0.5)
	assert_float(land).is_equal_approx(FRAME_FAST.read_land_after_dash, 0.01)
	assert_vector(a.target_point).is_equal_approx(player.global_position + Vector2(80, 0), Vector2(1, 1))
	assert_float(BossFrameRead.land_windup(1.0, 0.0, FRAME_FAST)).is_equal_approx(0.42, 0.001)
	assert_float(BossFrameRead.land_windup(1.0, 0.9, FRAME_FAST)).is_equal_approx(FRAME_FAST.read_min_windup, 0.001)


func test_release_hides_picker() -> void:
	assert_bool(TestToggles.enabled()).is_false()  # headless = Play 빌드처럼: 시험 화면 단추 없음
	TestToggles.apply()
	assert_object(SET.pick).is_same(FAST)
	var ss := SettingsScreen.new()
	assert_bool(TestToggles.enabled() and ss != null).is_false()
	ss.free()
