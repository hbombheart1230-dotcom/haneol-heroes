extends GdUnitTestSuite
## 광폭 도화선 폭발 (FuseBlast·FuseBlastData·FuseArt.cut, 12-21 소다 '도화선'): 광폭이 켜지면 불, first_burn초 뒤 둘레 폭발
## (원 안 = 큰 수 피해 + 날아감, 밖·내닫는 중 = 안 맞음), refill + burn초마다 되풀이, 그로기 동안 멈춤, 죽으면 사라짐.
## 자료 없는 우두머리는 없음. 숫자는 데이터에서 읽는다. 12-23 소다에서 뺌 — 코드 시험은 tests/data/soda_fuse.tres를 건 사본으로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA := preload("res://data/enemies/tsushima_pirate_chief.tres")
const FUSE := preload("res://tests/data/soda_fuse.tres")
const OTHER := preload("res://data/enemies/waegun_commander.tres")
const DT := 0.05

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	var v := Node2D.new()
	v.name = "PlayerView"
	player.add_child(v)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	GameTime.reset()


static func fused() -> EnemyData:
	var d := SODA.duplicate() as EnemyData
	d.boss_feel = SODA.boss_feel.duplicate() as BossFeelData
	d.boss_feel.frame = SODA.boss_feel.frame.duplicate() as BossFrameData
	d.boss_feel.frame.frenzy_fuse = FUSE
	return d


## 사용자 12-23: 광폭의 도화선 폭발은 뺌 (영웅 몸에 붙는 심지 디버프가 대신). 소다의 통은 광폭부터 그림만 돈다 ("도는 건데 짊어지는 게 아니고").
func test_no_boss_blasts_by_fuse_and_soda_keg_only_orbits() -> void:
	for sid: String in DodgeBuild.STAGES:
		var fd := DodgeBuild.stage(sid).boss.boss_feel.frame.frenzy_fuse
		assert_bool(fd == null or fd.picture_only).override_failure_message(sid).is_true()
	var e := _boss(SODA)
	assert_object(FuseBlast.of(e)).is_null()  # 광폭 전에는 통이 없다
	assert_int((load("res://data/live3d/tsushima_pirate_chief.tres") as Live3DHeroData).attachments.size()).is_equal(0)  # 등짐 통 없음
	var fb := _frenzy(e)
	assert_object(fb).is_not_null()
	assert_bool(fb.data.picture_only).is_true()
	assert_float(fb.data.orbit_w0).is_equal(fb.data.orbit_w1)  # 고르게 돈다
	player.global_position = Vector2(40, 0)
	var hp := player.health.current
	_run(fb, 20.0)
	assert_int(fb.blasts).is_equal(0)  # 터지지 않는다
	assert_int(player.health.current).is_equal(hp)
	assert_bool(fb.telling()).is_false()
	assert_vector(fb.flee_dir(player.global_position, 20.0)).is_equal(Vector2.ZERO)
	assert_bool(bool(fb.state().lit)).is_true()
	assert_float(KegOrbit.burn_clock(fb.data, fb.state()).x).is_equal_approx(fb.t, 0.001)
	fb.set_off()  # 필살 답의 불이 닿았다: 사라졌다가
	assert_bool(bool(fb.state().lit)).is_false()
	_run(fb, fb.data.refill + 0.1)  # refill초 뒤 돌아온다
	assert_bool(bool(fb.state().lit)).is_true()
	fb.set_off()
	FuseBlast.relight(e)  # 다음 화약통 필살이 열리면 곧바로
	assert_bool(bool(fb.state().lit)).is_true()


## 그림만 도는 통은 시뮬에 없다 (싸움이 안 바뀜).
func test_picture_only_keg_is_not_in_sims() -> void:
	var e := _boss(SODA)
	GameTime.clock = func() -> float: return 0.0
	assert_object(_frenzy(e)).is_null()
	GameTime.clock = Callable()


func _boss(d: EnemyData = null) -> Enemy:
	d = d if d else fused()
	sp.boss_data = d
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	e.phase_invuln = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 0.0
	return e


func _frenzy(e: Enemy) -> FuseBlast:
	e.health.current = int(e.health.max * 0.5)
	BossFrenzy.check(e, 0.5)
	var fb := FuseBlast.of(e)
	if fb:
		fb.set_physics_process(false)
	return fb


func _run(fb: FuseBlast, secs: float) -> void:
	var t := 0.0
	while t < secs - 0.0001:
		fb._physics_process(DT)
		t += DT


