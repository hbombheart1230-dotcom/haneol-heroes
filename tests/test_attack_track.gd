extends GdUnitTestSuite
## 따라 겨눔 (AttackTrackData·AttackTrack)과 가로로 쓰는 띠 (EnemyAttackData.band_back·swept, 12-24): 걸어 나가면 따라오고, 끝 lock초에 굳고,
## 일찍 내달아 빠져나간 것은 그대로 피한 것. 오시와케·오이당은 부채꼴 대신 띠·앞발 자리. track이 비면 지금까지와 같다.

const DT := 1.0 / 60.0

var player: Player
## preload 대신 여기서 (이 묶음이 맨 먼저 열리면 자료 → 스크립트가 돌고 돌아 못 읽는다).
var OSHIWAKE: EnemyData
var OIDANG: EnemyData


func before() -> void:
	OSHIWAKE = load("res://data/enemies/silla_relief_chief.tres")
	OIDANG = load("res://data/enemies/cc_frog.tres")


func before_test() -> void:
	EnemyAttack.active_windups = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _band(track: AttackTrackData) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.windup = 1.0
	d.length = 300.0
	d.width = 100.0
	d.trigger_range = 400.0
	d.track = track
	return d


func _named(e: EnemyData, n: String) -> EnemyAttackData:
	for p: EnemyAttackData in e.patterns:
		if p.move_name == n:
			return p
	return null


## 영웅이 옆으로 걸어 나가는 동안 예고를 seconds초 돌린다.
func _walk(a: EnemyAttack, seconds: float, v: Vector2) -> void:
	for i in roundi(seconds / DT):
		player.global_position += v * DT
		a.tick(DT, Vector2.ZERO, player)


func test_untracked_aim_is_frozen_from_the_first_tick() -> void:
	player.global_position = Vector2(150, 0)
	var a := EnemyAttack.new(_band(null), 0.0)
	a.tick(DT, Vector2.ZERO, player)
	var aim := a.aim_dir
	_walk(a, 0.5, Vector2(0, 200))
	assert_vector(a.aim_dir).is_equal(aim)
	assert_bool(a.contains(player.global_position)).is_false()  # 걸어 나가면 끝


func test_tracked_aim_follows_then_locks() -> void:
	var t := AttackTrackData.new()
	player.global_position = Vector2(150, 0)
	var a := EnemyAttack.new(_band(t), 0.0)
	a.tick(DT, Vector2.ZERO, player)
	_walk(a, 0.5, Vector2(0, 200))
	assert_bool(a.contains(player.global_position)).is_true()
	assert_bool(AttackTrack.flashing(a)).is_false()
	while a.windup_left() > t.lock:
		a.tick(DT, Vector2.ZERO, player)
	a.tick(DT, Vector2.ZERO, player)
	assert_bool(AttackTrack.flashing(a)).is_true()  # 굳는 순간 번쩍
	var aim := a.aim_dir
	_walk(a, t.lock * 0.7, Vector2(0, 300))
	assert_vector(a.aim_dir).is_equal(aim)
	assert_bool(a.contains(player.global_position)).is_false()  # 굳은 뒤엔 벗어날 수 있다


func test_early_escape_stops_the_follow() -> void:
	player.global_position = Vector2(150, 0)
	var a := EnemyAttack.new(_band(AttackTrackData.new()), 0.0)
	a.tick(DT, Vector2.ZERO, player)
	a._evaded = true  # 내달아 빠져나갔다
	var aim := a.aim_dir
	_walk(a, 0.3, Vector2(0, 200))
	assert_vector(a.aim_dir).is_equal(aim)


func test_sideways_band_covers_front_not_back() -> void:
	var d := _named(OSHIWAKE, "칼 베기")
	assert_bool(d.swept()).is_true()
	player.global_position = Vector2(80, 0)
	var a := EnemyAttack.new(d, 0.0)
	a.tick(DT, Vector2.ZERO, player)
	assert_bool(a.contains(Vector2(60, 0))).is_true()  # 바로 앞
	assert_bool(a.contains(Vector2(60, d.width * 0.45))).is_true()
	assert_bool(a.contains(Vector2(-d.band_back - 5.0, 0))).is_false()  # 등 뒤
	assert_float(d.width).is_greater(d.length * 2.0)  # 비스듬히 서도 띠로 읽히게
	assert_bool(a.contains(Vector2(d.length + 5.0, 0))).is_false()
	var ax := d.long_axis(Vector2.ZERO, Vector2.RIGHT)
	assert_float((ax[0] as Vector2).distance_to(ax[1])).is_equal_approx(d.width, 0.01)
	assert_float(float(ax[2])).is_equal_approx(d.length + d.band_back, 0.01)


