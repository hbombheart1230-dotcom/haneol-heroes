extends GdUnitTestSuite
## 쓰러지는 죽음 (EnemyDeathPose): 죽는 동작("death")이 있는 적만 몸이 쓰러졌다 사라지고, 없으면 지금처럼 바로 지워진다.
## 죽는 순간의 일(killed·무리 수)은 그 순간 그대로, 기다림은 GameTime 시계로 잰다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ELITE := "res://data/enemies/waegun_elite.tres"  # 중간 우두머리 와타나베 (12-13부터 3D): 구운 칸 죽음은 3D 설정이 없는 사본(_baked)으로 본다
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const COMMANDER := "res://data/enemies/waegun_commander.tres"

var player: Player
var sp: EnemySpawner
var now_ms := 0


func before_test() -> void:
	BossSim.reset_globals()
	now_ms = 1000
	GameTime.clock = func() -> int: return now_ms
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
	GameTime.clock = Callable()
	BossSim.reset_globals()


func _load(path: String) -> EnemyData:
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


## 3D 설정(data/live3d/<id>.tres)이 없는 사본: 구운 칸 그대로 (3D는 test_mid_boss_3d).
func _baked(path: String) -> EnemyData:
	var d := _load(path)
	d.id = StringName(String(d.id) + "_baked_test")
	return d


func _spawn(d: EnemyData) -> Enemy:
	var e := sp.spawn_at(d, player.global_position + Vector2(300, 0))
	e.set_physics_process(false)
	return e


func test_hold_time_rules() -> void:
	var d := EnemyData.new()
	assert_float(EnemyDeathPose.hold_time(d)).is_equal(0.0)  # 처치 연출이 없으면 자동은 쓰지 않음
	d.boss_feel = BossFeelData.new()
	d.boss_feel.finale_time = 2.6
	d.death_fade = 0.35
	assert_float(EnemyDeathPose.hold_time(d)).is_equal_approx(2.6 - 0.35 - EnemyDeathPose.FINALE_TAIL, 0.001)
	assert_float(EnemyDeathPose.total_time(d)).is_less(2.6)  # 처치 연출(승리·물결 끝) 전에 다 사라진다
	d.death_hold = 0.0
	assert_float(EnemyDeathPose.hold_time(d)).is_equal(0.0)
	d.death_hold = 1.5
	assert_float(EnemyDeathPose.hold_time(d)).is_equal(1.5)


func test_phase_at() -> void:
	assert_vector(EnemyDeathPose.phase_at(0, 1000, 400, 300)).is_equal(Vector2(0, 0))
	assert_vector(EnemyDeathPose.phase_at(500, 1000, 400, 300)).is_equal(Vector2(0.5, 0))
	assert_vector(EnemyDeathPose.phase_at(1200, 1000, 400, 300)).is_equal(Vector2(1, 0))  # 누워 있기
	assert_vector(EnemyDeathPose.phase_at(1550, 1000, 400, 300)).is_equal(Vector2(1, 0.5))
	assert_vector(EnemyDeathPose.phase_at(9000, 1000, 400, 300)).is_equal(Vector2(1, 1))


func test_data_has_death_clips() -> void:
	assert_bool(_load(ELITE).sprite_sheet.has_anim("death")).is_true()  # 정예: 구운 칸
	var live := EnemySprite3D.live_data(_load(COMMANDER))
	if live:  # 대장: 3D 클립만 (구운 시트에는 없다 — 넘어지지 않아 down도 없음)
		assert_bool(live.clip("death").is_empty()).is_false()
	assert_bool(_load(COMMANDER).sprite_sheet.has_anim("death")).is_false()


func test_elite_falls_then_dissolves_on_game_clock() -> void:
	var e := _spawn(_baked(ELITE))
	var killed := [false]
	e.killed.connect(func(_e: Enemy) -> void: killed[0] = true)
	e.health.kill()
	assert_bool(killed[0]).is_true()  # 처치 신호는 그 순간
	assert_bool(e.is_queued_for_deletion()).is_false()
	var pose := EnemyDeathPose.of(e)
	assert_object(pose).is_not_null()
	assert_int(sp.alive_count()).is_equal(0)  # 쓰러진 몸은 무리 수에 들지 않는다
	assert_bool(e.is_in_group(Enemy.GROUP)).is_false()
	assert_int(e.collision_layer).is_equal(0)
	assert_bool(e.is_physics_processing()).is_false()
	assert_str(String(e.sprite.animation)).starts_with("death_")
	pose._process(0.0)
	assert_bool(e.is_queued_for_deletion()).is_false()
	now_ms += int(EnemyDeathPose.hold_time(e.data) * 1000.0) - 50
	pose._process(0.0)
	assert_int(e.sprite.frame).is_equal(e.data.sprite_sheet.frame_count("death") - 1)  # 다 쓰러졌다
	assert_float(e.sprite.modulate.a).is_equal(1.0)
	assert_bool(e.is_queued_for_deletion()).is_false()
	now_ms += int(e.data.death_fade * 1000.0) + 100
	pose._process(0.0)
	assert_bool(e.is_queued_for_deletion()).is_true()