func test_cycle_pure() -> void:
	var d := FuseBlastData.new()
	var s0 := d.state_at(0.0)
	assert_bool(bool(s0.lit)).is_true()
	assert_float(float(s0.left)).is_equal_approx(d.first_burn, 0.001)
	assert_float(float(s0.frac)).is_equal_approx(1.0, 0.001)
	var s1 := d.state_at(d.first_burn * 0.5)
	assert_float(float(s1.frac)).is_equal_approx(0.5, 0.001)  # 남은 길이 = 남은 시간
	assert_bool(bool(d.state_at(d.first_burn + d.refill * 0.5).lit)).is_false()  # 다시 채우는 중
	var s2 := d.state_at(d.first_burn + d.refill + 1.0)
	assert_bool(bool(s2.lit)).is_true()
	assert_float(float(s2.left)).is_equal_approx(d.burn - 1.0, 0.001)
	assert_int(d.blasts_between(d.first_burn - 0.1, d.first_burn + 0.1)).is_equal(1)
	assert_int(d.blasts_between(d.first_burn + 0.1, d.first_burn + d.refill + d.burn - 0.1)).is_equal(0)
	assert_int(d.blasts_between(0.0, d.first_burn + d.refill + d.burn + 0.01)).is_equal(2)


func test_cut_pure() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 10)])
	var half := FuseArt.cut(pts, 0.5)
	assert_int(half.size()).is_equal(2)
	assert_vector(half[1]).is_equal_approx(Vector2(10, 0), Vector2.ONE * 0.01)
	var q := FuseArt.cut(pts, 0.25)
	assert_vector(q[q.size() - 1]).is_equal_approx(Vector2(5, 0), Vector2.ONE * 0.01)
	assert_int(FuseArt.cut(pts, 1.0).size()).is_equal(3)


func test_soda_frenzy_lights_then_blast_hits_and_flings() -> void:
	var e := _boss()
	assert_object(FuseBlast.of(e)).is_null()  # 광폭 전엔 없음
	var fb := _frenzy(e)
	assert_object(fb).is_not_null()
	assert_bool(bool(fb.state().lit)).is_true()
	player.global_position = Vector2(0, fb.data.radius * 0.5)
	var hp := player.health.current
	_run(fb, fb.data.first_burn - fb.data.tell * 0.5)
	assert_bool(fb.telling()).is_true()  # 마지막 tell초 붉은 예고
	assert_int(fb.blasts).is_equal(0)
	_run(fb, fb.data.tell)
	assert_int(fb.blasts).is_equal(1)
	assert_bool(fb.hit).is_true()
	assert_int(player.health.current).is_less(hp - int(player.health.max * 0.2))  # 큰 수
	assert_bool(player.knock.active()).is_true()  # 날아감
	assert_bool(bool(fb.state().lit)).is_false()  # 다시 채우는 중


func test_outside_or_dashing_misses_and_repeats() -> void:
	var e := _boss()
	var fb := _frenzy(e)
	player.global_position = Vector2(fb.data.radius + 80.0, 0)
	var hp := player.health.current
	_run(fb, fb.data.first_burn + 0.1)
	assert_int(fb.blasts).is_equal(1)
	assert_bool(fb.hit).is_false()
	assert_int(player.health.current).is_equal(hp)
	_run(fb, fb.data.refill + fb.data.burn)
	assert_int(fb.blasts).is_equal(2)  # 광폭 동안 되풀이


func test_pauses_while_broken_and_frees_on_death() -> void:
	var e := _boss()
	var fb := _frenzy(e)
	_run(fb, 1.0)
	var t := fb.t
	e.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + 100.0)
	_run(fb, 2.0)
	assert_float(fb.t).is_equal_approx(t, 0.001)  # 그로기 동안 도화선 멈춤
	e.remove_meta(BossBreak.UNTIL)
	_run(fb, 1.0)
	assert_float(fb.t).is_greater(t)
	e.health.current = 0
	fb._physics_process(DT)
	assert_bool(fb.is_queued_for_deletion()).is_true()


## 12-23: 필살 동안 도화선도 멈춘다 (답의 화약통과 겹치지 않게). 붉은 예고 중에 멈췄으면 예고를 처음부터 다시.
func test_pauses_during_the_pilsal_and_tells_again() -> void:
	var e := _boss()
	var fb := _frenzy(e)
	_run(fb, fb.data.first_burn - fb.data.tell * 0.25)
	assert_bool(fb.telling()).is_true()
	var bb := BossBigBeat.of(e)
	var was := bb.state
	bb.state = BossBigBeat.State.RUN
	_run(fb, 3.0)
	assert_int(fb.blasts).is_equal(0)
	bb.state = was
	assert_float(float(fb.state().left)).is_greater_equal(fb.data.tell)
	_run(fb, fb.data.tell - 0.1)
	assert_int(fb.blasts).is_equal(0)
	_run(fb, 0.3)
	assert_int(fb.blasts).is_equal(1)


