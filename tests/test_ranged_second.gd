extends GdUnitTestSuite
## 활·철포 대장의 둘째 공격과 비 (12-25): 가까이서도 번갈아, 비 한 발은 활만큼 (적장 꾸러미가 최대 체력 40·55·80%로 바꾸던 것),
## 둘레 원이 깔린 공격은 발밑 원도 처음부터 보인다 (양옆 띠의 가운데와 같은 원칙).

const RAINERS := ["khitan_bow_captain", "waegun_gunner_captain", "jurchen_bow_captain", "cc_hopper_captain", "tsushima_crossbow", "yodong_archer", "fg_archer"]
const DRAWN := ["gwanggaeto_mid/arrow_rain", "gwanggaeto_mid/wall_arrow_rain", "sejong_saimdang_mid/ts_bolt_rain"]
const LEAST_HP := 95  # 영웅 가운데 가장 적은 최대 체력 무렵 (세종)

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/sejong.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = LEAST_HP
	player.health.current = LEAST_HP
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(d: EnemyData, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(d, Vector2(0, -300))
	e.set_physics_process(false)
	return e


func _rain(list: Array) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.marks and a.radius > 0.0 and a.kind == EnemyAttackData.Kind.SLAM:
			return a
	return null


func _shot(list: Array) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			return a
	return null


## 보통에서 비 한 발은 최대 체력의 15% 아래, 난이도가 올라도 활과 같은 비율.
func test_rain_never_outgrows_the_bow() -> void:
	for id: String in RAINERS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var ratio := float(_rain(d.patterns).damage) / _shot(d.patterns).damage
		for mode in 3:
			var e := _spawn(d, mode)
			var hit := int(e.attack.hit_damage.call(_rain(e.attack.patterns), player))
			var bow := int(e.attack.hit_damage.call(_shot(e.attack.patterns), player))
			assert_float(float(hit)).override_failure_message("%s 난이도 %d: 비 %d 활 %d" % [id, mode, hit, bow]).is_equal_approx(bow * ratio, 1.0)
			if mode == 0:
				assert_int(hit).override_failure_message("%s %d" % [id, hit]).is_less_equal(int(LEAST_HP * 0.15))
			e.free()


## 어려움부터 뽑는 비도 큰 한 방으로 바뀌지 않는다.
func test_drawn_rain_stays_light() -> void:
	var data := CommanderKit.data()
	for f: String in DRAWN:
		var r := load("res://data/enemies/draw/%s.tres" % f) as EnemyAttackData
		assert_bool(CommanderKit.plain(r)).override_failure_message(f).is_false()
		assert_bool(BigHit.is_big(r)).is_false()
		for a: EnemyAttackData in CommanderKit.shape([_shot((load("res://data/enemies/silla_archer.tres") as EnemyData).patterns), r], CommanderKit.Tier.MID, data):
			assert_bool(a.marks != null and a.has_meta(CommanderKit.FRAC)).is_false()


## 비가 큰 공격 자리를 비웠다고 묶는 기술이 그 자리(최대 체력 55·80%)에 들어가지 않는다 (올가미 화살, 독립 검토). 뽑기 하나·둘 모두.
func test_a_snare_never_takes_the_big_slot() -> void:
	var data := CommanderKit.data()
	for id: String in RAINERS + ["silla_archer"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var pool := d.boss_feel.draw_pool
		for x: EnemyAttackData in pool.skills:
			for y: EnemyAttackData in pool.skills:
				var list: Array = d.patterns.duplicate()
				list.append(x)
				if y != x:
					list.append(y)
				for a: EnemyAttackData in CommanderKit.shape(list, CommanderKit.Tier.MID, data):
					var light := a.root_time > 0.0 or (a.marks != null and a.radius > 0.0)
					assert_bool(light and a.has_meta(CommanderKit.BIG)).override_failure_message("%s: %s%s" % [id, a.draw_name, a.move_name]).is_false()


## 셋은 가까이서도 두 공격을 번갈아 쓴다.
func test_three_captains_take_turns_near_and_far() -> void:
	for id: String in ["khitan_bow_captain", "waegun_gunner_captain", "silla_archer"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_int(d.patterns.size()).is_equal(2)
		var stop := d.preferred_range + EnemySteer.RANGE_BAND
		for head: EnemyAttackData in d.patterns:
			var tail := head
			while tail.follow_up:
				tail = tail.follow_up
			for dist: float in [80.0, 200.0, 340.0, 460.0]:
				for i in 5:
					assert_object(BossPatternPicker.pick_fresh(d.patterns, BossPatternPicker.shape_of(tail), head, dist, i / 5.0, stop)) \
						.override_failure_message("%s %.0f" % [id, dist]).is_not_same(head)


## 신라 궁수: 바로 쏘는 3연발은 방패 뒤의 3연발과 다른 것이라야 첫 타로 셈한다 (같은 것이면 방패 사슬의 뒤 타로 보여 늘 이것만 남는다).
func test_open_volley_counts_as_its_own_attack() -> void:
	var d := load("res://data/enemies/silla_archer.tres") as EnemyData
	var a := EnemyAttack.new(d.patterns[0])
	a.set_meta(BossPatternPicker.HEAD, d.patterns[0])
	assert_bool(BossPatternPicker.is_head(a, d.patterns[1])).is_true()
	assert_int((d.patterns[1] as EnemyAttackData).damage).is_equal((d.patterns[0] as EnemyAttackData).follow_up.damage)


## 발밑 원은 둘레 원과 함께 처음부터 보인다 — 어느 난이도든. 표시를 안 깔면 난이도 규칙 그대로.
func test_the_middle_circle_shows_with_the_ring() -> void:
	var ts := TellShowData.get_default()
	for id: String in RAINERS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		for mode in 3:
			var e := _spawn(d, mode)
			e.target = player
			e.difficulty_mode = mode
			var r := _rain(e.attack.patterns)
			e.attack.cancel()
			e.attack.data = r
			e.attack.tell_level = mode
			assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
			assert_bool(ts.floor_visible(e.attack, mode)).is_equal(mode == 0)
			var marks := BossMark.spawn(e)
			assert_int(marks.size()).is_equal(r.marks.count)
			assert_bool(ts.floor_visible(e.attack, mode)).override_failure_message("%s 난이도 %d" % [id, mode]).is_true()
			assert_bool(BotPose.hidden(e.attack)).is_false()  # 봇도 같은 눈
			assert_bool(SimHuman.floor_known(e.attack)).is_true()
			for m in marks:
				m.free()
			e.attack.cancel()
			assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()  # 새 예고엔 남지 않는다 (표시가 깔려야 다시)
			assert_bool(TellShowData.ringed(e.attack)).is_false()
			e.attack.cancel()
			e.free()