func test_enemy_without_death_clip_vanishes_at_once() -> void:
	var e := _spawn(_load("res://data/enemies/chaser.tres"))  # 한산 졸병은 이제 쓰러지는 동작이 있다 (#219)
	e.health.kill()
	assert_object(EnemyDeathPose.of(e)).is_null()
	assert_bool(e.is_queued_for_deletion()).is_true()


func test_mid_boss_wave_waits_for_the_body() -> void:
	sp.elite_data = _baked(ELITE)
	var e := sp.spawn_elite(Vector2(0, -150))
	e.set_physics_process(false)
	assert_object(BossStaging.of(e)).is_not_null()
	e.health.kill()
	var wait := maxf(e.data.boss_feel.finale_time, EnemyDeathPose.total_time(e.data))
	assert_bool(sp.finale_playing()).is_true()
	now_ms += int(wait * 1000.0) - 20
	assert_bool(sp.finale_playing()).is_true()
	now_ms += 40
	assert_bool(sp.finale_playing()).is_false()


## 3D 대장: 리그가 "death" 클립을 시간에 맞춰 놓는다 (재생 속도 0, 판 시각 진행 → 클립 시각). 3D를 끄면(구운 시트엔 death가 없다) 지금처럼 바로.
func test_commander_3d_falls_with_rig_clip() -> void:
	var boss := _commander(true)
	var rig := EnemySprite3D.rig_of(boss)
	assert_object(rig).is_not_null()
	boss.health.kill()
	var pose := EnemyDeathPose.of(boss)
	assert_object(pose).is_not_null()
	assert_str(rig.body_anim()).is_equal("death")
	assert_float(rig.body_speed()).is_equal(0.0)
	var clip: Dictionary = (rig.data as Live3DHeroData).clip("death")
	var len := float(clip["end"]) - float(clip["start"])
	now_ms += int((EnemyDeathPose.hold_time(boss.data) - boss.data.death_rest) * 500.0)  # 쓰러짐 절반
	pose._process(0.0)
	assert_float(rig.last_seek()).is_equal_approx(len * 0.5, 0.05)
	now_ms += 100000
	pose._process(0.0)
	assert_bool(boss.is_queued_for_deletion()).is_true()
	var flat := _commander(false)
	flat.health.kill()
	assert_bool(flat.is_queued_for_deletion()).is_true()


func _commander(live: bool) -> Enemy:
	var was: Variant = ProjectSettings.get_setting(EnemySprite3D.Switch.SETTING, true)
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, live)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = _load(COMMANDER)
	if e.data.defeat_retreat:  # 와키자카(실명, 12-05)는 물러나 흩어짐 — 여기선 3D 리그 쓰러짐 틀을 보려고 끈 사본 (물러남은 test_enemy_retreat)
		e.data = e.data.duplicate() as EnemyData
		e.data.defeat_retreat = false
	add_child(auto_free(e))
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, was)
	e.set_physics_process(false)
	return e


## 날다가 약한 타로 죽은 졸병은 날던 줄 그대로 쓰러진다 (공중에서 휙 돌지 않게), 서 있다 죽으면 보던 쪽 그대로 (38).
func test_body_killed_in_flight_keeps_its_row() -> void:
	for anim: String in ["fly", "idle"]:
		var e := _spawn(_load(SOLDIER))
		var s := e.data.sprite_sheet
		e.sprite.play(StringName(anim + "_1"))
		e.hit_power = HitReaction.Power.LIGHT
		e.health.damage(9999)
		assert_object(EnemyDeathPose.of(e)).override_failure_message(anim).is_not_null()
		var d := int(String(e.sprite.animation).trim_prefix("death_"))
		assert_str(String(e.sprite.animation)).starts_with("death_")
		if anim == "fly":
			assert_int(s.row(s.anim_names.find("death"), d)).is_equal(s.row(s.anim_names.find("fly"), 1))
		else:
			assert_int(d).is_equal(1)


