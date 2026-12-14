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
	(load(EvadeInvulnData.PATH) as EvadeInvulnData).override = 0.0  # 파일 값 (시험판 기본 0)
	HitRecordLog.force = false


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
	assert_object(SET.pick).is_same(VFAST)  # 시험판 기본 아주 빠름 (사용자 19.2b 12-11, 출시 빌드는 지금)
	assert_object(BossModePick.chosen(SET, "")).is_same(VFAST)
	assert_object(BossModePick.chosen(SET, "now")).is_same(NOW)
	assert_object(BossModePick.chosen(SET, "vfast")).is_same(VFAST)
	assert_object(BossModePick.chosen(SET, "zzz")).is_same(VFAST)
	assert_object(BossModePick.chosen(SET, "fast")).is_same(FAST)
	var s := SET.duplicate() as BossModeSet
	s.pick = VFAST
	BossModePick.set_override = s
	var was := OS.get_environment("HH_WAKI_MODE")
	OS.set_environment("HH_WAKI_MODE", "")
	assert_object(BossModePick.chosen(s)).is_same(NOW)  # 시험·시뮬(headless)은 환경 변수 없으면 기본값 '지금' 고정 (19.2.1, 메인 12-13)
	assert_object(BossModePick.apply(BASE)).is_same(BASE)
	OS.set_environment("HH_WAKI_MODE", "vfast")
	var v := BossModePick.apply(BASE)
	OS.set_environment("HH_WAKI_MODE", was)
	assert_object(v.boss_feel.frame).is_same(VFAST.frame)
	assert_object(v.boss_feel.big_beat).is_same(VFAST.big_beat)
	assert_object(BASE.boss_feel.frame).is_same(FRAME_NOW)  # 원본은 그대로
	var other := load("res://data/enemies/boss_general.tres") as EnemyData
	s.pick = FAST
	assert_object(BossModePick.apply(other)).is_same(other)  # 다른 우두머리는 그대로
	var item: Dictionary = TestToggles.data().items.filter(func(it: Dictionary) -> bool: return it["id"] == &"waki_mode")[0]
	assert_str(String(item["label"])).is_equal("와키자카")
	assert_array((item["values"] as Array).map(func(r: Resource) -> String: return r.resource_name)).is_equal(["지금", "빠름", "아주 빠름"])
	assert_int(int(item["default"])).is_equal(2)


## 출시 빌드(디버그 아님): HH_WAKI_MODE·넘긴 값·시험 화면 pick과 무관하게 '지금'. 디버그면 fast·vfast가 그대로 고른다.
func test_release_build_falls_back_to_now() -> void:
	var was := OS.get_environment("HH_WAKI_MODE")
	var s := SET.duplicate() as BossModeSet
	s.pick = VFAST
	for env in ["fast", "vfast"]:
		OS.set_environment("HH_WAKI_MODE", env)
		assert_object(BossModePick.chosen(s, BossModePick.ENV_UNSET, false)).is_same(NOW)
		assert_object(BossModePick.chosen(s, env, false)).is_same(NOW)
	assert_object(BossModePick.chosen(s, "", false)).is_same(NOW)
	OS.set_environment("HH_WAKI_MODE", "fast")
	assert_object(BossModePick.chosen(s, BossModePick.ENV_UNSET, true)).is_same(FAST)
	OS.set_environment("HH_WAKI_MODE", "vfast")
	assert_object(BossModePick.chosen(SET, BossModePick.ENV_UNSET, true)).is_same(VFAST)
	assert_object(BossModePick.chosen(SET, "fast", true)).is_same(FAST)
	if was == "":
		OS.unset_environment("HH_WAKI_MODE")
	else:
		OS.set_environment("HH_WAKI_MODE", was)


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
	assert_object(f.get("check_shove_attack")).is_null()  # 19.2엔 셈 시작 밀치기 없음 (검토 12-10)
	var bb := BASE.boss_feel.big_beat
	assert_str(bb.label).is_equal("칼바람 쓸기")  # ④ 필살 (기술 4개, 메인 12-13; 19.2는 "깃발을 올려라!" 1.2초 총 쏘기)
	assert_float(bb.attack.windup).is_equal(1.3)
	assert_float(BASE.move_speed).is_equal(140.0)