func test_plain_line_axis_and_back_unchanged() -> void:
	var d := _band(null)
	assert_float(d.back_px()).is_equal(50.0)
	assert_array(d.long_axis(Vector2.ZERO, Vector2.RIGHT)).is_equal([Vector2.ZERO, Vector2(300, 0), 100.0])


func test_paws_land_left_then_right_and_never_miss_a_standing_hero() -> void:
	var left := _named(OIDANG, "앞발 후려치기")
	var hero := Vector2(0, 150)
	var spots: Array[Vector2] = []
	assert_bool(left.follow_up.follow_up.leap).is_true()  # 셋째는 배로 덮치기 (뛰기)
	for d: EnemyAttackData in [left, left.follow_up]:
		assert_int(d.kind).is_equal(EnemyAttackData.Kind.SLAM)
		assert_float(absf(d.track.side_px)).is_less(d.radius)
		var at := AttackTrack.spot(d.track, Vector2.ZERO, hero)
		assert_float(at.distance_to(hero)).is_less(d.radius)
		spots.append(at)
	assert_float(signf(spots[0].x)).is_equal(-signf(spots[1].x))
	assert_vector(AttackTrack.spot(left.track, Vector2.ZERO, Vector2(0, 900))).is_equal_approx(Vector2(left.track.side_px, left.track.reach_px), Vector2(0.1, 0.1))


## 피할 시간: 굳은 뒤 내닫을 틈이 남고, 예고가 굳는 때보다 길다. 두 대장의 평소 수에 부채꼴이 없다.
func test_both_bosses_give_time_after_lock_and_use_no_fans() -> void:
	for boss: EnemyData in [OSHIWAKE, OIDANG]:
		for p: EnemyAttackData in boss.patterns:
			var d := p
			while d:
				assert_int(d.kind).override_failure_message(d.move_name).is_not_equal(EnemyAttackData.Kind.CONE)
				if d.track:
					assert_float(d.track.lock).is_greater_equal(0.4)
					assert_float(d.windup).is_greater(d.track.lock + 0.2)
				d = d.follow_up


## 이어치기 규칙 (메인 12-24): 맞으면 거기서 끝, 타 사이 0.5초 이상, 끝까지 피하면 큰 빈틈.
func test_combos_end_on_hit_and_open_up_when_dodged() -> void:
	for d: EnemyAttackData in [_named(OSHIWAKE, "칼 베기"), _named(OIDANG, "앞발 후려치기")]:
		var n := 1
		while d.follow_up:
			assert_bool(d.follow_if_evaded).is_true()
			assert_float(maxf(d.follow_gap, d.miss_recovery) + d.follow_up.windup).is_greater_equal(0.5)
			d = d.follow_up
			n += 1
		assert_int(n).is_equal(3)
		assert_float(maxf(d.recovery, d.miss_recovery)).is_greater_equal(1.5)


## 앞발은 고르기에서 침·뛰기와 다른 종류다 (같은 내려치기 꼴이라 밀리던 것).
func test_paws_are_their_own_kind_for_the_picker() -> void:
	var paw := _named(OIDANG, "앞발 후려치기")
	var spit := _named(OIDANG, "끈끈이 침")
	assert_int(BossPatternPicker.shape_of(spit)).is_equal(int(spit.kind))
	assert_bool(BossPatternPicker.repeats(paw, BossPatternPicker.shape_of(spit))).is_false()
	assert_object(BossPatternPicker.pick([paw, spit], BossPatternPicker.shape_of(spit), 100.0, 0.99)).is_same(paw)
	assert_bool(BossPatternPicker.repeats(paw, BossPatternPicker.shape_of(paw))).is_true()


## 가로 띠의 획: 오시와케 자료에 그릴 획이 있고, 띠의 한쪽 끝에서 반대쪽 끝까지, 두께는 띠 깊이 안.
func test_sweep_stroke_stays_inside_the_band() -> void:
	var d := _named(OSHIWAKE, "칼 베기")
	var flow := CommanderBasic.table().raw(OSHIWAKE.id).skill_flow
	assert_object(flow).is_not_null()
	var ax := d.long_axis(Vector2.ZERO, Vector2.DOWN)
	var way := (ax[1] as Vector2) - (ax[0] as Vector2)
	var fx: FlowLineFx = auto_free(FlowLineFx.line(self, flow, ax[0], way.normalized(), way.length(), float(ax[2])))
	assert_vector(fx.position + fx.at(1.0, 0.5).rotated(fx.rotation)).is_equal_approx(ax[1], Vector2(0.5, 0.5))
	assert_float(fx.at(0.5, 1.0).y * 2.0).is_less_equal(float(ax[2]))