## 날다가 죽은 몸은 선 칸을 건너뛰고 air_drop 안에 바닥에 닿는다. 눕는 때·전체 길이는 서서 죽은 몸과 같다.
func test_body_killed_in_flight_skips_standing_cells_and_lands() -> void:
	var f := FallPoseData.get_default()
	var cells := {}
	for anim: String in ["fly", "idle"]:
		var e := _spawn(_load(SOLDIER))
		var ground := e.data.sprite_offset.y * EnemySprite.look(e)
		e.sprite.play(StringName(anim + "_1"))
		if anim == "fly":
			e.sprite.position.y = ground - 80.0
		e.hit_power = HitReaction.Power.LIGHT
		e.health.damage(9999)
		var p := EnemyDeathPose.of(e)
		var t0 := now_ms
		var seen := PackedInt32Array()
		if anim == "fly":
			assert_float(e.sprite.position.y).is_equal_approx(ground - 80.0, 0.5)
		for i in 60:
			p._process(0.0)
			seen.append(e.sprite.frame)
			if anim == "fly" and now_ms - t0 >= int(f.air_drop * 1000.0) + 1:
				assert_float(e.sprite.position.y).is_equal_approx(ground, 0.5)
			now_ms += 10
			if e.sprite.modulate.a < 1.0:
				break
		now_ms = t0
		cells[anim] = seen
	assert_int(cells["fly"][0]).is_equal(f.air_cell)
	assert_int(cells["idle"][0]).is_equal(0)
	assert_int(cells["fly"].size()).is_equal(cells["idle"].size())
	for i in cells["fly"].size():
		assert_int(cells["fly"][i]).is_equal(maxi(cells["idle"][i], f.air_cell))


## 나는 그림이 아니어도(맞는 그림으로) 뜬 채 죽으면 바닥에 닿고, 솟은 돌판이 내리는 몫은 지우지 않는다. 서서 죽은 몸은 안 움직인다.
func test_lifted_body_lands_whatever_it_was_showing() -> void:
	var f := FallPoseData.get_default()
	for up: float in [80.0, f.air_min - 2.0]:
		var e := _spawn(_load(SOLDIER))
		var ground := e.data.sprite_offset.y * EnemySprite.look(e)
		e.sprite.play(&"hit_1")
		e.sprite.position.y = ground - up
		e.hit_power = HitReaction.Power.LIGHT
		e.health.damage(9999)
		var p := EnemyDeathPose.of(e)
		assert_int(e.sprite.frame).is_equal(0)
		var t0 := now_ms
		now_ms += 40
		p._process(0.0)
		e.sprite.position.y += 5.0  # 다른 것이 더한 몫 (돌판)
		now_ms += 60
		p._process(0.0)
		assert_float(e.sprite.position.y).is_equal_approx(ground + 5.0 - (0.0 if up > f.air_min else up), 0.5)
		now_ms = t0


## 3D 몸은 통통 뛰던 중에 죽을 때만 내려온다 (초충도 메뚜기 중장, 솟은 돌판 위면 판까지). 땅에서 죽은 3D 중장은 내딛던 몸짓 그대로 자리도 크기도 안 바뀐다.
func test_3d_body_lands_only_from_a_hop() -> void:
	for one: Array in [["cc_hopper_captain", true, 0.0], ["cc_hopper_captain", true, 60.0], ["cc_hopper_captain", false, 0.0],
			["waegun_elite", false, 0.0], ["cc_mantis", false, 0.0], ["silla_spear", false, 0.0], ["tsushima_ronin", false, 0.0],
			["yodong_rider", false, 0.0], ["gu_khitan_chief", false, 0.0]]:  # 몸이 남는 3D 중장·정예
		var why := str(one)
		var e := _spawn(_load("res://data/enemies/%s.tres" % one[0]))
		assert_object(EnemySprite3D.rig_of(e)).override_failure_message(why).is_not_null()
		if one[2] > 0.0:
			e.set_meta(GwSlabRide.RAISED, one[2])
		if one[1]:
			e.brain._hop_left = e.brain.beh.hop_time * 0.5
		var ground := e.data.sprite_offset.y * EnemySprite.look(e) - float(one[2])
		e.sprite.position = Vector2(3.0, ground - 107.0 if one[1] else ground - 40.0)
		e.sprite.scale = Vector2.ONE * EnemySprite.base_scale(e) * 1.08
		var at := e.sprite.position
		var size := e.sprite.scale
		e.health.current = 1
		e.health.damage(9999)
		var p := EnemyDeathPose.of(e)
		assert_object(p).override_failure_message(why).is_not_null()
		var t0 := now_ms
		for i in 5:
			now_ms += 30
			p._process(0.0)
			if not one[1]:
				assert_vector(e.sprite.position).override_failure_message(why).is_equal(at)
				assert_vector(e.sprite.scale).override_failure_message(why).is_equal(size)
		if one[1]:
			assert_float(e.sprite.position.y).override_failure_message(why).is_equal_approx(ground, 0.5)
			assert_float(e.sprite.scale.y).override_failure_message(why).is_equal_approx(EnemySprite.base_scale(e), 0.001)
		now_ms = t0