func test_fast_two_speed_tells_and_gaps() -> void:
	var d := BossModePick.with_mode(BASE, FAST)
	assert_float(d.move_speed).is_greater(BASE.move_speed)
	assert_float(d.boss_feel.frame.hold_scale).is_equal_approx(FRAME_NOW.hold_scale * 0.5, 0.001)  # 쉬는 장치 절반
	var smalls := 0
	var lates := 0
	var bigs := 0
	for a in _attacks(d):
		assert_float(a.cooldown).is_between(FAST.gap.x, FAST.gap.y)
		if not CommanderKit.plain(a) or a.kind == EnemyAttackData.Kind.SHOOT:
			continue
		if a.windup < 0.7:  # 작은 수 0.45~0.6, 큰 수 0.85 이상
			assert_float(a.windup).is_between(0.449, 0.601)
			assert_float(a.frame_hp_frac).is_between(0.1, 0.15)
			smalls += 1
		else:
			bigs += 1
		lates += 1 if a.late_hold > 0.0 else 0
	assert_int(smalls).is_greater(0)
	if bigs > 0:  # 기술 4개 (12-13): 보통 넷엔 큰 맨 공격이 없어 늦춤도 없음
		assert_int(lates).is_greater(0)
	var v := BossModePick.with_mode(BASE, VFAST)
	assert_float(v.move_speed).is_greater(d.move_speed)
	assert_float(VFAST.gap.y).is_less(FAST.gap.y)
	assert_float(v.boss_feel.frame.hold_scale).is_less(d.boss_feel.frame.hold_scale)
	assert_float(v.boss_feel.big_beat.attack.windup).is_less(d.boss_feel.big_beat.attack.windup)


## 사용자 12-11 '가': 큰 수 예고 아주 빠름 0.7~0.8, 빠름 0.85~0.95 (원래 1.0~1.2에서 순서 그대로), 늦게 치기 셋째마다 (아주 빠름 +0.25, 빠름 +0.2).
## 필살 마지막 칼 0.8 그대로, 지금(19.2)은 그대로.
func test_big_tells_shortened_in_order() -> void:
	var old: EnemyData = load("res://tests/data/waki_19_2e.tres")  # 19.2 보스 넷 순서 (기술 4개 12-13 뒤로 빠름 틀 수치는 옛 묶음으로 지킴)
	assert_float(BossModeTempo.big_windup(1.0, VFAST)).is_equal_approx(0.7, 0.0001)
	assert_float(BossModeTempo.big_windup(1.1, VFAST)).is_equal_approx(0.75, 0.0001)
	assert_float(BossModeTempo.big_windup(1.2, VFAST)).is_equal_approx(0.8, 0.0001)
	assert_float(BossModeTempo.big_windup(1.0, FAST)).is_equal_approx(0.85, 0.0001)
	assert_float(BossModeTempo.big_windup(1.1, FAST)).is_equal_approx(0.9, 0.0001)
	assert_float(BossModeTempo.big_windup(1.2, FAST)).is_equal_approx(0.95, 0.0001)
	assert_int(VFAST.big_late_every).is_equal(3)
	assert_int(FAST.big_late_every).is_equal(3)
	assert_float(VFAST.big_late_hold).is_equal_approx(0.25, 0.0001)
	assert_float(FAST.big_late_hold).is_equal_approx(0.2, 0.0001)
	for pair in [[FAST, 0.85, 0.95, 0.2], [VFAST, 0.7, 0.8, 0.25]]:
		var m: BossModeData = pair[0]
		var d := BossModePick.with_mode(old, m)
		for a in _attacks(d):
			if a.spawn_on_strike:
				assert_float(a.windup).is_equal_approx(float(pair[1]), 0.0001)  # 깃발 1.0 →
		var sweep: EnemyAttackData = d.patterns[0]
		assert_float(sweep.windup).is_equal_approx(float(pair[1]), 0.0001)  # 간판 쓸기 1.0 →
		assert_float((d.patterns[1] as EnemyAttackData).windup).is_equal_approx(snappedf((float(pair[1]) + float(pair[2])) * 0.5, 0.01), 0.0001)  # 돌진 1.1 →
		assert_float((d.patterns[2] as EnemyAttackData).windup).is_equal_approx(float(pair[2]), 0.0001)  # 먼 돌진 1.2 →
		assert_float((d.patterns[2] as EnemyAttackData).late_hold).is_equal_approx(float(pair[3]), 0.0001)  # 셋째 큰 수
		assert_float((d.patterns[1] as EnemyAttackData).late_hold).is_equal_approx(0.0, 0.0001)
		var last := d.boss_feel.big_beat.attack
		while last.follow_up:
			last = last.follow_up
		assert_float(last.windup).is_equal_approx(0.8, 0.0001)  # 필살 마지막 칼
	assert_float((old.patterns[0] as EnemyAttackData).windup).is_equal_approx(1.0, 0.0001)  # 지금 그대로
	assert_float((old.patterns[2] as EnemyAttackData).windup).is_equal_approx(1.2, 0.0001)