## 공정함 (메인 12-24): 이어치기 하나 = 내닫기 1번 + 걸음. 첫 타를 내달아 피한 뒤, 둘째·셋째는 내닫지 않고 걷기만으로 벗어난다.
## 예고가 뜬 뒤 REACT초에 걷기 시작해 한 방향으로 계속 걷는다. 대장은 그동안 영웅 쪽으로 내딛는다 (AttackTrack.step_velocity와 같은 규칙).
const REACT := 0.35


func _walks_out(d: EnemyAttackData, dist: float, speed: float, way: float) -> bool:
	EnemyAttack.active_windups = 0
	var boss := Vector2.ZERO
	player.global_position = Vector2(0, dist)
	var a := EnemyAttack.new(d, 0.0)
	a.tick(DT, boss, player)
	var t := 0.0
	while a.state == EnemyAttack.State.WINDUP and a.windup_left() > DT:
		t += DT
		var to := player.global_position - boss
		if t > REACT:
			player.global_position += to.normalized().rotated(deg_to_rad(way)) * speed * DT
		if d.track.step_speed > 0.0 and not a.has_meta(AttackTrack.LOCKED) and to.length() > d.track.step_keep:
			boss += to.normalized() * d.track.step_speed * DT
		a.tick(DT, boss, player)
	return not a.contains(player.global_position)


## 뛰기: REACT초 뒤부터 곧게 걸을 때 내려칠 원 가장자리에서 남는 px (음수 = 맞음).
func _leap_room(d: EnemyAttackData, dist: float, speed: float) -> float:
	var shadow := 0.0
	var hero := dist
	var t := 0.0
	while t < d.windup:
		t += DT
		if t > REACT:
			hero += speed * DT
		if d.windup - t > d.leap_lock:
			shadow = move_toward(shadow, hero, d.leap_follow_speed * DT)
	return hero - shadow - d.radius


func test_later_hits_can_be_walked_out_of() -> void:
	var cases := [[_named(OSHIWAKE, "칼 베기"), "res://data/heroes/gwanggaeto.tres"], [_named(OIDANG, "앞발 후려치기"), "res://data/heroes/shin_saimdang.tres"],
		[_named(load("res://data/enemies/yodong_murongxi.tres"), "칼 휘두르기"), "res://data/heroes/gwanggaeto.tres"],
		[_named(load("res://data/enemies/jurchen_chieftain.tres"), "도끼 휘두르기"), "res://data/heroes/sejong.tres"],
		[_named(load("res://data/enemies/four_garrisons_chief.tres"), "칼 베기"), "res://data/heroes/sejong.tres"]]
	for c: Array in cases:
		var speed: float = (load(c[1]) as HeroData).move_speed
		var d := (c[0] as EnemyAttackData).follow_up
		while d:
			if d.track:
				for dist: float in [120.0, 200.0]:  # 내닫은 뒤 가까이·멀리 선 자리
					var ways := [0.0, 45.0, -45.0, 90.0, -90.0].filter(func(w: float) -> bool: return _walks_out(d, dist, speed, w))
					print("[walk-out] %s %s %d px 되는 쪽 %s" % [c[1].get_file(), d.resource_scene_unique_id, dist, str(ways)])
					assert_array(ways).override_failure_message("%s %d px: 걸어서 못 벗어남" % [d.resource_scene_unique_id, dist]).is_not_empty()
			else:  # 배로 덮치기: 그림자가 따라오다 굳는다 (EnemyLeap.tick)
				for dist: float in [0.0, 120.0, 200.0]:
					var room := _leap_room(d, dist, speed)
					print("[walk-out] %s %s %d px 덮치기 여유 %d px" % [c[1].get_file(), d.resource_scene_unique_id, dist, room])
					assert_float(room).override_failure_message("%s %d px: 걸어서 못 벗어남" % [d.resource_scene_unique_id, dist]).is_greater(0.0)
			d = d.follow_up


## 필살 첫 수(내려치기)는 이어치기가 어디서 끝나든 바로 시작할 수 있다 (고르기 종류 = 칼질, 오이당 절정이 안 나오던 것).
func test_pilsal_can_start_after_any_link() -> void:
	for e: EnemyData in [OSHIWAKE, OIDANG, load("res://data/enemies/yodong_murongxi.tres"), load("res://data/enemies/jurchen_chieftain.tres"),
			load("res://data/enemies/four_garrisons_chief.tres")]:
		var first := e.boss_feel.big_beat.start_attack()
		for n: String in ["칼 베기", "앞발 후려치기", "칼 휘두르기", "도끼 휘두르기"]:
			var d := _named(e, n)
			while d:
				assert_bool(BossPatternPicker.repeats(first, BossPatternPicker.shape_of(d))).override_failure_message("%s %s" % [e.id, d.resource_scene_unique_id]).is_false()
				d = d.follow_up