func test_bot_flees_only_near_the_end() -> void:
	var e := _boss()
	var fb := _frenzy(e)
	var at := Vector2(0, 100)
	assert_vector(fb.flee_dir(at, 20.0)).is_equal(Vector2.ZERO)  # 아직 이르다
	_run(fb, fb.data.first_burn - fb.data.bot_lead + 0.1)
	assert_vector(fb.flee_dir(at, 20.0)).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.01)  # 바깥쪽
	assert_vector(fb.flee_dir(Vector2(0, fb.data.radius + 200.0), 20.0)).is_equal(Vector2.ZERO)  # 원 밖


func test_boss_without_fuse_data_has_none() -> void:
	var e := _boss(OTHER)
	assert_object(_frenzy(e)).is_null()


func test_soda_has_keg_art() -> void:
	var d := FuseBlast.data_of(_boss())
	assert_object(d).is_not_null()
	assert_object(d.keg_art).is_not_null()  # 허리 화약통 (기존 Codex 화약통 그림, 위 심지만 지움)
	assert_object(d.blast_art).is_not_null()
	assert_int(d.fuse_path.size()).is_greater_equal(2)


func test_tell_circle_stays_put_while_boss_chases() -> void:
	var e := _boss()
	var fb := _frenzy(e)
	_run(fb, 1.0)
	e.global_position = Vector2(50, 0)
	fb._physics_process(DT)
	assert_vector(fb.global_position).is_equal(Vector2(50, 0))  # 예고 전엔 따라감
	_run(fb, fb.data.first_burn - fb.data.tell + 0.1 - 1.0 - DT)
	assert_bool(fb.telling()).is_true()
	var at := fb.global_position
	e.global_position = at + Vector2(0, 200)
	_run(fb, 0.3)
	assert_vector(fb.global_position).is_equal(at)  # 붉은 예고 동안 그 자리
	_run(fb, fb.data.tell)
	assert_int(fb.blasts).is_equal(1)
	_run(fb, 0.2)
	assert_vector(fb.global_position).is_equal(e.global_position)  # 터진 뒤 다시 따라감


func test_crackle_ramps_in_last_second() -> void:
	assert_float(FuseArt.crackle(3.0, 1.0)).is_equal(0.0)
	assert_float(FuseArt.crackle(0.5, 1.0)).is_equal_approx(0.5, 0.001)
	assert_float(FuseArt.crackle(0.0, 1.0)).is_equal_approx(1.0, 0.001)
	assert_float(FuseArt.crackle(-1.0, 1.0)).is_equal(0.0)  # 불 없음


func test_keg_orbit_speeds_up_and_rises_at_tell() -> void:
	assert_float(KegOrbit.turns(0.0, 6.0, 0.5, 2.0)).is_equal(0.0)
	assert_float(KegOrbit.turns(6.0, 6.0, 0.5, 2.0)).is_equal_approx(7.5, 0.001)  # 고르게 0.5 → 2바퀴/초: 평균 1.25 × 6초
	var early := KegOrbit.turns(1.0, 6.0, 0.5, 2.0) - KegOrbit.turns(0.0, 6.0, 0.5, 2.0)
	var late := KegOrbit.turns(6.0, 6.0, 0.5, 2.0) - KegOrbit.turns(5.0, 6.0, 0.5, 2.0)
	assert_float(late).is_greater(early * 2.5)  # 끝으로 갈수록 빠르다
	assert_float(KegOrbit.rise(0.9, 0.8)).is_equal(0.0)
	assert_float(KegOrbit.rise(-1.0, 0.8)).is_equal(0.0)  # 불 없음
	assert_float(KegOrbit.rise(0.0, 0.8)).is_equal_approx(1.0, 0.001)
	var front := KegOrbit.ring(0.25, 150.0, 50.0)
	assert_float(front.z).is_equal_approx(1.0, 0.001)  # 아래쪽 = 몸 앞
	assert_float(front.y).is_equal_approx(50.0, 0.001)
	var d := FuseBlast.data_of(_boss())
	var clk := KegOrbit.burn_clock(d, d.state_at(2.0))
	assert_vector(clk).is_equal_approx(Vector2(2.0, d.first_burn), Vector2(0.001, 0.001))
	assert_float(d.orbit_w1).is_greater(d.orbit_w0)


func test_blast_art_falls_back_to_hit_centre_without_art() -> void:
	var e := _boss()
	var fb := _frenzy(e)
	assert_vector(fb.blast_at()).is_equal(fb.global_position)  # 시뮬·그림 없는 판: 판정 중심 (판정은 늘 소다 둘레)