func test_second_blade_lands_after_iframes_per_hero() -> void:
	for mode: BossModeData in [FAST, VFAST]:
		var d := BossModePick.with_mode(BASE, mode)
		var f := d.boss_feel.frame
		var second: EnemyAttackData = null
		for x in _attacks(d):
			if x.follow_up and CommanderKit.plain(x.follow_up) and x.follow_up.kind != EnemyAttackData.Kind.SHOOT:
				second = x.follow_up
				break
		assert_object(second).is_not_null()
		for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
			var h := load("res://data/heroes/%s.tres" % id) as HeroData
			HitRecordLog.force = true  # 시험판에서만 바뀐다
			for ov in [1.0, 0.4, 0.0]:  # 회피 무적 시험 단추: 영웅 값(1.0) / 0.4 / 0 — 둘째 칼이 저절로 따라간다
				EvadeInvulnData._data = load(EvadeInvulnData.PATH) as EvadeInvulnData  # 앞 시험이 캐시를 갈았어도 같은 자원을 보게
				EvadeInvulnData._data.override = ov
				for evade in [false, true]:  # 내닫기 무적만 / 회피 무적도 (그때 지키는 것)
					var guard := maxf(h.dash_duration, ov if evade else 0.0)  # 지키는 무적 (회피 0이면 내닫기 무적)
					_second_case(d, f, second, h.dash_duration, evade, maxf(guard + f.read_land_slack, f.read_min_windup))


## 영웅이 막 내닫음 (dash초 무적, evade면 회피 무적도): 둘째 칼은 land초(시험이 따로 셈한 착지 시각)에, 곧 무적이 끝난 뒤 slack초에 내닫기 끝 자리에 떨어지고,
## 그 자리에 서 있으면 맞고, 남은 내닫기로 다시 내닫으면 피한다.
func _second_case(d: EnemyData, f: BossFrameData, second: EnemyAttackData, dash: float, evade: bool, land: float) -> void:
	for c in sp.get_children():
		c.free()
	player.global_position = Vector2(0, 150)
	player.health.current = 200
	player._skill_invuln = 0.0
	player._hurt_cd = 0.0
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	player._since_dash_start = 0.02
	player._dash_time_left = dash
	player.velocity = Vector2(900, 0)
	if evade:
		player.register_evade()  # 회피 무적 (EvadeInvulnData: 시험 단추·HH_EVADE_INVULN)
		assert_float(player.skill_invuln_left()).is_equal_approx(EvadeInvulnData.time(player.evade_invuln_time), 0.001)
	var invuln := BossFrameRead.invuln_left(player)
	var end := BossFrameRead.dash_end(player)
	var a := b.attack
	AttackSwap.relock(a, second, false)
	a._chained = true
	assert_bool(a.begin_windup(b.global_position, player)).is_true()
	EnemyActions.on_windup(b)
	assert_float(a._windup_total).override_failure_message("dash %.2f evade %s land %.3f got %.3f" % [dash, evade, land, a._windup_total]).is_equal_approx(land, 0.001)
	assert_float(a._windup_total).is_greater(invuln)  # 무적 끝 뒤에 떨어짐
	assert_bool(a.contains(end)).is_true()  # 내닫기 끝 자리
	player.global_position = end  # 무적이 끝나고 그 자리에 서 있음
	player._dash_time_left = 0.0
	player._skill_invuln = 0.0
	player._since_dash_start = 99.0
	assert_int(EnemyAttackHit.strike(a, player)).is_equal(EnemyAttack.Result.HIT)
	a._evaded = false
	player._hurt_cd = 0.0
	player._dash_time_left = 0.1  # 다시 내닫음 (남은 내닫기)
	assert_int(EnemyAttackHit.strike(a, player)).is_equal(EnemyAttack.Result.EVADED)
	player._dash_time_left = 0.0
	b.free()


func test_release_hides_picker() -> void:
	assert_bool(TestToggles.enabled()).is_false()  # headless = Play 빌드처럼: 시험 화면 단추 없음
	TestToggles.apply()
	assert_object(SET.pick).is_same(VFAST)
	var ss := SettingsScreen.new()
	assert_bool(TestToggles.enabled() and ss != null).is_false()
	ss.free()


func test_evade_invuln_toggle_and_env() -> void:
	assert_float(EvadeInvulnData.time(1.0, "")).is_equal(1.0)  # 기본 = 영웅 값
	assert_float(EvadeInvulnData.time(1.0, "0.4")).is_equal_approx(0.4, 0.001)  # 시뮬 HH_EVADE_INVULN
	assert_float(EvadeInvulnData.time(1.0, "0")).is_equal(0.0)
	HitRecordLog.force = true
	var it: Dictionary = TestToggles.items().filter(func(x: Dictionary) -> bool: return x["id"] == &"evade_invuln")[0]
	for i in 3:
		GameSettings.test_toggles["evade_invuln"] = i
		TestToggles.apply()
		assert_float(EvadeInvulnData.time(1.0, "")).is_equal_approx([1.0, 0.4, 0.0][i], 0.001)
	assert_str(TestToggles.value_text(it, 2)).is_equal("0 기본")  # 시험판 기본 0 (사용자 19.2b 12-11)
	TestToggles.restore_all()
	GameSettings.test_toggles.erase("evade_invuln")
	HitRecordLog.force = false
	assert_float(EvadeInvulnData.time(1.0, "")).is_equal(1.0)