## 비스듬한 띠 (29, 죽림공 낫 2연): 예고 네 귀퉁이 = 판정 끝, 앞에 선 영웅은 가까워도 멀어도 맞고, 두 타는 양옆에서 가운데 앞으로 엇갈린다.
func test_tilted_band_matches_its_picture_and_hits_the_front() -> void:
	var d: EnemyAttackData = null
	for p: EnemyAttackData in (load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData).patterns:
		var x := p
		while x:
			if d == null and x.band_tilt_deg != 0.0:
				d = x
			x = x.follow_up
	assert_object(d).is_not_null()
	assert_bool(d.swept()).is_true()
	var a := EnemyAttack.new(d, 0.0)
	a.aim_origin = Vector2.ZERO
	a.aim_dir = Vector2.DOWN
	for dist: float in [60.0, 110.0, 200.0]:
		assert_bool(a.contains(Vector2(0, dist))).override_failure_message("%d px 앞" % dist).is_true()
	var ax := d.long_axis(Vector2.ZERO, Vector2.DOWN)
	var way := ((ax[1] as Vector2) - (ax[0] as Vector2)).normalized()
	var n := way.orthogonal() * float(ax[2]) * 0.5
	for e: Vector2 in [ax[0], ax[1]]:
		for s: float in [-1.0, 1.0]:
			var corner := e + n * s
			var mid := ((ax[0] as Vector2) + (ax[1] as Vector2)) * 0.5
			assert_bool(a.contains(corner.lerp(mid, 0.02))).is_true()
			assert_bool(a.contains(corner.lerp(mid, -0.02))).is_false()
	assert_float(way.dot(Vector2.DOWN)).is_greater(0.0)  # 몸 옆에서 앞으로
	assert_float(d.band_tilt_deg).is_equal(d.follow_up.band_tilt_deg)
	assert_int(d.follow_up.sweep_side).is_equal(-d.sweep_side)  # 둘째는 반대쪽에서
	assert_float(way.dot(HeroBlow.blade_dir(Vector2.DOWN, d.sweep_side))).is_greater(0.0)


## 33: 죽림공의 남은 낫질(피함 읽기, 뽑기 기술의 낫)도 부채가 아니라 낫 2연과 같은 비스듬한 띠. 360도 대숲과 필살 앞발은 그대로.
func test_jungnim_sickles_are_all_tilted_bands() -> void:
	var boss := load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	var todo: Array = boss.patterns + load("res://data/enemies/draw/jungnim_pool.tres").skills
	var seen := 0
	while not todo.is_empty():
		var a: EnemyAttackData = todo.pop_back()
		if a == null:
			continue
		todo.append(a.follow_up)
		if a.level_up:
			todo.append_array(a.level_up.follow_by_level)
		if a.live_anim == &"l_claw":
			seen += 1
			assert_bool(a.swept()).is_true()
			assert_float(a.band_tilt_deg).is_equal(-35.0)
			assert_int(a.pick_kind).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_int(seen).is_greater_equal(3)


## 되갚을 기회는 이어치기의 마지막 타에만 (12-24 사용자 승인): 앞의 타를 받아쳐 끊지 못한다. 홑 공격의 신호는 그대로.
func test_counter_cue_only_on_the_last_link() -> void:
	for d: EnemyAttackData in [_named(OSHIWAKE, "칼 베기"), _named(OIDANG, "앞발 후려치기")]:
		while d.follow_up:
			assert_bool(d.counter_cue).is_false()
			d = d.follow_up
			assert_bool(d.fair_link).is_true()
		assert_bool(d.counter_cue).is_true()


## 뛰어 덮치기는 떠 있는 동안 맞지 않으니, 피했을 때 내려앉은 바로 뒤에 신호가 열린다. 땅에서 치는 타는 예고 시작에.
func test_leap_cue_opens_on_landing_only_when_dodged() -> void:
	var drop := _named(OIDANG, "앞발 후려치기").follow_up.follow_up
	var a := EnemyAttack.new(drop, 0.0)
	a.state = EnemyAttack.State.WINDUP
	assert_bool(BossCounter.cue_time(a)).is_false()
	a.state = EnemyAttack.State.RECOVER
	a._since_strike = 0.05
	a.last_hit = false
	assert_bool(BossCounter.cue_time(a)).is_true()
	a.last_hit = true
	assert_bool(BossCounter.cue_time(a)).is_false()  # 맞았으면 없음
	a.last_hit = false
	a._since_strike = 1.0
	assert_bool(BossCounter.cue_time(a)).is_false()
	var stab := EnemyAttack.new(_named(OSHIWAKE, "칼 베기").follow_up.follow_up, 0.0)
	stab.state = EnemyAttack.State.WINDUP
	assert_bool(BossCounter.cue_time(stab)).is_true()
